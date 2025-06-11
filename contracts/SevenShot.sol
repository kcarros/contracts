// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {IVRFCoordinatorV2PlusInternal} from "@chainlink/contracts/src/v0.8/vrf/dev/interfaces/IVRFCoordinatorV2PlusInternal.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./interfaces/IVault.sol";

contract SevenShot is VRFConsumerBaseV2Plus, EIP712 {
    IVRFCoordinatorV2PlusInternal internal COORDINATOR;
    VRFV2PlusClient.RandomWordsRequest public requestConfig;

    IVault public VAULT;
    address public GAME_MASTER;
    uint256 public FEES;
    uint256 public MIN_BET;
    uint8 public constant MAX_PLAYERS = 7;
    uint8 public constant MAX_CHAMBERS = 6;

    struct GameConfig {
        uint256 bet;
        uint256 requestId;
        uint8[] chambersConfig;
        uint256[] randomWords;
        string gameId;
        uint256 createdAt;
    }

    mapping(uint256 => GameConfig) public games;
    mapping(string => GameConfig) public gamesById;
    mapping(uint256 => address[]) public gameParticipants;

    bytes32 private constant MESSAGE_TYPEHASH = keccak256("Message(uint256 bet,uint8[] chambersConfig,string gameId)");

    event GameResult(address[] winners, address[] losers, string gameId, uint256 amountWon);
    event RandomnessFulfilled(uint256 requestId);
    event GameStarted(uint256 requestId, string gameId, address[] participants);
    event GameCancelled(string gameId);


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
        uint256 _minBet,
        address _gameMaster
    ) VRFConsumerBaseV2Plus(_vrfCoordinator) EIP712("SevenShotGame", "1"){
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
        require(_gameMaster != address(0), "Invalid game master address");
        GAME_MASTER = payable(_gameMaster);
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
        require(chambersConfig.length > 0 && chambersConfig.length <= MAX_CHAMBERS, "Invalid chambers configuration");
        require(signatures.length > 0 && signatures.length <= MAX_PLAYERS, "Invalid number of players");
        require(bet >= MIN_BET, "Bet amount is less than minimum bet");
        require(signatures.length >= 2, "Not enough participants signature");

        address[] memory newParticipants = new address[](signatures.length);
        for (uint256 i = 0; i < signatures.length; i++) {
            address participant = _validateMessage(bet, chambersConfig, gameId, signatures[i]);
            newParticipants[i] = participant;
        }

        require(newParticipants.length >= 2, "Not enough participants");

        address[] memory validParticipants = _filterParticipants(newParticipants, bet);

        if (validParticipants.length < 2) {
            emit GameCancelled(gameId);
            return;
        }

        uint256 requestId = _requestRandomWords();
        games[requestId] = GameConfig(
            bet,requestId,
            chambersConfig,
            new uint256[](0),
            gameId,
            block.timestamp
        );

        gameParticipants[requestId] = validParticipants;
        _lockFundsForParticipants(requestId);

        emit GameStarted(requestId, gameId, validParticipants);
    }

    // fulfill randomness
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        GameConfig storage game = games[requestId];
        game.randomWords = randomWords;

        emit RandomnessFulfilled(requestId);
    }

    // end game
    function processWinners(uint256 requestId) external onlyGameMaster {
        GameConfig memory game = games[requestId];
        address[] memory players = gameParticipants[requestId];

        address[] memory winners = new address[](players.length);
        address[] memory losers = new address[](players.length);

        uint256 loserCount = 0;
        uint256 winnerCount = 0;
        uint256 totalLoserContribution = 0;

        uint8 position = uint8(game.randomWords[0] % MAX_PLAYERS);

        for (uint8 i = 0; i < players.length; i++) {
            bool isInChambers = false;
            for (uint256 j = 0; j < game.chambersConfig.length; j++) {
                if (game.chambersConfig[j] == position) {
                    isInChambers = true;
                    break;
                }
            }

            if (isInChambers) {
                VAULT.decreaseBalance(players[i], game.bet);
                totalLoserContribution += game.bet;
                losers[loserCount] = players[i];
                loserCount++;
            } else {
                winners[winnerCount] = players[i];
                winnerCount++;
            }

            position = (position + 1) % MAX_PLAYERS;
        }

        // resize arrays
        assembly {
            mstore(winners, winnerCount)
            mstore(losers, loserCount)
        }

        // distribute the reward
        if (winnerCount > 0) {
            uint256 fee = (totalLoserContribution * FEES) / 100;
            uint256 rewardPoolAfterFee = totalLoserContribution - fee;
            uint256 rewardPerWinner = rewardPoolAfterFee / winners.length;

            for (uint256 j = 0; j < winnerCount; j++) {
                VAULT.increaseBalance(winners[j], rewardPerWinner);
            }

            emit GameResult(winners, losers, game.gameId, rewardPerWinner);

            VAULT.increaseBalance(address(this), fee);
        }

        _unlockFundsForParticipants(requestId);

        delete games[requestId];
        delete gameParticipants[requestId];
    }

    function getGameConfigByRID(uint256 _requestId)
    public
    view
    returns (
        uint256 bet,
        uint256 requestId,
        uint8[] memory chambersConfig,
        uint256[] memory randomWords,
        string memory gameId,
        uint256 createdAt
    )
    {
        GameConfig storage config = games[_requestId];
        return (
            config.bet,
            config.requestId,
            config.chambersConfig,
            config.randomWords,
            config.gameId,
            config.createdAt
        );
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

    function _lockFundsForParticipants(uint256 requestId) internal {
        for (uint256 i = 0; i < gameParticipants[requestId].length; i++) {
            VAULT.lockBalance(gameParticipants[requestId][i], games[requestId].bet);
        }
    }

    function _unlockFundsForParticipants(uint256 requestId) internal {
        for (uint256 i = 0; i < gameParticipants[requestId].length; i++) {
            VAULT.unlockBalance(gameParticipants[requestId][i], games[requestId].bet);
        }
    }

    function cancelStuckGame(uint256 requestId) external {
        GameConfig storage game = games[requestId];
        require(game.requestId != 0, "Invalid game");
        require(game.randomWords.length == 0, "Game already fulfilled");
        require(block.timestamp > game.createdAt + 24 hours, "Game not expired");

        address[] memory players = gameParticipants[requestId];

        for (uint256 i = 0; i < players.length; i++) {
            VAULT.unlockBalance(players[i], game.bet);
        }

        emit GameCancelled(game.gameId);

        delete games[requestId];
        delete gameParticipants[requestId];
    }

    function unlockFundsForParticipant(address player, uint256 bet) external onlyGameMaster {
        VAULT.unlockBalance(player, bet);
    }


    function _isParticipantEligible(address participant, uint256 bet)
    internal
    view
    returns (bool)
    {
        return VAULT.getAvailableBalance(participant) >= bet;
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

    receive() external payable {
        revert("SevenShotGame: No payable, use deposit instead");
    }


}
