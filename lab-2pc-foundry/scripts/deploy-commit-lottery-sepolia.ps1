# Deploy CommitLog + CommitLottery to Sepolia (or whatever RPC is in .env).
# Requires: forge on PATH, repo-root .env with SEPOLIA_RPC_URL and PRIVATE_KEY.

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

. (Join-Path $PSScriptRoot "Import-DotEnv.ps1")
Import-DotEnv (Join-Path $root ".env")

if (-not $env:SEPOLIA_RPC_URL) { throw "SEPOLIA_RPC_URL missing in .env" }
if (-not $env:PRIVATE_KEY) { throw "PRIVATE_KEY missing in .env" }

forge script script/DeployCommitLottery.s.sol:DeployCommitLottery `
    --rpc-url $env:SEPOLIA_RPC_URL `
    --private-key $env:PRIVATE_KEY `
    --broadcast
