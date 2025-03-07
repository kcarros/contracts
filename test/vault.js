require('dotenv').config();
const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("Vault", function () {
    async function deployVaultFixture() {
        const [owner, user1, user2, gameContract] = await ethers.getSigners();

        const Vault = await ethers.getContractFactory("Vault");
        const vault = await Vault.deploy(owner.address);

        return { vault, owner, user1, user2, gameContract };
    }

    describe("Deposits & Withdrawals", function () {
        it("Should revert if Ether is sent directly to the contract", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            await expect(
                user1.sendTransaction({ to: vault.target, value: ethers.parseEther("1") })
            ).to.be.reverted;
        });
        it("Should allow users to deposit Ether using deposit()", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            const depositAmount = ethers.parseEther("1");

            await expect(vault.connect(user1).deposit({ value: depositAmount }))
                .to.emit(vault, "Deposit")
                .withArgs(user1.address, depositAmount);

            expect(await vault.getBalance(user1.address)).to.equal(depositAmount);
        });

        it("Should allow users to withdraw Ether using withdraw()", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);
            const depositAmount = ethers.parseEther("1");
            const withdrawAmount = ethers.parseEther("0.5");

            await vault.connect(user1).deposit({ value: depositAmount });

            await expect(vault.connect(user1).withdraw(withdrawAmount))
                .to.emit(vault, "Withdraw")
                .withArgs(user1.address, withdrawAmount);

            expect(await vault.getBalance(user1.address)).to.equal(depositAmount - withdrawAmount);
        });

        it("Should prevent withdrawing more than available balance", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            await vault.connect(user1).deposit({ value: ethers.parseEther("1") });

            await expect(vault.connect(user1).withdraw(ethers.parseEther("2")))
                .to.be.revertedWith("Insufficient available balance");
        });

        it("Should prevent withdrawing if balance is locked", async function () {
            const { vault, owner, user1, gameContract } = await loadFixture(deployVaultFixture);

            await vault.connect(owner).setSevenShotGameContract(gameContract.address);
            const depositAmount = ethers.parseEther("1");
            const lockAmount = ethers.parseEther("0.8");

            await vault.connect(user1).deposit({ value: depositAmount });
            await vault.connect(gameContract).lockBalance(user1.address, lockAmount);

            await expect(vault.connect(user1).withdraw(ethers.parseEther("0.5")))
                .to.be.revertedWith("Insufficient available balance");
        });
    });

    describe("Game Contract Functions", function () {
        it("Should allow only the owner to set the SevenShotGame contract", async function () {
            const { vault, owner, gameContract } = await loadFixture(deployVaultFixture);

            await vault.connect(owner).setSevenShotGameContract(gameContract.address);
            expect(await vault.sevenShotGameContract()).to.equal(gameContract.address);
        });

        it("Should prevent non-owners from setting the SevenShotGame contract", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            await expect(vault.connect(user1).setSevenShotGameContract(user1.address))
                .to.be.revertedWithCustomError(vault, "OwnableUnauthorizedAccount")
                .withArgs(user1.address);
        });

        it("Should allow SevenShotGame contract to modify balances", async function () {
            const { vault, owner, user1, gameContract } = await loadFixture(deployVaultFixture);

            await vault.connect(owner).setSevenShotGameContract(gameContract.address);

            await expect(vault.connect(gameContract).increaseBalance(user1.address, ethers.parseEther("1")))
                .to.not.be.reverted;

            expect(await vault.getBalance(user1.address)).to.equal(ethers.parseEther("1"));
        });

        it("Should prevent non-game contracts from modifying balances", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            await expect(vault.connect(user1).increaseBalance(user1.address, ethers.parseEther("1")))
                .to.be.revertedWith("Not authorized");
        });

        it("Should allow the game contract to lock and unlock balances", async function () {
            const { vault, owner, user1, gameContract } = await loadFixture(deployVaultFixture);

            await vault.connect(owner).setSevenShotGameContract(gameContract.address);
            const depositAmount = ethers.parseEther("1");
            const lockAmount = ethers.parseEther("0.5");

            await vault.connect(user1).deposit({ value: depositAmount });
            await vault.connect(gameContract).lockBalance(user1.address, lockAmount);
            expect(await vault.getLockedBalance(user1.address)).to.equal(lockAmount);

            await vault.connect(gameContract).unlockBalance(user1.address, lockAmount);
            expect(await vault.getLockedBalance(user1.address)).to.equal(ethers.parseEther("0"));
        });

        it("Should revert when unlocking more than locked balance", async function () {
            const { vault, owner, user1, gameContract } = await loadFixture(deployVaultFixture);

            await vault.connect(owner).setSevenShotGameContract(gameContract.address);
            await vault.connect(user1).deposit({ value: ethers.parseEther("1") });
            await vault.connect(gameContract).lockBalance(user1.address, ethers.parseEther("0.5"));

            await expect(vault.connect(gameContract).unlockBalance(user1.address, ethers.parseEther("1")))
                .to.be.revertedWith("Insufficient locked balance");
        });
    });

    describe("Withdraw Fees", function () {
        it("Should allow the owner to withdraw collected fees", async function () {
            const { vault, owner, gameContract } = await loadFixture(deployVaultFixture);

            // Set SevenShotGame contract
            await vault.connect(owner).setSevenShotGameContract(gameContract.address);

            // Deposit ETH into the Vault through gameContract
            await vault.connect(gameContract).deposit({ value: ethers.parseEther("2") });

            // Now, gameContract has a balance in Vault
            await expect(() => vault.connect(owner).withdrawCollectedFees())
                .to.changeEtherBalances([owner, vault], [ethers.parseEther("2"), -ethers.parseEther("2")]);
        });
        it("Should prevent non-owners from withdrawing fees", async function () {
            const { vault, user1 } = await loadFixture(deployVaultFixture);

            await expect(vault.connect(user1).withdrawCollectedFees())
                .to.be.revertedWithCustomError(vault, "OwnableUnauthorizedAccount")
                .withArgs(user1.address);
        });
    });
});
