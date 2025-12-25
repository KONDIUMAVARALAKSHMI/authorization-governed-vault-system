const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SecureVault basic setup", function () {
  it("deploys AuthorizationManager and SecureVault", async function () {
    const AuthorizationManager = await ethers.getContractFactory("AuthorizationManager");
    const authManager = await AuthorizationManager.deploy();
    await authManager.waitForDeployment();

    const SecureVault = await ethers.getContractFactory("SecureVault");
    const vault = await SecureVault.deploy(await authManager.getAddress());
    await vault.waitForDeployment();

    const owner = await authManager.owner();
    expect(owner).to.be.properAddress;
    expect(await vault.totalBalance()).to.equal(0n);
  });
});
