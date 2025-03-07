require('dotenv').config();
const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("SevenShot Game", function () {
    async function deployGameFixture() {
        const [owner, player1, player2] = await ethers.getSigners();

        // 🟢 Deploy Mock VRF Coordinator
        const MockVRFCoordinator = await ethers.getContractFactory("MockVRFCoordinator");
        const vrfCoordinator = await MockVRFCoordinator.deploy();

        // 🟢 Deploy Vault
        const Vault = await ethers.getContractFactory("Vault");
        const vault = await Vault.deploy(owner.address);

        // 🟢 Deploy SevenShot with the mock VRF Coordinator
        const SevenShot = await ethers.getContractFactory("SevenShot");
        const sevenShot = await SevenShot.deploy(
            vrfCoordinator.target, // Use mock VRF Coordinator
            ethers.randomBytes(32), // Mock Key Hash
            1, // Mock Subscription ID
            vault.target, // Vault contract address
            5, // Fees (5%)
            ethers.parseEther("0.01"), // Minimum bet
            owner.address // Owner
        );

        // 🟢 Register SevenShot as the game contract in Vault
        await vault.connect(owner).setSevenShotGameContract(sevenShot.target);

        return { vault, sevenShot, vrfCoordinator, owner, player1, player2 };
    }

    it("Should deploy Vault and SevenShot correctly", async function () {
        const { vault, sevenShot } = await loadFixture(deployGameFixture);

        expect(await vault.sevenShotGameContract()).to.equal(sevenShot.target);
    });

    it("Should allow players to deposit and start the game", async function () {
        const { vault, sevenShot, owner, player1, player2 } = await loadFixture(deployGameFixture);

        const betAmount = ethers.parseEther("0.05");
        const gameId = "test-game-123";

        // Players deposit ETH into Vault
        await vault.connect(player1).deposit({ value: betAmount });
        await vault.connect(player2).deposit({ value: betAmount });

        expect(await vault.getAvailableBalance(player1.address)).to.equal(betAmount);
        expect(await vault.getAvailableBalance(player2.address)).to.equal(betAmount);

        // Mock valid EIP-712 signatures
        const domain = {
            name: "SevenShotGame",
            version: "1",
            chainId: 31337, // Hardhat local test chain
            verifyingContract: sevenShot.target,
        };

        const types = {
            Message: [
                { name: "bet", type: "uint256" },
                { name: "chambersConfig", type: "uint8[]" },
                { name: "gameId", type: "string" },
            ],
        };

        const gameData = {
            bet: betAmount,
            chambersConfig: [1, 3, 5], // Mock chamber setup
            gameId: gameId,
        };

        // 🔥 Properly sign the EIP-712 structured data
        const signature1 = await player1.signTypedData(domain, types, gameData);
        const signature2 = await player2.signTypedData(domain, types, gameData);


        // Start the game
        // Start game
        const tx = await sevenShot.connect(owner).startGame(
            betAmount,
            [1, 3, 5],
            gameId,
            [signature1, signature2]
        );
        // const receipt = await tx.wait();

        // Ensure that funds were locked
        expect(await vault.getLockedBalance(player1.address)).to.equal(betAmount);
        expect(await vault.getLockedBalance(player2.address)).to.equal(betAmount);
    });

    it("Should process winners and unlock funds", async function () {
        const { vault, sevenShot, vrfCoordinator, owner, player1, player2 } = await loadFixture(deployGameFixture);

        const betAmount = ethers.parseEther("0.05");
        const gameId = "test-game-123";

        // Players deposit ETH into Vault
        await vault.connect(player1).deposit({ value: betAmount });
        await vault.connect(player2).deposit({ value: betAmount });

        expect(await vault.getAvailableBalance(player1.address)).to.equal(betAmount);
        expect(await vault.getAvailableBalance(player2.address)).to.equal(betAmount);

        // Mock valid EIP-712 signatures
        const domain = {
            name: "SevenShotGame",
            version: "1",
            chainId: 31337, // Hardhat local test chain
            verifyingContract: sevenShot.target,
        };

        const types = {
            Message: [
                { name: "bet", type: "uint256" },
                { name: "chambersConfig", type: "uint8[]" },
                { name: "gameId", type: "string" },
            ],
        };

        const gameData = {
            bet: betAmount,
            chambersConfig: [1, 3, 5], // Mock chamber setup
            gameId: gameId,
        };

        // 🔥 Properly sign the EIP-712 structured data
        const signature1 = await player1.signTypedData(domain, types, gameData);
        const signature2 = await player2.signTypedData(domain, types, gameData);


        // Start the game

        const tx = await sevenShot.connect(owner).startGame(
            betAmount,
            [1, 3, 5], // Mock chambers config
            gameId,
            [signature1, signature2]
        )
            //.to.emit(sevenShot, "GameStarted") // 🔥 Ensure event is emitted

        const receipt = await tx.wait();

        // ✅ Extract `GameStarted` event from logs
        const event = receipt.logs.find(log => log.fragment?.name === "GameStarted");
        expect(event, "Expected event `GameStarted` was not found").to.exist;

        // ✅ Extract `requestId` from event args
        const requestId = event.args[0]; // First argument of `GameStarted`
        expect(requestId, "requestId is undefined").to.be.a("bigint");


        // Ensure that funds were locked
        expect(await vault.getLockedBalance(player1.address)).to.equal(betAmount);
        expect(await vault.getLockedBalance(player2.address)).to.equal(betAmount);

        await expect(vrfCoordinator.fulfillRandomWords(requestId, sevenShot.target))
            .to.emit(vrfCoordinator, "RandomWordsFulfilled")

        // Process winners
        await expect(sevenShot.connect(owner).processWinners(1))
            .to.emit(sevenShot, "GameResult");

        // Ensure funds are unlocked
        expect(await vault.getLockedBalance(player1.address)).to.equal(0);
        expect(await vault.getLockedBalance(player2.address)).to.equal(0);
    });
});
