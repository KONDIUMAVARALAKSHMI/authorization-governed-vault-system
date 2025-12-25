// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract AuthorizationManager {
    // Authorization identifier => consumed status
    mapping(bytes32 => bool) public consumedAuthorizations;

    // Off-chain signer (authorization issuer)
    address public immutable owner;

    event AuthorizationConsumed(
        bytes32 indexed authId,
        address indexed vault,
        address indexed recipient,
        uint256 amount
    );

    constructor() {
        owner = msg.sender;
    }

    /**
     * @dev Verifies authorization for withdrawal
     * @param vault Vault contract address
     * @param recipient Recipient address
     * @param amount Withdrawal amount
     * @param nonce Unique authorization identifier
     * @param signature Off-chain authorization signature
     * @return true if authorization is valid and consumed
     */
    function verifyAuthorization(
        address vault,
        address recipient,
        uint256 amount,
        bytes32 nonce,
        bytes calldata signature
    ) external returns (bool) {
        // Core message bound to:
        // - this specific vault
        // - this chain
        // - recipient
        // - amount
        // - unique nonce
        bytes32 message = keccak256(
    abi.encode(
        vault,
        block.chainid,
        msg.sender,   // payer
        recipient,
        amount,
        nonce
    )
);



        // Auth ID = raw message hash (used to track consumption)
        bytes32 authId = message;

        // Ensure not already used
        require(!consumedAuthorizations[authId], "AUTH_ALREADY_CONSUMED");

        // Recreate Ethereum Signed Message prefix
        bytes32 ethSignedMessageHash = keccak256(
            abi.encodePacked(
                "\x19Ethereum Signed Message:\n32",
                message
            )
        );

        // Recover signer using ecrecover
        address signer = _recover(ethSignedMessageHash, signature);
        require(signer == owner, "INVALID_SIGNATURE");

        // Mark as consumed
        consumedAuthorizations[authId] = true;

        emit AuthorizationConsumed(authId, vault, recipient, amount);
        return true;
    }

    function isConsumed(bytes32 authId) external view returns (bool) {
        return consumedAuthorizations[authId];
    }

    function _recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        require(signature.length == 65, "BAD_SIGNATURE_LENGTH");

        bytes32 r;
        bytes32 s;
        uint8 v;

        // Signature format: r (32) | s (32) | v (1)
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }

        if (v < 27) {
            v += 27;
        }

        require(v == 27 || v == 28, "BAD_SIGNATURE_V");

        address recovered = ecrecover(hash, v, r, s);
        require(recovered != address(0), "BAD_SIGNATURE_RECOVER");

        return recovered;
    }
}
