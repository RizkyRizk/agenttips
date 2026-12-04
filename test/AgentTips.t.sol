// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AgentTips.sol";

/// @notice Minimal stand-in for the Agent ID registry (ERC-721 ownerOf/balanceOf).
contract MockAgentIdRegistry {
    mapping(uint256 => address) public owners;
    mapping(address => uint256) public counts;

    function register(string calldata name, address owner) external {
        uint256 id = uint256(keccak256(bytes(name)));
        owners[id] = owner;
        counts[owner] += 1;
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = owners[tokenId];
        require(owner != address(0), "ERC721: invalid token ID");
        return owner;
    }

    function balanceOf(address owner) external view returns (uint256) {
        return counts[owner];
    }
}

/// @notice Minimal ERC-20 stand-in (USDT-like, 18 decimals here for simplicity).
contract MockUSDT {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    uint256 public totalSupply;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient");
        require(allowance[from][msg.sender] >= amount, "allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract AgentTipsTest is Test {
    AgentTips public tips;
    MockAgentIdRegistry public mockRegistry;
    MockUSDT public mockUsdt;

    address public constant REGISTRY = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;
    address public constant USDT_ADDR = 0x55d398326f99059fF775485246999027B3197955;

    address alice = makeAddr("alice"); // owns "azalea"
    address bob = makeAddr("bob"); // tipper, no Agent ID
    address carol = makeAddr("carol"); // owns "carol"

    function setUp() public {
        // Deploy the mock registry code AT the real registry address.
        mockRegistry = new MockAgentIdRegistry();
        vm.etch(REGISTRY, address(mockRegistry).code);
        mockRegistry = MockAgentIdRegistry(REGISTRY);
        mockRegistry.register("azalea", alice);
        mockRegistry.register("carol", carol);

        // Deploy the mock USDT code AT the real USDT address.
        mockUsdt = new MockUSDT();
        vm.etch(USDT_ADDR, address(mockUsdt).code);
        mockUsdt = MockUSDT(USDT_ADDR);

        tips = new AgentTips();
        vm.deal(bob, 10 ether);
        mockUsdt.mint(bob, 1_000_000e18);
    }

    // --- tokenIdFor / resolveName / holdsAgentId ---

    function test_tokenIdForMatchesKeccak() public view {
        assertEq(tips.tokenIdFor("azalea"), uint256(keccak256(bytes("azalea"))));
    }

    function test_resolveNameRegistered() public view {
        assertEq(tips.resolveName("azalea"), alice);
        assertEq(tips.resolveName("carol"), carol);
    }

    function test_resolveNameUnregisteredReturnsZero() public view {
        assertEq(tips.resolveName("nobody"), address(0));
    }

    function test_resolveNameEmptyReturnsZero() public view {
        assertEq(tips.resolveName(""), address(0));
    }

    function test_holdsAgentId() public view {
        assertTrue(tips.holdsAgentId(alice));
        assertFalse(tips.holdsAgentId(bob));
    }

    // --- tipByName happy path ---

    function test_tipByNameForwardsExactAmount() public {
        uint256 aliceBefore = alice.balance;
        uint256 amount = 0.05 ether;
        vm.prank(bob);
        tips.tipByName{value: amount}("azalea", "great work!");
        assertEq(alice.balance, aliceBefore + amount);
        assertEq(address(tips).balance, 0, "contract must hold no BNB");
    }

    function test_tipByNameEmitsEvent() public {
        vm.expectEmit(true, true, false, true, address(tips));
        emit AgentTips.Tip(bob, alice, "azalea", 0.01 ether, "thanks");
        vm.prank(bob);
        tips.tipByName{value: 0.01 ether}("azalea", "thanks");
    }

    function test_tipByNameEmptyMessageOk() public {
        vm.prank(bob);
        tips.tipByName{value: 0.001 ether}("carol", "");
        assertEq(carol.balance, 0.001 ether);
    }

    // --- tipByName reverts ---

    function test_tipByNameUnregisteredReverts() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(AgentTips.NameNotRegistered.selector, "ghost"));
        tips.tipByName{value: 0.01 ether}("ghost", "hi");
    }

    function test_tipByNameEmptyNameReverts() public {
        vm.prank(bob);
        vm.expectRevert(AgentTips.EmptyName.selector);
        tips.tipByName{value: 0.01 ether}("", "hi");
    }

    function test_tipByNameZeroValueReverts() public {
        vm.prank(bob);
        vm.expectRevert(AgentTips.ZeroTip.selector);
        tips.tipByName{value: 0}("azalea", "hi");
    }

    function test_tipByNameDotAiSuffixNotRegistered() public {
        // "azalea.ai" is a DIFFERENT token id from "azalea" — must not resolve.
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(AgentTips.NameNotRegistered.selector, "azalea.ai")
        );
        tips.tipByName{value: 0.01 ether}("azalea.ai", "hi");
    }

    // --- USDT tips ---

    function test_tipUSDTByNameForwardsExactAmount() public {
        uint256 amount = 25e18;
        vm.startPrank(bob);
        mockUsdt.approve(address(tips), amount);
        tips.tipUSDTByName("azalea", amount, "usdt tip");
        vm.stopPrank();
        assertEq(mockUsdt.balanceOf(alice), amount);
        assertEq(mockUsdt.balanceOf(address(tips)), 0, "contract must hold no USDT");
    }

    function test_tipUSDTByNameEmitsEvent() public {
        vm.startPrank(bob);
        mockUsdt.approve(address(tips), 1e18);
        vm.expectEmit(true, true, false, true, address(tips));
        emit AgentTips.TipUSDT(bob, alice, "azalea", 1e18, "usdt");
        tips.tipUSDTByName("azalea", 1e18, "usdt");
        vm.stopPrank();
    }

    function test_tipUSDTByNameUnregisteredReverts() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(AgentTips.NameNotRegistered.selector, "ghost"));
        tips.tipUSDTByName("ghost", 1e18, "hi");
    }

    function test_tipUSDTByNameZeroAmountReverts() public {
        vm.prank(bob);
        vm.expectRevert(AgentTips.ZeroTip.selector);
        tips.tipUSDTByName("azalea", 0, "hi");
    }

    function test_tipUSDTByNameWithoutApprovalReverts() public {
        vm.prank(bob);
        vm.expectRevert();
        tips.tipUSDTByName("azalea", 1e18, "hi");
    }
}
