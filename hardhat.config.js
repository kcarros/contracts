require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();
// tasks
require("./tasks/deploy");
require("./tasks/setRussianRouletteAddress.js");
require("./tasks/depositToVault.js");

/** @type import('hardhat/config').HardhatUserConfig */
const {
  INFURA_API_KEY,
  VALIDATOR_PVKEY,
  USER1_PVKEY,
} = process.env;

module.exports = {
  solidity: {
    version: "0.8.24",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },
  networks: {
    hardhat: {
      chainId: 31337,
    },
    sepolia: {
      url: `https://sepolia.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${VALIDATOR_PVKEY}`, `0x${USER1_PVKEY}`],
    },

    polygonAmoy: {
      url: `https://polygon-amoy.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${VALIDATOR_PVKEY}`, `0x${USER1_PVKEY}`],
    },
  },
  etherscan: {
    apiKey: {
        polygonAmoy: process.env.POLYGONSCAN_API_KEY,
        etherscan: process.env.ETHERSCAN_API_KEY,
    },
  },
  sourcify: {
    enabled: true
  }

};
