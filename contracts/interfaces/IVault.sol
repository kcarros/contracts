// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.24;

interface IVault {
    function adjustBalance(address user, uint256 newBalance) external;
    function getBalance(address user) external view returns (uint256);
}
