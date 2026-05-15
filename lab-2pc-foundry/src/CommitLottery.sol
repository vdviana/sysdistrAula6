// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CommitLog} from "./CommitLog.sol";

/// @title CommitLottery
/// @notice One-shot lottery: a random roll decides COMMIT (win) vs ABORT (loss) on the shared CommitLog.
/// @dev Randomness mixes client salt, caller, tx id, and block fields — fine for demos; not miner-resistant.
contract CommitLottery {
    CommitLog public immutable log_;
    /// @notice Chance of COMMIT, in percent (1–100). e.g. 50 => ~50% commit.
    uint8 public immutable winChancePercent;

    event Played(
        address indexed player,
        string transactionId,
        CommitLog.Decision outcome,
        bytes32 clientSalt,
        uint256 roll
    );

    error InvalidWinChance();
    error AlreadyPlayed();

    constructor(CommitLog commitLog_, uint8 winChancePercent_) {
        if (winChancePercent_ == 0 || winChancePercent_ > 100) revert InvalidWinChance();
        log_ = commitLog_;
        winChancePercent = winChancePercent_;
    }

    /// @param transactionId Unique id for this attempt (same rules as CommitLog).
    /// @param clientSalt Entropy the player contributes (e.g. random from the client).
    function play(string calldata transactionId, bytes32 clientSalt) external {
        if (log_.getDecision(transactionId) != CommitLog.Decision.UNKNOWN) revert AlreadyPlayed();

        uint256 roll = uint256(
            keccak256(
                abi.encodePacked(
                    clientSalt,
                    transactionId,
                    msg.sender,
                    block.prevrandao,
                    block.timestamp,
                    address(this)
                )
            )
        );

        bool win = (roll % 100) < uint256(winChancePercent);
        CommitLog.Decision decision =
            win ? CommitLog.Decision.COMMIT : CommitLog.Decision.ABORT;

        log_.recordDecision(transactionId, decision);

        emit Played(msg.sender, transactionId, decision, clientSalt, roll);
    }
}
