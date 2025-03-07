![Compile & Test Status](https://github.com/SevenShotGame/contracts/actions/workflows/compile-contract.yaml/badge.svg)
## environment variable required
    INFURA_API_KEY
    DEPLOYER_PVKEY  // private key to deploy the contract
    BASESCAN_API_KEY


### base
    VFR_COORDINATOR_ADDRESS 0xd5D517aBE5cF79B7e95eC98dB0f0277788aFF634
    VFR_COORDINATOR_KEY_HASH 
    VFR_SUBSCRIPTION_ID 44675465341687974705741527816097840979789699803175218617785273040264094629242
### base sepolia
    VFR_COORDINATOR_ADDRESS 0x5C210eF41CD1a72de73bF76eC39637bB0d3d7BEE
    VFR_COORDINATOR_KEY_HASH 0x9e1344a1247c8a1785d0a4681a27152bffdb43666ae5bf7d14d24a5efd44bf71
    VFR_SUBSCRIPTION_ID 53120890944188074577040328188550631915585268959499896441214275757335988776777
### polygonAmoy
    VFR_COORDINATOR_ADDRESS 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2
    VFR_COORDINATOR_KEY_HASH 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899
    VFR_SUBSCRIPTION_ID 53120890944188074577040328188550631915585268959499896441214275757335988776777

## Deployment steps

### baseSepolia
1.     pnpm hardhat deploy-vault --network baseSepolia
2.     pnpm hardhat deploy-seven-shot --network baseSepolia --vrf-coordinator "0x5C210eF41CD1a72de73bF76eC39637bB0d3d7BEE" --key-hash "0x9e1344a1247c8a1785d0a4681a27152bffdb43666ae5bf7d14d24a5efd44bf71" --subscription-id 53120890944188074577040328188550631915585268959499896441214275757335988776777 --vault-address "0x823aC1d9B409CF069a2318be8710dD3221A1CDdf" --round-fees 10 --min-bet 200000000000000000 --game-master "0x7Da6EDbCB3ff92c03C7d511484EBBC5481C304A7"
3.     pnpm hardhat set-russian-roulette-address --network baseSepolia --vault-address "0xD76AbaBC8887a72453f5f48Ea831B782e49C557a" --roulette-address "0xC8327a438987514dA1B921f6496C4Ce665210afB"
### polygonAmoy
1.     pnpm hardhat deploy-vault --network polygonAmoy
2.     pnpm hardhat deploy-seven-shot --network polygonAmoy --vrf-coordinator "0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2" --key-hash "0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899" --subscription-id 53120890944188074577040328188550631915585268959499896441214275757335988776777 --vault-address "0x3dBf3Be6F44D8Bcfd7f6407e75b706B2cb41b8F7" --round-fees 10 --min-bet 200000000000000000 --game-master "0x7Da6EDbCB3ff92c03C7d511484EBBC5481C304A7"
3.     pnpm hardhat set-russian-roulette-address --network polygonAmoy --vault-address "0x3dBf3Be6F44D8Bcfd7f6407e75b706B2cb41b8F7" --roulette-address "0xe6716670f2B98c4cB2259FBD08F545D4436Ad140"



## API Configuration

in the config.<env>.yaml file, set all the required field for your environment

Once the configuration is done, run the following command to start the server

`node index.js`


## contract verification

    pnpm hardhat verify --network baseSepolia 0x823aC1d9B409CF069a2318be8710dD3221A1CDdf
    pnpm hardhat verify --network baseSepolia 0xEd48Eb744BEA0126fb45C794C646E8F6bF86fDc7 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2  0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899 53120890944188074577040328188550631915585268959499896441214275757335988776777 0xd27d8C0d7240855F558Ad2CeC1FB66F9Cb9859E2 10 200000000000000000

