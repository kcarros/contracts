const { task } = require("hardhat/config");

task("set-seven-shot-address", "Sets the SevenShot.sol contract address in the Vault")
    .addParam("vaultAddress", "The address of the Vault contract")
    .addParam("rouletteAddress", "The address of the SevenShot.sol contract")
    .setAction(async (taskArgs, hre) => {
        const { ethers } = hre;
        const [deployer] = await ethers.getSigners();

        console.log(`Setting Seven Shot address in the Vault with the account: ${deployer.address}`);
        console.log(`Vault contract address: ${taskArgs.vaultAddress}`);
        console.log(`Seven Shot contract address: ${taskArgs.rouletteAddress}`);

        // Connect to the Vault contract
        const Vault = await ethers.getContractFactory("Vault");
        const vault = Vault.attach(taskArgs.vaultAddress);

        // Call the setRussianRouletteContract function
        const tx = await vault.setRussianRouletteContract(taskArgs.rouletteAddress);
        await tx.wait();

        console.log(`Successfully set Seven Shot contract address in the Vault.`);
    });

module.exports = {};
