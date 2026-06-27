# Token Metadata

## Which Metaplex Standard?

| Standard          | Use For                         | SDK                                          |
| ----------------- | ------------------------------- | -------------------------------------------- |
| Token Metadata v3 | Fungible tokens, semi-fungible  | `@metaplex-foundation/mpl-token-metadata` v3 |
| Core (mpl-core)   | NFTs, collection passes         | `@metaplex-foundation/mpl-core`              |
| Bubblegum         | Compressed NFTs (airdrops >10k) | `@metaplex-foundation/mpl-bubblegum`         |

For fungible token launches → **Token Metadata v3**. For NFT-gated launches or collection passes → **mpl-core**.

---

## Off-Chain Metadata JSON (Upload First)

Before creating on-chain metadata, upload the JSON to a permanent host:

```json
{
  "name": "My Token",
  "symbol": "MTK",
  "description": "A production-grade Solana token.",
  "image": "https://arweave.net/<TX_ID>/logo.png",
  "external_url": "https://myproject.xyz",
  "attributes": [],
  "properties": {
    "files": [
      {
        "uri": "https://arweave.net/<TX_ID>/logo.png",
        "type": "image/png"
      }
    ],
    "category": "image"
  }
}
```

**Storage options (ranked for permanence):**

| Option                    | Cost        | Permanence     | Notes             |
| ------------------------- | ----------- | -------------- | ----------------- |
| Arweave (via Irys)        | ~$0.01-0.10 | Permanent      | Best for mainnet  |
| Shadow Drive (GenesysGo)  | Cheap       | Permanent-ish  | Solana-native     |
| IPFS (Pinata/NFT.Storage) | Free tier   | Semi-permanent | Pinning can lapse |
| GitHub / CDN              | Free        | ❌ Mutable     | Dev only          |

**Never use mutable URLs (S3, CDN) for mainnet tokens.** Token explorers, wallets, and DEXes cache metadata — a broken URL looks like a scam.

---

## Creating Fungible Token Metadata (Token Metadata v3)

```typescript
import { createUmi } from "@metaplex-foundation/umi-bundle-defaults";
import {
  createFungible,
  mplTokenMetadata,
  TokenStandard,
} from "@metaplex-foundation/mpl-token-metadata";
import { publicKey, percentAmount } from "@metaplex-foundation/umi";
import { keypairIdentity } from "@metaplex-foundation/umi";

const umi = createUmi("https://api.mainnet-beta.solana.com")
  .use(mplTokenMetadata())
  .use(keypairIdentity(umiKeypair));

// Create fungible token metadata
const builder = createFungible(umi, {
  mint: publicKey(mintAddress),
  name: "My Token",
  symbol: "MTK",
  uri: "https://arweave.net/<TX_ID>/metadata.json", // permanent URI from step above
  sellerFeeBasisPoints: percentAmount(0), // 0% royalties for fungible
  isMutable: true, // set false to lock metadata permanently (irreversible)
  decimals: 6,
  // updateAuthority: umi.identity  // defaults to signer — transfer to multisig after launch
});

await builder.sendAndConfirm(umi);
```

---

## Update Authority — Critical

The `updateAuthority` controls who can change token metadata after launch.

```typescript
// Transfer update authority to Squads multisig after initial setup:
import { updateV1 } from "@metaplex-foundation/mpl-token-metadata";

await updateV1(umi, {
  mint: publicKey(mintAddress),
  authority: umi.identity,
  newUpdateAuthority: publicKey(squadsMultisigAddress),
  // other fields unchanged
}).sendAndConfirm(umi);

// OR — permanently revoke update authority (metadata locked forever):
// Pass null as newUpdateAuthority — this is IRREVERSIBLE
// Only do this after logo/description/links are final
```

**Community expectation**: Projects that keep update authority on a hot wallet are flagged as potential rugpulls. Transfer to multisig or revoke before mainnet launch.

---

## Verifying Token Metadata On-Chain

After creation, always verify:

```typescript
import { fetchMetadataFromSeeds } from "@metaplex-foundation/mpl-token-metadata";

const metadata = await fetchMetadataFromSeeds(umi, {
  mint: publicKey(mintAddress),
});

console.log({
  name: metadata.name,
  symbol: metadata.symbol,
  uri: metadata.uri,
  updateAuthority: metadata.updateAuthority,
  isMutable: metadata.isMutable,
  tokenStandard: metadata.tokenStandard,
});

// Verify the URI is reachable and returns valid JSON
const metaJson = await fetch(metadata.uri).then((r) => r.json());
console.assert(metaJson.image, "image field missing from metadata JSON");
```

---

## Token List Registration

After mainnet, register with these to appear in wallets and DEXes:

1. **Jupiter Token List** — https://github.com/jup-ag/token-list → submit PR with token info
2. **Solana Token Registry** — `@solana/spl-token-registry` (legacy but wallets still check)
3. **Birdeye** — auto-indexes on-chain, but submit for verification badge
4. **DexScreener** — auto-indexed, claim profile for branding

**Minimum requirements for Jupiter listing:**

- Verified metadata on-chain
- Active liquidity pool (> $10k typically)
- Logo URI returning valid PNG/SVG
- No freeze authority (or explicit justification)

---

## Common Metadata Mistakes

| Mistake                            | Consequence                     | Fix                             |
| ---------------------------------- | ------------------------------- | ------------------------------- |
| Mutable CDN image URL              | Broken logo after CDN purge     | Use Arweave/Shadow Drive        |
| Update authority on hot wallet     | Community flags as rugpull risk | Transfer to Squads multisig     |
| Wrong decimals in metadata vs mint | Wallet shows wrong balance      | Match `decimals` field exactly  |
| Missing `symbol` field             | Token appears unnamed in DEXes  | Always include symbol           |
| Metadata created before LP         | Jupiter may not index correctly | Create metadata → LP → register |
