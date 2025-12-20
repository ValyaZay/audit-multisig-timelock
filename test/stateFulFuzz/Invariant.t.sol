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

        handler = new Handler(multiSigTimelock);
        bytes4[] memory handlerSelectors = new bytes4[](2);
        handlerSelectors[0] = handler.grantSigningRole.selector;
        handlerSelectors[1] = handler.revokeSigningRole.selector;
        
        targetSelector(FuzzSelector({ addr: address(handler), selectors: handlerSelectors}));
        targetContract(address(handler));
    }

    function statefulFuzz_signersCount_isLe_maximumSignerCount_isGe_one() public view{
        uint256 maxSignerCount = multiSigTimelock.getMaximumSignerCount();
        uint256 minSignerCount = 1;
        uint256 currentSignersCount = multiSigTimelock.getSignerCount();
        assertLe(currentSignersCount, maxSignerCount);
        assertGe(currentSignersCount, minSignerCount);

        assertEq(handler.signersCount(), currentSignersCount);
    }

    // function statefulFuzz_transactionConfirmationsAmount_isEq_toRequiredConfirmations_whenItIsExecuted_and_delayCorrespondsToAmount() public view{
    //     //create a struct in a Handler
    //     Handler.TransactionWithExecutedTime[] memory executedTransactions = handler.getExecutedTransactions();
    //     uint256 requiredConfirmations = multiSigTimelock.getRequiredConfirmations();
        
        
    //     for(uint256 i = 0; i<executedTransactions.length; i++){
    //         assertEq(executedTransactions[i].confirmations, requiredConfirmations);
            
    //         uint256 timeDelayForAmount = testTimelockDelay.getTimelockDelay(executedTransactions[i].value);
    //         //in a new struct for Tx store when it was executed and calculate actual delay (executed - proposedAt);
    //         assertGe(actualDelay, timeDelayForAmount);
    //     }
    // }

// in a Handler
    //when executetx - store tx id for executed txs -> amount of confirmation AFTER (once TransactionExecuted is emited) confirm function, because txs are stored and are not removed from the list; and check
    // delay is it ok with amount?
}