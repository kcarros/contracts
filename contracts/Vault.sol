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

    // Modifier to restrict function access to the RussianRoulette contract
    modifier onlyRussianRoulette() {
        require(msg.sender == russianRouletteContract, "Not authorized");
        _;
    }

    // Function to adjust the balance, only callable by the RussianRoulette contract
    function adjustBalance(address user, uint256 newBalance) external onlyRussianRoulette {
        require(user != address(0), "Invalid address");
        balances[user] = newBalance;
    }

    // Function to get the balance of a user
    function getBalance(address user) external view returns (uint256) {
        return balances[user];
    }

    // Function to set the RussianRoulette contract address, only callable by the owner
    function setRussianRouletteContract(address _russianRouletteContract) external onlyOwner {
        require(_russianRouletteContract != address(0), "Invalid address");
        russianRouletteContract = _russianRouletteContract;
    }

    function withdrawExcessFunds() external onlyOwner nonReentrant {
        uint256 totalBalances = 0;

        for (uint256 i = 0; i < users.length; i++) {
            totalBalances += balances[users[i]];
        }

        uint256 contractBalance = address(this).balance;

        require(contractBalance > totalBalances, "No excess funds to withdraw");

        uint256 excess = contractBalance - totalBalances;
        payable(owner()).transfer(excess);
    }

    function getTotalContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
