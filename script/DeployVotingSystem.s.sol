// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Script.sol";
import "../src/VotingSystem.sol";
import "../src/VoteNFT.sol";

contract DeployVotingSystem is Script {
    function run() external returns (VotingSystem, VoteNFT) {
        // Récupérer la clé privée depuis les variables d'environnement
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("===========================================");
        console.log("Deploying contracts with account:", deployer);
        console.log("Account balance:", deployer.balance);
        console.log("===========================================");
        
        // Commencer la diffusion des transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Déployer le contrat VoteNFT
        console.log("\n1. Deploying VoteNFT...");
        VoteNFT voteNFT = new VoteNFT();
        console.log("   VoteNFT deployed at:", address(voteNFT));
        
        // 2. Déployer le contrat VotingSystem
        console.log("\n2. Deploying VotingSystem...");
        VotingSystem votingSystem = new VotingSystem(address(voteNFT));
        console.log("   VotingSystem deployed at:", address(votingSystem));
        
        // 3. Transférer la propriété du VoteNFT au VotingSystem
        console.log("\n3. Transferring VoteNFT ownership to VotingSystem...");
        voteNFT.transferOwnership(address(votingSystem));
        console.log("   Ownership transferred successfully");
        
        vm.stopBroadcast();
        
        // Afficher un résumé final
        console.log("\n===========================================");
        console.log("DEPLOYMENT SUMMARY");
        console.log("===========================================");
        console.log("Network: Sepolia");
        console.log("Deployer:", deployer);
        console.log("VoteNFT:", address(voteNFT));
        console.log("VotingSystem:", address(votingSystem));
        console.log("===========================================");
        console.log("\nSave these addresses for verification!");
        console.log("\n===========================================\n");
        
        return (votingSystem, voteNFT);
    }
}
