// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {VotingSystem} from "../src/VotingSystem.sol";
import {VoteNFT} from "../src/VoteNFT.sol";

contract VotingSystemTest is Test {
    VotingSystem public votingSystem;
    VoteNFT public voteNFT;
    
    address public admin;
    address public founder1;
    address public founder2;
    address public voter1;
    address public voter2;
    address public voter3;
    address public voter4;
    
    // Events à tester
    event WorkflowStatusChanged(VotingSystem.WorkflowStatus oldStatus, VotingSystem.WorkflowStatus newStatus);
    event CandidateAdded(uint indexed candidateId, string name);
    event Voted(address indexed voter, uint indexed candidateId);
    event FundsSent(address indexed founder, uint indexed candidateId, uint amount);
    event WinnerDeclared(uint indexed winnerId, string name, uint voteCount);
    
    function setUp() public {
        // Créer les adresses de test
        admin = address(this);
        founder1 = makeAddr("founder1");
        founder2 = makeAddr("founder2");
        voter1 = makeAddr("voter1");
        voter2 = makeAddr("voter2");
        voter3 = makeAddr("voter3");
        voter4 = makeAddr("voter4");
        
        // Donner des fonds aux testeurs
        vm.deal(founder1, 100 ether);
        vm.deal(founder2, 100 ether);
        vm.deal(voter1, 1 ether);
        vm.deal(voter2, 1 ether);
        vm.deal(voter3, 1 ether);
        vm.deal(voter4, 1 ether);
        
        // Déployer les contrats
        voteNFT = new VoteNFT();
        votingSystem = new VotingSystem(address(voteNFT));
        
        // Transférer la propriété du NFT au contrat de vote
        voteNFT.transferOwnership(address(votingSystem));
        
        // Ajouter des founders
        votingSystem.addFounder(founder1);
        votingSystem.addFounder(founder2);
    }
    
    // ============= Tests du workflow =============
    
    function test_InitialWorkflowStatus() public view {
        assertEq(uint(votingSystem.workflowStatus()), uint(VotingSystem.WorkflowStatus.REGISTER_CANDIDATES));
    }
    
    function test_WorkflowProgression() public {
        // Enregistrer un candidat
        votingSystem.addCandidate("Alice");
        
        // REGISTER_CANDIDATES → FOUND_CANDIDATES
        vm.expectEmit(true, true, false, true);
        emit WorkflowStatusChanged(
            VotingSystem.WorkflowStatus.REGISTER_CANDIDATES,
            VotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        assertEq(uint(votingSystem.workflowStatus()), uint(VotingSystem.WorkflowStatus.FOUND_CANDIDATES));
        
        // FOUND_CANDIDATES → VOTE
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        assertEq(uint(votingSystem.workflowStatus()), uint(VotingSystem.WorkflowStatus.VOTE));
        assertTrue(votingSystem.voteStartTime() > 0);
        
        // VOTE → COMPLETED
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        assertEq(uint(votingSystem.workflowStatus()), uint(VotingSystem.WorkflowStatus.COMPLETED));
    }
    
    function test_RevertWhen_ChangeWorkflowStatusByNonAdmin() public {
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
    }
    
    function test_RevertWhen_SkipWorkflowSteps() public {
        votingSystem.addCandidate("Alice");
        // Essayer de passer directement à VOTE
        vm.expectRevert();
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
    }
    
    function test_RevertWhen_ChangeToSameStatus() public {
        vm.expectRevert();
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.REGISTER_CANDIDATES);
    }
    
    function test_RevertWhen_ChangeToFoundCandidatesWithoutCandidates() public {
        // Essayer de passer à FOUND_CANDIDATES sans enregistrer de candidats
        vm.expectRevert();
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
    }
    
    // ============= Tests d'enregistrement des candidats =============
    
    function test_AddCandidateByAdmin() public {
        vm.expectEmit(true, false, false, true);
        emit CandidateAdded(1, "Alice");
        
        votingSystem.addCandidate("Alice");
        
        VotingSystem.Candidate memory candidate = votingSystem.getCandidate(1);
        assertEq(candidate.id, 1);
        assertEq(candidate.name, "Alice");
        assertEq(candidate.voteCount, 0);
        assertEq(candidate.fundsReceived, 0);
        assertEq(votingSystem.candidatesCount(), 1);
        assertEq(votingSystem.getCandidatesCount(), 1);
    }
    
    function test_AddMultipleCandidates() public {
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        
        assertEq(votingSystem.getCandidatesCount(), 3);
        
        VotingSystem.Candidate memory alice = votingSystem.getCandidate(1);
        VotingSystem.Candidate memory bob = votingSystem.getCandidate(2);
        VotingSystem.Candidate memory charlie = votingSystem.getCandidate(3);
        
        assertEq(alice.name, "Alice");
        assertEq(bob.name, "Bob");
        assertEq(charlie.name, "Charlie");
    }
    
    function test_RevertWhen_AddCandidateByNonAdmin() public {
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.addCandidate("Alice");
    }
    
    function test_RevertWhen_AddCandidateInWrongStatus() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        // Essayer d'ajouter un candidat dans le mauvais statut
        vm.expectRevert();
        votingSystem.addCandidate("Bob");
    }
    
    function test_RevertWhen_AddEmptyNameCandidate() public {
        vm.expectRevert();
        votingSystem.addCandidate("");
    }
    
    function test_GetAllCandidates() public {
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        
        VotingSystem.Candidate[] memory allCandidates = votingSystem.getAllCandidates();
        
        assertEq(allCandidates.length, 3);
        assertEq(allCandidates[0].name, "Alice");
        assertEq(allCandidates[1].name, "Bob");
        assertEq(allCandidates[2].name, "Charlie");
    }
    
    // ============= Tests de financement des candidats =============
    
    function test_FundCandidateByFounder() public {
        // Setup
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        // Founder1 finance Alice
        vm.expectEmit(true, true, false, true);
        emit FundsSent(founder1, 1, 5 ether);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 5 ether}(1);
        
        VotingSystem.Candidate memory candidate = votingSystem.getCandidate(1);
        assertEq(candidate.fundsReceived, 5 ether);
        assertEq(address(votingSystem).balance, 5 ether);
    }
    
    function test_MultipleFundersForSameCandidate() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 3 ether}(1);
        
        vm.prank(founder2);
        votingSystem.fundCandidate{value: 7 ether}(1);
        
        VotingSystem.Candidate memory candidate = votingSystem.getCandidate(1);
        assertEq(candidate.fundsReceived, 10 ether);
    }
    
    function test_FundMultipleCandidates() public {
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 2 ether}(1);
        
        vm.prank(founder2);
        votingSystem.fundCandidate{value: 3 ether}(2);
        
        assertEq(votingSystem.getCandidate(1).fundsReceived, 2 ether);
        assertEq(votingSystem.getCandidate(2).fundsReceived, 3 ether);
    }
    
    function test_RevertWhen_FundCandidateByNonFounder() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.fundCandidate{value: 1 ether}(1);
    }
    
    function test_RevertWhen_FundCandidateInWrongStatus() public {
        votingSystem.addCandidate("Alice");
        // Rester dans REGISTER_CANDIDATES
        
        vm.prank(founder1);
        vm.expectRevert();
        votingSystem.fundCandidate{value: 1 ether}(1);
    }
    
    function test_RevertWhen_FundNonExistentCandidate() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        vm.expectRevert();
        votingSystem.fundCandidate{value: 1 ether}(99);
    }
    
    function test_RevertWhen_FundWithZeroValue() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        vm.expectRevert();
        votingSystem.fundCandidate{value: 0}(1);
    }
    
    // ============= Tests de vote =============
    
    function test_VoteAfterOneHour() public {
        // Setup
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        // Avancer le temps de 1 heure
        vm.warp(block.timestamp + 1 hours);
        
        // Voter
        vm.expectEmit(true, true, false, true);
        emit Voted(voter1, 1);
        
        vm.prank(voter1);
        votingSystem.vote(1);
        
        // Vérifications
        assertEq(votingSystem.getTotalVotes(1), 1);
        assertTrue(votingSystem.voters(voter1));
        assertTrue(voteNFT.hasVotedNFT(voter1));
        assertEq(voteNFT.balanceOf(voter1), 1);
    }
    
    function test_MultipleVotersForDifferentCandidates() public {
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        votingSystem.vote(1);  // Alice
        
        vm.prank(voter2);
        votingSystem.vote(2);  // Bob
        
        vm.prank(voter3);
        votingSystem.vote(1);  // Alice
        
        vm.prank(voter4);
        votingSystem.vote(3);  // Charlie
        
        assertEq(votingSystem.getTotalVotes(1), 2);  // Alice: 2 votes
        assertEq(votingSystem.getTotalVotes(2), 1);  // Bob: 1 vote
        assertEq(votingSystem.getTotalVotes(3), 1);  // Charlie: 1 vote
    }
    
    function test_RevertWhen_VoteBeforeOneHour() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        // Ne pas avancer le temps
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.vote(1);
    }
    
    function test_VoteExactlyAfterOneHour() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        // Avancer exactement 1 heure
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        votingSystem.vote(1);  // Devrait réussir
        
        assertEq(votingSystem.getTotalVotes(1), 1);
    }
    
    function test_RevertWhen_VoteOneSecondBeforeOneHour() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        // Avancer de 1 heure moins 1 seconde
        vm.warp(block.timestamp + 1 hours - 1);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.vote(1);
    }
    
    function test_RevertWhen_VoteTwice() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.startPrank(voter1);
        votingSystem.vote(1);
        vm.expectRevert();
        votingSystem.vote(1);  // Devrait échouer
        vm.stopPrank();
    }
    
    function test_RevertWhen_VoteForNonExistentCandidate() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.vote(99);
    }
    
    function test_RevertWhen_VoteInWrongStatus() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        // Ne pas passer à VOTE
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.vote(1);
    }
    
    // ============= Tests de déclaration du vainqueur =============
    
    function test_DeclareWinner() public {
        // Setup avec votes
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        // Alice: 3 votes
        vm.prank(voter1);
        votingSystem.vote(1);
        vm.prank(voter2);
        votingSystem.vote(1);
        vm.prank(voter3);
        votingSystem.vote(1);
        
        // Bob: 1 vote
        vm.prank(voter4);
        votingSystem.vote(2);
        
        // Passer à COMPLETED
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        
        // Déclarer le vainqueur
        vm.expectEmit(true, false, false, true);
        emit WinnerDeclared(1, "Alice", 3);
        
        uint winnerId = votingSystem.declareWinner();
        
        assertEq(winnerId, 1);
        assertEq(votingSystem.winnerId(), 1);
        
        (uint id, string memory name, uint voteCount) = votingSystem.getWinner();
        assertEq(id, 1);
        assertEq(name, "Alice");
        assertEq(voteCount, 3);
    }
    
    function test_DeclareWinnerWithTie() public {
        // En cas d'égalité, le premier candidat trouvé gagne
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        votingSystem.vote(1);
        vm.prank(voter2);
        votingSystem.vote(2);
        
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        uint winnerId = votingSystem.declareWinner();
        
        // Le premier avec le max de votes (Alice ou Bob)
        assertTrue(winnerId == 1 || winnerId == 2);
    }
    
    function test_RevertWhen_DeclareWinnerInWrongStatus() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        // Essayer de déclarer le vainqueur avant COMPLETED
        vm.expectRevert();
        votingSystem.declareWinner();
    }
    
    function test_RevertWhen_DeclareWinnerByNonAdmin() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        vm.prank(voter1);
        votingSystem.vote(1);
        
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.declareWinner();
    }
    
    function test_RevertWhen_DeclareWinnerTwice() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        vm.prank(voter1);
        votingSystem.vote(1);
        
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        
        votingSystem.declareWinner();
        vm.expectRevert();
        votingSystem.declareWinner();  // Devrait échouer
    }
    
    function test_RevertWhen_GetWinnerBeforeDeclaration() public {
        vm.expectRevert();
        votingSystem.getWinner();
    }
    
    // ============= Tests des rôles =============
    
    function test_AdminRoleGranted() public view {
        assertTrue(votingSystem.hasRole(votingSystem.ADMIN_ROLE(), admin));
    }
    
    function test_AddAdminByDefaultAdmin() public {
        address newAdmin = makeAddr("newAdmin");
        votingSystem.addAdmin(newAdmin);
        
        assertTrue(votingSystem.hasRole(votingSystem.ADMIN_ROLE(), newAdmin));
    }
    
    function test_AddFounderByAdmin() public {
        address newFounder = makeAddr("newFounder");
        votingSystem.addFounder(newFounder);
        
        assertTrue(votingSystem.hasRole(votingSystem.FOUNDER_ROLE(), newFounder));
    }
    
    function test_RemoveFounder() public {
        votingSystem.removeFounder(founder1);
        assertFalse(votingSystem.hasRole(votingSystem.FOUNDER_ROLE(), founder1));
    }
    
    function test_RevertWhen_AddAdminByNonDefaultAdmin() public {
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.addAdmin(makeAddr("newAdmin"));
    }
    
    function test_RevertWhen_AddFounderByNonAdmin() public {
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.addFounder(makeAddr("newFounder"));
    }
    
    // ============= Tests du NFT =============
    
    function test_NFTMintedAfterVote() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        assertEq(voteNFT.balanceOf(voter1), 0);
        assertFalse(voteNFT.hasVotedNFT(voter1));
        
        vm.prank(voter1);
        votingSystem.vote(1);
        
        assertEq(voteNFT.balanceOf(voter1), 1);
        assertTrue(voteNFT.hasVotedNFT(voter1));
    }
    
    function test_RevertWhen_TransferNFT() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        votingSystem.vote(1);
        
        // Essayer de transférer le NFT (devrait échouer - soulbound)
        vm.prank(voter1);
        vm.expectRevert();
        voteNFT.transferFrom(voter1, voter2, 0);
    }
    
    // ============= Tests de retrait des fonds =============
    
    function test_WithdrawFundsByAdmin() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 10 ether}(1);
        
        address payable recipient = payable(makeAddr("recipient"));
        uint balanceBefore = recipient.balance;
        
        votingSystem.withdrawFunds(recipient, 5 ether);
        
        assertEq(recipient.balance, balanceBefore + 5 ether);
        assertEq(address(votingSystem).balance, 5 ether);
    }
    
    function test_RevertWhen_WithdrawFundsByNonAdmin() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 10 ether}(1);
        
        vm.prank(voter1);
        vm.expectRevert();
        votingSystem.withdrawFunds(payable(voter1), 5 ether);
    }
    
    function test_RevertWhen_WithdrawMoreThanBalance() public {
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 5 ether}(1);
        
        vm.expectRevert();
        votingSystem.withdrawFunds(payable(admin), 10 ether);
    }
    
    // ============= Test du workflow complet =============
    
    function test_CompleteWorkflowScenario() public {
        // 1. Enregistrer des candidats
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        assertEq(votingSystem.getCandidatesCount(), 3);
        
        // 2. Passer à FOUND_CANDIDATES
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.FOUND_CANDIDATES);
        
        // 3. Financer les candidats
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 5 ether}(1);
        
        vm.prank(founder2);
        votingSystem.fundCandidate{value: 3 ether}(2);
        
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 2 ether}(3);
        
        assertEq(votingSystem.getCandidate(1).fundsReceived, 5 ether);
        assertEq(votingSystem.getCandidate(2).fundsReceived, 3 ether);
        assertEq(votingSystem.getCandidate(3).fundsReceived, 2 ether);
        
        // 4. Passer à VOTE
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.VOTE);
        assertTrue(votingSystem.voteStartTime() > 0);
        
        // 5. Attendre 1 heure et voter
        vm.warp(block.timestamp + 1 hours);
        
        vm.prank(voter1);
        votingSystem.vote(1);  // Alice
        
        vm.prank(voter2);
        votingSystem.vote(1);  // Alice
        
        vm.prank(voter3);
        votingSystem.vote(2);  // Bob
        
        vm.prank(voter4);
        votingSystem.vote(1);  // Alice
        
        // Vérifier les votes
        assertEq(votingSystem.getTotalVotes(1), 3);  // Alice: 3 votes
        assertEq(votingSystem.getTotalVotes(2), 1);  // Bob: 1 vote
        assertEq(votingSystem.getTotalVotes(3), 0);  // Charlie: 0 vote
        
        // Vérifier que tous les votants ont leur NFT
        assertTrue(voteNFT.hasVotedNFT(voter1));
        assertTrue(voteNFT.hasVotedNFT(voter2));
        assertTrue(voteNFT.hasVotedNFT(voter3));
        assertTrue(voteNFT.hasVotedNFT(voter4));
        
        // 6. Passer à COMPLETED
        votingSystem.changeWorkflowStatus(VotingSystem.WorkflowStatus.COMPLETED);
        
        // 7. Déclarer le vainqueur
        uint winnerId = votingSystem.declareWinner();
        assertEq(winnerId, 1);
        
        (uint id, string memory name, uint voteCount) = votingSystem.getWinner();
        assertEq(id, 1);
        assertEq(name, "Alice");
        assertEq(voteCount, 3);
        
        // 8. Retirer les fonds
        address payable treasury = payable(makeAddr("treasury"));
        votingSystem.withdrawFunds(treasury, 10 ether);
        assertEq(treasury.balance, 10 ether);
    }
}
