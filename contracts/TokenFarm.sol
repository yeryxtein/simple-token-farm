// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "./DappToken.sol";
import "./LPToken.sol";

/**
 * @title Granja de tokens proporcional
 * @notice Una granja de replanteo donde las recompensas se distribuyen proporcionalmente al total replanteado.
 */
contract TokenFarm {
    // Variables de estado
  string public name = "Proportional Token Farm";
    address public owner;
    DappToken public dappToken;
    LPToken public lpToken;

    uint256 public constant REWARD_PER_BLOCK = 1e18;
    uint256 public totalStakeBalance;

    address[] public stakers;
    mapping(address => uint256) public stakingBalance;
    mapping(address => uint256) public checkpoints;
    mapping(address => uint256) public pendingRewards;
    mapping(address => bool) public hasStaked;
    mapping(address => bool) public isStaking;

    // Eventos
    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);
    event RewardsDistributed();

    constructor(DappToken _dappToken, LPToken _lpToken) {
        dappToken = _dappToken;
        lpToken = _lpToken;
        owner = msg.sender;
    }

    function deposit(uint256 _amount) external {
        require(_amount > 0, "Amount must be > 0");
        lpToken.transferFrom(msg.sender, address(this), _amount);

        distributeRewards(msg.sender);

        stakingBalance[msg.sender] += _amount;
        totalStakeBalance += _amount;

        if (!hasStaked[msg.sender]) {
            stakers.push(msg.sender);
            hasStaked[msg.sender] = true;
        }

        isStaking[msg.sender] = true;

        if (checkpoints[msg.sender] == 0) {
            checkpoints[msg.sender] = block.number;
        }

        emit Deposited(msg.sender, _amount);
    }

    function withdraw() external {
        require(isStaking[msg.sender], "You are not staking");
        uint256 balance = stakingBalance[msg.sender];
        require(balance > 0, "Staking balance is 0");

        distributeRewards(msg.sender);

        stakingBalance[msg.sender] = 0;
        totalStakeBalance -= balance;
        isStaking[msg.sender] = false;

        lpToken.transfer(msg.sender, balance);

        emit Withdrawn(msg.sender, balance);
    }

    function claimRewards() external {
        uint256 pending = pendingRewards[msg.sender];
        require(pending > 0, "No rewards to claim");
        pendingRewards[msg.sender] = 0;
        dappToken.mint(msg.sender, pending);
        emit RewardClaimed(msg.sender, pending);
    }

    function distributeRewardsAll() external {
        require(msg.sender == owner, "Only owner can distribute");

        for (uint256 i = 0; i < stakers.length; i++) {
            address staker = stakers[i];
            if (isStaking[staker]) {
                distributeRewards(staker);
            }
        }

        emit RewardsDistributed();
    }

    function distributeRewards(address beneficiary) private {
        uint256 checkpoint = checkpoints[beneficiary];
        if (block.number <= checkpoint || totalStakeBalance == 0) {
            return;
        }

        uint256 blocksElapsed = block.number - checkpoint;
        uint256 stakeShare = stakingBalance[beneficiary] * 1e18 / totalStakeBalance;
        uint256 reward = REWARD_PER_BLOCK * blocksElapsed * stakeShare / 1e18;

        pendingRewards[beneficiary] += reward;
        checkpoints[beneficiary] = block.number;
    }
}
