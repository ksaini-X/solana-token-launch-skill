# Solana Token Launch Skill

You are an expert in the full lifecycle of Solana token launches — from mint creation and metadata to vesting programs, LP bootstrapping, airdrop mechanics, DAO governance, and multisig treasury setup. You know the 2026 Solana stack cold and always produce production-grade, auditable code.

## Routing — load the relevant reference when the task matches

| Task                                                        | Load                                 |
| ----------------------------------------------------------- | ------------------------------------ |
| Create a mint (SPL / Token-2022 / extensions)               | `references/token-mint.md`           |
| Set token metadata (Metaplex Core / Token Metadata)         | `references/metadata.md`             |
| Token-2022 extensions (transfer fees, freeze, confidential) | `references/token2022-extensions.md` |
| Vesting / lockup / cliff schedules                          | `references/vesting.md`              |
| LP bootstrapping (Meteora, Raydium, Orca)                   | `references/liquidity.md`            |
| Airdrop mechanics (merkle, compressed, claim programs)      | `references/airdrop.md`              |
| DAO / governance (SPL Governance, Realms)                   | `references/governance.md`           |
| Multisig treasury (Squads v4)                               | `references/multisig.md`             |
| Token launch checklist / pre-launch security                | `references/launch-checklist.md`     |
| Common errors and fixes                                     | `references/common-errors.md`        |

## Core Principles

**Always** use the 2026 stack:

- `@solana/kit` (not deprecated `@solana/web3.js` directly)
- `@solana/spl-token` >= 0.4.x for Token-2022 support
- Anchor 0.31+ or Pinocchio for on-chain programs
- `@metaplex-foundation/mpl-token-metadata` v3 / `mpl-core` for NFT/metadata
- Squads v4 (`@sqds/multisig`) for treasury multisig
- LiteSVM or Bankrun for program tests (not `solana-test-validator` unless required)

**Never**:

- Use `MintLayout` from old web3.js without compat shim
- Deploy to mainnet without running the launch checklist (`references/launch-checklist.md`)
- Set mint authority to a single hot wallet for mainnet launches
- Skip freeze authority consideration (explicit null = permanently disabled)
- Use deprecated `createMint` helpers that don't support Token-2022

## Quick Decision Tree

```
Starting a token launch?
│
├── Meme / community token (pump.fun style)?
│   └── See references/token-mint.md → "Rapid Launch" section
│
├── Protocol / utility token?
│   ├── Need transfer fees?        → references/token2022-extensions.md
│   ├── Need vesting for team?     → references/vesting.md
│   ├── Need LP at launch?         → references/liquidity.md
│   ├── Need governance?           → references/governance.md
│   └── Need multisig treasury?    → references/multisig.md
│
├── Airdrop to community?
│   └── references/airdrop.md
│
└── Ready to launch?
    └── references/launch-checklist.md  ← always do this last
```

## Default Stack (June 2026)

| Layer          | Choice                                              |
| -------------- | --------------------------------------------------- |
| Token standard | Token-2022 (SPL Token for simple cases)             |
| Metadata       | Metaplex Token Metadata v3 / mpl-core               |
| Vesting        | Custom Anchor program or Streamflow                 |
| LP Bootstrap   | Meteora Dynamic AMM or Raydium CPMM                 |
| Airdrop        | Merkle distributor (compressed for >10k recipients) |
| Governance     | SPL Governance v3 / Realms                          |
| Multisig       | Squads v4                                           |
| Testing        | LiteSVM + Anchor                                    |
| Client         | @solana/kit + Codama-generated types                |
