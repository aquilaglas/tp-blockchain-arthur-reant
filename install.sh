#!/bin/bash

echo "======================================"
echo "Installation des dépendances Foundry"
echo "======================================"

# Vérifier si forge est installé
if ! command -v forge &> /dev/null; then
    echo "❌ Foundry n'est pas installé !"
    echo "Installez-le avec: curl -L https://foundry.paradigm.xyz/foundry.sh | bash"
    echo "Puis: foundryup"
    exit 1
else
    echo "✅ Foundry est installé"
    forge --version
fi

echo ""
echo "📦 Installation d'OpenZeppelin Contracts..."

# Créer le dossier lib s'il n'existe pas
mkdir -p lib

# Installer OpenZeppelin
if [ -d "lib/openzeppelin-contracts" ]; then
    echo "✅ OpenZeppelin déjà installé"
else
    forge install OpenZeppelin/openzeppelin-contracts
    echo "✅ OpenZeppelin installé"
fi

echo ""
echo "📦 Installation de forge-std..."

# Installer forge-std
if [ -d "lib/forge-std" ]; then
    echo "✅ forge-std déjà installé"
else
    forge install foundry-rs/forge-std
    echo "✅ forge-std installé"
fi

echo ""
echo "======================================"
echo "✅ Installation terminée !"
echo "======================================"
echo ""
echo "Prochaines étapes:"
echo "1. Lancez 'forge build' pour compiler"
echo "2. Lancez 'forge test' pour tester"
echo ""
