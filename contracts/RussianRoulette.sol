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

    address[] public participants;

    struct GameConfig {
        uint256 bet;
        uint8[] chambersConfig;
        string gameId;
    }

    mapping(uint256 => GameConfig) public games; // Mapping requestId to GameConfig
    mapping(uint256 => address[]) public gameParticipants; // Mapping requestId to participants

    // EIP712 types
    bytes32 private constant MESSAGE_TYPEHASH = keccak256("Message(uint256 bet,uint8[] chambersConfig,string gameId)");

    // Event for when a winner is determined
    event Winner(address winner, uint256 amountWon);
    event RandomnessRequested(uint256 requestId);
    event FeeDeducted(uint256 fee);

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
            callbackGasLimit: 2500000,
            numWords: 1,
            extraArgs: VRFV2PlusClient._argsToBytes(
                VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
            )
        });
    }

    function startGame(
        uint256 bet,
        uint8[] memory chambersConfig,
        string memory gameId,
        bytes[] memory signatures
    ) external {
        require(chambersConfig.length > 0 && chambersConfig.length <= 5, "Invalid chambers configuration");
        require(signatures.length > 0 && signatures.length <= 6, "Invalid number of players");

        address[] memory newParticipants = new address[](signatures.length);
        for (uint256 i = 0; i < signatures.length; i++) {
            address participant = _validateMessage(bet, chambersConfig, gameId, signatures[i]);
            require(vault.getBalance(participant) >= bet, "Insufficient funds in the vault");
            newParticipants[i] = participant;
        }

        uint256 requestId = requestRandomWords();
        games[requestId] = GameConfig(bet, chambersConfig, gameId);
        gameParticipants[requestId] = newParticipants;

        emit RandomnessRequested(requestId);
    }

    // EIP712 Message validation function
    function _validateMessage(
        uint256 bet,
        uint8[] memory chambersConfig,
        string memory gameId,
        bytes memory signature
    ) internal view returns (address) {
        bytes32 encodedHash = keccak256(abi.encode(
            MESSAGE_TYPEHASH,
            bet,
            keccak256(abi.encodePacked(chambersConfig)),
            keccak256(abi.encodePacked(gameId))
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

        uint8 randomPosition = uint8(randomWords[0] % (config.chambersConfig.length + 1));

        address[] memory winners = new address[](players.length);
        uint256 winnerCount = 0;

        for (uint8 i = 0; i < players.length; i++) {
            uint8 chamberPosition = uint8((randomPosition + i) % (config.chambersConfig.length + 1));

            if (config.chambersConfig[chamberPosition] == 0) {
                // This player is a winner
                winners[winnerCount] = players[i];
                winnerCount++;
            } else {
                // Adjust losing player's balance
                vault.adjustBalance(players[i], vault.getBalance(players[i]) - config.bet);
            }
        }

        if (winnerCount > 0) {
            uint256 totalReward = config.bet * (players.length - 1);
            uint256 fee = (totalReward * 10) / 100;
            uint256 rewardPoolAfterFee = totalReward - fee;
            uint256 rewardPerWinner = rewardPoolAfterFee / winnerCount;

            for (uint256 j = 0; j < winnerCount; j++) {
                vault.adjustBalance(winners[j], vault.getBalance(winners[j]) + rewardPerWinner);
                emit Winner(winners[j], rewardPerWinner);
            }

            vault.adjustBalance(address(this), fee);
            emit FeeDeducted(fee);
        }

        // Clean up game data
        delete games[requestId];
        delete gameParticipants[requestId];
    }
}
