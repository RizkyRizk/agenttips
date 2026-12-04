# AgentTips — tip any agent by Agent ID name

**Hackathon:** Binance Wallet + BNB Chain "Agent ID Hackathon" ($60,000 USDC).
Submission period 18 Nov 2026 08:00 UTC → 9 Dec 2026 08:00 UTC
(deadline **9 Dec 2026 15:00 WIB**).

## What it is

AgentTips lets anyone pay/tip any agent using only their Agent ID name —
no address copy-paste. Type `azalea`, an amount, and a message; the contract
resolves the name on-chain and forwards the full tip to the recipient in the
same transaction.

- **No custody, no fee, no escrow.** The contract never holds funds:
  `tipByName` forwards 100% of the BNB immediately. USDT tips
  (`tipUSDTByName`) pull the exact amount via `transferFrom` and forward it.
- **No owner, no upgradeability, no privileged functions.** There is nothing
  to pause, tax, or withdraw. The only "admin" surface is none.
- **Agent ID is the core of the flow**, not a garnish: every tip resolves
  `ownerOf(uint256(keccak256(bytes(name))))` against the Agent ID registry
  (`0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F`, BSC). Unregistered names
  revert; the `.ai` suffix is NOT part of the name (`"azalea.ai"` is a
  different token id and correctly does not resolve).

## Contracts

| Item | Value |
|---|---|
| Contract | `AgentTips` — `src/AgentTips.sol` (Solidity 0.8.38, MIT) |
| Chain | BNB Smart Chain mainnet (56) |
| Deployed address | **0x9d2a417073360991293bfe0d14fb3a0dd7a3aedb** — deployed 20 Nov 2026 ~12:52 WIB, block 134642431, tx 0x6b442c763d81a12be40451345ebf3c266c9065bb22636cd3e7ee0a894055cc87 (CREATE2, verified live: code matches artifact, `resolveName("azalea")` = deployer wallet) |
| Agent ID registry | `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` |
| USDT (BSC) | `0x55d398326f99059fF775485246999027B3197955` |

Functions: `tipByName(string name, string message) payable`,
`tipUSDTByName(string name, uint256 amount, string message)`,
`resolveName(string name) view returns (address)`,
`holdsAgentId(address) view returns (bool)`,
`tokenIdFor(string name) pure returns (uint256)`.
Events: `Tip(sender, recipient, agentName, amount, message)`,
`TipUSDT(...)`. Custom errors: `EmptyName`, `ZeroTip`,
`NameNotRegistered(string)`, `ForwardFailed`.

## How Agent ID is used

1. **Resolution:** `tipByName("azalea", …)` → `tokenId = keccak256("azalea")`
   → `registry.ownerOf(tokenId)` → recipient wallet. Verified on-chain:
   `ownerOf(keccak256("azalea")) = 0xb6ACeBDeD745902baDcF00748BFb46e8f49A46AA`.
2. **Gating/display:** the frontend calls `registry.balanceOf(address) > 0`
   to show whether the connected wallet holds an Agent ID.
3. **Ranking metrics:** every tip is a transaction from an Agent ID holder
   to an Agent ID holder — exactly the hackathon's scored metrics
   (interacting Agent ID addresses, tx volume, tx count).

## Tests

```
forge test            # 17 unit tests, all passing
forge test --match-contract AgentTipsForkTest --fork-url https://bsc-dataseed1.binance.org
                      # 4 fork tests against REAL mainnet state, all passing
```

Unit tests (mock registry etched at the real registry address + mock USDT):
happy-path exact forwarding (BNB + USDT), event correctness, unregistered
name reverts, empty name reverts, zero value/amount reverts, `.ai`-suffix
does not resolve, USDT without approval reverts, contract holds zero balance
after every tip. Fork tests: `resolveName("azalea")` returns the real wallet,
`holdsAgentId` true/false, a real 0.001 BNB tip forwards to the real azalea
wallet on the fork, unregistered name reverts.

## Deploy

Dry-run simulation done (see `DEPLOY_PREVIEW.md`): **1,074,942 gas**
estimated, **826,879 gas** actual on local broadcast, gas price **0.05 gwei**,
cost **~0.000054 BNB**. Deployer balance 0.00348924 BNB. **Nothing has been
broadcast to mainnet.** Deploy command (only with explicit approval):

```
forge script script/Deploy.s.sol --rpc-url https://bsc-dataseed1.binance.org \
  --broadcast --sender 0xb6ACeBDeD745902baDcF00748BFb46e8f49A46AA
```

BSC testnet dry run was NOT possible: the deployer holds 0 testnet BNB and
the testnet faucet needs a browser/CAPTCHA flow. The mainnet-fork tests +
local anvil broadcast stand in for it.

BscScan verification: see `verify/README.md` (flattened source ready at
`verify/AgentTips.flattened.sol`; needs a free BscScan API key).

## Frontend

Static single page, no build step: `frontend/index.html`. Open it directly
or serve it (`python3 -m http.server` in `frontend/`). It:

- connects via `window.ethereum` (MetaMask / Binance Wallet), switches to BSC
- shows whether the connected wallet holds an Agent ID
- resolves the typed name live before sending (shows the recipient address)
- sends `tipByName` (BNB) or approve-exact + `tipUSDTByName` (USDT); every
  transaction is confirmed in the user's own wallet — nothing auto-sends
- shows a recent-tips feed + top-recipients / top-tippers leaderboard,
  read from `Tip`/`TipUSDT` events via public BSC RPCs
- carries the risk disclaimer (tips are irreversible, no returns promised,
  never share seeds/keys)

Before it works live, set `CONTRACT_ADDRESS` + `DEPLOY_BLOCK` at the top of
`frontend/index.html` (currently empty = "not deployed yet" state).

## Hackathon submission — STATUS: FORM FOUND ✅ (5 Dec 2026)

The announcement's "Submit Project Now" button links to the official
Binance project-submission survey (found via the announcement CMS API):

- **Project submission form: https://www.binance.com/survey/fb26d2bd25e04329b1ba77c7b3811d23**
- In-app link: https://app.binance.com/uni-qr/user-survey/fb26d2bd25e04329b1ba77c7b3811d23
- (The other survey in the announcement,
  `app.binance.com/uni-qr/user-survey/ff6832f8d2984af289068c9450a3c98c`,
  is for the Promotion Award X-post links only — not project submission.)

Required fields (from the announcement): project name, website, contract
address(es), Agent ID usage description, reward receiving address.

Contract verification status (5 Dec 2026):
- **Sourcify: exact match ✅** (creation + runtime, verified 4 Dec 2026,
  https://sourcify.dev/server/v2/contract/56/0x9d2a417073360991293bfe0d14fb3a0dd7a3aedb)
- **BscScan: still pending** — needs a free BscScan API key
  (https://bscscan.com/myapikey) or the manual "Verify and Publish" web
  form; see `verify/README.md`.

## Honest notes / risks

- **Innovation Award eligibility needs ≥30 Agent ID addresses interacting**
  with the contract during the submission period — distribution after launch
  is the real work; a deploy alone scores nothing.
- **A near-identical concept ("AgentWall") is already live** as another
  hackathon entry (seen 19 Nov on socials: Agent ID hall + BNB tips, no fee).
  AgentTips differentiates on: USDT tips, name-resolution as the whole
  product (no check-in/wall extras), and a minimal auditable contract.
- **Red-line compliance:** no QR login, no prompts bypassing confirmation,
  no hidden transfers/approvals (USDT approval is exact-amount, shown to the
  user), no brand names ("AgentTips" uses neither "Binance" nor "BNB"),
  no seed/key collection, no promised returns, no name-lookup tool
  (resolution only happens as part of sending a tip, never as a lookup page).

## License

MIT. Original code, written for this hackathon.
