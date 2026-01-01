// test/YieldDistributionMerkle.t.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/YieldDistribution.sol";
import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

contract YieldDistributionMerkleTest is Test {
    YieldDistribution public yd;
    address public issuer = address(0xBEEF);
    address public alice  = address(0xA11CE);
    address public bob    = address(0xB0B);

    uint256 public batchId;

    function setUp() public {
        yd = new YieldDistribution(issuer);

        // Buat Merkle tree kecil secara manual:
        // leaves:
        //  leafAlice = keccak256(abi.encodePacked(alice, 100))
        //  leafBob   = keccak256(abi.encodePacked(bob,   200))
        bytes32 leafAlice = keccak256(abi.encodePacked(alice, uint256(100)));
        bytes32 leafBob   = keccak256(abi.encodePacked(bob,   uint256(200)));

        // root = keccak256(sorted(leafAlice, leafBob))
        bytes32 root = _hashPair(leafAlice, leafBob);

        // submitYieldProof oleh issuer
        vm.prank(issuer);
        yd.submitYieldProof(300, root); // totalYield 100+200, root dari tree 2-leaf

        batchId = 0; // batch pertama
    }

    function _hashPair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b
            ? keccak256(abi.encodePacked(a, b))
            : keccak256(abi.encodePacked(b, a));
    }

    function testClaimYieldValidProof() public {
        // leafAlice + proof[0] = [leafBob]
        bytes32 leafAlice = keccak256(abi.encodePacked(alice, uint256(100)));
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = keccak256(abi.encodePacked(bob, uint256(200))); // leafBob

        // Pastikan proof ini memang valid untuk root batchId
        ( , bytes32 root, ) = yd.yieldProofs(batchId);
        assertTrue(MerkleProof.verify(proof, root, leafAlice));

        // Klaim sebagai Alice
        vm.prank(alice);
        yd.claimYield(batchId, 100, proof);

        // Cek mapping claimed
        assertTrue(yd.claimed(batchId, alice));
    }

    function testClaimYieldInvalidProof() public {
        // Gunakan amount salah (1000) sehingga leaf beda
        bytes32[] memory fakeProof = new bytes32[](1);
        fakeProof[0] = bytes32(uint256(0xDEAD));

        vm.prank(alice);
        vm.expectRevert(bytes("invalid proof"));
        yd.claimYield(batchId, 1000, fakeProof);
    }

    function testClaimYieldDoubleClaimBlocked() public {
        // Klaim pertama (valid)
        bytes32 leafAlice = keccak256(abi.encodePacked(alice, uint256(100)));
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = keccak256(abi.encodePacked(bob, uint256(200)));

        vm.startPrank(alice);
        yd.claimYield(batchId, 100, proof);

        // Klaim kedua harus gagal
        vm.expectRevert(bytes("already claimed"));
        yd.claimYield(batchId, 100, proof);
        vm.stopPrank();
    }
}
