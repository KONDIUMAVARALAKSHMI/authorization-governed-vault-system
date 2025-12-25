#!/bin/sh
set -e

echo "Starting Hardhat node..."
npx hardhat node --hostname 0.0.0.0 --port 8545 &
HARDHAT_PID=$!

sleep 5

echo "Deploying contracts..."
npx hardhat run scripts/deploy.js --network localhost

wait $HARDHAT_PID
