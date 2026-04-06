// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/LendingPool.sol";
import "../src/MyToken.sol";

contract LendingPoolTest is Test {
    LendingPool pool;
    MyToken token;

    address user = address(1);

    function setUp() public {
        token = new MyToken();
        pool = new LendingPool(address(token));

        // даём токены пользователю
        token.transfer(user, 1000 ether);

        // approve user
        vm.startPrank(user);
        token.approve(address(pool), type(uint256).max);
        vm.stopPrank();

        // approve contract itself
        token.approve(address(pool), type(uint256).max);
    }

    // =========================
    // DEPOSIT / WITHDRAW
    // =========================
    function testDeposit() public {
        pool.deposit(100 ether);

        (uint deposited, uint borrowed) = pool.positions(address(this));
        assertEq(deposited, 100 ether);
        assertEq(borrowed, 0);
    }

    function testWithdraw() public {
        pool.deposit(100 ether);
        pool.withdraw(50 ether);

        (uint deposited, ) = pool.positions(address(this));
        assertEq(deposited, 50 ether);
    }

    // =========================
    // BORROW
    // =========================
    function testBorrowWithinLimit() public {
        pool.deposit(100 ether);

        pool.borrow(50 ether); // < 75%

        (, uint borrowed) = pool.positions(address(this));
        assertEq(borrowed, 50 ether);
    }

    function test_RevertIf_BorrowTooMuch() public {
        pool.deposit(100 ether);

        vm.expectRevert();
        pool.borrow(80 ether); // > 75%
    }

    // =========================
    // REPAY
    // =========================
    function testRepay() public {
        pool.deposit(100 ether);
        pool.borrow(50 ether);

        pool.repay(20 ether);

        (, uint borrowed) = pool.positions(address(this));
        assertEq(borrowed, 30 ether);
    }

    function testRepayFull() public {
        pool.deposit(100 ether);
        pool.borrow(50 ether);

        pool.repay(100 ether);

        (, uint borrowed) = pool.positions(address(this));
        assertEq(borrowed, 0);
    }

    // =========================
    // HEALTH FACTOR
    // =========================
    function testHealthFactor() public {
        pool.deposit(100 ether);
        pool.borrow(50 ether);

        uint hf = pool.healthFactor(address(this));

        assertGt(hf, 1);
    }

    // =========================
    // LIQUIDATION
    // =========================
    function testLiquidation() public {
        pool.deposit(100 ether);
        pool.borrow(70 ether);

        // ликвидатор платит долг
        vm.prank(user);
        token.approve(address(pool), 70 ether);

        vm.prank(user);
        pool.liquidate(address(this));

        (, uint borrowed) = pool.positions(address(this));
        assertEq(borrowed, 0);
    }

    // =========================
    // EDGE CASES
    // =========================
    function test_RevertIf_NoCollateral() public {
        vm.expectRevert();
        pool.borrow(10 ether);
    }

    function test_RevertIf_WithdrawWithDebt() public {
        pool.deposit(100 ether);
        pool.borrow(70 ether);

        vm.expectRevert();
        pool.withdraw(50 ether);
    }
}