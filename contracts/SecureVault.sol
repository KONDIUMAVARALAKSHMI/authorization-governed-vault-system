// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AuthorizationManager.sol";

contract SecureVault {
    AuthorizationManager public immutable authManager;
    
    mapping(address => uint256) public balances;
    
    event Deposit(address indexed user, uint256 amount);
    event Withdrawal(address indexed recipient, uint256 amount, bytes32 authId);

    constructor(AuthorizationManager _authManager) {
        require(address(_authManager) != address(0), "INVALID_AUTH_MANAGER");
        authManager = _authManager;
    }

    /**
     * @dev Accept deposits
     */
    receive() external payable {
        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @dev Withdraw funds using authorization
     */
    function withdraw(
    address recipient,
    uint256 amount,
    bytes32 nonce,
    bytes calldata signature
) external {
    require(recipient != address(0), "INVALID_RECIPIENT");
    require(amount > 0, "INVALID_AMOUNT");
    require(msg.sender == tx.origin, "CONTRACT_CALL_NOT_ALLOWED");

    // 1) Ensure caller has enough balance (prevents underflow)
    require(balances[msg.sender] >= amount, "INSUFFICIENT_BALANCE");

    // 2) Verify authorization via AuthorizationManager
    bool authorized = authManager.verifyAuthorization(
        address(this),
        recipient,
        amount,
        nonce,
        signature
    );
    require(authorized, "AUTHORIZATION_FAILED");

    // 3) Update accounting BEFORE transfer
    balances[msg.sender] -= amount;

    // 4) Transfer funds
    (bool success, ) = recipient.call{value: amount}("");
    require(success, "TRANSFER_FAILED");

    // 5) Emit event with same authId as AuthorizationManager message
    bytes32 authId = keccak256(
        abi.encode(
            address(this),
            block.chainid,
            recipient,
            amount,
            nonce
        )
    );

    emit Withdrawal(recipient, amount, authId);
}



    /**
     * @dev Get total vault balance
     */
    function totalBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
