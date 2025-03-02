![Compile & Test Status](https://github.com/SevenShotGame/contracts/actions/workflows/compile-contract.yaml/badge.svg)
## environment variable required

    INFURA_API_KEY
    VALIDATOR_PVKEY

    ETHERSCAN_API_KEY
    POLYGONSCAN_API_KEY

    AMOY_VAULT
    AMOY_RRCONTRACT

### amoy
    VFR_COORDINATOR_ADDRESS 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2
    VFR_COORDINATOR_KEY_HASH 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899
    VFR_SUBSCRIPTION_ID 44627522555762291477844225812218438722707708678544541059513557620248024575431
### base sepolia
    VFR_COORDINATOR_ADDRESS 0x5C210eF41CD1a72de73bF76eC39637bB0d3d7BEE
    VFR_COORDINATOR_KEY_HASH 0x9e1344a1247c8a1785d0a4681a27152bffdb43666ae5bf7d14d24a5efd44bf71
    VFR_SUBSCRIPTION_ID 79232046544450741882249337547055088666380544250811068127005250950462454718370

## Deployment steps

### amoy
1.     pnpm hardhat deploy-vault --network baseSepolia
2.     pnpm hardhat deploy-russian-roulette --network baseSepolia --vrf-coordinator "0x5C210eF41CD1a72de73bF76eC39637bB0d3d7BEE" --key-hash "0x9e1344a1247c8a1785d0a4681a27152bffdb43666ae5bf7d14d24a5efd44bf71" --subscription-id 79232046544450741882249337547055088666380544250811068127005250950462454718370 --vault-address "0xD76AbaBC8887a72453f5f48Ea831B782e49C557a" --round-fees 10 --min-bet 200000000000000000 
3.     pnpm hardhat set-russian-roulette-address --network baseSepolia --vault-address "0xD76AbaBC8887a72453f5f48Ea831B782e49C557a" --roulette-address "0xC8327a438987514dA1B921f6496C4Ce665210afB"
## API Configuration

in the config.<env>.yaml file, set all the required field for your environment

Once the configuration is done, run the following command to start the server

`node index.js`


## contract verification

    pnpm hardhat verify --network baseSepolia 0x2a99038fdB514197AbcA6CA3C4feBd98B2481DB2
    pnpm hardhat verify --network baseSepolia 0xEd48Eb744BEA0126fb45C794C646E8F6bF86fDc7 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2  0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899 53120890944188074577040328188550631915585268959499896441214275757335988776777 0xd27d8C0d7240855F558Ad2CeC1FB66F9Cb9859E2 10 200000000000000000

