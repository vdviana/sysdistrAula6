# lab-2pc-foundry

Two-phase commit (2PC) lab on Ethereum Sepolia using Foundry. On-chain decisions live in **CommitLog**; **CommitLottery** is a demo that randomly records COMMIT or ABORT into the same log.

## Contracts (`src/`)

| Contract | Role |
|----------|------|
| **CommitLog** | Ledger: `recordDecision(transactionId, decision)`, `getDecision(transactionId)`. Enum: `0` UNKNOWN, `1` COMMIT, `2` ABORT. |
| **CommitLottery** | `play(transactionId, clientSalt)` — one play per id; outcome written via `CommitLog`. |

`coordinator.js` must point at **CommitLog** only (not CommitLottery).

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) — `forge`, `cast`, `anvil`
- Sepolia ETH on the deployer wallet
- Repo-root `.env`:

```env
SEPOLIA_RPC_URL=https://...
PRIVATE_KEY=0x...
COMMIT_LOG_ADDRESS=0x...        # first address after deploy
COMMIT_LOTTERY_ADDRESS=0x...    # optional, second address
```

`foundry.toml` exposes `--rpc-url sepolia` via `${SEPOLIA_RPC_URL}`.

## Build & test

```shell
forge build
forge test
forge fmt
```

Tests: `test/CommitLottery.t.sol`.

## Deploy

`script/DeployCommitLottery.s.sol` (`DeployCommitLottery`) deploys **CommitLog**, then **CommitLottery** with `WIN_CHANCE_PERCENT = 50`.

**PowerShell (loads `.env`):**

```powershell
.\scripts\deploy-commit-lottery-sepolia.ps1
```

**Forge — PowerShell:**

```powershell
forge script script/DeployCommitLottery.s.sol:DeployCommitLottery `
  --rpc-url $env:SEPOLIA_RPC_URL `
  --private-key $env:PRIVATE_KEY `
  --broadcast
```

**Forge — bash:**

```shell
forge script script/DeployCommitLottery.s.sol:DeployCommitLottery \
  --rpc-url "$SEPOLIA_RPC_URL" \
  --private-key "$PRIVATE_KEY" \
  --broadcast
```

After `--broadcast`, set `.env` from script output or `broadcast/DeployCommitLottery.s.sol/11155111/run-latest.json`:

1. **CommitLog** → `COMMIT_LOG_ADDRESS`
2. **CommitLottery** → `COMMIT_LOTTERY_ADDRESS` (optional)

Dry run (no txs):

```shell
forge script script/DeployCommitLottery.s.sol:DeployCommitLottery --rpc-url sepolia
```

CommitLog only: `script/DeployCommitLog.s.sol:DeployCommitLog`.

## Cast

**Read decision** (`0` unknown, `1` commit, `2` abort):

```shell
cast call $COMMIT_LOG_ADDRESS "getDecision(string)(uint8)" "tx-1778372293373" --rpc-url sepolia
```

```powershell
.\scripts\cast-get-decision.ps1 "tx-1778372293373"
```

**Record decision** (coordinator; `1` = COMMIT, `2` = ABORT):

```shell
cast send $COMMIT_LOG_ADDRESS "recordDecision(string,uint8)" "tx-manual-1" 1 \
  --rpc-url sepolia --private-key $PRIVATE_KEY
```

**Play lottery** (new `transactionId` each time):

```shell
cast send $COMMIT_LOTTERY_ADDRESS "play(string,bytes32)" "lottery-1" \
  $(cast keccak "my-salt-123") --rpc-url sepolia --private-key $PRIVATE_KEY
```

**Inspect lottery:**

```shell
cast call $COMMIT_LOTTERY_ADDRESS "log_()(address)" --rpc-url sepolia
cast call $COMMIT_LOTTERY_ADDRESS "winChancePercent()(uint8)" --rpc-url sepolia
```

## Local 2PC (Node)

```shell
npm install
node bankA.js
node bankB.js
node coordinator.js
```

Requires `COMMIT_LOG_ADDRESS` in `.env`.

## Foundry

| Tool | Use |
|------|-----|
| **forge** | build, test, scripts |
| **cast** | calls and sends |
| **anvil** | local chain |

https://book.getfoundry.sh/
