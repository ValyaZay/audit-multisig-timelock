// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import { Test } from "forge-std/Test.sol";
import {console2} from "forge-std/console2.sol";
import { MultiSigTimelock } from "src/MultiSigTimelock.sol";
import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

contract Handler is Test {
    using EnumerableSet for EnumerableSet.AddressSet;

    EnumerableSet.AddressSet internal signersSet;

    MultiSigTimelock multisigTimelock;
    address owner;
    uint256 maximumSignerCount;

    //ghost variables
    uint256 public signersCount;

    constructor(MultiSigTimelock _multisigTimelock){
        multisigTimelock = _multisigTimelock;

        owner = multisigTimelock.owner();
        maximumSignerCount = multisigTimelock.getMaximumSignerCount();
        signersCount++;
    }

    function grantSigningRole(uint256 addressSeed) public {
        address[5] memory signers = multisigTimelock.getSigners();
        for(uint256 i = 0; i< 5; i++){
            if(signers[i] != address(0)){
                signersSet.add(signers[i]);
            }
        }

        addressSeed = bound(addressSeed, 1, type(uint160).max);
        address signer = address(uint160(addressSeed));
        bool isAlreadySigner = signersSet.contains(signer);
        
        uint256 count = multisigTimelock.getSignerCount();
        console2.log("before if");
        if(count < maximumSignerCount && !isAlreadySigner){
            console2.log("granting ", signer);
            vm.prank(owner);
            multisigTimelock.grantSigningRole(signer);
            signersCount++;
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
}