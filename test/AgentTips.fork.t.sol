// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AgentTips.sol";

/// @notice Fork test against REAL BSC mainnet state.
/// Run: forge test --match-contract AgentTipsForkTest --fork-url <bsc-rpc>
/// No transactions are broadcast.
contract AgentTipsForkTest is Test {
    AgentTips public tips;
    address public constant AZALEA_WALLET = 0xb6ACeBDeD745902baDcF00748BFb46e8f49A46AA;
    address bob = makeAddr("bob");

    function setUp() public {
        tips = new AgentTips();
        vm.deal(bob, 1 ether);
    }

    function test_fork_resolveAzalea() public view {
        assertEq(tips.resolveName("azalea"), AZALEA_WALLET);
    }

    function test_fork_holdsAgentId() public view {
        assertTrue(tips.holdsAgentId(AZALEA_WALLET));
        assertFalse(tips.holdsAgentId(bob));
    }

    function test_fork_tipAzaleaForwards() public {
        uint256 before_ = AZALEA_WALLET.balance;
        uint256 amount = 0.001 ether;
        vm.prank(bob);
        tips.tipByName{value: amount}("azalea", "fork test tip");
        assertEq(AZALEA_WALLET.balance, before_ + amount);
        assertEq(address(tips).balance, 0);
    }

    function test_fork_unregisteredReverts() public {
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                AgentTips.NameNotRegistered.selector,
                "definitely-not-registered-xyz-123"
            )
        );
        tips.tipByName{value: 0.001 ether}("definitely-not-registered-xyz-123", "hi");
    }
}
