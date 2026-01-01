// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/YieldDistribution.sol";

contract YieldDistributionTest is Test {
    YieldDistribution public yd;
    address public issuer = address(0xBEEF);
    address public other  = address(0xCAFE);

    function setUp() public {
        yd = new YieldDistribution(issuer);
    }

    function testSubmitYieldProofStoresData() public {
        vm.prank(issuer);
        yd.submitYieldProof(100 ether, bytes32(uint256(0x1234)));

        // batchId pertama = 0
        (uint256 totalYield, bytes32 merkleRoot, uint64 ts) = yd.yieldProofs(0);

        assertEq(totalYield, 100 ether);
        assertEq(merkleRoot, bytes32(uint256(0x1234)));
        assertGt(ts, 0);
        assertEq(yd.yieldBatchCount(), 1);
    }

    function testSubmitYieldProofOnlyIssuer() public {
        vm.prank(other);
        vm.expectRevert(bytes("not issuer"));
        yd.submitYieldProof(100, bytes32(0));
    }

    function testSubmitYieldProofRejectZeroYield() public {
        vm.prank(issuer);
        vm.expectRevert(bytes("zero yield"));
        yd.submitYieldProof(0, bytes32(0));
    }
}
