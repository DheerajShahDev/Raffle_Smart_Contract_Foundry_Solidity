//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {Script,console} from "forge-std/Script.sol";
import {HelperConfig,CodeConstants} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from
    "lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";


contract CreateSubscription is Script {
    function createSubscriptionIdUsingConfig() public returns (uint64,address) {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfigByChainId(block.chainid).vrfCoordinator;
        (uint64 subId,) = createSubscription(vrfCoordinator);
        return (subId,vrfCoordinator);
    }
    function createSubscription(address vrfCoordinator) public returns (uint64,address) {
        console.log("Creating subscription on chainid:",block.chainid);
        vm.startBroadcast();
        uint64 subId = uint64(VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription());
        vm.stopBroadcast();
        console.log("Your subscription Id is:",subId);
        console.log("Please update your subscriptionId in the HelperConfig.s.sol file");
        return (subId,vrfCoordinator);
        
    }
    function run() public {
        createSubscriptionIdUsingConfig();
    }

}

contract FundSubscription is Script, CodeConstants{
    uint256 public constant FUND_AMOUNT = 3 ether;
    
    function fundSubscriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfigByChainId(block.chainid).vrfCoordinator;
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address linkToken = helperConfig.getConfig().link;
        fundSubscription(vrfCoordinator,subscriptionId,linkToken);  

        

    }
    function fundSubscription(address vrfCoordinator,uint256 subscriptionId,address linkToken) public {
        console.log("Funding subscription :",subscriptionId);
        console.log("Using vrfCoordinator :",vrfCoordinator);
        console.log("On chainid :",block.chainid);
        if (block.chainid == LOCAL_CHAINID){
            vm.startBroadcast();
            VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subscriptionId,FUND_AMOUNT);
            vm.stopBroadcast();
            console.log("Funded subscription with LINK mock");

        }
        else {
            vm.startBroadcast();
            LinkToken(linkToken).transferAndCall(vrfCoordinator,FUND_AMOUNT,abi.encode(subscriptionId));
            vm.stopBroadcast();
            console.log("Funded subscription with LINK token");

        }
    }
    function run() public {}
    

}
// contract AddConsumer is Script{
//     function addConsumerUsingLocalConfig() public {
//         HelperConfig helperConfig = new HelperConfig();
//         uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
//         address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
//         addConsumer(mostRecentDeployed,vrfCoordinator,subscriptionId);
//     }
//     function addConsumer(address contractToAddToVrf,address vrfCoordinator,uint256 subId)public {
//         console.log("Adding contract:",contractToAddToVrf);
//         console.log("To subscription:",subId);
//         console.log("on chain:",block.chainid);
//         vm.startBroadcast();
//         VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subId,contractToAddToVrf);
//         vm.stopBroadcast();
//         console.log("Consumer added");

//     }
//     function run() public {
//         address mostRecentDeployed = DevOpsTools.get_most_recent_deployment("Raffle",block.chainid);
//         addConsumerUsingLocalConfig(mostRecentDeployed);
//     }
// }
contract AddConsumer is Script {
    function addConsumerUsingLocalConfig(address mostRecentDeployed) public {
        HelperConfig helperConfig = new HelperConfig();
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;

        addConsumer(mostRecentDeployed, vrfCoordinator, subscriptionId);
    }

    function addConsumer(
        address contractToAddToVrf,
        address vrfCoordinator,
        uint256 subId
    ) public {
        console.log("Adding contract:", contractToAddToVrf);
        console.log("To subscription:", subId);
        console.log("On chain:", block.chainid);

        vm.startBroadcast();
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subId, contractToAddToVrf);
        vm.stopBroadcast();

        console.log("Consumer added");
    }

    function run() public {
        address mostRecentDeployed = DevOpsTools.get_most_recent_deployment("Raffle", block.chainid);
        addConsumerUsingLocalConfig(mostRecentDeployed);
    }
}
