require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();
// tasks
require("./tasks/deploy");
require("./tasks/setRussianRouletteAddress.js");

/** @type import('hardhat/config').HardhatUserConfig */
const {
  INFURA_API_KEY,
  GAME_MASTER_PVKEY,
} = process.env;

module.exports = {
  solidity: {
    version: "0.8.24",
    settings: {
      optimizer: {
        enabled: true,
        runs: 10000
      }
    }
  },
  networks: {
    hardhat: {
      chainId: 31337
    },
    sepolia: {
      url: `https://sepolia.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${GAME_MASTER_PVKEY}`]
    },
    baseSepolia: {
      url: `https://base-sepolia.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${GAME_MASTER_PVKEY}`]
    },
    polygonAmoy: {
      url: `https://polygon-amoy.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${GAME_MASTER_PVKEY}`]
    }
  },
  etherscan: {
    apiKey: {
        polygonAmoy: process.env.POLYGONSCAN_API_KEY,
        etherscan: process.env.ETHERSCAN_API_KEY,
        baseSepolia: process.env.BASESCAN_API_KEY,
    }
  },
  sourcify: {
    enabled: true
  }

};
