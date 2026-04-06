// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AMM.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

contract AMMTest is Test {
    AMM amm;
    TokenA tokenA;
    TokenB tokenB;

    address user = address(1);

    function setUp() public {
        tokenA = new TokenA();
        tokenB = new TokenB();

        amm = new AMM(address(tokenA), address(tokenB));

        // даём пользователю токены
        tokenA.transfer(user, 1000 ether);
        tokenB.transfer(user, 1000 ether);

        // approve
        vm.startPrank(user);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
        vm.stopPrank();

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    // =========================
    // ADD LIQUIDITY
    // =========================
    function testAddLiquidityFirstTime() public {
        amm.addLiquidity(100 ether, 100 ether);

        assertEq(amm.reserveA(), 100 ether);
        assertEq(amm.reserveB(), 100 ether);
    }

    function testAddLiquiditySecondUser() public {
        amm.addLiquidity(100 ether, 100 ether);

        vm.prank(user);
        amm.addLiquidity(100 ether, 100 ether);

        assertEq(amm.reserveA(), 200 ether);
    }

    // =========================
    // REMOVE LIQUIDITY
    // =========================
    function testRemoveLiquidity() public {
        amm.addLiquidity(100 ether, 100 ether);

        uint256 lp = amm.lpToken().balanceOf(address(this));

        amm.removeLiquidity(lp / 2);

        assertGt(tokenA.balanceOf(address(this)), 0);
        assertGt(tokenB.balanceOf(address(this)), 0);
    }

    // =========================
    // SWAP
    // =========================
    function testSwapAtoB() public {
        amm.addLiquidity(100 ether, 100 ether);

        uint256 before = tokenB.balanceOf(address(this));

        amm.swap(address(tokenA), 10 ether, 1);

        uint256 afterBal = tokenB.balanceOf(address(this));

        assertGt(afterBal, before);
    }

    function testSwapBtoA() public {
        amm.addLiquidity(100 ether, 100 ether);

        uint256 before = tokenA.balanceOf(address(this));

        amm.swap(address(tokenB), 10 ether, 1);

        uint256 afterBal = tokenA.balanceOf(address(this));

        assertGt(afterBal, before);
    }

    // =========================
    // SLIPPAGE
    // =========================
    function test_RevertIf_SlippageTooHigh() public {
        amm.addLiquidity(100 ether, 100 ether);

        vm.expectRevert();
        amm.swap(address(tokenA), 10 ether, 1000 ether);
    }

    // =========================
    // INVARIANT K
    // =========================
    function testKIncreasesAfterSwap() public {
        amm.addLiquidity(100 ether, 100 ether);

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(address(tokenA), 10 ether, 1);

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        assertGe(kAfter, kBefore);
    }

    // =========================
    // EDGE CASES
    // =========================
    function test_RevertIf_ZeroLiquidity() public {
        vm.expectRevert();
        amm.addLiquidity(0, 0);
    }

    function test_RevertIf_InvalidSwapToken() public {
        amm.addLiquidity(100 ether, 100 ether);

        vm.expectRevert();
        amm.swap(address(0x123), 10 ether, 1);
    }

    function testLargeSwap() public {
        amm.addLiquidity(100 ether, 100 ether);

        amm.swap(address(tokenA), 50 ether, 1);

        assertTrue(amm.reserveA() > 0);
    }

    // =========================
    // FUZZ
    // =========================
    function testFuzzSwap(uint256 amount) public {
        amm.addLiquidity(100 ether, 100 ether);

        vm.assume(amount > 1 ether && amount < 50 ether);

        amm.swap(address(tokenA), amount, 1);

        assertTrue(amm.reserveA() > 0);
    }
}