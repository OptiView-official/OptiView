// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/**
 * @title ReferralSimple - Decentralized Referral System Contract
 * @notice Pure relationship binding contract, no points distribution, fully decentralized, no admin privileges
 * @dev Only records and queries referral relationships, invitee can bind directly by calling
 *      Non-upgradeable, non-pausable, runs permanently
 */
contract ReferralSimple {
    /// @notice Records each user's referrer
    /// @dev Invitee address => Referrer address
    mapping(address => address) public referrerOf;
    
    /// @notice Records total number of invitees for each referrer
    mapping(address => uint256) public inviteeCount;
    
    /// @notice Records referrer's Nth invitee address
    /// @dev Referrer address => Index => Invitee address
    mapping(address => mapping(uint256 => address)) private inviteeByIndex;
    
    /// @notice Records if a referrer has already invited a user (prevent duplicates)
    mapping(address => mapping(address => bool)) private hasInvitee;
    
    /// @notice Referral relationship bound event
    event ReferralBound(address indexed invitee, address indexed referrer, uint256 timestamp);

    /**
     * @notice Bind a referrer
     * @dev User calls this function directly to complete binding, no other conditions needed
     * @param referrer The referrer's wallet address
     * 
     * Restrictions:
     * - Referrer address cannot be zero address
     * - Cannot refer yourself
     * - Each user can only bind a referrer once
     * - Prevent mutual referrals (if A invites B, then B cannot invite A)
     */
    function bindReferrer(address referrer) external {
        require(referrer != address(0), "invalid referrer");
        require(referrer != msg.sender, "self not allowed");
        require(referrerOf[msg.sender] == address(0), "already bound");
        require(referrerOf[referrer] != msg.sender, "mutual referral not allowed");
        
        // Record referral relationship
        referrerOf[msg.sender] = referrer;
        
        // Update referrer's invitee list
        if (!hasInvitee[referrer][msg.sender]) {
            uint256 idx = inviteeCount[referrer];
            inviteeByIndex[referrer][idx] = msg.sender;
            inviteeCount[referrer] = idx + 1;
            hasInvitee[referrer][msg.sender] = true;
        }
        
        emit ReferralBound(msg.sender, referrer, block.timestamp);
    }

    /**
     * @notice Query referrer's Nth invitee
     * @param referrer Referrer address
     * @param index Index (starting from 0)
     * @return Invitee address
     */
    function getInviteeAt(address referrer, uint256 index) external view returns (address) {
        require(index < inviteeCount[referrer], "index out of range");
        return inviteeByIndex[referrer][index];
    }

    /**
     * @notice Query all invitees list of a referrer
     * @param referrer Referrer address
     * @return Array of invitee addresses
     */
    function getInvitees(address referrer) external view returns (address[] memory) {
        uint256 n = inviteeCount[referrer];
        address[] memory list = new address[](n);
        for (uint256 i = 0; i < n; i++) {
            list[i] = inviteeByIndex[referrer][i];
        }
        return list;
    }
    
    /**
     * @notice Query if user has bound a referrer
     * @param user User address
     * @return Whether bound
     */
    function hasReferrer(address user) external view returns (bool) {
        return referrerOf[user] != address(0);
    }
    
    /**
     * @notice Batch query users' referral relationships
     * @param users Array of user addresses
     * @return referrers Corresponding array of referrer addresses
     */
    function batchGetReferrers(address[] calldata users) 
        external 
        view 
        returns (address[] memory referrers) 
    {
        referrers = new address[](users.length);
        for (uint256 i = 0; i < users.length; i++) {
            referrers[i] = referrerOf[users[i]];
        }
    }
    
    /**
     * @notice Query referral chain (trace upwards from current user)
     * @param user User address
     * @param maxDepth Maximum trace depth (prevent infinite loop)
     * @return chain Referral chain array (from near to far)
     */
    function getReferralChain(address user, uint256 maxDepth) 
        external 
        view 
        returns (address[] memory chain) 
    {
        address[] memory tempChain = new address[](maxDepth);
        uint256 count = 0;
        address current = referrerOf[user];
        
        while (current != address(0) && count < maxDepth) {
            tempChain[count] = current;
            count++;
            current = referrerOf[current];
        }
        
        // Copy to correctly sized array
        chain = new address[](count);
        for (uint256 i = 0; i < count; i++) {
            chain[i] = tempChain[i];
        }
    }
    
    /**
     * @notice Query referral network statistics
     * @param user User address
     * @return hasRef Whether has referrer
     * @return referrer Referrer address
     * @return invitees Number of invitees
     */
    function getReferralStats(address user) 
        external 
        view 
        returns (
            bool hasRef,
            address referrer,
            uint256 invitees
        ) 
    {
        hasRef = referrerOf[user] != address(0);
        referrer = referrerOf[user];
        invitees = inviteeCount[user];
    }
    
    /**
     * @notice Get contract version
     * @return Version number
     */
    function version() external pure returns (string memory) {
        return "1.0.0";
    }
}

