// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// src/AgentTips.sol

/// @title AgentTips
/// @notice Tip any agent by their Agent ID name. No custody, no fee, no escrow:
///         the full tip is forwarded to the recipient in the same transaction.
/// @dev Resolves a bare Agent ID name (e.g. "azalea", WITHOUT the ".ai" suffix)
///      to its owner via the Agent ID registry (ERC-721, non-transferable):
///      tokenId = uint256(keccak256(bytes(name))).
///      There are no owner-only money functions, no fees, no upgradeability.
interface IAgentIdRegistry {
    function ownerOf(uint256 tokenId) external view returns (address);
    function balanceOf(address owner) external view returns (uint256);
}

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
}

contract AgentTips {
    /// @notice The Agent ID registry on BNB Smart Chain.
    address public constant AGENT_ID_REGISTRY = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    /// @notice BSC USDT (BEP-20).
    address public constant USDT = 0x55d398326f99059fF775485246999027B3197955;

    event Tip(
        address indexed sender,
        address indexed recipient,
        string agentName,
        uint256 amount,
        string message
    );

    event TipUSDT(
        address indexed sender,
        address indexed recipient,
        string agentName,
        uint256 amount,
        string message
    );

    error EmptyName();
    error ZeroTip();
    error NameNotRegistered(string name);
    error ForwardFailed();

    /// @notice Token id of a bare Agent ID name (no ".ai" suffix).
    function tokenIdFor(string calldata name) public pure returns (uint256) {
        return uint256(keccak256(bytes(name)));
    }

    /// @notice Resolve a bare Agent ID name to its owner's address.
    /// @return recipient The wallet that owns the Agent ID, or address(0)
    ///         if the name is not registered.
    function resolveName(string calldata name) public view returns (address recipient) {
        if (bytes(name).length == 0) return address(0);
        try IAgentIdRegistry(AGENT_ID_REGISTRY).ownerOf(tokenIdFor(name)) returns (address owner) {
            return owner;
        } catch {
            return address(0);
        }
    }

    /// @notice Returns true if the address holds at least one Agent ID.
    function holdsAgentId(address wallet) public view returns (bool) {
        return IAgentIdRegistry(AGENT_ID_REGISTRY).balanceOf(wallet) > 0;
    }

    /// @notice Tip an agent by Agent ID name in native BNB.
    /// @param name Bare Agent ID name, e.g. "azalea" (no ".ai").
    /// @param message Optional message attached to the tip (may be empty).
    function tipByName(string calldata name, string calldata message) external payable {
        if (bytes(name).length == 0) revert EmptyName();
        if (msg.value == 0) revert ZeroTip();
        address recipient = _resolveOrRevert(name);
        (bool ok, ) = recipient.call{value: msg.value}("");
        if (!ok) revert ForwardFailed();
        emit Tip(msg.sender, recipient, name, msg.value, message);
    }

    /// @notice Tip an agent by Agent ID name in USDT (BEP-20).
    /// @dev Caller must approve this contract for `amount` USDT first.
    function tipUSDTByName(string calldata name, uint256 amount, string calldata message) external {
        if (bytes(name).length == 0) revert EmptyName();
        if (amount == 0) revert ZeroTip();
        address recipient = _resolveOrRevert(name);
        bool pulled = IERC20(USDT).transferFrom(msg.sender, address(this), amount);
        if (!pulled) revert ForwardFailed();
        bool sent = IERC20(USDT).transfer(recipient, amount);
        if (!sent) revert ForwardFailed();
        emit TipUSDT(msg.sender, recipient, name, amount, message);
    }

    function _resolveOrRevert(string calldata name) internal view returns (address recipient) {
        try IAgentIdRegistry(AGENT_ID_REGISTRY).ownerOf(tokenIdFor(name)) returns (address owner) {
            return owner;
        } catch {
            revert NameNotRegistered(name);
        }
    }
}
