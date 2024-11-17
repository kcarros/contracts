// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract Vault is Ownable, ReentrancyGuard {
    mapping(address => uint256) private balances;
    address[] private users;
    address public russianRouletteContract;

    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);

    constructor() Ownable(_msgSender()) {}

    function deposit() external payable nonReentrant {
        require(msg.value > 0, "You must send some Ether");

        if (balances[msg.sender] == 0) {
            users.push(msg.sender);
        }

        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrant {
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        payable(msg.sender).transfer(amount);
        emit Withdraw(msg.sender, amount);
    }

    modifier onlyRussianRoulette() {
        require(msg.sender == russianRouletteContract, "Not authorized");
        _;
    }

    function adjustBalance(address user, uint256 newBalance) external onlyRussianRoulette {
        require(user != address(0), "Invalid address");
        balances[user] = newBalance;
    }

    function getBalance(address user) external view returns (uint256) {
        return balances[user];
    }

    function setRussianRouletteContract(address _russianRouletteContract) external onlyOwner {
        require(_russianRouletteContract != address(0), "Invalid address");
        russianRouletteContract = _russianRouletteContract;
    }

    function withdrawCollectedFees() external onlyOwner nonReentrant {
        uint256 contractBalance = balances[russianRouletteContract];
        balances[russianRouletteContract] = 0;
        payable(owner()).transfer(contractBalance);
    }

    function getTotalContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
