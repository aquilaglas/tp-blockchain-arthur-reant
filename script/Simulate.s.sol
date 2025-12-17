// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Script.sol";
import "../src/VotingSystem.sol";
import "../src/VoteNFT.sol";

/**
 * @title Simulate
 * @dev Script pour simuler un workflow complet en local
 * Usage: forge script script/Simulate.s.sol -vvvv
 */
contract Simulate is Script {
    VotingSystem public votingSystem;
    VoteNFT public voteNFT;
    
    address admin;
    address founder1;
    address founder2;
    address voter1;
    address voter2;
    address voter3;
    
    function run() external {
        console.log("\n========================================");
        console.log("SIMULATION DU WORKFLOW COMPLET");
        console.log("========================================\n");
        
        // Créer des adresses de test
        admin = makeAddr("admin");
        founder1 = makeAddr("founder1");
        founder2 = makeAddr("founder2");
        voter1 = makeAddr("voter1");
        voter2 = makeAddr("voter2");
        voter3 = makeAddr("voter3");
        
        // Donner des fonds
        vm.deal(admin, 10 ether);
        vm.deal(founder1, 10 ether);
        vm.deal(founder2, 10 ether);
        vm.deal(voter1, 1 ether);
        vm.deal(voter2, 1 ether);
        vm.deal(voter3, 1 ether);
        
        // Déployer en tant qu'admin
        vm.startBroadcast(admin);
        
        console.log("1. Deploiement des contrats...");
        voteNFT = new VoteNFT();
        console.log("   VoteNFT deployed at:", address(voteNFT));
        
        votingSystem = new VotingSystem(address(voteNFT));
        console.log("   VotingSystem deployed at:", address(votingSystem));
        
        voteNFT.transferOwnership(address(votingSystem));
        console.log("   Ownership transferred\n");
        
        // Ajouter des founders
        console.log("2. Ajout des founders...");
        votingSystem.addFounder(founder1);
        console.log("   Founder1 added:", founder1);
        votingSystem.addFounder(founder2);
        console.log("   Founder2 added:", founder2, "\n");
        
        // Enregistrer des candidats
        console.log("3. Enregistrement des candidats (REGISTER_CANDIDATES)...");
        votingSystem.addCandidate("Alice");
        console.log("   Candidate 1: Alice");
        votingSystem.addCandidate("Bob");
        console.log("   Candidate 2: Bob");
        votingSystem.addCandidate("Charlie");
        console.log("   Candidate 3: Charlie\n");
        
        // Passer à FOUND_CANDIDATES
        console.log("4. Changement de workflow vers FOUND_CANDIDATES...");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        console.log("   Status: FOUND_CANDIDATES\n");
        
        vm.stopBroadcast();
        
        // Financement par les founders
        console.log("5. Financement des candidats...");
        vm.broadcast(founder1);
        votingSystem.fundCandidate{value: 2 ether}(1);
        console.log("   Founder1 sent 2 ETH to Alice");
        
        vm.broadcast(founder2);
        votingSystem.fundCandidate{value: 1.5 ether}(2);
        console.log("   Founder2 sent 1.5 ETH to Bob");
        
        vm.broadcast(founder1);
        votingSystem.fundCandidate{value: 0.5 ether}(3);
        console.log("   Founder1 sent 0.5 ETH to Charlie\n");
        
        // Passer à VOTE
        console.log("6. Changement de workflow vers VOTE...");
        vm.broadcast(admin);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        console.log("   Status: VOTE");
        console.log("   Vote start time:", votingSystem.voteStartTime(), "\n");
        
        // Avancer le temps de 1 heure
        console.log("7. Avancement du temps de 1 heure...");
        vm.warp(block.timestamp + 1 hours);
        console.log("   Current time:", block.timestamp, "\n");
        
        // Votes
        console.log("8. Phase de vote...");
        
        vm.broadcast(voter1);
        votingSystem.vote(1);
        console.log("   Voter1 voted for Alice");
        console.log("   Voter1 NFT balance:", voteNFT.balanceOf(voter1));
        
        vm.broadcast(voter2);
        votingSystem.vote(1);
        console.log("   Voter2 voted for Alice");
        console.log("   Voter2 NFT balance:", voteNFT.balanceOf(voter2));
        
        vm.broadcast(voter3);
        votingSystem.vote(2);
        console.log("   Voter3 voted for Bob");
        console.log("   Voter3 NFT balance:", voteNFT.balanceOf(voter3), "\n");
        
        // Afficher les résultats intermédiaires
        console.log("9. Resultats intermediaires...");
        console.log("   Alice votes:", votingSystem.getTotalVotes(1));
        console.log("   Bob votes:", votingSystem.getTotalVotes(2));
        console.log("   Charlie votes:", votingSystem.getTotalVotes(3), "\n");
        
        // Passer à COMPLETED
        console.log("10. Changement de workflow vers COMPLETED...");
        vm.broadcast(admin);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        console.log("    Status: COMPLETED\n");
        
        // Déclarer le vainqueur
        console.log("11. Declaration du vainqueur...");
        vm.broadcast(admin);
        votingSystem.declareWinner();
        
        (uint id, string memory name, uint voteCount) = votingSystem.getWinner();
        console.log("    Winner ID:", id);
        console.log("    Winner Name:", name);
        console.log("    Winner Votes:", voteCount, "\n");
        
        // Afficher le récapitulatif final
        console.log("========================================");
        console.log("RECAPITULATIF FINAL");
        console.log("========================================");
        console.log("Contrats:");
        console.log("  VoteNFT:", address(voteNFT));
        console.log("  VotingSystem:", address(votingSystem));
        console.log("\nCandidats:");
        VotingSystem.Candidate memory alice = votingSystem.getCandidate(1);
        VotingSystem.Candidate memory bob = votingSystem.getCandidate(2);
        VotingSystem.Candidate memory charlie = votingSystem.getCandidate(3);
        console.log("  1. Alice - Votes:", alice.voteCount);
        console.log("     Funds:", alice.fundsReceived);
        console.log("  2. Bob - Votes:", bob.voteCount);
        console.log("     Funds:", bob.fundsReceived);
        console.log("  3. Charlie - Votes:", charlie.voteCount);
        console.log("     Funds:", charlie.fundsReceived);
        console.log("\nVainqueur:", name);
        console.log("Votes:", voteCount);
        console.log("\nNFTs distribues:", voteNFT.balanceOf(voter1) + voteNFT.balanceOf(voter2) + voteNFT.balanceOf(voter3));
        console.log("Solde du contrat:", address(votingSystem).balance);
        console.log("========================================\n");
    }
}
