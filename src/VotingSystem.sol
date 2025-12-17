// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "./VoteNFT.sol";

/**
 * @title VotingSystem
 * @dev Système de vote avancé avec workflow, rôles et NFT
 * Basé sur SimpleVotingSystem avec ajout de fonctionnalités
 */
contract VotingSystem is AccessControl {
    // ========== Définition des rôles ==========
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant FOUNDER_ROLE = keccak256("FOUNDER_ROLE");
    
    // ========== États du workflow ==========
    enum WorkflowStatus {
        REGISTER_CANDIDATES,  // Enregistrement des candidats
        FOUND_CANDIDATES,     // Financement des candidats
        VOTE,                 // Phase de vote
        COMPLETED             // Vote terminé
    }
    
    // ========== Structure Candidate (reprise de SimpleVotingSystem) ==========
    struct Candidate {
        uint id;
        string name;
        uint voteCount;
        uint fundsReceived;  // Nouveau : fonds reçus par le candidat
    }
    
    // ========== Variables d'état ==========
    WorkflowStatus public workflowStatus;
    uint public candidatesCount;
    uint public voteStartTime;
    uint public winnerId;
    
    // Mappings (repris et étendus de SimpleVotingSystem)
    mapping(uint => Candidate) public candidates;
    mapping(address => bool) public voters;
    uint[] private candidateIds;
    
    // Référence au contrat NFT
    VoteNFT public voteNFT;
    
    // ========== Events ==========
    event WorkflowStatusChanged(WorkflowStatus oldStatus, WorkflowStatus newStatus);
    event CandidateAdded(uint indexed candidateId, string name);
    event Voted(address indexed voter, uint indexed candidateId);
    event FundsSent(address indexed founder, uint indexed candidateId, uint amount);
    event WinnerDeclared(uint indexed winnerId, string name, uint voteCount);
    
    // ========== Modificateurs ==========
    
    /**
     * @dev Vérifie que le workflow est dans le bon statut
     */
    modifier onlyInStatus(WorkflowStatus _status) {
        require(workflowStatus == _status, "Invalid workflow status for this action");
        _;
    }
    
    /**
     * @dev Vérifie que 1 heure s'est écoulée depuis l'ouverture du vote
     */
    modifier voteTimeElapsed() {
        require(
            workflowStatus == WorkflowStatus.VOTE && 
            block.timestamp >= voteStartTime + 1 hours,
            "Voting period not started yet (wait 1 hour after VOTE status)"
        );
        _;
    }
    
    // ========== Constructeur ==========
    
    /**
     * @dev Constructeur du contrat
     * @param _voteNFTAddress Adresse du contrat VoteNFT
     */
    constructor(address _voteNFTAddress) {
        require(_voteNFTAddress != address(0), "Invalid NFT address");
        
        // Configuration des rôles : le déployeur est admin
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
        
        // Initialisation
        voteNFT = VoteNFT(_voteNFTAddress);
        workflowStatus = WorkflowStatus.REGISTER_CANDIDATES;
    }
    
    // ========== Fonctions principales ==========
    
    /**
     * @dev Ajouter un candidat (uniquement par les administrateurs)
     * Basé sur addCandidate de SimpleVotingSystem
     * @param _name Nom du candidat
     */
    function addCandidate(string memory _name) 
        public 
        onlyRole(ADMIN_ROLE) 
        onlyInStatus(WorkflowStatus.REGISTER_CANDIDATES) 
    {
        require(bytes(_name).length > 0, "Candidate name cannot be empty");
        
        uint candidateId = candidateIds.length + 1;
        candidates[candidateId] = Candidate({
            id: candidateId,
            name: _name,
            voteCount: 0,
            fundsReceived: 0
        });
        candidateIds.push(candidateId);
        candidatesCount++;
        
        emit CandidateAdded(candidateId, _name);
    }
    
    /**
     * @dev Envoyer des fonds à un candidat (uniquement par les founders)
     * @param _candidateId ID du candidat
     */
    function fundCandidate(uint _candidateId) 
        public 
        payable 
        onlyRole(FOUNDER_ROLE) 
        onlyInStatus(WorkflowStatus.FOUND_CANDIDATES) 
    {
        require(_candidateId > 0 && _candidateId <= candidateIds.length, "Invalid candidate ID");
        require(msg.value > 0, "Must send funds");
        
        candidates[_candidateId].fundsReceived += msg.value;
        
        emit FundsSent(msg.sender, _candidateId, msg.value);
    }
    
    /**
     * @dev Voter pour un candidat
     * Basé sur vote() de SimpleVotingSystem avec ajout de vérifications
     * @param _candidateId ID du candidat
     */
    function vote(uint _candidateId) 
        public 
        voteTimeElapsed 
    {
        require(_candidateId > 0 && _candidateId <= candidateIds.length, "Invalid candidate ID");
        require(!voters[msg.sender], "You have already voted");
        require(!voteNFT.hasVotedNFT(msg.sender), "You already have a vote NFT");
        
        // Enregistrer le vote
        voters[msg.sender] = true;
        candidates[_candidateId].voteCount += 1;
        
        // Mint le NFT de vote
        voteNFT.mint(msg.sender);
        
        emit Voted(msg.sender, _candidateId);
    }
    
    /**
     * @dev Désigner le vainqueur du vote
     * Peut être appelé uniquement quand le workflow est COMPLETED
     */
    function declareWinner() 
        public 
        onlyRole(ADMIN_ROLE) 
        onlyInStatus(WorkflowStatus.COMPLETED) 
        returns (uint) 
    {
        require(candidatesCount > 0, "No candidates registered");
        require(winnerId == 0, "Winner already declared");
        
        uint maxVotes = 0;
        uint winnerCandidateId = 0;
        
        // Trouver le candidat avec le plus de votes
        for (uint i = 0; i < candidateIds.length; i++) {
            uint candidateId = candidateIds[i];
            if (candidates[candidateId].voteCount > maxVotes) {
                maxVotes = candidates[candidateId].voteCount;
                winnerCandidateId = candidateId;
            }
        }
        
        require(winnerCandidateId > 0, "No winner found");
        
        winnerId = winnerCandidateId;
        
        emit WinnerDeclared(winnerId, candidates[winnerId].name, candidates[winnerId].voteCount);
        
        return winnerId;
    }
    
    // ========== Gestion du workflow ==========
    
    /**
     * @dev Changer le statut du workflow (uniquement par les administrateurs)
     * @param _newStatus Nouveau statut du workflow
     */
    function changeWorkflowStatus(WorkflowStatus _newStatus) 
        public 
        onlyRole(ADMIN_ROLE) 
    {
        require(_newStatus != workflowStatus, "Already in this status");
        
        // Vérifier la progression logique du workflow
        if (_newStatus == WorkflowStatus.FOUND_CANDIDATES) {
            require(workflowStatus == WorkflowStatus.REGISTER_CANDIDATES, "Must be in REGISTER_CANDIDATES");
            require(candidatesCount > 0, "Must register at least one candidate");
        } else if (_newStatus == WorkflowStatus.VOTE) {
            require(workflowStatus == WorkflowStatus.FOUND_CANDIDATES, "Must be in FOUND_CANDIDATES");
            voteStartTime = block.timestamp;  // Enregistrer l'heure de début du vote
        } else if (_newStatus == WorkflowStatus.COMPLETED) {
            require(workflowStatus == WorkflowStatus.VOTE, "Must be in VOTE");
        } else if (_newStatus == WorkflowStatus.REGISTER_CANDIDATES) {
            // Permettre de revenir à REGISTER_CANDIDATES seulement si on est au tout début
            require(workflowStatus == WorkflowStatus.REGISTER_CANDIDATES, "Cannot go back to REGISTER_CANDIDATES");
        }
        
        WorkflowStatus oldStatus = workflowStatus;
        workflowStatus = _newStatus;
        
        emit WorkflowStatusChanged(oldStatus, _newStatus);
    }
    
    // ========== Gestion des rôles ==========
    
    /**
     * @dev Ajouter un administrateur
     * @param _account Adresse du nouveau administrateur
     */
    function addAdmin(address _account) public onlyRole(DEFAULT_ADMIN_ROLE) {
        grantRole(ADMIN_ROLE, _account);
    }
    
    /**
     * @dev Ajouter un founder
     * @param _account Adresse du nouveau founder
     */
    function addFounder(address _account) public onlyRole(ADMIN_ROLE) {
        grantRole(FOUNDER_ROLE, _account);
    }
    
    /**
     * @dev Retirer un rôle d'administrateur
     * @param _account Adresse à retirer
     */
    function removeAdmin(address _account) public onlyRole(DEFAULT_ADMIN_ROLE) {
        revokeRole(ADMIN_ROLE, _account);
    }
    
    /**
     * @dev Retirer un rôle de founder
     * @param _account Adresse à retirer
     */
    function removeFounder(address _account) public onlyRole(ADMIN_ROLE) {
        revokeRole(FOUNDER_ROLE, _account);
    }
    
    // ========== Fonctions de lecture (reprises de SimpleVotingSystem) ==========
    
    /**
     * @dev Obtenir le nombre total de votes pour un candidat
     * Repris de getTotalVotes() de SimpleVotingSystem
     */
    function getTotalVotes(uint _candidateId) public view returns (uint) {
        require(_candidateId > 0 && _candidateId <= candidateIds.length, "Invalid candidate ID");
        return candidates[_candidateId].voteCount;
    }
    
    /**
     * @dev Obtenir le nombre de candidats
     * Repris de getCandidatesCount() de SimpleVotingSystem
     */
    function getCandidatesCount() public view returns (uint) {
        return candidateIds.length;
    }
    
    /**
     * @dev Obtenir les détails d'un candidat
     * Repris de getCandidate() de SimpleVotingSystem avec ajout de fundsReceived
     */
    function getCandidate(uint _candidateId) public view returns (Candidate memory) {
        require(_candidateId > 0 && _candidateId <= candidateIds.length, "Invalid candidate ID");
        return candidates[_candidateId];
    }
    
    /**
     * @dev Obtenir tous les candidats
     */
    function getAllCandidates() public view returns (Candidate[] memory) {
        Candidate[] memory allCandidates = new Candidate[](candidateIds.length);
        
        for (uint i = 0; i < candidateIds.length; i++) {
            allCandidates[i] = candidates[candidateIds[i]];
        }
        
        return allCandidates;
    }
    
    /**
     * @dev Obtenir les informations du vainqueur
     */
    function getWinner() public view returns (uint, string memory, uint) {
        require(winnerId > 0, "Winner not declared yet");
        Candidate memory winner = candidates[winnerId];
        return (winner.id, winner.name, winner.voteCount);
    }
    
    // ========== Fonction de retrait des fonds ==========
    
    /**
     * @dev Retirer des fonds du contrat (uniquement par les administrateurs)
     * @param _to Adresse de destination
     * @param _amount Montant à retirer
     */
    function withdrawFunds(address payable _to, uint _amount) 
        public 
        onlyRole(ADMIN_ROLE) 
    {
        require(_to != address(0), "Invalid address");
        require(_amount <= address(this).balance, "Insufficient balance");
        
        (bool success, ) = _to.call{value: _amount}("");
        require(success, "Transfer failed");
    }
    
    /**
     * @dev Recevoir des ETH directement
     */
    receive() external payable {}
}
