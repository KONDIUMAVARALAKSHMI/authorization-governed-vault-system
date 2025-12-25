@echo off
echo 📤 Deploying contracts to localhost...
npx hardhat run scripts/deploy.js --network localhost
echo.
echo 🧪 Run tests with: npm test
pause
