// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/CommitLog.sol";
import "../src/CommitLottery.sol";

contract DeployCommitLottery is Script {
    uint8 internal constant WIN_CHANCE_PERCENT = 50;

    function run() external returns (CommitLog, CommitLottery) {
        vm.startBroadcast();

        CommitLog commitLog = new CommitLog();
        CommitLottery lottery = new CommitLottery(commitLog, WIN_CHANCE_PERCENT);

        vm.stopBroadcast();

        return (commitLog, lottery);
    }
}
