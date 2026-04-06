// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import "../src/MyToken.sol";

contract MyTokenInvariantTest is StdInvariant, Test {
    MyToken token;
    address user1 = address(1);
    address user2 = address(2);

    function setUp() public {
        token = new MyToken();

        // даём немного токенов пользователям
        token.transfer(user1, 1000);
        token.transfer(user2, 1000);

        targetContract(address(token));
    }


    function invariant_TotalSupplyPositive() public view {
    assertGt(token.totalSupply(), 0);
}

  
    function invariant_BalanceNotExceedSupply() public view {
        assertLe(token.balanceOf(user1), token.totalSupply());
        assertLe(token.balanceOf(user2), token.totalSupply());
        assertLe(token.balanceOf(address(this)), token.totalSupply());
    }
}