// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {IVRFCoordinatorV2PlusInternal} from "@chainlink/contracts/src/v0.8/vrf/dev/interfaces/IVRFCoordinatorV2PlusInternal.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./interfaces/IVault.sol";

contract RussianRoulette is VRFConsumerBaseV2Plus, EIP712 {
    IVRFCoordinatorV2PlusInternal internal COORDINATOR;
    VRFV2PlusClient.RandomWordsRequest public requestConfig;

    IVault public VAULT;
    address public GAME_MASTER;
    uint256 public FEES;
    uint256 public MIN_BET;

    struct GameConfig {
        uint256 bet;
        uint256 requestId;
        uint8[] chambersConfig;
        uint256[] randomWords;
        string gameId;
    }

    mapping(uint256 => GameConfig) public games;
    mapping(uint256 => address[]) public gameParticipants;

    bytes32 private constant MESSAGE_TYPEHASH = keccak256("Message(uint256 bet,uint8[] chambersConfig,string gameId)");

    event Winner(address[] indexed winners, string indexed gameId, uint256 indexed amountWon);
    event RandomnessRequested(uint256 requestId);
    event RandomnessFulfilled(string indexed gameId);
    event GameStarted(uint256 indexed requestId, string indexed gameId);
    event GameCancelled(string indexed gameId);


    modifier onlyGameMaster() {
        require(msg.sender == GAME_MASTER, "Not authorized");
        _;
    }

    constructor(
        address _vrfCoordinator,
        bytes32 _keyHash,
        uint256 _subscriptionId,
        address _vaultAddress,
        uint256 _fees,
        uint256 _minBet
    ) VRFConsumerBaseV2Plus(_vrfCoordinator) EIP712("RussianRoulette", "1"){
        COORDINATOR = IVRFCoordinatorV2PlusInternal(_vrfCoordinator);
        VAULT = IVault(_vaultAddress);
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
        GAME_MASTER = payable(msg.sender);
        FEES = _fees;
        MIN_BET = _minBet;
    }

    // start the game
    function startGame(
        uint256 bet,
        uint8[] memory chambersConfig,
        string memory gameId,
        bytes[] memory signatures
    ) external onlyGameMaster {
        require(chambersConfig.length > 0 && chambersConfig.length <= 5, "Invalid chambers configuration");
        require(signatures.length > 0 && signatures.length <= 6, "Invalid number of players");
        require(bet >= MIN_BET, "Bet amount is less than minimum bet");

        address[] memory newParticipants = new address[](signatures.length);
        for (uint256 i = 0; i < signatures.length; i++) {
            address participant = _validateMessage(bet, chambersConfig, gameId, signatures[i]);
            newParticipants[i] = participant;
        }

        address[] memory validParticipants = _filterParticipants(newParticipants, bet);

        if (validParticipants.length == 0) {
            emit GameCancelled(gameId);
            return;
        }

        uint256 requestId = _requestRandomWords();
        games[requestId] = GameConfig(
            bet,requestId,
            chambersConfig,
            new uint256[](0),
            gameId
        );

        gameParticipants[requestId] = validParticipants;

        emit GameStarted(requestId, gameId);
    }

    // fulfill randomness
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        GameConfig storage game = games[requestId];
        game.randomWords = randomWords;

        emit RandomnessFulfilled(game.gameId);
    }

    // end game
    function processWinners(uint256 requestId) external onlyGameMaster {
        GameConfig memory game = games[requestId];
        address[] memory participants = gameParticipants[requestId];
        address[] memory players = _filterParticipants(participants, game.bet);

        if (players.length == 0) {
            return;
        }

        uint8 randomPosition = uint8(game.randomWords[0] % game.chambersConfig.length);

        address[] memory winners = new address[](players.length);
        uint256 loserCount = 0;
        uint256 winnerCount = 0;
        uint256 totalLoserContribution = 0;

        for (uint8 i = 0; i < players.length; i++) {
            uint8 chamberPosition = uint8((randomPosition + i) % game.chambersConfig.length);

            if (game.chambersConfig[chamberPosition] == 0) {
                winners[winnerCount] = players[i];
                winnerCount++;
            } else {
                VAULT.adjustBalance(players[i], VAULT.getBalance(players[i]) - game.bet);
                totalLoserContribution += game.bet;
                loserCount++;
            }
        }

        if (winners.length > 0) {
            uint256 fee = (totalLoserContribution * FEES) / 100;
            uint256 rewardPoolAfterFee = totalLoserContribution - fee;
            uint256 rewardPerWinner = rewardPoolAfterFee / winners.length;

            for (uint256 j = 0; j < winners.length; j++) {
                VAULT.adjustBalance(winners[j], VAULT.getBalance(winners[j]) + rewardPerWinner);
            }
            emit Winner(winners, game.gameId, rewardPerWinner);

            VAULT.adjustBalance(GAME_MASTER, VAULT.getBalance(GAME_MASTER) + fee);
        } else {
            VAULT.adjustBalance(GAME_MASTER, VAULT.getBalance(GAME_MASTER) + totalLoserContribution);

        }

        delete games[requestId];
        delete gameParticipants[requestId];
    }

    function setFees(uint256 newFees) external onlyGameMaster {
        require(newFees <= 100, "Fee too high");
        FEES = newFees;
    }

    function setMinBet(uint256 newMinBet) external onlyGameMaster {
        require(newMinBet < 0, "Bet can't be 0");
        MIN_BET = newMinBet;
    }

    function _filterParticipants(address[] memory participants, uint256 bet)
    internal
    view
    returns (address[] memory)
    {
        uint256 validCount = 0;

        for (uint256 i = 0; i < participants.length; i++) {
            if (_isParticipantEligible(participants[i], bet)) {
                validCount++;
            }
        }

        address[] memory validParticipants = new address[](validCount);
        uint256 index = 0;
        for (uint256 i = 0; i < participants.length; i++) {
            if (_isParticipantEligible(participants[i], bet)) {
                validParticipants[index] = participants[i];
                index++;
            }
        }

        return validParticipants;
    }

    function _isParticipantEligible(address participant, uint256 bet)
    internal
    view
    returns (bool)
    {
        return VAULT.getBalance(participant) >= bet;
    }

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

    function _requestRandomWords() internal returns (uint256) {
        uint256 requestId = COORDINATOR.requestRandomWords(requestConfig);
        return requestId;
    }


}
