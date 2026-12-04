# BscScan source verification — AgentTips

Run AFTER the mainnet deploy (contract address known).

## Compiler settings (exact — must match for verification)
- Solidity: **0.8.38** (solc 0.8.38, as compiled by Foundry 1.9.0)
- Optimizer: **enabled, 200 runs** (Foundry default)
- EVM version: default (Cancun)
- No constructor arguments. No libraries. Single file, no imports beyond
  the two interfaces defined inside `AgentTips.sol` itself.

## Option A — one command (needs a free BscScan API key)
1. Create a free API key at https://bscscan.com/myapikey (no payment).
2. Run, replacing `<ADDRESS>` and `<KEY>`:
```
forge verify-contract <ADDRESS> src/AgentTips.sol:AgentTips \
  --chain-id 56 --etherscan-api-key <KEY> --compiler-version 0.8.38
```
Or in one step at deploy time, add to the deploy command:
```
--verify --etherscan-api-key <KEY>
```

## Option B — manual (no key needed)
1. Open https://bscscan.com/address/<ADDRESS> → Contract tab → "Verify and Publish".
2. Compiler Type: Solidity (Single file), version 0.8.38, optimization Yes (200 runs).
3. Paste the flattened source from `verify/AgentTips.flattened.sol` (105 lines,
   self-contained — no imports).
4. Constructor arguments: none. License: MIT.

## After verification
- Confirm the "Contract Source Code (Solidity)" tab shows the source and the
  green "verified" check.
- Fill the contract address into README.md, frontend/index.html
  (`CONTRACT_ADDRESS` + `DEPLOY_BLOCK`), and DEPLOY_PREVIEW.md.
