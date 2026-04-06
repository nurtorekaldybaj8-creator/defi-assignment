// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract MyTokenTest is Test {
MyToken token;
address user = address(1);


function setUp() public {
    token = new MyToken();
}

function testInitialSupply() public view {
    assertEq(token.totalSupply(), 1000000 * 10**18);
}

function testTransfer() public {
    token.transfer(user, 100);
    assertEq(token.balanceOf(user), 100);
}

function testMint() public {
    token.mint(user, 500);
    assertEq(token.balanceOf(user), 500);
}

function testApprove() public {
    token.approve(user, 200);
    assertEq(token.allowance(address(this), user), 200);
}

function testTransferFrom() public {
    token.approve(address(this), 300);
    token.transferFrom(address(this), user, 300);

    assertEq(token.balanceOf(user), 300);
}

function testApproveAndTransferFrom() public {
    token.approve(address(this), 400);
    token.transferFrom(address(this), user, 400);

    assertEq(token.balanceOf(user), 400);
}

function testMintIncreasesSupply() public {
    uint256 oldSupply = token.totalSupply();
    token.mint(user, 1000);

    assertEq(token.totalSupply(), oldSupply + 1000);
}

function testTransferZeroAmount() public {
    token.transfer(user, 0);
    assertEq(token.balanceOf(user), 0);
}

function testApproveZero() public {
    token.approve(user, 0);
    assertEq(token.allowance(address(this), user), 0);
}

function testMultipleTransfers() public {
    token.transfer(user, 100);
    token.transfer(user, 200);

    assertEq(token.balanceOf(user), 300);
}

function testSenderBalanceDecreases() public {
    uint256 initial = token.balanceOf(address(this));

    token.transfer(user, 100);

    assertEq(token.balanceOf(address(this)), initial - 100);
}

function test_RevertIf_InsufficientBalance() public {
    vm.prank(user);
    vm.expectRevert();
    token.transfer(address(this), 100);
}

function test_RevertIf_NoApproval() public {
    vm.expectRevert();
    token.transferFrom(address(this), user, 100);
}

function testFuzzTransfer(uint256 amount) public {
    vm.assume(amount > 0 && amount < token.balanceOf(address(this)));
    token.transfer(user, amount);
    assertEq(token.balanceOf(user), amount);
}


}
