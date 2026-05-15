// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {CommitLog} from "../src/CommitLog.sol";
import {CommitLottery} from "../src/CommitLottery.sol";

contract CommitLotteryTest is Test {
    CommitLog internal log_;
    CommitLottery internal lottery;

    function setUp() public {
        log_ = new CommitLog();
        lottery = new CommitLottery(log_, 50);
    }

    function test_PlayRecordsDecisionAndMatchesRoll() public {
        string memory id = "tx-1";
        bytes32 salt = keccak256("salt");

        vm.prevrandao(bytes32(uint256(12345)));
        lottery.play(id, salt);

        CommitLog.Decision d = log_.getDecision(id);
        assertTrue(d == CommitLog.Decision.COMMIT || d == CommitLog.Decision.ABORT);

        uint256 roll = uint256(
            keccak256(
                abi.encodePacked(
                    salt,
                    id,
                    address(this),
                    bytes32(uint256(12345)),
                    block.timestamp,
                    address(lottery)
                )
            )
        );
        bool win = (roll % 100) < 50;
        CommitLog.Decision expected = win ? CommitLog.Decision.COMMIT : CommitLog.Decision.ABORT;
        assertEq(uint256(d), uint256(expected));
    }

    function test_RevertWhenAlreadyPlayed() public {
        string memory id = "tx-dup";
        lottery.play(id, bytes32(0));
        vm.expectRevert(CommitLottery.AlreadyPlayed.selector);
        lottery.play(id, bytes32(uint256(1)));
    }

    function test_RevertInvalidWinChance() public {
        vm.expectRevert(CommitLottery.InvalidWinChance.selector);
        new CommitLottery(log_, 0);
        vm.expectRevert(CommitLottery.InvalidWinChance.selector);
        new CommitLottery(log_, 101);
    }

    function test_AlwaysCommitWhenWinChance100() public {
        CommitLottery sure = new CommitLottery(log_, 100);
        sure.play("sure-1", bytes32("a"));
        assertEq(uint256(log_.getDecision("sure-1")), uint256(CommitLog.Decision.COMMIT));
    }

    function test_AlwaysAbortWhenWinChance1() public {
        CommitLog l = new CommitLog();
        CommitLottery edge = new CommitLottery(l, 1);
        // roll % 100 < 1  =>  only when roll % 100 == 0
        for (uint256 i = 0; i < 200; i++) {
            string memory id = string.concat("id-", vm.toString(i));
            vm.prevrandao(bytes32(i));
            edge.play(id, bytes32(0));
            CommitLog.Decision d = l.getDecision(id);
            uint256 roll = uint256(
                keccak256(
                    abi.encodePacked(bytes32(0), id, address(this), bytes32(i), block.timestamp, address(edge))
                )
            );
            if (roll % 100 == 0) {
                assertEq(uint256(d), uint256(CommitLog.Decision.COMMIT));
            } else {
                assertEq(uint256(d), uint256(CommitLog.Decision.ABORT));
            }
        }
    }
}
