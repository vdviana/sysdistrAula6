# Read CommitLog.getDecision(transactionId). Enum: 0 UNKNOWN, 1 COMMIT, 2 ABORT.
# Usage: .\scripts\cast-get-decision.ps1 "tx-1778372293373"
# Uses COMMIT_LOG_ADDRESS from .env, else CONTRACT_ADDRESS (must be CommitLog).

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $TransactionId
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

. (Join-Path $PSScriptRoot "Import-DotEnv.ps1")
Import-DotEnv (Join-Path $root ".env")

$addr = $env:COMMIT_LOG_ADDRESS
if (-not $addr) { $addr = $env:CONTRACT_ADDRESS }
if (-not $addr) { throw "Set COMMIT_LOG_ADDRESS or CONTRACT_ADDRESS in .env (CommitLog, not lottery)." }
if (-not $env:SEPOLIA_RPC_URL) { throw "SEPOLIA_RPC_URL missing in .env" }

cast call $addr "getDecision(string)(uint8)" $TransactionId --rpc-url $env:SEPOLIA_RPC_URL
