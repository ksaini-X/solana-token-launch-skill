# /launch-check

Run a pre-launch verification of your token's on-chain state.

## Usage

```
/launch-check <MINT_ADDRESS>
```

## What It Does

1. Reads `skill/references/launch-checklist.md`
2. Runs the pre-launch verification script against the provided mint
3. Outputs a pass/fail report for every critical item
4. Blocks launch if any 🔴 CRITICAL items fail

## Steps

1. Ask for the mint address if not provided
2. Run on devnet first, then confirm to run on mainnet
3. Check:
   - Mint authority status (revoked or multisig?)
   - Freeze authority status
   - Metadata validity and URI reachability
   - Token supply matches declared tokenomics
   - Decimals correct
4. Output formatted checklist with ✅ / ❌ / ⚠️ for each item
5. If any critical items fail, print specific fix instructions from `skill/references/common-errors.md`
6. Only print "READY TO LAUNCH" if all 🔴 items pass
