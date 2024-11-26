// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

interface IVault {
    function increaseBalance(address user, uint256 amount) external;
    function decreaseBalance(address user, uint256 amount) external;
    function getBalance(address user) external view returns (uint256);
    function getAvailableBalance(address user) external view returns (uint256);
    function getLockedBalance(address user) external view returns (uint256);
    function lockBalance(address user, uint256 bet) external;
    function unlockBalance(address user, uint256 bet) external;
}
