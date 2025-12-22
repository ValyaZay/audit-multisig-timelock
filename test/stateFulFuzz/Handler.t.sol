// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import { Test } from "forge-std/Test.sol";
import {console2} from "forge-std/console2.sol";
import { MultiSigTimelock } from "src/MultiSigTimelock.sol";
import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';
import { TestTimelockDelay } from "../utils/TestTimelockDelay.sol";

contract Handler is Test {
    using EnumerableSet for EnumerableSet.AddressSet;
    using EnumerableSet for EnumerableSet.UintSet;

    EnumerableSet.AddressSet internal signersSet;
    EnumerableSet.UintSet internal notExecutedTxIds;
    mapping (uint256 txnId =>  EnumerableSet.AddressSet signers) txSigners;

    MultiSigTimelock multisigTimelock;
    TestTimelockDelay testTimelockDelay;
    address owner;
    uint256 maximumSignerCount;
    uint256 requiredConfirmations;
    

    //ghost variables
    uint256 public signersCount;
    TransactionExtended[] transactionsExtendedExecuted;
   // TransactionExtended[] transactionsExtendedNOTExecuted;

    //TransactionExtended struct with executedAt
    struct TransactionExtended {
        //uint256 txnId;
        address to; 
        uint256 value; 
        uint256 confirmations; 
        uint256 proposedAt; 
        uint256 executedAt; 
        bool executed; 
    }

    constructor(MultiSigTimelock _multisigTimelock, TestTimelockDelay _testTimelockDelay){
        multisigTimelock = _multisigTimelock;
        vm.deal(address(multisigTimelock), type(uint256).max);
        testTimelockDelay = _testTimelockDelay;
        owner = multisigTimelock.owner();
        maximumSignerCount = multisigTimelock.getMaximumSignerCount();
        signersCount++;
        signersSet.add(owner);

        requiredConfirmations = multisigTimelock.getRequiredConfirmations();
    }

    function grantSigningRole(uint256 addressSeed) public {
        address[5] memory signers = multisigTimelock.getSigners();
        
        addressSeed = bound(addressSeed, 1, type(uint160).max);
        address signer = address(uint160(addressSeed));
        bool isAlreadySigner = signersSet.contains(signer);
        
        uint256 count = multisigTimelock.getSignerCount();
        if(count < maximumSignerCount && !isAlreadySigner){
            console2.log("granting ", signer);
            vm.prank(owner);
            multisigTimelock.grantSigningRole(signer);
            signersCount++;
            signersSet.add(signer);
        }
        signers = multisigTimelock.getSigners();
    }

    function revokeSigningRole() public {
        uint256 count = multisigTimelock.getSignerCount();
        address[5] memory signers = multisigTimelock.getSigners();
        if(count <= 1){
            vm.expectRevert();
            multisigTimelock.revokeSigningRole(signers[0]);

            grantSigningRole(vm.randomUint());
        }
        console2.log("owner is in set ", signersSet.contains(owner));
        
        vm.assume(signers[0] != address(0));
        vm.prank(owner);
        multisigTimelock.revokeSigningRole(signers[0]);
        signersCount--;
        signersSet.remove(signers[0]);
        signers = multisigTimelock.getSigners();
        
    }

    function proposeTransaction(uint256 addressSeed, uint256 amount) public returns(uint256){
        addressSeed = bound(addressSeed, 1, type(uint160).max);
        address to = address(uint160(addressSeed));
        assumeNotPrecompile(to);
        amount = bound(amount, 1 ether, 200 ether);

        // uint256 signersCountFromMultisig = multisigTimelock.getSignerCount();
        // address[5] memory signers = multisigTimelock.getSigners();
        // uint256 randomSignerIndex = vm.randomUint(0, signersCountFromMultisig - 1);

        //there is a bug for now - the only owner can propose
       // vm.prank(signers[randomSignerIndex]);
        vm.prank(owner);
        uint256 txnId = multisigTimelock.proposeTransaction(to, amount, "");
        
        notExecutedTxIds.add(txnId);
        return txnId;
    }

    function confirmTransaction(uint256 txnIdIndex) public {
        uint256 length = notExecutedTxIds.length();
        if(length == 0){
            proposeTransaction(txnIdIndex, txnIdIndex);
        }
        uint256 upperbound = notExecutedTxIds.length() - 1;
        txnIdIndex = bound(txnIdIndex, 0, upperbound);
        uint256 txnId = notExecutedTxIds.at(txnIdIndex);
        
        uint256 signersSetLength = signersSet.length();
        address signer;
        for(uint256 i = 0; i < signersSetLength; i++){
            signer = signersSet.at(i);
            if(txSigners[txnId].contains(signer)){
                signer = address(0);
                continue;
            }
        }

        if(signer != address(0)){
            vm.prank(signer);
            multisigTimelock.confirmTransaction(txnId);
            txSigners[txnId].add(signer);
        }
    }

    function revokeConfirmation(uint256 txnIdIndex) public {
        uint256 length = notExecutedTxIds.length();
        if(length == 0){                
                uint256 txnId1 = proposeTransaction(txnIdIndex, txnIdIndex);
                vm.startPrank(signersSet.at(0));
                multisigTimelock.confirmTransaction(txnId1);
                vm.stopPrank();
                console2.log("added signer ", signersSet.at(0));
                txSigners[0].add(signersSet.at(0));
            }
        console2.log("after if notExecutedTxIds.length() ", notExecutedTxIds.length());
        //get tx
        uint256 upperbound = notExecutedTxIds.length() - 1;
        txnIdIndex = bound(txnIdIndex, 0, upperbound);
        uint256 txnId = notExecutedTxIds.at(txnIdIndex);
       
        uint256 txSignersCount = txSigners[txnId].length();
        if(txSignersCount == 0){
            vm.startPrank(signersSet.at(0));
            multisigTimelock.confirmTransaction(txnId);
            txSigners[txnId].add(signersSet.at(0));
            vm.stopPrank();
        }
       console2.log("txSigners[txnId].length() ", txSigners[txnId].length() );
        uint256 randomSignerIndex = vm.randomUint(0, txSigners[txnId].length() - 1);

        if(signersSet.contains(txSigners[txnId].at(randomSignerIndex))){
            vm.prank(txSigners[txnId].at(randomSignerIndex));//if signer is not already a signer, he will not be able to revoke
            multisigTimelock.revokeConfirmation(txnId);
            txSigners[txnId].remove(txSigners[txnId].at(randomSignerIndex));
        }
        else{
            console2.log("Signer is not a signer anymore - cannot revoke");
        }
    }

    function executeTransaction(uint256 txnIdIndex) public {
        uint256 length = notExecutedTxIds.length();
        if(length == 0){
            proposeTransaction(txnIdIndex, txnIdIndex);
            confirmTransaction(txnIdIndex);
        }
        uint256 upperbound = notExecutedTxIds.length() - 1;
        txnIdIndex = bound(txnIdIndex, 0, upperbound);
        uint256 txnId = notExecutedTxIds.at(txnIdIndex);
        MultiSigTimelock.Transaction memory transaction = multisigTimelock.getTransaction(txnId);
        
        uint256 txSignersCount = txSigners[txnId].length();
        console2.log("txSignersCount ", txSignersCount);
        if(txSignersCount == 0){
            return;
        }
        if(transaction.confirmations < requiredConfirmations){
            console2.log("insife if ");
            vm.prank(txSigners[txnId].at(0));
            vm.expectRevert();
            multisigTimelock.executeTransaction(txnId);
            return;
        }

        //check delay
        uint256 randomSignerIndex = vm.randomUint(0, signersSet.length() - 1);
        uint256 currentDelay = block.timestamp - transaction.proposedAt;
        uint256 delayAccordingToAmount = testTimelockDelay.getTimelockDelay(transaction.value);
        if(currentDelay > delayAccordingToAmount){        
            vm.prank(signersSet.at(randomSignerIndex));
            try multisigTimelock.executeTransaction(txnId) {
                notExecutedTxIds.remove(txnId);

                MultiSigTimelock.Transaction memory txn = multisigTimelock.getTransaction(txnId);
                TransactionExtended memory txnExtended = TransactionExtended({
                    to: txn.to, 
                    value: txn.value,
                    confirmations: txn.confirmations, 
                    proposedAt: txn.proposedAt,
                    executedAt: block.timestamp,
                    executed: txn.executed
                });
                transactionsExtendedExecuted.push(txnExtended);
            }
            catch{
                MultiSigTimelock.Transaction memory txn = multisigTimelock.getTransaction(txnId);
                console2.log("FAILED TO EXECUTE TX");
                console2.log("to ", txn.to);
                console2.log("value ", txn.value);
                console2.log("confirmations ", txn.confirmations);
                console2.log("proposedAt ", txn.proposedAt);
                console2.log("executed ", txn.executed);
            }
        }
    }

    function getTransactionsExtendedExecuted() public returns(TransactionExtended[] memory){
        return transactionsExtendedExecuted;
    }

    function moveTime(uint256 time) public {
        time = bound(time, 1, 604801);
        vm.warp(block.timestamp + time);
        vm.roll(block.number + 1);
    }

    //0xc87f9894 MultiSigTimelock__ExecutionFailed()   
}