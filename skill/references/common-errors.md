# Common Token Launch Errors

## Mint Creation Errors

### `Error: Account data too small`

**Cause**: `getMintLen()` didn't include all extensions, so the account was created too small.
**Fix**:

```typescript
// List ALL extensions you'll use in getMintLen
const mintLen = getMintLen([
  ExtensionType.TransferFeeConfig,
  ExtensionType.MintCloseAuthority,
  // add every extension here
]);
```

### `Error: Invalid program id`

**Cause**: Mixing Token Program and Token-2022 Program instructions.
**Fix**: Use `TOKEN_2022_PROGRAM_ID` consistently. All instructions for Token-2022 mints must use the Token-2022 program:

```typescript
import { TOKEN_2022_PROGRAM_ID } from "@solana/spl-token";
// Always pass programId: TOKEN_2022_PROGRAM_ID to spl-token functions
```

### `Error: 0x1 (insufficient funds)`

**Cause**: Rent calculation was wrong — account needs more SOL.
**Fix**:

```typescript
const rentExempt = await connection.getMinimumBalanceForRentExemption(mintLen);
// Make sure your createAccount instruction passes exactly this amount
```

---

## Metadata Errors

### `Error: Account not found` when fetching metadata

**Cause**: Metadata account not created, or wrong PDA derivation.
**Fix**: Verify metadata PDA:

```typescript
import { findMetadataPda } from "@metaplex-foundation/mpl-token-metadata";
const [metadataPda] = findMetadataPda(umi, { mint: publicKey(mintAddress) });
// Check that this account exists on-chain before fetching
```

### `Error: URI too long`

**Cause**: Metadata URI exceeds 200 characters.
**Fix**: Use a URL shortener or shorten your Arweave path. Arweave TX IDs are 43 chars, which is fine.

### Metadata shows stale data in wallets

**Cause**: Wallets cache metadata aggressively.
**Fix**: You can't force cache invalidation. Use `isMutable: true` when creating and update via `updateV1`. For fresh tokens, wait ~5 minutes for propagation.

---

## Liquidity / Pool Errors

### Pool creation fails with `Error: Tick array not found` (Raydium CLMM)

**Cause**: Concentrated liquidity pools need tick arrays initialized first.
**Fix**:

```typescript
// For Raydium CLMM, use the createPool function which handles this automatically
// Or manually initialize the tick arrays for your price range first
await raydium.clmm.initTickArrays({ poolId, tickArrayStartIndexes });
```

### `Error: Invalid pool state` on Meteora

**Cause**: Pool creation parameters are outside accepted ranges (e.g. zero initial liquidity).
**Fix**: Always provide non-zero amounts for both tokens. Minimum is typically 1 lamport worth but use reasonable amounts (>$100 USDC value).

### Token not showing on Jupiter after pool creation

**Cause**: Jupiter takes time to index new pools (up to 24 hours). Also requires minimum liquidity.
**Fix**:

- Wait 24 hours after pool creation
- Ensure liquidity > $500 equivalent
- Submit to Jupiter's token list for verified listing: https://github.com/jup-ag/token-list

---

## Squads / Multisig Errors

### `Error: NotEnoughSigners`

**Cause**: Transaction executed before threshold approvals.
**Fix**: Verify approval count before executing:

```typescript
const proposal = await multisig.accounts.Proposal.fromAccountAddress(
  connection,
  proposalPda,
);
console.log(
  "Approved by:",
  proposal.approved.length,
  "of",
  threshold,
  "required",
);
```

### `Error: TransactionNotReady`

**Cause**: TimeLock period hasn't elapsed after approval.
**Fix**: Check when timelock expires:

```typescript
const txAccount = await multisig.accounts.VaultTransaction.fromAccountAddress(
  connection,
  transactionPda,
);
const unlockAt = Number(txAccount.createdAt) + timeLockSeconds;
console.log("Executable at:", new Date(unlockAt * 1000).toISOString());
```

### `Error: InvalidAccount` when setting mint authority to Squads vault

**Cause**: Wrong vault PDA used.
**Fix**:

```typescript
// Always derive vault PDA this way
const [vaultPda] = multisig.getVaultPda({
  multisigPda,
  index: 0, // index 0 is the default vault
});
```

---

## Vesting Errors

### Claim returns nothing even after cliff

**Cause**: `start_ts` was set incorrectly (later than cliff or in the future).
**Fix**: Debug by checking timestamps:

```typescript
const grant = await program.account.vestingGrant.fetch(grantPDA);
const now = Math.floor(Date.now() / 1000);
console.log("Now:", now);
console.log(
  "Cliff:",
  grant.cliffTs.toNumber(),
  "(passed:",
  now > grant.cliffTs.toNumber(),
  ")",
);
console.log("Start:", grant.startTs.toNumber());
console.log("End:", grant.endTs.toNumber());
console.log("Total:", grant.totalAmount.toString());
console.log("Claimed:", grant.claimedAmount.toString());
```

### `Error: Integer overflow` in vesting calculation

**Cause**: `total_amount * elapsed` overflows u64 before dividing.
**Fix** (Rust):

```rust
// Use checked_mul and intermediate cast
let vested = (grant.total_amount as u128)
    .checked_mul(elapsed as u128)
    .unwrap()
    .checked_div(total_duration as u128)
    .unwrap() as u64;
```

---

## Airdrop Errors

### `Error: Merkle proof invalid`

**Cause**: Leaf was hashed differently in the tree vs. the claim transaction.
**Fix**: Make sure leaf hashing is byte-for-byte identical between tree construction and on-chain verification. Double-check endianness (use `le` for little-endian consistently).

### Airdrop transaction too large

**Cause**: Too many recipients per transaction.
**Fix**: Limit to 5-10 recipients per transaction for direct transfers. For Merkle, each claim is one transaction (no batching needed).

### Compressed token recipients can't see balance

**Cause**: Wallet hasn't updated to support compressed tokens yet.
**Fix**: Direct users to Phantom or Backpack (both support compressed token display). Helius RPC is required to query compressed balances:

```typescript
const balances =
  await connection.getCompressedTokenBalancesByOwner(ownerAddress);
```

---

## General RPC Errors

### `Error: 429 Too Many Requests`

**Fix**: Use a dedicated RPC node during launch:

```typescript
// Use Helius or Triton for launch-day traffic
const connection = new Connection(
  "https://mainnet.helius-rpc.com/?api-key=YOUR_KEY",
  {
    commitment: "confirmed",
    confirmTransactionInitialTimeout: 60000,
  },
);
```

### `Error: Transaction simulation failed: BlockhashNotFound`

**Fix**: Fetch blockhash immediately before sending, not minutes before:

```typescript
// Bad: fetch blockhash at top of script, send later
// Good: fetch blockhash right before sending
const { blockhash, lastValidBlockHeight } =
  await connection.getLatestBlockhash();
// send transaction within 30 seconds
```
