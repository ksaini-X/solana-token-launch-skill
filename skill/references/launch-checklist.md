# Token Launch Checklist

**Run this before every mainnet launch. No exceptions.**

This is the most important file in this skill. A single missed item can cost millions, destroy community trust, or get your token delisted.

---

## 🔴 CRITICAL — Must Pass (Launch Blocker)

### Mint & Token Security

- [ ] **Mint authority**: Revoked (null) for fixed supply OR transferred to audited multisig
- [ ] **Freeze authority**: Revoked (null) OR explicitly documented and justified
- [ ] **Metadata update authority**: Transferred to multisig OR revoked
- [ ] **Token supply matches tokenomics**: Verify on-chain `supply` matches your whitepaper exactly
- [ ] **Decimals correct**: Matches all your UI, documentation, and tokenomics calculations
- [ ] **Token-2022 extensions disclosed**: Any `PermanentDelegate`, `DefaultAccountState`, or `TransferHook` explicitly documented

### Treasury & Multisig

- [ ] **No single-wallet treasury**: All protocol funds in Squads v4 multisig
- [ ] **Multisig threshold >= 2**: Never a 1-of-N multisig for significant funds
- [ ] **Hardware wallets**: All core signers using Ledger/Trezor (not browser wallets)
- [ ] **Multisig address public**: Published in docs/whitepaper so community can verify

### Liquidity

- [ ] **LP tokens locked or burned**: TX hash publicly shared — NOT just announced
- [ ] **Lock duration announced**: Minimum 6 months for any credibility
- [ ] **Pool address shared**: Community can verify LP on-chain

### Smart Contracts (if custom programs)

- [ ] **Program is non-upgradeable** OR upgrade authority transferred to multisig
- [ ] **No hidden admin instructions**: No backdoors that let you drain funds
- [ ] **Tested on devnet**: All instructions tested with realistic data
- [ ] **Anchor IDL published**: Verify via `anchor verify` or on explorer

---

## 🟡 HIGH PRIORITY — Should Pass Before Launch

### Metadata Quality

- [ ] **Permanent image URI**: Arweave, Shadow Drive, or IPFS (not S3, not CDN)
- [ ] **URI returns valid JSON**: `curl <your_uri>` works and is valid JSON
- [ ] **All metadata fields present**: name, symbol, description, image, external_url
- [ ] **Logo is high-res**: At minimum 400x400px PNG with transparent background

### Explorer & Aggregator Verification

- [ ] **Solana Explorer**: Token displays correctly at explorer.solana.com
- [ ] **Solscan**: Token page shows correct supply, decimals, and metadata
- [ ] **Jupiter**: Token is routable — search at jup.ag (may take 24h after LP creation)
- [ ] **Birdeye**: Token indexed — claim profile at birdeye.so for custom branding
- [ ] **DexScreener**: Token indexed and pool showing correct price

### Tokenomics Verification

- [ ] **Allocation adds up to 100%**: Team + investors + community + treasury + LP = 100%
- [ ] **All allocations locked/vested**: No large allocations sitting in hot wallets
- [ ] **Vesting contracts deployed**: Not just "will be done" — on-chain and verifiable
- [ ] **Airdrop amounts correct**: Total airdrop allocation matches on-chain distributor

### Documentation

- [ ] **Whitepaper / tokenomics doc live**: Public URL, not a Google Doc
- [ ] **All contract addresses listed**: Token mint, pool, multisig, governance
- [ ] **Risk disclosures**: Market risk, smart contract risk, regulatory risk

---

## 🟢 RECOMMENDED — Do Before or Shortly After Launch

### Security

- [ ] **Custom program audited**: By Trail of Bits, Neodyme, OtterSec, or equivalent
- [ ] **Bug bounty live**: Even a small one on Immunefi shows good faith
- [ ] **Contact security@yourprotocol.xyz active**: Researchers need a way to reach you

### Community & Communication

- [ ] **Announcement plan**: Pre-launch teaser → launch → post-launch update cadence
- [ ] **Airdrop farming FAQ**: Ready for "when airdrop" questions
- [ ] **DEX listing strategy**: Jupiter community listing PR submitted
- [ ] **Price oracle plan**: Pyth or Switchboard integration for any DeFi use cases

### Monitoring

- [ ] **Alerts set up**: Monitor for large transfers, LP changes, program errors
- [ ] **Helius webhooks**: Set up alerts on mint authority, treasury wallet, pool
- [ ] **On-call rotation**: At least 2 people available for first 24h after launch

---

## Pre-Launch Verification Script

Run this to do an automated check before launch:

```typescript
import { Connection, PublicKey } from "@solana/web3.js";
import {
  getMint,
  TOKEN_2022_PROGRAM_ID,
  TOKEN_PROGRAM_ID,
} from "@solana/spl-token";
import { fetchMetadataFromSeeds } from "@metaplex-foundation/mpl-token-metadata";

async function prelaunchCheck(mintAddress: string) {
  const connection = new Connection("https://api.mainnet-beta.solana.com");
  const mint = new PublicKey(mintAddress);

  console.log("=== PRE-LAUNCH CHECK ===");

  // 1. Check mint authorities
  const mintInfo = await getMint(
    connection,
    mint,
    "confirmed",
    TOKEN_2022_PROGRAM_ID,
  ).catch(() => getMint(connection, mint, "confirmed", TOKEN_PROGRAM_ID));

  console.log(
    "✓ Mint Authority:",
    mintInfo.mintAuthority?.toString() ?? "null (revoked)",
  );
  console.log(
    "✓ Freeze Authority:",
    mintInfo.freezeAuthority?.toString() ?? "null (revoked)",
  );
  console.log("✓ Supply:", mintInfo.supply.toString());
  console.log("✓ Decimals:", mintInfo.decimals);

  if (mintInfo.mintAuthority) {
    console.warn("⚠️  WARN: Mint authority still set — is this intentional?");
  }
  if (mintInfo.freezeAuthority) {
    console.warn(
      "⚠️  WARN: Freeze authority still set — community may flag as risk",
    );
  }

  // 2. Check metadata
  try {
    const metadata = await fetchMetadataFromSeeds(umi, {
      mint: publicKey(mintAddress),
    });
    console.log("✓ Token Name:", metadata.name);
    console.log("✓ Symbol:", metadata.symbol);
    console.log("✓ URI:", metadata.uri);
    console.log("✓ Update Authority:", metadata.updateAuthority);
    console.log("✓ Is Mutable:", metadata.isMutable);

    // 3. Fetch and validate metadata JSON
    const metaJson = await fetch(metadata.uri).then((r) => r.json());
    console.log("✓ Metadata JSON valid:", !!metaJson.name && !!metaJson.image);

    if (metadata.isMutable && metadata.updateAuthority === yourWallet) {
      console.warn(
        "⚠️  WARN: Metadata is mutable and update authority is your wallet",
      );
    }
  } catch (e) {
    console.error("❌ ERROR: Metadata not found or invalid:", e.message);
  }

  console.log("=== CHECK COMPLETE ===");
}

prelaunchCheck("YOUR_MINT_ADDRESS");
```

---

## Common Last-Minute Mistakes (Real Examples)

| Mistake                                   | What Happened                                     | Prevention                             |
| ----------------------------------------- | ------------------------------------------------- | -------------------------------------- |
| Mint authority not revoked                | Community called it a rugpull 30 min after launch | Revoke in same tx as initial mint      |
| Wrong decimals in metadata                | Token showed as 1000x wrong price in wallets      | Cross-check decimals 3 times           |
| CDN image URL                             | Logo disappeared after Cloudflare purge           | Use Arweave always                     |
| LP created before metadata                | Jupiter indexed wrong name                        | Metadata → LP → wait 10 min → announce |
| Hot wallet had remaining large allocation | Whale sold day 1                                  | Lock everything in vesting contracts   |
| No monitoring on day 1                    | Exploit went undetected for 4 hours               | Set Helius webhooks before launch      |
