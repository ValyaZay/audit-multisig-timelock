// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import { Test } from "forge-std/Test.sol";
import {console2} from "forge-std/console2.sol";
import { StdInvariant } from "forge-std/StdInvariant.sol";
import { MultiSigTimelock } from "src/MultiSigTimelock.sol";
import { Handler } from "./Handler.t.sol";
import { TestTimelockDelay } from "../utils/TestTimelockDelay.sol";

contract Invariant is StdInvariant, Test{
    address owner = makeAddr("owner");
    MultiSigTimelock multiSigTimelock;
    Handler handler;
    TestTimelockDelay testTimelockDelay;

    function setUp() public {
        vm.prank(owner);
        multiSigTimelock = new MultiSigTimelock();
        
        testTimelockDelay = new TestTimelockDelay();

        handler = new Handler(multiSigTimelock, testTimelockDelay);
        bytes4[] memory handlerSelectors = new bytes4[](7);
        handlerSelectors[0] = handler.grantSigningRole.selector;
        handlerSelectors[1] = handler.revokeSigningRole.selector;
        handlerSelectors[2] = handler.proposeTransaction.selector;
        handlerSelectors[3] = handler.confirmTransaction.selector;
        handlerSelectors[4] = handler.executeTransaction.selector;
        handlerSelectors[5] = handler.moveTime.selector;
        handlerSelectors[6] = handler.revokeConfirmation.selector;
        
        targetSelector(FuzzSelector({ addr: address(handler), selectors: handlerSelectors}));
        targetContract(address(handler));
    }

    function statefulFuzz_signersCount_isLe_maximumSignerCount_isGe_one() public view{
        uint256 maxSignerCount = multiSigTimelock.getMaximumSignerCount();
        uint256 minSignerCount = 1;
        uint256 currentSignersCount = multiSigTimelock.getSignerCount();
        console2.log("-----------> currentSignersCount ", currentSignersCount);
        assertLe(currentSignersCount, maxSignerCount);
        assertGe(currentSignersCount, minSignerCount);

        assertEq(handler.signersCount(), currentSignersCount);
    }

    function statefulFuzz_transactionConfirmationsAmount_isGe_toRequiredConfirmations_whenItIsExecuted_and_delayCorrespondsToAmount() public {
        //create a struct in a Handler
        uint256 requiredConfirmations = multiSigTimelock.getRequiredConfirmations();//3
        Handler.TransactionExtended[] memory executedTransactions = handler.getTransactionsExtendedExecuted();
        if(executedTransactions.length > 0){
            console2.log("-----------> executed tx length ", executedTransactions.length);
            for(uint256 i = 0; i < executedTransactions.length; i++){
                assertGe(executedTransactions[i].confirmations, requiredConfirmations);
                console2.log("confirmations ", executedTransactions[i].confirmations);
                
                
                uint256 timeDelayForAmount = testTimelockDelay.getTimelockDelay(executedTransactions[i].value);
                console2.log("value ", executedTransactions[i].value);
                //in a new struct for Tx store when it was executed and calculate actualDelay (executedAt - proposedAt);
                uint256 actualDelay = executedTransactions[i].executedAt - executedTransactions[i].proposedAt;
                console2.log("actualDelay ", actualDelay);
                console2.log("timeDelayForAmount ", timeDelayForAmount);
                assertGe(actualDelay, timeDelayForAmount);
            }
        }
    }

    // function statefulFuzz_full() public {
    //     console2.log("testing roles...");
    //     statefulFuzz_signersCount_isLe_maximumSignerCount_isGe_one();
    //     console2.log("-----------");
    //     console2.log("testing workflow...");
    //     statefulFuzz_transactionConfirmationsAmount_isGe_toRequiredConfirmations_whenItIsExecuted_and_delayCorrespondsToAmount();

    // }

// in a Handler
    //when executetx - store tx id for executed txs -> amount of confirmation AFTER (once TransactionExecuted is emited) confirm function, 
    //because txs are stored and are not removed from the list; and check
    // delay is it ok with amount?
}