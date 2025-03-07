// tasks/deploy.js

const { task } = require("hardhat/config");

// Task to deploy the Vault contract
task("deploy-vault", "Deploys the Vault contract")
    .addParam("gameMaster", "The address of the game master")
    .setAction(async (taskArgs, hre) => {
        const { ethers } = hre;
        const [deployer] = await ethers.getSigners();
        console.log(`Deploying Vault contract with the account: ${deployer.address}`);
        const balance = await hre.ethers.provider.getBalance(deployer.address);
        console.log(`Account balance: ${ethers.formatEther(balance)} ETH`);

        const VaultFactory = await ethers.getContractFactory("Vault");
        const vault = await VaultFactory.deploy(taskArgs.gameMaster);

        console.log(`Vault contract deployed to: ${vault.target}`);
    });

// Task to deploy the SevenShot.sol contract
task("deploy-seven-shot", "Deploys the SevenShot.sol contract")
    .addParam("vrfCoordinator", "The address of the VRF Coordinator")
    .addParam("keyHash", "The Chainlink key hash")
    .addParam("subscriptionId", "The subscription ID for Chainlink VRF")
    .addParam("vaultAddress", "The address of the deployed Vault contract")
    .addParam("roundFees", "The fees in percentage")
    .addParam("minBet", "The minimum bet amount")
    .addParam("gameMaster", "The address of the game master")
    .setAction(async (taskArgs, hre) => {
            const { ethers } = hre;
        const [deployer] = await ethers.getSigners();
        const subscriptionId = BigInt(taskArgs.subscriptionId);


        console.log(`Deploying Game contract with the account: ${deployer.address}`);
        const balance = await hre.ethers.provider.getBalance(deployer.address);
        console.log(`Account balance: ${ethers.formatEther(balance)} ETH`);

        // Deploy the SevenShot.sol contract with required constructor parameters
        const RRFactory = await ethers.getContractFactory("SevenShot");
        const rrContract = await RRFactory.deploy(
            taskArgs.vrfCoordinator,
            taskArgs.keyHash,
            subscriptionId,
            taskArgs.vaultAddress,
            taskArgs.roundFees,
            taskArgs.minBet,
            taskArgs.gameMaster
        );

        console.log(`Seven Shot contract deployed to: ${rrContract.target}`);
    });

module.exports = {};
