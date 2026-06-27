# Solana Token Launch Skill

A production-grade Claude Code skill for the **full lifecycle of Solana token launches** — from mint creation and metadata to vesting, LP bootstrapping, airdrops, DAO governance, and multisig treasury setup.

> **Extends**: [solana-dev-skill](https://github.com/solana-foundation/solana-dev-skill)

---

## The Problem

Every Solana founder and engineer eventually has to launch a token. The process involves 7+ distinct steps across multiple protocols (Metaplex, Meteora/Raydium, Squads, Streamflow, SPL Governance, Light Protocol) — each with its own SDK, gotchas, and security considerations.

No existing skill covers the full launch lifecycle. Founders piece it together from scattered docs, Twitter threads, and outdated tutorials — and make expensive mistakes: mint authority not revoked, LP unlocked, metadata on a CDN that breaks, wrong decimals, insufficient LP causing sniper dumps.

This skill solves that.

---

## What's Covered

```
┌────────────────────────────────────────────────────────────────┐
│              solana-token-launch-skill                         │
│                                                                │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Token Launch Lifecycle                                  │  │
│  │  ├── Mint Creation (SPL / Token-2022 + extensions)       │  │
│  │  ├── Metadata (Metaplex Token Metadata v3 / mpl-core)    │  │
│  │  ├── Token-2022 Extensions (fees, hooks, ZK)             │  │
│  │  ├── Vesting & Lockups (Streamflow + custom Anchor)      │  │
│  │  ├── LP Bootstrapping (Meteora / Raydium / Orca)         │  │
│  │  ├── Airdrop Mechanics (merkle / compressed / direct)    │  │
│  │  ├── DAO Governance (SPL Governance v3 / Realms)         │  │
│  │  ├── Multisig Treasury (Squads v4)                       │  │
│  │  ├── Pre-Launch Security Checklist                       │  │
│  │  └── Common Errors & Fixes                               │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────┘
```

---

## Skill Files

| File                                       | What it teaches                                         |
| ------------------------------------------ | ------------------------------------------------------- |
| `skill/SKILL.md`                           | Entry point — routing table + decision trees            |
| `skill/references/token-mint.md`           | SPL vs Token-2022, authority design, supply patterns    |
| `skill/references/metadata.md`             | Metaplex v3, permanent URIs, update authority           |
| `skill/references/token2022-extensions.md` | Transfer fee, hooks, non-transferable, confidential     |
| `skill/references/vesting.md`              | Streamflow + custom Anchor vesting program              |
| `skill/references/liquidity.md`            | Meteora, Raydium, LP lock/burn, anti-bot strategies     |
| `skill/references/airdrop.md`              | Direct, merkle distributor, compressed (Light Protocol) |
| `skill/references/governance.md`           | SPL Governance v3, Realms, voting parameters            |
| `skill/references/multisig.md`             | Squads v4, authority transfers, timelock                |
| `skill/references/launch-checklist.md`     | Full pre-launch security checklist                      |
| `skill/references/common-errors.md`        | Error message → cause → fix                             |

---

## Agents

| Agent                    | Model  | Purpose                                              |
| ------------------------ | ------ | ---------------------------------------------------- |
| `token-launch-architect` | opus   | Tokenomics design, allocation, launch sequencing     |
| `token-engineer`         | sonnet | Implementation: mint, metadata, vesting, LP, airdrop |

---

## Commands

| Command                  | Purpose                                        |
| ------------------------ | ---------------------------------------------- |
| `/launch-check <MINT>`   | Pre-launch on-chain verification of your token |
| `/scaffold-token-launch` | Generate a complete launch project scaffold    |

---

## Installation

### Custom Install (recommended)

```bash
git clone https://github.com/YOUR_GITHUB/solana-token-launch-skill
cd solana-token-launch-skill
./install-custom.sh
```

### Standard Install

```bash
./install.sh        # interactive
./install.sh -y     # non-interactive, personal ~/.claude/skills/
./install.sh --project  # install to project ./.claude/skills/
```

---

## Usage Examples

### Tokenomics Design

```
"Design the token allocation for my DeFi protocol —
 we have 4 team members, raised a seed round,
 and want a community airdrop"
→ Claude uses token-launch-architect agent
```

### Mint + Metadata

```
"Create a Token-2022 mint with a 0.5% transfer fee,
 6 decimals, 100M supply, and set up Metaplex metadata"
→ Claude reads token-mint.md + token2022-extensions.md + metadata.md
```

### Vesting

```
"Set up a 4-year vest with a 1-year cliff for 5 team
 members using Streamflow"
→ Claude reads vesting.md
```

### LP Bootstrap

```
"Create a Meteora pool with 10M tokens and $10,000 USDC,
 then lock the LP for 1 year"
→ Claude reads liquidity.md
```

### Airdrop

```
"We have 50,000 eligible wallets — what's the best
 airdrop strategy and how do I implement it?"
→ Claude reads airdrop.md (recommends merkle distributor)
```

### Pre-Launch Check

```
/launch-check G9RvxKWfhXFi3pDGWPsHxiSRVxMZpKREXDWQB5iFUPp8
→ Runs full verification, outputs pass/fail checklist
```

---

## Default Stack (June 2026)

| Layer           | Tool                                      |
| --------------- | ----------------------------------------- |
| Token           | Token-2022 (`@solana/spl-token` >= 0.4.x) |
| Metadata        | Metaplex Token Metadata v3 + Umi          |
| Vesting         | Streamflow SDK or custom Anchor 0.31+     |
| LP              | Meteora Dynamic AMM                       |
| Airdrop (small) | Merkle distributor (jito-foundation)      |
| Airdrop (large) | Light Protocol compressed tokens          |
| Multisig        | Squads v4 (`@sqds/multisig` v2)           |
| Governance      | SPL Governance v3 / Realms                |
| Testing         | LiteSVM + Anchor                          |
| Client          | @solana/kit + Codama                      |

---

## Repository Structure

```
solana-token-launch-skill/
├── CLAUDE.md                           # Claude entry point
├── README.md                           # This file
├── LICENSE                             # MIT
├── install.sh                          # Standard installer
├── install-custom.sh                   # Custom installer (full options)
│
├── skill/
│   ├── SKILL.md                        # Main entry point + router
│   └── references/
│       ├── token-mint.md               # Mint creation
│       ├── metadata.md                 # Token metadata
│       ├── token2022-extensions.md     # Token-2022 extensions
│       ├── vesting.md                  # Vesting programs
│       ├── liquidity.md                # LP bootstrapping
│       ├── airdrop.md                  # Airdrop mechanics
│       ├── governance.md               # DAO governance
│       ├── multisig.md                 # Squads v4
│       ├── launch-checklist.md         # Pre-launch checklist
│       └── common-errors.md            # Error → fix
│
├── agents/
│   ├── token-launch-architect.md       # Tokenomics strategy agent
│   └── token-engineer.md               # Implementation agent
│
├── commands/
│   ├── launch-check.md                 # /launch-check command
│   └── scaffold-token-launch.md        # /scaffold-token-launch command
│
└── rules/
    └── token-launch.md                 # Always-on best practice rules
```

---

## Contributing

PRs welcome. Please ensure all content reflects the current 2026 Solana ecosystem stack. Key areas for contribution:

- Pyth oracle integration for token price feeds
- CEX listing preparation guide
- Token buyback program patterns
- More DeFi LP strategies (Dynamic AMM with LM rewards)

## License

MIT — see [LICENSE](LICENSE)

---

_Maintained for the Solana AI Kit bounty. Covers the gap nobody had properly filled: the full token launch lifecycle in one skill._
