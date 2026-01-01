// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

/// @title YieldDistribution
/// @notice Menyimpan hasil perhitungan yield (dari SP1) dan memungkinkan investor klaim via Merkle proof.
contract YieldDistribution {
    address public issuer;

    struct YieldProof {
        uint256 totalYield;
        bytes32 merkleRoot;
        uint64 timestamp;
    }

    // batchId => info yield
    mapping(uint256 => YieldProof) public yieldProofs;
    uint256 public yieldBatchCount;

    // batchId => investor => sudah klaim atau belum
    mapping(uint256 => mapping(address => bool)) public claimed;

    event YieldSubmitted(address indexed issuer, uint256 indexed batchId, uint256 amount);
    event YieldClaimed(uint256 indexed batchId, address indexed claimer, uint256 amount);

    constructor(address _issuer) {
        require(_issuer != address(0), "issuer zero");
        issuer = _issuer;
    }

    /// @notice Submit hasil perhitungan yield (Day 9, tetap sama).
    function submitYieldProof(
        uint256 _totalYield,
        bytes32 _merkleRoot
    ) external {
        require(msg.sender == issuer, "not issuer");
        require(_totalYield > 0, "zero yield");

        uint256 batchId = yieldBatchCount;

        yieldProofs[batchId] = YieldProof({
            totalYield: _totalYield,
            merkleRoot: _merkleRoot,
            timestamp: uint64(block.timestamp)
        });

        yieldBatchCount = batchId + 1;

        emit YieldSubmitted(msg.sender, batchId, _totalYield);
    }

    /// @notice Klaim jatah yield untuk suatu batch menggunakan Merkle proof.
    /// @dev Leaf didefinisikan sebagai keccak256(abi.encodePacked(claimer, amount)).
    /// @param batchId batch mana yang mau diklaim
    /// @param amount jumlah yield yang diklaim (harus sama dengan di tree)
    /// @param merkleProof bukti Merkle dari off-chain.
    function claimYield(
        uint256 batchId,
        uint256 amount,
        bytes32[] calldata merkleProof
    ) external {
        YieldProof memory yp = yieldProofs[batchId];
        require(yp.merkleRoot != bytes32(0), "invalid batch");
        require(!claimed[batchId][msg.sender], "already claimed");
        require(amount > 0, "zero amount");

        // Leaf = hash dari (address, amount)
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender, amount));

        // Verifikasi proof terhadap root batch tersebut
        bool valid = MerkleProof.verify(merkleProof, yp.merkleRoot, leaf);
        require(valid, "invalid proof");

        // Tandai sudah klaim supaya tidak bisa klaim dua kali
        claimed[batchId][msg.sender] = true;

        // Di tahap ini, kamu bisa:
        // - hanya emit event (simulasi)
        // - atau transfer token di versi berikutnya
        emit YieldClaimed(batchId, msg.sender, amount);
    }
}
