Authorization-Governed Vault System

Overview

This project implements a two-contract, authorization-governed vault system:

SecureVault: holds native currency, tracks balances, and executes withdrawals.

AuthorizationManager: validates off-chain withdrawal authorizations, ensures each authorization is used exactly once, and performs all signature verification.

The vault never verifies signatures itself and relies entirely on AuthorizationManager for withdrawal permissions.

Repository Structure

authorization-governed-vault-system/
├─ contracts/
│ ├─ SecureVault.sol
│ └─ AuthorizationManager.sol
├─ scripts/
│ └─ deploy.js
├─ tests/
│ └─ system.spec.js
├─ docker/
│ ├─ Dockerfile
│ └─ entrypoint.sh
├─ docker-compose.yml
├─ hardhat.config.js
├─ package.json
└─ README.md
Core Design
Contracts
AuthorizationManager.sol

Responsible for validating withdrawal permissions.

Tracks whether an authorization has already been consumed:

mapping(bytes32 => bool) public consumedAuthorizations;
Binds each authorization to:

vault address

block.chainid (network)

recipient

amount

nonce (unique identifier)

Computes:

bytes32 message = keccak256(
abi.encode(
vault,
block.chainid,
recipient,
amount,
nonce
)
);
bytes32 authId = message;
Ensures:

!consumedAuthorizations[authId] (exactly-once usage).

Signature is valid and signed by owner using manual ecrecover.

Marks consumedAuthorizations[authId] = true.

Emits:

event AuthorizationConsumed(bytes32 indexed authId, address indexed vault, address indexed recipient, uint256 amount);
SecureVault.sol

Accepts deposits of native currency (receive()).

Tracks per-address balances:

mapping(address => uint256) public balances;
On deposit:

Increases balances[msg.sender].

Emits:

event Deposit(address indexed user, uint256 amount);
On withdraw(recipient, amount, nonce, signature):

Checks recipient != address(0) and amount > 0.

Disallows contract calls (require(msg.sender == tx.origin, "CONTRACT_CALL_NOT_ALLOWED");).

Ensures the caller has enough balance before subtraction:

require(balances[msg.sender] >= amount, "INSUFFICIENT_BALANCE");
Calls authManager.verifyAuthorization(...) to validate:

Uses AuthorizationManager for all signature checking.

Updates balances[msg.sender] -= amount; before transferring ETH.

Transfers via recipient.call{value: amount}("").

Computes the same authId as in AuthorizationManager and emits:

event Withdrawal(address indexed recipient, uint256 amount, bytes32 authId);
Invariants and Guarantees
Every authorization is:

Bound to one vault, one network, one recipient, one amount, and one nonce.

Usable exactly once (nonce/authId consumed).

Vault internal balances cannot go negative (explicit balance check before subtraction).

All value transfers happen after state updates (checks-effects-interactions).

Vault never performs signature verification; AuthorizationManager does all cryptographic checks.

Deposits, authorization consumption, and withdrawals emit events.

Failed withdrawals revert deterministically:

Invalid signature → "INVALID_SIGNATURE" / "AUTHORIZATION_FAILED".

Reused authorization → "AUTH_ALREADY_CONSUMED".

Insufficient balance → "INSUFFICIENT_BALANCE".

Bad recipient or amount → "INVALID_RECIPIENT" / "INVALID_AMOUNT".

Failed transfer → "TRANSFER_FAILED".

Local Development (Hardhat)

1. Install dependencies

npm install 2. Start local blockchain (Terminal 1)

npx hardhat node
This starts the Hardhat Network at http://127.0.0.1:8545 and prints test accounts.

3. Deploy contracts (Terminal 2)
   Open a new terminal:

cd path/to/authorization-governed-vault-system
npx hardhat run scripts/deploy.js --network localhost
The script will:

Connect to the local Hardhat node.

Deploy AuthorizationManager.

Deploy SecureVault, passing the AuthorizationManager address.

Print a summary, e.g.:

🚀 Deploying Authorization-Governed Vault System...
Deployer address: 0x...
✅ AuthorizationManager: 0x...
✅ SecureVault: 0x...

📋 === FINAL DEPLOYMENT SUMMARY ===
Network: Hardhat Local (chainId: 31337)
AuthorizationManager: 0x...
SecureVault: 0x...
Owner: 0x... 4. Run tests

npx hardhat test tests/system.spec.js

# or

npm test
The provided test verifies:

AuthorizationManager and SecureVault deploy correctly.

Basic invariants (e.g., initial vault balance is 0).

You can extend tests/system.spec.js to cover:

Successful authorized withdrawal.

Reverted withdrawal with reused nonce.

Reverted withdrawal with insufficient balance.

Running with Docker (for Evaluator)
Note: Docker and docker-compose must be installed on the evaluator’s machine.

1. Build and run
   From the project root:

docker-compose up --build
This will:

Build a Docker image using docker/Dockerfile.

Start a container that:

Runs npx hardhat node (local blockchain) on port 8545.

Waits a few seconds.

Runs npx hardhat run scripts/deploy.js --network localhost.

Expose JSON-RPC at:

http://localhost:8545
The logs will show:

Hardhat node startup and account list.

Deployment summary for AuthorizationManager and SecureVault.

2. Files involved
   docker/Dockerfile

Installs Node and project dependencies.

Compiles contracts.

Runs docker/entrypoint.sh on container start.

docker/entrypoint.sh

Starts Hardhat node (JSON-RPC at 0.0.0.0:8545).

Waits briefly for node readiness.

Runs the deployment script.

Keeps the node process alive.

docker-compose.yml

Defines a blockchain service that:

Builds from ./docker.

Exposes port 8545.

Mounts the project directory into /app.

Manual Authorization Flow (Conceptual)
Off-chain:

owner (authorization issuer) constructs the message:

keccak256(
abi.encode(
vault,
chainId,
recipient,
amount,
nonce
)
)
Signs it with their private key, producing signature.

On-chain:

A user (payer) calls SecureVault.withdraw(recipient, amount, nonce, signature).

SecureVault calls AuthorizationManager.verifyAuthorization(...):

Rebuilds the message.

Checks consumedAuthorizations[authId] == false.

Recovers signer with ecrecover and verifies it equals owner.

Sets consumedAuthorizations[authId] = true.

Emits AuthorizationConsumed.

SecureVault then:

Checks and updates caller’s balance.

Sends amount to recipient.

Emits Withdrawal.

Each unique (vault, chainId, recipient, amount, nonce) authorization can be used for exactly one successful withdrawal.

Commands Summary
Core Hardhat flow:

npm install
npx hardhat node
npx hardhat run scripts/deploy.js --network localhost
npx hardhat test tests/system.spec.js
Docker flow (evaluator):

docker-compose up --build
