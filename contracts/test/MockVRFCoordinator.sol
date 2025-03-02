// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { VRFV2PlusClient } from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

contract MockVRFCoordinator {
    event RandomWordsRequested(uint256 requestId, address requester);
    event RandomWordsFulfilled(uint256 requestId, uint256[] randomWords);

    uint256 public requestIdCounter;
    mapping(uint256 => address) public requesters;

    function requestRandomWords(
        VRFV2PlusClient.RandomWordsRequest calldata /* req */
    ) external returns (uint256) {
        requestIdCounter++;
        requesters[requestIdCounter] = msg.sender;
        emit RandomWordsRequested(requestIdCounter, msg.sender);
        return requestIdCounter;
    }

    function fulfillRandomWords(uint256 requestId, address consumer) external {
        require(requesters[requestId] == consumer, "Invalid requester");

        uint256[] memory randomWords = new uint256[](6);
        randomWords[0] = uint256(keccak256(abi.encodePacked(block.timestamp, requestId))) % 6 + 1; // Mock randomness

        // ✅ Instead of calling `fulfillRandomWords()` directly, we call `rawFulfillRandomWords()`
        (bool success, ) = consumer.call(
            abi.encodeWithSignature("rawFulfillRandomWords(uint256,uint256[])", requestId, randomWords)
        );
        require(success, "Callback failed");

        emit RandomWordsFulfilled(requestId, randomWords);
    }
}
