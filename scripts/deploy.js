const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with:", deployer.address);

  // LPToken
  const LPToken = await ethers.getContractFactory("LPToken");
  const lpToken = await LPToken.deploy(deployer.address);
  await lpToken.waitForDeployment();
  console.log("LPToken deployed to:", await lpToken.getAddress());

  // DappToken
  const DappToken = await ethers.getContractFactory("DappToken");
  const dappToken = await DappToken.deploy(deployer.address);
  await dappToken.waitForDeployment();
  console.log("DappToken deployed to:", await dappToken.getAddress());

  // TokenFarm
  const TokenFarm = await ethers.getContractFactory("TokenFarm");
  const tokenFarm = await TokenFarm.deploy(
    await dappToken.getAddress(),
    await lpToken.getAddress()
  );
  await tokenFarm.waitForDeployment();
  console.log("TokenFarm deployed to:", await tokenFarm.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
