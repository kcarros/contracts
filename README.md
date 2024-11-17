# backend-api

## environment variable required

    INFURA_API_KEY
    VALIDATOR_PVKEY
    USER1_PVKEY

    ETHERSCAN_API_KEY
    POLYGONSCAN_API_KEY

    AMOY_VAULT
    AMOY_RRCONTRACT

### sepolia
    VFR_COORDINATOR_ADDRESS 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B
    VFR_COORDINATOR_KEY_HASH 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae

    VFR_SUBSCRIPTION_ID 44627522555762291477844225812218438722707708678544541059513557620248024575431
### amoy
    VFR_COORDINATOR_ADDRESS 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2
    VFR_COORDINATOR_KEY_HASH 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899

    VFR_SUBSCRIPTION_ID 44627522555762291477844225812218438722707708678544541059513557620248024575431

## Deployment steps
### sepolia
1.     npx hardhat deploy-vault --network sepolia
2.     npx hardhat deploy-russian-roulette --network sepolia --vrf-coordinator "0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B" --key-hash "0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae" --subscription-id 7097662693310700715387358694203644524775751046599960912939625577855170937257 --vault-address "0xbaa93Bd094ba3740384486B8ed6c9141cE8D7CAa"
3. add the consumer
4.             npx hardhat set-russian-roulette-address --network sepolia --vault-address "0xbaa93Bd094ba3740384486B8ed6c9141cE8D7CAa" --roulette-address "0xbFCE539E84d7d4ABb4068fCB8E6FC7aBAa7D34aF"

### amoy
1.     npx hardhat deploy-vault --network amoy
2.     npx hardhat deploy-russian-roulette --network amoy --vrf-coordinator "0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2" --key-hash "0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899" --subscription-id 100498037703205171573482168440852241495757793364471719020193862511701261708622 --vault-address "0x84CE804c5Bb58b952E509b2E241C1aCd69DB4D75"
3.     npx hardhat set-russian-roulette-address --network amoy --vault-address "0x84CE804c5Bb58b952E509b2E241C1aCd69DB4D75" --roulette-address "0x7d1e45364110261E7D8F52C3a0b1f071Bc988682"
## API Configuration

in the config.<env>.yaml file, set all the required field for your environment

Once the configuration is done, run the following command to start the server

`node index.js`

The server will start and log a signature for you to test the API and the contract
You must deposit some funds in the vault before you can play the game.
You must also fund the contract with some LINK tokens to play the game.

    npx hardhat deposit-to-vault --network sepolia --vault-address "0xbaa93Bd094ba3740384486B8ed6c9141cE8D7CAa" --amount 100


    http://localhost:3000/api-docs/#/default/post_api_join_game
      "signature": "0x33f3f6d47f886a8fd5e549073169afd1edc142e3a6606b6a294b1b656bb0d3ff7e58072c85a7df15a59c38143819feab6a1d0411c26a7e483d4041c69d2691311b"

## contract verification

    npx hardhat verify --network sepolia 0x30e2b8Da22632522e9376b9045F88f355cE05fCA 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae 7097662693310700715387358694203644524775751046599960912939625577855170937257 0xbaa93Bd094ba3740384486B8ed6c9141cE8D7CAa

0x33f3f6d47f886a8fd5e549073169afd1edc142e3a6606b6a294b1b656bb0d3ff7e58072c85a7df15a59c38143819feab6a1d0411c26a7e483d4041c69d2691311b
0xfa5142d9fe90b371b4de6b07efb02f0aaf9d9851222038b5cf23df54d598a51040116c005d857d7d7e70a7e3a2482043ad1df445e062858392c230824089d9471b

AMOY

# backend-api

## environment variable required

    INFURA_API_KEY
    VALIDATOR_PVKEY


    VFR_COORDINATOR_ADDRESS 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2
    VFR_COORDINATOR_KEY_HASH 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899

    VFR_SUBSCRIPTION_ID 31325094843590580354313825878228257347278082483558275698441097522377039018700

## Deployment steps

1.             pnpm hardhat deploy-vault --network polygonAmoy
2.             pnpm hardhat deploy-russian-roulette --network polygonAmoy --vrf-coordinator "0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2" --key-hash "0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899" --subscription-id 31325094843590580354313825878228257347278082483558275698441097522377039018700 --vault-address "0x29aF3710bF28d36e85295Cb5CD3266DE2Cb34e1c"

3.             add the consumer
   eg; 0xECe5A1c8Fed65E0085f3eEAE4d2E9217C248a93F
4.             npx hardhat set-russian-roulette-address --network polygonAmoy --vault-address "0x29aF3710bF28d36e85295Cb5CD3266DE2Cb34e1c" --roulette-address "0xECe5A1c8Fed65E0085f3eEAE4d2E9217C248a93F"

## API Configuration

in the config.<env>.yaml file, set all the required field for your environment

Once the configuration is done, run the following command to start the server

`node index.js`

The server will start and log a signature for you to test the API and the contract
You must deposit some funds in the vault before you can play the game.
You must also fund the contract with some LINK tokens to play the game.

    npx hardhat deposit-to-vault --network polygonAmoy --vault-address "0x29aF3710bF28d36e85295Cb5CD3266DE2Cb34e1c" --amount 100


    http://localhost:3000/api-docs/#/default/post_api_join_game
      "signature": "0x33f3f6d47f886a8fd5e549073169afd1edc142e3a6606b6a294b1b656bb0d3ff7e58072c85a7df15a59c38143819feab6a1d0411c26a7e483d4041c69d2691311b"

## contract verification

    npx hardhat verify --network polygonAmoy 0x7d1e45364110261E7D8F52C3a0b1f071Bc988682 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2  0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899 44627522555762291477844225812218438722707708678544541059513557620248024575431 0x84CE804c5Bb58b952E509b2E241C1aCd69DB4D75

"0x48b3aa92cf9c1532f17d95b67da7581f040e60a011e3e52ece3d73ea54bf50f06fb940c0c9c33ea3d21b10db35eb6bf797bd0115584d7e5e749701eae0c2ca121b",
"0x72eae51aed29cd5602187194706a4afeefde7f840426955af5e6f0c7dad32a7e6dd32653e96318fbc2a031b3b34202590ccaad8973e5b508d1489170e46520341b"
