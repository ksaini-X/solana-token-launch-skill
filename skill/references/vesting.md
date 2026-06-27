# Token Vesting & Lockups

Vesting locks tokens for team, investors, and advisors — releasing them on a schedule. On Solana, this is done either via **Streamflow** (battle-tested protocol) or a **custom Anchor program**.

## Vesting Design Patterns

| Stakeholder          | Typical Vesting                | Cliff           |
| -------------------- | ------------------------------ | --------------- |
| Core team            | 4 years linear                 | 1 year          |
| Seed investors       | 2 years linear                 | 6 months        |
| Advisors             | 1-2 years linear               | 3-6 months      |
| Public sale          | 6-12 months linear             | None or 1 month |
| Ecosystem/DAO        | 3-4 years linear               | None            |
| Liquidity incentives | 1-2 years with emissions curve | None            |

**Cliff**: No tokens unlock until this date. Then linear vesting begins.

---

## Option A: Streamflow (Recommended for Most Teams)

Streamflow is the most widely used vesting protocol on Solana. Audited, battle-tested, has a UI for recipients.

```typescript
import { BN } from "@coral-xyz/anchor";
import { ICreateStreamData, StreamflowSolana } from "@streamflow/stream";
import { Keypair } from "@solana/web3.js";

const streamflow = new StreamflowSolana.SolanaStreamClient(
  "https://api.mainnet-beta.solana.com",
);

// Example: 4-year vest, 1-year cliff, monthly unlock
const now = Math.floor(Date.now() / 1000);
const ONE_YEAR = 365 * 24 * 60 * 60;
const ONE_MONTH = 30 * 24 * 60 * 60;

const createStreamParams: ICreateStreamData = {
  recipient: "RECIPIENT_WALLET_ADDRESS",
  tokenId: "MINT_ADDRESS",
  start: now + ONE_YEAR, // cliff end = vesting start
  amount: new BN(10_000_000 * 1e6), // 10M tokens (6 decimals)
  period: ONE_MONTH, // unlock period
  cliff: now + ONE_YEAR, // same as start for cliff model
  cliffAmount: new BN(0), // 0 = no lump sum at cliff
  amountPerPeriod: new BN(208_333 * 1e6), // 10M / 48 months
  name: "Team Vesting - Alice",
  canTopup: false,
  cancelableBySender: false, // set true only if you need emergency cancel
  cancelableByRecipient: false,
  transferableBySender: false,
  transferableByRecipient: false, // true = recipient can transfer vest position
  automaticWithdrawal: false,
  withdrawalFrequency: 0,
};

const { ixs, signers } = await streamflow.create(createStreamParams, {
  sender: senderKeypair,
  isNative: false,
});
```

**Streamflow advantages:**

- Recipients can view/claim via app.streamflow.finance
- Multi-recipient batch creation
- Audited by multiple firms
- Supports Token-2022

---

## Option B: Custom Anchor Vesting Program

Use when you need custom logic (milestone-based, DAO-controlled release, etc.).

```rust
use anchor_lang::prelude::*;
use anchor_spl::token_interface::{Mint, TokenAccount, TokenInterface, TransferChecked, transfer_checked};

declare_id!("YOUR_PROGRAM_ID");

#[program]
pub mod token_vesting {
    use super::*;

    pub fn initialize_grant(
        ctx: Context<InitializeGrant>,
        total_amount: u64,
        start_ts: i64,    // Unix timestamp: vesting start (after cliff)
        end_ts: i64,      // Unix timestamp: vesting end
        cliff_ts: i64,    // Unix timestamp: cliff date
    ) -> Result<()> {
        require!(end_ts > start_ts, VestingError::InvalidSchedule);
        require!(cliff_ts >= Clock::get()?.unix_timestamp, VestingError::CliffInPast);
        require!(start_ts >= cliff_ts, VestingError::StartBeforeCliff);

        let grant = &mut ctx.accounts.grant;
        grant.beneficiary = ctx.accounts.beneficiary.key();
        grant.mint = ctx.accounts.mint.key();
        grant.vault = ctx.accounts.vault.key();
        grant.total_amount = total_amount;
        grant.claimed_amount = 0;
        grant.start_ts = start_ts;
        grant.end_ts = end_ts;
        grant.cliff_ts = cliff_ts;
        grant.bump = ctx.bumps.grant;

        // Transfer tokens into vault PDA
        transfer_checked(
            CpiContext::new(
                ctx.accounts.token_program.to_account_info(),
                TransferChecked {
                    from: ctx.accounts.grantor_token_account.to_account_info(),
                    mint: ctx.accounts.mint.to_account_info(),
                    to: ctx.accounts.vault.to_account_info(),
                    authority: ctx.accounts.grantor.to_account_info(),
                },
            ),
            total_amount,
            ctx.accounts.mint.decimals,
        )?;

        Ok(())
    }

    pub fn claim(ctx: Context<Claim>) -> Result<()> {
        let clock = Clock::get()?;
        let now = clock.unix_timestamp;
        let grant = &mut ctx.accounts.grant;

        // Cliff check
        require!(now >= grant.cliff_ts, VestingError::CliffNotReached);

        // Calculate vested amount
        let vested = if now >= grant.end_ts {
            grant.total_amount
        } else {
            let elapsed = (now - grant.start_ts) as u64;
            let total_duration = (grant.end_ts - grant.start_ts) as u64;
            grant.total_amount
                .checked_mul(elapsed)
                .unwrap()
                .checked_div(total_duration)
                .unwrap()
        };

        let claimable = vested.saturating_sub(grant.claimed_amount);
        require!(claimable > 0, VestingError::NothingToClaim);

        grant.claimed_amount += claimable;

        // Transfer from vault PDA to beneficiary
        let seeds = &[
            b"grant",
            grant.beneficiary.as_ref(),
            grant.mint.as_ref(),
            &[grant.bump],
        ];
        transfer_checked(
            CpiContext::new_with_signer(
                ctx.accounts.token_program.to_account_info(),
                TransferChecked {
                    from: ctx.accounts.vault.to_account_info(),
                    mint: ctx.accounts.mint.to_account_info(),
                    to: ctx.accounts.beneficiary_token_account.to_account_info(),
                    authority: ctx.accounts.grant.to_account_info(),
                },
                &[seeds],
            ),
            claimable,
            ctx.accounts.mint.decimals,
        )?;

        emit!(ClaimEvent {
            beneficiary: grant.beneficiary,
            amount: claimable,
            timestamp: now,
        });

        Ok(())
    }
}

#[account]
pub struct VestingGrant {
    pub beneficiary: Pubkey,   // 32
    pub mint: Pubkey,          // 32
    pub vault: Pubkey,         // 32
    pub total_amount: u64,     // 8
    pub claimed_amount: u64,   // 8
    pub start_ts: i64,         // 8
    pub end_ts: i64,           // 8
    pub cliff_ts: i64,         // 8
    pub bump: u8,              // 1
}

#[error_code]
pub enum VestingError {
    #[msg("Vesting end must be after start")]
    InvalidSchedule,
    #[msg("Cliff date is in the past")]
    CliffInPast,
    #[msg("Vesting start must be after or equal to cliff")]
    StartBeforeCliff,
    #[msg("Cliff not reached yet")]
    CliffNotReached,
    #[msg("No tokens available to claim")]
    NothingToClaim,
}

#[event]
pub struct ClaimEvent {
    pub beneficiary: Pubkey,
    pub amount: u64,
    pub timestamp: i64,
}
```

---

## Testing Vesting (LiteSVM)

```typescript
import { LiteSVM } from "litesvm";

it("enforces cliff", async () => {
  const svm = new LiteSVM();
  // Warp to just before cliff
  svm.warpToTimestamp(cliffTs - 1);

  await expect(
    program.methods
      .claim()
      .accounts({
        /* ... */
      })
      .rpc(),
  ).rejects.toThrow("CliffNotReached");
});

it("calculates linear vesting correctly", async () => {
  const svm = new LiteSVM();
  // Warp to halfway point
  svm.warpToTimestamp(startTs + (endTs - startTs) / 2);

  await program.methods
    .claim()
    .accounts({
      /* ... */
    })
    .rpc();

  const grant = await program.account.vestingGrant.fetch(grantPDA);
  expect(grant.claimedAmount.toNumber()).toBeCloseTo(totalAmount / 2, -3);
});
```

---

## Vesting Announcement Checklist

Before announcing vesting to community:

- [ ] Vesting contracts deployed to mainnet and verified on explorer
- [ ] All grants initialized and tokens locked in vaults
- [ ] Grant addresses publicly disclosed (token addresses, amounts, schedules)
- [ ] Vesting schedule matches whitepaper / tokenomics doc exactly
- [ ] Smart contract audited if custom program
- [ ] Streamflow dashboard link shared with all recipients
