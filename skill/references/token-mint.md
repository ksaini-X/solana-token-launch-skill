# Token Mint Creation

## SPL Token vs Token-2022 — Choose First

| Factor                 | SPL Token (legacy)  | Token-2022                               |
| ---------------------- | ------------------- | ---------------------------------------- |
| Transfer fees          | ❌                  | ✅                                       |
| Permanent delegate     | ❌                  | ✅                                       |
| Interest-bearing       | ❌                  | ✅                                       |
| Confidential transfers | ❌                  | ✅                                       |
| Non-transferable       | ❌                  | ✅                                       |
| Wallet support         | Universal           | Growing (Phantom, Backpack, Solflare ✅) |
| Use if                 | Simple meme/utility | Protocol token with advanced mechanics   |

**Default to Token-2022** for new protocol tokens in 2026. Wallet support is now broad enough.

---

## Creating a Token-2022 Mint (TypeScript / @solana/kit)

```typescript
import {
  createSolanaClient,
  generateKeyPairSigner,
  lamports,
} from "@solana/kit";
import {
  TOKEN_2022_PROGRAM_ADDRESS,
  getMintSize,
  getInitializeMintInstruction,
  ExtensionType,
  getMintLen,
} from "@solana/spl-token";

const client = createSolanaClient({ urlOrMoniker: "mainnet-beta" });
const { rpc, sendAndConfirmTransaction } = client;

// Generate mint keypair — save this securely
const mint = await generateKeyPairSigner();

// Decimals: 6 (USDC-style) or 9 (SOL-style) are standard
// For meme tokens: 6 decimals, large supply
// For governance tokens: 0 decimals (whole token voting)
const DECIMALS = 6;

// Compute space for mint account (no extensions = base size)
const mintSpace = getMintLen([]); // add ExtensionType.* here for extensions

const rentExempt = await rpc
  .getMinimumBalanceForRentExemption(BigInt(mintSpace))
  .send();

// Build + send
const { value: latestBlockhash } = await rpc.getLatestBlockhash().send();

await sendAndConfirmTransaction({
  transaction: {
    instructions: [
      // 1. Create the account
      SystemProgram.createAccount({
        fromPubkey: payer.address,
        newAccountPubkey: mint.address,
        lamports: rentExempt,
        space: mintSpace,
        programAddress: TOKEN_2022_PROGRAM_ADDRESS,
      }),
      // 2. Initialize the mint
      getInitializeMintInstruction({
        mint: mint.address,
        decimals: DECIMALS,
        mintAuthority: mintAuthority.address,
        freezeAuthority: null, // null = permanently disabled (recommended for decentralized tokens)
      }),
    ],
    ...latestBlockhash,
  },
  signers: [payer, mint],
});

console.log("Mint:", mint.address);
```

---

## Authority Design — Critical Decisions

### Mint Authority

Controls who can mint new tokens.

```typescript
// Option A: Keep mint authority (inflationary model / staged release)
mintAuthority: teamMultisig.address; // use Squads v4 — NEVER a hot wallet

// Option B: Disable forever (fixed supply — most protocol tokens)
// After initial mint, call:
import { setAuthority, AuthorityType } from "@solana/spl-token";
await setAuthority(
  connection,
  payer,
  mint,
  currentAuthority,
  AuthorityType.MintTokens,
  null, // null = permanently revoke
);
```

### Freeze Authority

Controls whether accounts holding this token can be frozen.

```typescript
// For fully permissionless tokens — set to null at mint creation
freezeAuthority: null;

// For regulated / compliance tokens — keep, use multisig
freezeAuthority: complianceMultisig.address;
```

**Common mistake**: Forgetting to revoke mint authority before announcing "fixed supply". Auditors and community always check this on-chain.

---

## Rapid Launch Pattern (Meme / Community Tokens)

For speed — mint, metadata, and initial distribution in one transaction bundle:

```typescript
// 1. Generate mint keypair offline — back it up
// 2. Create mint with revoked authorities from genesis (no post-launch steps to forget)
// 3. Upload metadata to Arweave/IPFS first, get URI
// 4. Initialize Metaplex metadata in same tx bundle
// 5. Mint total supply to your wallet
// 6. Send to LP immediately (see references/liquidity.md)

// Authority checklist for meme tokens:
// ✅ mintAuthority = null (revoked)
// ✅ freezeAuthority = null (revoked)
// ✅ updateAuthority = null (revoked) — or keep for metadata updates
```

---

## Supply Design Patterns

| Model               | Supply             | Decimals | Notes                         |
| ------------------- | ------------------ | -------- | ----------------------------- |
| Meme token          | 1,000,000,000 (1B) | 6        | Standard pump.fun style       |
| Governance token    | 100,000,000 (100M) | 6        | Reserve 20%+ for DAO treasury |
| Stablecoin          | Elastic            | 6        | Match USDC decimals           |
| Points/XP           | Elastic            | 0        | Non-transferable extension    |
| NFT collection pass | 1 per mint         | 0        | Non-fungible via Token-2022   |

---

## Anchor Program: Controlled Mint (when you need on-chain logic)

Use this when minting is gated by conditions (whitelist, vesting schedule, staking):

```rust
use anchor_lang::prelude::*;
use anchor_spl::token_interface::{Mint, TokenInterface, MintTo, mint_to};

#[program]
pub mod controlled_mint {
    use super::*;

    pub fn mint_tokens(ctx: Context<MintTokens>, amount: u64) -> Result<()> {
        // Add your gating logic here:
        // - check whitelist
        // - check vesting schedule
        // - check staking requirements
        require!(
            ctx.accounts.config.is_minting_enabled,
            ErrorCode::MintingDisabled
        );

        mint_to(
            CpiContext::new_with_signer(
                ctx.accounts.token_program.to_account_info(),
                MintTo {
                    mint: ctx.accounts.mint.to_account_info(),
                    to: ctx.accounts.destination.to_account_info(),
                    authority: ctx.accounts.mint_authority_pda.to_account_info(),
                },
                &[&[b"mint-authority", &[ctx.bumps.mint_authority_pda]]],
            ),
            amount,
        )?;
        Ok(())
    }
}

#[derive(Accounts)]
pub struct MintTokens<'info> {
    #[account(mut)]
    pub mint: InterfaceAccount<'info, Mint>,
    /// CHECK: PDA that is the mint authority
    #[account(seeds = [b"mint-authority"], bump)]
    pub mint_authority_pda: UncheckedAccount<'info>,
    #[account(seeds = [b"config"], bump)]
    pub config: Account<'info, MintConfig>,
    // ... destination ATA, payer, token_program
    pub token_program: Interface<'info, TokenInterface>,
}
```

**Why PDA as mint authority**: The program controls minting, not a wallet. Decentralized from day one.

---

## Testing Mint Creation (LiteSVM)

```typescript
import { LiteSVM } from "litesvm";
import { PublicKey } from "@solana/web3.js";

const svm = new LiteSVM();

it("creates mint with correct authorities", async () => {
  // ... create mint
  const mintInfo = await getMint(
    svm.toConnection(),
    mint.publicKey,
    "confirmed",
    TOKEN_2022_PROGRAM_ID,
  );

  expect(mintInfo.decimals).toBe(6);
  expect(mintInfo.mintAuthority).toBeNull(); // must be revoked for fixed supply
  expect(mintInfo.freezeAuthority).toBeNull(); // must be null for permissionless
  expect(mintInfo.supply).toBe(BigInt(1_000_000_000_000_000)); // 1B * 10^6
});
```
