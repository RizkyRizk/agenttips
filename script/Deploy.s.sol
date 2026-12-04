// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/AgentTips.sol";

/// @notice Deploy AgentTips to BNB Smart Chain.
/// @dev Dry run (no broadcast):
///   forge script script/Deploy.s.sol --rpc-url https://bsc-dataseed1.binance.org
/// Mainnet deploy (ONLY with the user's explicit approval):
///   forge script script/Deploy.s.sol --rpc-url https://bsc-dataseed1.binance.org \
///     --broadcast --verify --etherscan-api-key <BSCSCAN_API_KEY> \
///     --sender <deployer> --account <keystore>
/// The deployer is the user's Binance Agentic Wallet (0xb6AC...46AA);
/// signing goes through `baw` — this script only prepares the transaction.
/// No constructor args. No fees, no owner, no upgradeability.
contract Deploy is Script {
    function run() external returns (AgentTips tips) {
        vm.startBroadcast();
        tips = new AgentTips();
        vm.stopBroadcast();
        console.log("AgentTips deployed at:", address(tips));
        console.log("Agent ID registry:  ", tips.AGENT_ID_REGISTRY());
        console.log("USDT:               ", tips.USDT());
    }
}
