require("dotenv").config();

const net = require("net");
const { ethers } = require("ethers");

/**
 * On-chain writes go to CommitLog only.
 * Use COMMIT_LOG_ADDRESS (or legacy CONTRACT_ADDRESS) = the CommitLog deployment,
 * not the CommitLottery address — lottery has no recordDecision and will revert with empty data.
 */
const participants = [
  { name: "Banco A", host: "127.0.0.1", port: 5001 },
  { name: "Banco B", host: "127.0.0.1", port: 5002 },
];

const abi = [
  "function recordDecision(string transactionId, uint8 decision) public",
  "function getDecision(string transactionId) public view returns (uint8)",
];

const provider = new ethers.JsonRpcProvider(process.env.SEPOLIA_RPC_URL);
const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

const commitLogAddress =
  process.env.COMMIT_LOG_ADDRESS || process.env.CONTRACT_ADDRESS;

if (!commitLogAddress) {
  throw new Error(
    "Set COMMIT_LOG_ADDRESS to your CommitLog contract (from forge script output), not CommitLottery."
  );
}

const contract = new ethers.Contract(commitLogAddress, abi, wallet);

async function assertCommitLogContract() {
  const code = await provider.getCode(commitLogAddress);
  if (!code || code === "0x") {
    throw new Error(`No contract bytecode at ${commitLogAddress}`);
  }
  try {
    const d = await contract.getDecision(`__preflight__${Date.now()}`);
    if (d !== 0n) {
      throw new Error("Unexpected getDecision result; check ABI / contract.");
    }
  } catch (e) {
    const hint =
      "getDecision failed — COMMIT_LOG_ADDRESS is probably CommitLottery or another contract. " +
      "Deploy with script/DeployCommitLottery.s.sol and use the first logged address (CommitLog), not the second (CommitLottery).";
    throw new Error(`${hint}\nOriginal: ${e.message || e}`, { cause: e });
  }
}

function sendMessage(participant, message) {
  return new Promise((resolve, reject) => {
    const client = new net.Socket();

    client.connect(participant.port, participant.host, () => {
      client.write(JSON.stringify(message));
    });

    client.on("data", (data) => {
      resolve(JSON.parse(data.toString()));
      client.destroy();
    });

    client.on("error", reject);
  });
}

async function run2PC() {
  await assertCommitLogContract();

  const transactionId = `tx-${Date.now()}`;
  const amount = 50;

  console.log(`\nIniciando transação ${transactionId}`);
  console.log(`Transferência: Banco A -> Banco B | Valor: ${amount}`);

  const votes = [];

  for (const p of participants) {
    const response = await sendMessage(p, {
      type: "PREPARE",
      transactionId,
      amount,
    });

    console.log(`[Coordenador] Voto de ${p.name}: ${response.vote}`);
    votes.push(response.vote);
  }

  const decision = votes.every((v) => v === "YES") ? "COMMIT" : "ABORT";

  console.log(`[Coordenador] Decisão final: ${decision}`);

  for (const p of participants) {
    await sendMessage(p, {
      type: decision,
      transactionId,
      amount,
    });
  }

  const blockchainDecision = decision === "COMMIT" ? 1 : 2;

  console.log("[Coordenador] Registrando decisão na Sepolia...");

  let tx;
  try {
    tx = await contract.recordDecision(transactionId, blockchainDecision);
    await tx.wait();
  } catch (e) {
    if (e?.code === "CALL_EXCEPTION" && !e?.reason) {
      console.error(
        "Dica: reverso sem motivo costuma ser endereço errado (CommitLottery em vez de CommitLog) ou id já registrado."
      );
    }
    throw e;
  }

  console.log("[Coordenador] Decisão registrada na blockchain.");
  console.log("Hash da transação:", tx.hash);
}

run2PC().catch(console.error);