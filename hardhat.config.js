require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();
// tasks
require("./tasks/deploy");
require("./tasks/setSevenShotAddress.js");

/** @type import('hardhat/config').HardhatUserConfig */
const {
  INFURA_API_KEY,
  DEPLOYER_PVKEY,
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
    baseSepolia: {
      url: `https://base-sepolia.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${DEPLOYER_PVKEY}`]
    },
    base: {
      url: `https://base-mainnet.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${DEPLOYER_PVKEY}`]
    },
    polygonAmoy: {
      url: `https://polygon-amoy.infura.io/v3/${INFURA_API_KEY}`,
      accounts: [`0x${DEPLOYER_PVKEY}`]
    }
  },
  etherscan: {
    apiKey: {
        base: process.env.BASESCAN_API_KEY,
    }
  },
  sourcify: {
    enabled: true
  }

};
