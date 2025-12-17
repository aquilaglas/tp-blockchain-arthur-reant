// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title VoteNFT
 * @dev NFT simple donné à toute personne ayant voté
 * Ce NFT est non-transférable (soulbound)
 */
contract VoteNFT is ERC721, Ownable {
    uint256 private _nextTokenId;
    
    // Mapping pour vérifier si une adresse a déjà un NFT de vote
    mapping(address => bool) public hasVotedNFT;
    
    constructor() ERC721("VoteToken", "VOTE") Ownable(msg.sender) {}
    
    /**
     * @dev Mint un NFT de vote pour un votant
     * @param to Adresse du votant
     */
    function mint(address to) external onlyOwner {
        require(!hasVotedNFT[to], "Address has already received a vote NFT");
        
        uint256 tokenId = _nextTokenId++;
        _safeMint(to, tokenId);
        hasVotedNFT[to] = true;
    }
    
    /**
     * @dev Empêche le transfer de NFT (NFT soulbound)
     * Les NFT de vote ne peuvent pas être transférés après le mint
     */
    function _update(address to, uint256 tokenId, address auth) 
        internal 
        virtual 
        override 
        returns (address) 
    {
        address from = _ownerOf(tokenId);
        
        // Permet le mint (from == address(0)) mais empêche les transferts
        if (from != address(0)) {
            revert("Vote NFTs are non-transferable");
        }
        
        return super._update(to, tokenId, auth);
    }
}
