# Système de Vote Décentralisé avec NFT

## Description

Projet d'évaluation finale Dev Blockchain implémentant un système de vote décentralisé sophistiqué avec gestion de workflow, contrôle d'accès par rôles, financement des candidats et distribution de NFT aux votants.

### Fonctionnalités Implémentées

✅ **1. Rôles avec OpenZeppelin AccessControl**
- Rôle `ADMIN`: Gestion complète du système
- Rôle `FOUNDER`: Financement des candidats
- Rôle `DEFAULT_ADMIN`: Super administrateur

✅ **2. Enregistrement des candidats réservé aux administrateurs**
- Seuls les admins peuvent ajouter des candidats
- Validation des données d'entrée

✅ **3. Workflow en 4 étapes**
```
REGISTER_CANDIDATES → FOUND_CANDIDATES → VOTE → COMPLETED
```
- `REGISTER_CANDIDATES`: Enregistrement des candidats (admins uniquement)
- `FOUND_CANDIDATES`: Financement des candidats (founders uniquement)
- `VOTE`: Phase de vote (tous, avec restrictions)
- `COMPLETED`: Déclaration du vainqueur (admins uniquement)

✅ **4. Rôle FOUNDER pour financement**
- Les founders peuvent envoyer des ETH aux candidats
- Traçabilité des fonds reçus par candidat

✅ **5. Délai de 1 heure pour voter**
- Le vote n'est possible que 1 heure après l'activation du statut VOTE
- Protection contre les votes précipités

✅ **6. NFT de vote (Soulbound)**
- Chaque votant reçoit un NFT non-transférable
- Empêche le vote multiple
- NFT comme preuve de participation

✅ **7. Déclaration du vainqueur**
- Fonction pour désigner le candidat avec le plus de votes
- Respecte le workflow (statut COMPLETED requis)

✅ **8. Tests unitaires complets avec Foundry**
- Plus de 50 tests couvrant tous les cas d'usage
- Tests positifs et négatifs
- Coverage complète du code

✅ **9. Script de déploiement pour Sepolia**
- Déploiement automatisé
- Configuration des contrats
- Logs détaillés

✅ **10. Repository public avec transactions Sepolia**
- Code source complet
- Documentation détaillée
- URLs de transactions (voir section ci-dessous)

## Architecture

### Contrats

#### 1. **VoteNFT.sol**
Contrat ERC721 pour les NFT de vote distribués aux votants.

**Caractéristiques:**
- ERC721 standard avec OpenZeppelin
- NFT soulbound (non-transférable)
- Mint uniquement par le contrat VotingSystem
- Mapping pour vérifier qui a déjà voté

#### 2. **VotingSystem.sol**
Contrat principal du système de vote, basé sur `SimpleVotingSystem` avec extensions.

**Caractéristiques:**
- Gestion des rôles avec AccessControl
- Workflow en 4 étapes strictement appliqué
- Enregistrement et gestion des candidats
- Système de financement des candidats
- Vote avec distribution de NFT
- Déclaration du vainqueur
- Retrait des fonds par les admins

## Workflow Détaillé

```
┌─────────────────────┐
│ REGISTER_CANDIDATES │ ← État initial
└──────────┬──────────┘
           │ Admin: addCandidate()
           │ Au moins 1 candidat requis
           ↓
┌─────────────────────┐
│  FOUND_CANDIDATES   │
└──────────┬──────────┘
           │ Founder: fundCandidate()
           │ Optionnel mais recommandé
           ↓
┌─────────────────────┐
│        VOTE         │ ← voteStartTime enregistré
└──────────┬──────────┘
           │ Attendre 1 heure
           │ Votants: vote()
           ↓
┌─────────────────────┐
│     COMPLETED       │
└──────────┬──────────┘
           │ Admin: declareWinner()
           ↓
      🏆 Vainqueur
```

## Rôles et Permissions

| Rôle | Permissions |
|------|-------------|
| **DEFAULT_ADMIN** | • Ajouter/retirer des admins<br>• Toutes les permissions ADMIN |
| **ADMIN** | • Ajouter des candidats<br>• Changer le workflow<br>• Déclarer le vainqueur<br>• Ajouter/retirer des founders<br>• Retirer des fonds |
| **FOUNDER** | • Financer les candidats |
| **Votant** | • Voter (si pas de NFT, après 1h) |

## 🚀 Installation et Configuration

### Prérequis

- [Foundry](https://getfoundry.sh/) installé
- Un wallet avec des ETH Sepolia (faucet: https://sepoliafaucet.com/)
- Une clé API Alchemy ou Infura
- Une clé API Etherscan (optionnel, pour la vérification)

### Installation

```bash
# Cloner le repository
git clone <votre-repo-url>
cd voting-system-final

# Installer les dépendances Foundry
forge install OpenZeppelin/openzeppelin-contracts --no-commit

# Copier le fichier d'environnement
cp .env.example .env
```

### Configuration

Éditez le fichier `.env` avec vos informations:

```bash
PRIVATE_KEY=votre_clé_privée_sans_0x
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/VOTRE_CLE_API
ETHERSCAN_API_KEY=votre_clé_etherscan
```

⚠️ **IMPORTANT**: Ne JAMAIS committer votre fichier `.env` !

## Tests

### Lancer tous les tests

```bash
forge test
```

### Tests avec verbosité

```bash
# Afficher les détails
forge test -vv

# Afficher les traces complètes
forge test -vvvv
```

### Tests avec coverage

```bash
forge coverage
```

### Lancer un test spécifique

```bash
forge test --match-test test_CompleteWorkflowScenario -vvv
```

### Résultats attendus

Tous les tests devraient passer (✅):
- Tests de workflow: ~10 tests
- Tests d'enregistrement: ~7 tests
- Tests de financement: ~8 tests
- Tests de vote: ~12 tests
- Tests du vainqueur: ~6 tests
- Tests des rôles: ~6 tests
- Tests du NFT: ~2 tests
- Tests de retrait: ~3 tests
- Test d'intégration complet: 1 test

**Total: 50+ tests unitaires**

## Déploiement

### Déploiement sur Sepolia

```bash
# Charger les variables d'environnement
source .env

# Déployer les contrats
forge script script/DeployVotingSystem.s.sol:DeployVotingSystem \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify \
  -vvvv
```

### Vérification manuelle sur Etherscan

Si la vérification automatique échoue:

```bash
# VoteNFT
forge verify-contract \
  <ADRESSE_VOTENFT> \
  src/VoteNFT.sol:VoteNFT \
  --chain sepolia \
  --watch

# VotingSystem
forge verify-contract \
  <ADRESSE_VOTINGSYSTEM> \
  src/VotingSystem.sol:VotingSystem \
  --constructor-args $(cast abi-encode "constructor(address)" <ADRESSE_VOTENFT>) \
  --chain sepolia \
  --watch
```

## Transactions sur Sepolia

### Déploiement

> **Note**: Remplacez ces URLs par vos vraies transactions après déploiement

| Contrat | Adresse | Transaction |
|---------|---------|-------------|
| VoteNFT | `0x...` | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| VotingSystem | `0x...` | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Ownership Transfer | - | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |

### Exemple d'utilisation

| Action | Transaction |
|--------|-------------|
| Ajout de candidat "Alice" | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Ajout de candidat "Bob" | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Changement workflow → FOUND_CANDIDATES | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Financement candidat #1 (5 ETH) | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Changement workflow → VOTE | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Vote pour candidat #1 | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Changement workflow → COMPLETED | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |
| Déclaration du vainqueur | [Voir sur Etherscan](https://sepolia.etherscan.io/tx/0x...) |

## Utilisation

### Scénario complet

```solidity
// 1. Le déployeur est automatiquement ADMIN

// 2. Ajouter des founders
votingSystem.addFounder(founderAddress);

// 3. Enregistrer des candidats (REGISTER_CANDIDATES)
votingSystem.addCandidate("Alice");
votingSystem.addCandidate("Bob");
votingSystem.addCandidate("Charlie");

// 4. Passer à FOUND_CANDIDATES
votingSystem.changeWorkflowStatus(WorkflowStatus.FOUND_CANDIDATES);

// 5. Les founders financent les candidats
votingSystem.fundCandidate{value: 5 ether}(1); // Alice

// 6. Passer à VOTE
votingSystem.changeWorkflowStatus(WorkflowStatus.VOTE);

// 7. Attendre 1 heure puis les gens votent
// (après 1 heure)
votingSystem.vote(1); // Vote pour Alice
// Chaque votant reçoit un NFT automatiquement

// 8. Passer à COMPLETED
votingSystem.changeWorkflowStatus(WorkflowStatus.COMPLETED);

// 9. Déclarer le vainqueur
uint winnerId = votingSystem.declareWinner();
(uint id, string memory name, uint voteCount) = votingSystem.getWinner();
// Alice est la gagnante !
```

### Fonctions principales

#### Pour les Admins

```solidity
// Ajouter un candidat
addCandidate(string memory _name)

// Changer le workflow
changeWorkflowStatus(WorkflowStatus _newStatus)

// Déclarer le vainqueur
declareWinner() returns (uint)

// Ajouter un founder
addFounder(address _account)

// Retirer des fonds
withdrawFunds(address payable _to, uint _amount)
```

#### Pour les Founders

```solidity
// Financer un candidat
fundCandidate(uint _candidateId) payable
```

#### Pour tous

```solidity
// Voter (après 1h, sans NFT)
vote(uint _candidateId)

// Lire les informations
getCandidate(uint _candidateId) returns (Candidate memory)
getAllCandidates() returns (Candidate[] memory)
getTotalVotes(uint _candidateId) returns (uint)
getWinner() returns (uint, string memory, uint)
```

## Structure du Projet

```
├── src/
│   ├── VotingSystem.sol      # Contrat principal
│   └── VoteNFT.sol           # Contrat NFT
├── test/
│   └── VotingSystem.t.sol    # Tests unitaires
├── script/
│   └── DeployVotingSystem.s.sol  # Script de déploiement
├── lib/
│   └── openzeppelin-contracts/   # Dépendances
├── foundry.toml              # Configuration Foundry
├── .env.example              # Template environnement
├── .gitignore               # Fichiers à ignorer
└── README.md                # Ce fichier
```

## Sécurité

### Mesures de sécurité implémentées

1. **Contrôle d'accès**: Utilisation d'OpenZeppelin AccessControl
2. **Workflow strict**: Chaque fonction vérifie le statut approprié
3. **NFT soulbound**: Empêche le transfert de NFT de vote
4. **Délai de vote**: Protection de 1 heure avant le début effectif du vote
5. **Vérifications multiples**: Validation des entrées utilisateur
6. **Protection contre le reentrancy**: Utilisation de patterns sécurisés
7. **Tests exhaustifs**: Coverage complète du code

## Licence

Ce projet est sous licence MIT.

## Contributeurs

- Développeur: Arthur Réant
- École: Sup de Vinci
- Date: 17 Décembre 2025

## Ressources

- [Documentation Foundry](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [Sepolia Faucet](https://sepoliafaucet.com/)

## Signaler un Bug

Pour signaler un bug, ouvrez une issue sur GitHub avec:
- Description du problème
- Étapes pour reproduire
- Comportement attendu vs comportement actuel
- Logs et captures d'écran si possible

## Support

Pour toute question:
1. Vérifiez la documentation
2. Consultez les tests pour des exemples
3. Ouvrez une issue sur GitHub

---
