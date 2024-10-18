// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {IVRFCoordinatorV2PlusInternal} from "@chainlink/contracts/src/v0.8/vrf/dev/interfaces/IVRFCoordinatorV2PlusInternal.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./interfaces/IVault.sol";

contract RussianRoulette is VRFConsumerBaseV2Plus, EIP712 {
    IVRFCoordinatorV2PlusInternal internal COORDINATOR;
    IVault public vault;

    VRFV2PlusClient.RandomWordsRequest public requestConfig;

    // Array to store the participants
    address[] public participants;

    // Structure to define the game settings
    struct GameConfig {
        uint256 bet;
        uint8[] chambersConfig; // Bullet positions in the chambers
    }

    mapping(uint256 => GameConfig) public games; // Mapping requestId to GameConfig
    mapping(uint256 => address[]) public gameParticipants; // Mapping requestId to participants

    // EIP712 types
    bytes32 private constant MESSAGE_TYPEHASH = keccak256("Message(uint256 bet,uint8[] chambersConfig)");

    // Event for when a winner is determined
    event WinnerSelected(address winner, uint256 amountWon);
    event RandomnessRequested(uint256 requestId);

    constructor(
        address _vrfCoordinator,
        bytes32 _keyHash,
        uint256 _subscriptionId,
        address _vaultAddress
    ) VRFConsumerBaseV2Plus(_vrfCoordinator) EIP712("RussianRoulette", "1"){
        COORDINATOR = IVRFCoordinatorV2PlusInternal(_vrfCoordinator);
        vault = IVault(_vaultAddress);
        requestConfig = VRFV2PlusClient.RandomWordsRequest({
            keyHash: _keyHash,
            subId: _subscriptionId,
            requestConfirmations: 3,
            callbackGasLimit: 2000000,
            numWords: 1,
            extraArgs: VRFV2PlusClient._argsToBytes(
                VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
            )
        });
    }

    function startGame(
        uint256 bet,
        uint8[] memory chambersConfig,
        bytes[] memory signatures
    ) external {
        require(chambersConfig.length > 0 && chambersConfig.length <= 5, "Invalid chambers configuration");
        require(signatures.length > 0 && signatures.length <= 6, "Invalid number of players");

        address[] memory newParticipants = new address[](signatures.length);
        for (uint256 i = 0; i < signatures.length; i++) {
            address participant = _validateMessage(bet, chambersConfig, signatures[i]);
            require(vault.getBalance(participant) >= bet, "Insufficient funds in the vault");
            newParticipants[i] = participant;
        }

        uint256 requestId = requestRandomWords();
        games[requestId] = GameConfig(bet, chambersConfig);
        gameParticipants[requestId] = newParticipants;

        emit RandomnessRequested(requestId);
    }

    // EIP712 Message validation function
    function _validateMessage(
        uint256 bet,
        uint8[] memory chambersConfig,
        bytes memory signature
    ) internal view returns (address) {
        bytes32 encodedHash = keccak256(abi.encode(
            MESSAGE_TYPEHASH,
            bet,
            keccak256(abi.encodePacked(chambersConfig))
        ));
        bytes32 digest = _hashTypedDataV4(encodedHash);
        return ECDSA.recover(digest, signature);
    }

    function requestRandomWords() internal returns (uint256) {
        uint256 requestId = COORDINATOR.requestRandomWords(requestConfig);
        return requestId;
    }


    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        GameConfig memory config = games[requestId];
        address[] memory players = gameParticipants[requestId];
        require(players.length > 0, "No participants available");

        uint8 randomPosition = uint8(randomWords[0] % (config.chambersConfig.length + 1)); // Random chamber position

        address winner;
        bool foundWinner = false;

        for (uint8 i = 0; i < players.length; i++) {
            uint8 chamberPosition = uint8((randomPosition + i) % (config.chambersConfig.length + 1));

            if (config.chambersConfig[chamberPosition] == 0 && !foundWinner) {
                winner = players[i];
                foundWinner = true;
            } else {
                // Adjust losing player's balance
                vault.adjustBalance(players[i], vault.getBalance(players[i]) - config.bet);
            }
        }

        if (foundWinner) {
            vault.adjustBalance(winner, vault.getBalance(winner) + (config.bet * (players.length - 1)));
            emit WinnerSelected(winner, config.bet * (players.length - 1));
        }

        delete games[requestId];
        delete gameParticipants[requestId];
    }
}
