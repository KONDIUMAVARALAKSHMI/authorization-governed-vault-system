const { ethers } = require("hardhat");

async function main() {
  console.log("🚀 Deploying Authorization-Governed Vault System...");
  
  const [deployer] = await ethers.getSigners();
  console.log("Deployer address:", deployer.address);
  
  // Deploy AuthorizationManager first
  const AuthorizationManager = await ethers.getContractFactory("AuthorizationManager");
  const authManager = await AuthorizationManager.deploy();
  await authManager.waitForDeployment();
  const authManagerAddress = await authManager.getAddress();
  
  console.log("✅ AuthorizationManager:", authManagerAddress);
  
  // Deploy SecureVault
  const SecureVault = await ethers.getContractFactory("SecureVault");
  const vault = await SecureVault.deploy(authManagerAddress);
  await vault.waitForDeployment();
  const vaultAddress = await vault.getAddress();
  
  console.log("\n📋 === FINAL DEPLOYMENT SUMMARY ===");
  console.log("Network: Hardhat Local (chainId: 31337)");
  console.log("AuthorizationManager:", authManagerAddress);
  console.log("SecureVault:", vaultAddress);
  console.log("Owner:", deployer.address);
  console.log("\n🎉 SYSTEM READY! Run: npm test");
}

main().catch((error) => {
  console.error("❌ Error:", error);
  process.exit(1);
});
