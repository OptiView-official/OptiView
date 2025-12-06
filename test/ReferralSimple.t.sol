// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {ReferralSimple} from "../src/ReferralSimple.sol";

interface Vm {
    function prank(address) external;
}

contract ReferralSimpleTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    ReferralSimple referral;
    
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address charlie = address(0xC4A211E);

    function setUp() public {
        referral = new ReferralSimple();
    }

    // Test: Basic binding functionality
    function testBasicBinding() public {
        // Bob binds Alice as referrer
        vm.prank(bob);
        referral.bindReferrer(alice);
        
        // Verify referral relationship
        require(referral.referrerOf(bob) == alice, "referrer should be alice");
        require(referral.inviteeCount(alice) == 1, "alice should have 1 invitee");
        require(referral.hasReferrer(bob), "bob should have referrer");
        require(!referral.hasReferrer(alice), "alice should not have referrer");
    }

    // Test: Cannot self-refer
    function testCannotSelfRefer() public {
        vm.prank(alice);
        try referral.bindReferrer(alice) {
            revert("should not allow self-referral");
        } catch {}
    }

    // Test: Cannot bind zero address
    function testCannotBindZeroAddress() public {
        vm.prank(bob);
        try referral.bindReferrer(address(0)) {
            revert("should not allow zero address");
        } catch {}
    }

    // Test: Can only bind once
    function testCanOnlyBindOnce() public {
        vm.prank(bob);
        referral.bindReferrer(alice);
        
        vm.prank(bob);
        try referral.bindReferrer(charlie) {
            revert("should not allow second binding");
        } catch {}
    }

    // Test: Mutual referral blocked
    function testMutualReferralBlocked() public {
        // Alice invites Bob
        vm.prank(bob);
        referral.bindReferrer(alice);
        
        // Bob cannot invite Alice
        vm.prank(alice);
        try referral.bindReferrer(bob) {
            revert("should not allow mutual referral");
        } catch {}
    }

    // Test: Get invitees list
    function testGetInvitees() public {
        address user1 = address(0x1);
        address user2 = address(0x2);
        address user3 = address(0x3);
        
        // Three users bind Alice
        vm.prank(user1);
        referral.bindReferrer(alice);
        vm.prank(user2);
        referral.bindReferrer(alice);
        vm.prank(user3);
        referral.bindReferrer(alice);
        
        // Verify invitee list
        require(referral.inviteeCount(alice) == 3, "alice should have 3 invitees");
        
        address[] memory invitees = referral.getInvitees(alice);
        require(invitees.length == 3, "invitees list length should be 3");
        require(invitees[0] == user1, "first invitee should be user1");
        require(invitees[1] == user2, "second invitee should be user2");
        require(invitees[2] == user3, "third invitee should be user3");
    }

    // Test: Get invitee at specific index
    function testGetInviteeAt() public {
        address user1 = address(0x1);
        address user2 = address(0x2);
        
        vm.prank(user1);
        referral.bindReferrer(alice);
        vm.prank(user2);
        referral.bindReferrer(alice);
        
        require(referral.getInviteeAt(alice, 0) == user1, "index 0 should be user1");
        require(referral.getInviteeAt(alice, 1) == user2, "index 1 should be user2");
    }

    // Test: Batch get referrers
    function testBatchGetReferrers() public {
        // Setup referral relationships
        vm.prank(bob);
        referral.bindReferrer(alice);
        vm.prank(charlie);
        referral.bindReferrer(bob);
        
        // Batch query
        address[] memory users = new address[](3);
        users[0] = alice;
        users[1] = bob;
        users[2] = charlie;
        
        address[] memory referrers = referral.batchGetReferrers(users);
        
        require(referrers[0] == address(0), "alice has no referrer");
        require(referrers[1] == alice, "bob's referrer is alice");
        require(referrers[2] == bob, "charlie's referrer is bob");
    }

    // Test: Get referral chain
    function testGetReferralChain() public {
        // Build referral chain: alice <- bob <- charlie
        vm.prank(bob);
        referral.bindReferrer(alice);
        vm.prank(charlie);
        referral.bindReferrer(bob);
        
        // Query charlie's referral chain
        address[] memory chain = referral.getReferralChain(charlie, 10);
        
        require(chain.length == 2, "chain length should be 2");
        require(chain[0] == bob, "first in chain should be bob");
        require(chain[1] == alice, "second in chain should be alice");
    }

    // Test: Referral chain max depth
    function testReferralChainMaxDepth() public {
        // Build long referral chain
        address prev = alice;
        for (uint256 i = 0; i < 5; i++) {
            address user = address(uint160(0x1000 + i));
            vm.prank(user);
            referral.bindReferrer(prev);
            prev = user;
        }
        
        address lastUser = address(uint160(0x1000 + 4));
        
        // Limit depth to 3
        address[] memory chain = referral.getReferralChain(lastUser, 3);
        require(chain.length == 3, "chain should be limited to 3");
        
        // No depth limit
        address[] memory fullChain = referral.getReferralChain(lastUser, 10);
        require(fullChain.length == 5, "full chain should be 5");
    }

    // Test: Get referral stats
    function testGetReferralStats() public {
        address user1 = address(0x1);
        address user2 = address(0x2);
        
        // Alice invites two users
        vm.prank(user1);
        referral.bindReferrer(alice);
        vm.prank(user2);
        referral.bindReferrer(alice);
        
        // Bob binds Alice
        vm.prank(bob);
        referral.bindReferrer(alice);
        
        // Query Alice's stats
        (bool hasRef, address referrer, uint256 invitees) = referral.getReferralStats(alice);
        require(!hasRef, "alice should not have referrer");
        require(referrer == address(0), "alice's referrer should be zero");
        require(invitees == 3, "alice should have 3 invitees");
        
        // Query Bob's stats
        (bool bobHasRef, address bobReferrer, uint256 bobInvitees) = referral.getReferralStats(bob);
        require(bobHasRef, "bob should have referrer");
        require(bobReferrer == alice, "bob's referrer should be alice");
        require(bobInvitees == 0, "bob should have 0 invitees");
    }

    // Test: Multi-level network
    function testMultiLevelNetwork() public {
        // Build network:
        //     alice
        //    /     \
        //  bob    charlie
        //   |
        // dave
        
        vm.prank(bob);
        referral.bindReferrer(alice);
        
        vm.prank(charlie);
        referral.bindReferrer(alice);
        
        address dave = address(0xDA4E);
        vm.prank(dave);
        referral.bindReferrer(bob);
        
        // Verify
        require(referral.inviteeCount(alice) == 2, "alice should have 2 invitees");
        require(referral.inviteeCount(bob) == 1, "bob should have 1 invitee");
        require(referral.inviteeCount(charlie) == 0, "charlie should have 0 invitees");
        
        // Verify referral chain
        address[] memory daveChain = referral.getReferralChain(dave, 10);
        require(daveChain.length == 2, "dave's chain should be 2");
        require(daveChain[0] == bob, "dave -> bob");
        require(daveChain[1] == alice, "bob -> alice");
    }

    // Test: Version
    function testVersion() public {
        string memory ver = referral.version();
        require(keccak256(bytes(ver)) == keccak256(bytes("1.0.0")), "version should be 1.0.0");
    }
}

