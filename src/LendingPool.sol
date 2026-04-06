// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract LendingPool {
    IERC20 public token;

    uint256 public constant LTV = 75; // max borrow = 75%
    uint256 public constant LIQ_THRESHOLD = 150; // liquidation threshold

    struct Position {
        uint256 deposited;
        uint256 borrowed;
    }

    mapping(address => Position) public positions;

    constructor(address _token) {
        token = IERC20(_token);
    }

    // =========================
    // DEPOSIT
    // =========================
    function deposit(uint256 amount) external {
        require(amount > 0, "Invalid amount");

        token.transferFrom(msg.sender, address(this), amount);

        positions[msg.sender].deposited += amount;
    }

    // =========================
    // BORROW
    // =========================
    function borrow(uint256 amount) external {
        Position storage p = positions[msg.sender];

        require(p.deposited > 0, "No collateral");

        uint256 maxBorrow = (p.deposited * LTV) / 100;

        require(p.borrowed + amount <= maxBorrow, "Exceeds LTV");

        p.borrowed += amount;

        token.transfer(msg.sender, amount);
    }

    // =========================
    // REPAY
    // =========================
    function repay(uint256 amount) external {
        Position storage p = positions[msg.sender];

        require(p.borrowed > 0, "No debt");

        token.transferFrom(msg.sender, address(this), amount);

        if (amount >= p.borrowed) {
            p.borrowed = 0;
        } else {
            p.borrowed -= amount;
        }
    }

    // =========================
    // WITHDRAW
    // =========================
    function withdraw(uint256 amount) external {
        Position storage p = positions[msg.sender];

        require(p.deposited >= amount, "Not enough collateral");

        uint256 remaining = p.deposited - amount;
        uint256 maxBorrow = (remaining * LTV) / 100;

        require(p.borrowed <= maxBorrow, "Would break health factor");

        p.deposited -= amount;

        token.transfer(msg.sender, amount);
    }

    // =========================
    // HEALTH FACTOR
    // =========================
    function healthFactor(address user) public view returns (uint256) {
        Position memory p = positions[user];

        if (p.borrowed == 0) return type(uint256).max;

        return (p.deposited * 100) / p.borrowed;
    }

    // =========================
    // LIQUIDATION
    // =========================
    function liquidate(address user) external {
        Position storage p = positions[user];

        require(healthFactor(user) < LIQ_THRESHOLD, "Healthy");

        uint256 debt = p.borrowed;

        
        token.transferFrom(msg.sender, address(this), debt);

        
        p.borrowed = 0;
        p.deposited = 0;
    }
}