1. Invariant: Never exceed max signers
        assertLe(multiSigTimelock.getSignerCount(), multiSigTimelock.getMaximumSignerCount());


2. // Invariant: Delay is always one of the defined constants
        assertTrue(delay == 0 || delay == 1 days || delay == 2 days || delay == 7 days);

                uint256 delay = testTimelockDelay.getTimelockDelay(value); 
3. min signers is 1
   try revoke role from owner - maybe transfer ownership and revoke SIGNING_ROLE from previous owner, revoke from other signers - last signer should remain anyways