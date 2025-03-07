// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract Vault is Ownable, ReentrancyGuard {

    mapping(address => uint256) private lockedBalances;
    mapping(address => uint256) private balances;
    address[] private users;
    address public sevenShotGameContract;

    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);

    modifier onlySevenShotGame() {
        require(msg.sender == sevenShotGameContract, "Not authorized");
        _;
    }

    constructor(address _gameMaster) Ownable(_gameMaster) {
        require(_gameMaster != address(0), "Invalid address");
    }

    function deposit() external payable nonReentrant {
        require(msg.value > 0, "You must send some Ether");

        if (balances[msg.sender] == 0) {
            users.push(msg.sender);
        }

        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrant {
        require(balances[msg.sender] - lockedBalances[msg.sender] >= amount, "Insufficient available balance");
        balances[msg.sender] -= amount;
        payable(msg.sender).transfer(amount);
        emit Withdraw(msg.sender, amount);
    }

    function increaseBalance(address user, uint256 amount) external onlySevenShotGame {
        require(user != address(0), "Invalid address");
        balances[user] += amount;
    }

    function decreaseBalance(address user, uint256 amount) external onlySevenShotGame {
        require(user != address(0), "Invalid address");
        require(balances[user] >= amount, "Insufficient balance");
        balances[user] -= amount;
    }

    function lockBalance(address user, uint256 bet) external onlySevenShotGame {
        require(user != address(0), "Invalid address");
        lockedBalances[user] += bet;
    }

    function unlockBalance(address user, uint256 bet) external
    onlySevenShotGame {
        require(user != address(0), "Invalid address");
        require(lockedBalances[user] >= bet, "Insufficient locked balance");
        lockedBalances[user] -= bet;
    }

    function getBalance(address user) external view returns (uint256) {
        return balances[user];
    }

    function getAvailableBalance(address user) external view returns (uint256) {
        return balances[user] - lockedBalances[user];
    }

    function getLockedBalance(address user) external view returns (uint256) {
        return lockedBalances[user];
    }

    function setSevenShotGameContract(address _sevenShotGameContract) external onlyOwner {
        require(_sevenShotGameContract != address(0), "Invalid address");
        uint256 currentBalance = balances[sevenShotGameContract];
        balances[_sevenShotGameContract] = currentBalance;
        balances[sevenShotGameContract] = 0;
        sevenShotGameContract = _sevenShotGameContract;
    }

    function withdrawCollectedFees() external onlyOwner nonReentrant {
        uint256 contractBalance = balances[sevenShotGameContract];
        balances[sevenShotGameContract] = 0;
        payable(owner()).transfer(contractBalance);
    }

}
