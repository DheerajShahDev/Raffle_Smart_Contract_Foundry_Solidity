// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// internal & private view & pure functions
// external & public view & pure functions

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
* @title Raffle
* @dev A simple raffle contract where users can enter by paying a fee, and a random
* @author Dheeraj Shah
* @notice This contract is for educational purposes only and should not be used in production.
*/
contract Raffle is VRFConsumerBaseV2Plus {
    // custom errors
    error Raffle__sendMoreToEnterRaffle();
    error Raffle__TransferFailed();
    error Raffle__RaffleNotOpen();
    error Raffle__UpkeepNotNeeded(uint256 balance, uint256 playerLenth, uint256 raffleState);

    // Type declarations
    enum RaffleState { 
        OPEN, CALCULATING 
        }


    // State variables
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant Num_WORDS = 1;
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_interval;
    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId;
    uint32 private immutable i_callbackGasLimit;


    address payable[] public s_players; 
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;

    bool s_calculatingWinner = false;
    RaffleState private s_raffleState;

    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed winner);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        s_lastTimeStamp = block.timestamp;
        i_interval = interval;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        s_raffleState = RaffleState.OPEN;
        s_raffleState = RaffleState.OPEN;
    }
    
    function enterRaffle() public payable {
        if (msg.value < i_entranceFee) {
            revert Raffle__sendMoreToEnterRaffle();
        if (s_raffleState != RaffleState.OPEN) {
            revert  Raffle__RaffleNotOpen();
        }
        }
        s_players.push(payable(msg.sender));
        emit RaffleEntered(msg.sender);
    }
    function checkUpkeep(bytes memory) 
        public view
        returns (bool upkeepNeeded,bytes memory)
        {
            bool timeHasPassed = ((block.timestamp - s_lastTimeStamp) >= i_interval);
            bool isOpen = (s_raffleState == RaffleState.OPEN);
            bool hasPlayers = (s_players.length > 0);
            bool hasBalance = address(this).balance > 0;
            upkeepNeeded = (timeHasPassed && isOpen && hasPlayers && hasBalance);
            return (upkeepNeeded, "");

        }


    function performUpkeep(bytes calldata ) external {
        (bool upkeepNeeded,) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(address(this).balance,s_players.length,uint256(s_raffleState));
            }

        s_raffleState = RaffleState.CALCULATING;

        

        uint32 numWords = 1;

        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
            keyHash: i_keyHash,
            subId: i_subscriptionId,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: i_callbackGasLimit,
            numWords: Num_WORDS,
            extraArgs: VRFV2PlusClient._argsToBytes(
                // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
                VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
            )
        });

        s_vrfCoordinator.requestRandomWords(request);
    }

    function fulfillRandomWords(uint256,/* requestId*/ uint256[] calldata randomWords) internal override {
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        s_recentWinner = recentWinner;
        s_raffleState = RaffleState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;
        emit WinnerPicked(s_recentWinner);
        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert Raffle__TransferFailed();
        }
        
    }

    /** Getter Function */
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }
    function getRaffleState() external view returns (RaffleState) {
        return s_raffleState;
    }
    function getPlayer(uint256 index) external view returns (address) {
        return s_players[index];        
    }
}
