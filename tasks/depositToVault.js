const { task } = require("hardhat/config");

task("deposit-to-vault", "Deposits funds into the Vault contract")
  .addParam("vaultAddress", "The address of the Vault contract")
  .addParam("amount", "The amount of Ether to deposit in wei")
  .setAction(async (taskArgs, hre) => {
    const { ethers } = hre;
    const [deployer, user1] = await ethers.getSigners();

    console.log(
      `Depositing funds into the Vault with the account: ${deployer.address}`
    );
    console.log(`Vault contract address: ${taskArgs.vaultAddress}`);
    console.log(
      `Amount to deposit: ${ethers.formatEther(taskArgs.amount)} ETH`
    );

    // Connect to the Vault contract
    const Vault = await ethers.getContractFactory("Vault");
    const vault = Vault.attach(taskArgs.vaultAddress);

    // Send the deposit transaction with the specified amount in WEI
    const tx = await vault.deposit({ value: ethers.toBigInt(taskArgs.amount) });
    await tx.wait();

    // Send the deposit transaction with the specified amount in WEI
    const tx2 = await vault.connect(user1).deposit({
      value: ethers.toBigInt(taskArgs.amount),
    });
    await tx2.wait();

    const balance = await vault.getBalance(deployer.address);
    console.log(
      `Balance of ${deployer.address} in the Vault: ${ethers.formatEther(
        balance
      )} ETH`
    );

    console.log(
      `Successfully deposited ${ethers.formatEther(
        taskArgs.amount
      )} ETH to the Vault.`
    );
  });

module.exports = {};
