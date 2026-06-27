# Token-2022 Extensions

Token-2022 (Token Extensions Program) lets you add on-chain behavior directly to the mint. Extensions must be declared **at mint creation** — you cannot add them after.

## Extension Decision Matrix

| Extension              | Use Case                           | Warning                              |
| ---------------------- | ---------------------------------- | ------------------------------------ |
| `TransferFee`          | Protocol revenue on every transfer | Breaks some DEX integrations         |
| `PermanentDelegate`    | Clawback / compliance              | Controversial — disclose prominently |
| `NonTransferable`      | Soulbound tokens, points           | Cannot be sold or sent               |
| `InterestBearing`      | Rebasing stablecoins               | Complex UX                           |
| `ConfidentialTransfer` | Private transfers (ZK)             | Wallet support still limited         |
| `DefaultAccountState`  | Force frozen until KYC             | Regulated use only                   |
| `MintCloseAuthority`   | Reclaim rent from empty mints      | Safe to include always               |
| `MetadataPointer`      | On-chain metadata (no Metaplex)    | Simpler for small projects           |
| `TransferHook`         | Custom on-transfer program logic   | Advanced — audit required            |

---

## Transfer Fee Extension

Collects a basis-point fee on every token transfer, sent to a fee vault you control.

```typescript
import {
  ExtensionType,
  getMintLen,
  createInitializeTransferFeeConfigInstruction,
  TOKEN_2022_PROGRAM_ID,
} from "@solana/spl-token";

const TRANSFER_FEE_BASIS_POINTS = 100; // 1% fee
const MAX_FEE = BigInt(1_000_000); // cap at 1 token (6 decimals)

const mintLen = getMintLen([ExtensionType.TransferFeeConfig]);
const rentExempt = await connection.getMinimumBalanceForRentExemption(mintLen);

const transaction = new Transaction().add(
  // 1. Create account
  SystemProgram.createAccount({
    fromPubkey: payer.publicKey,
    newAccountPubkey: mint.publicKey,
    space: mintLen,
    lamports: rentExempt,
    programId: TOKEN_2022_PROGRAM_ID,
  }),
  // 2. Initialize transfer fee BEFORE initializing mint
  createInitializeTransferFeeConfigInstruction(
    mint.publicKey,
    transferFeeConfigAuthority.publicKey, // who can update fee rate
    withdrawWithheldAuthority.publicKey, // who can collect fees
    TRANSFER_FEE_BASIS_POINTS,
    MAX_FEE,
    TOKEN_2022_PROGRAM_ID,
  ),
  // 3. Initialize mint
  createInitializeMintInstruction(
    mint.publicKey,
    DECIMALS,
    mintAuthority.publicKey,
    null,
    TOKEN_2022_PROGRAM_ID,
  ),
);
```

**Collecting withheld fees:**

```typescript
import {
  harvestWithheldTokensToMint,
  withdrawWithheldTokensFromMint,
} from "@solana/spl-token";

// Step 1: Harvest from all token accounts to mint
await harvestWithheldTokensToMint(connection, payer, mint, tokenAccounts, {
  programId: TOKEN_2022_PROGRAM_ID,
});

// Step 2: Withdraw from mint to your fee vault
await withdrawWithheldTokensFromMint(
  connection,
  payer,
  mint,
  feeVault,
  withdrawWithheldAuthority,
  [],
  { programId: TOKEN_2022_PROGRAM_ID },
);
```

**DEX compatibility warning**: Raydium and Orca handle TransferFee tokens. Jupiter routes them. But some smaller DEXes and CEXes may reject. Test all integrations before mainnet.

---

## Non-Transferable Extension (Soulbound)

```typescript
import {
  ExtensionType,
  createInitializeNonTransferableMintInstruction,
} from "@solana/spl-token";

const mintLen = getMintLen([ExtensionType.NonTransferable]);

const transaction = new Transaction().add(
  SystemProgram.createAccount({ /* ... */ programId: TOKEN_2022_PROGRAM_ID }),
  createInitializeNonTransferableMintInstruction(
    mint.publicKey,
    TOKEN_2022_PROGRAM_ID,
  ),
  createInitializeMintInstruction(
    mint.publicKey,
    DECIMALS,
    mintAuthority.publicKey,
    null,
    TOKEN_2022_PROGRAM_ID,
  ),
);
```

Use cases: protocol XP points, achievements, KYC badges, loyalty tier tokens.

---

## Transfer Hook Extension

Calls your custom program on every token transfer. Most powerful and most dangerous extension.

```typescript
import {
  ExtensionType,
  createInitializeTransferHookInstruction,
} from "@solana/spl-token";

// Your program must implement the TransferHook interface
const TRANSFER_HOOK_PROGRAM_ID = new PublicKey("your_program_id");

const mintLen = getMintLen([ExtensionType.TransferHook]);

const transaction = new Transaction().add(
  SystemProgram.createAccount({ /* ... */ programId: TOKEN_2022_PROGRAM_ID }),
  createInitializeTransferHookInstruction(
    mint.publicKey,
    authority.publicKey,
    TRANSFER_HOOK_PROGRAM_ID, // your hook program
    TOKEN_2022_PROGRAM_ID,
  ),
  createInitializeMintInstruction(/* ... */),
);
```

**TransferHook program must:**

- Implement `execute` instruction matching the interface
- Handle extra account metas via `ExtraAccountMetaList` PDA
- Be non-upgradeable or have upgrade authority locked before launch
- Be audited — a buggy hook can freeze all transfers permanently

---

## Combining Multiple Extensions

Extensions must all be declared in `getMintLen()` and initialized in the **right order** before `InitializeMint`:

```typescript
const extensions = [
  ExtensionType.TransferFeeConfig,
  ExtensionType.MintCloseAuthority,
  ExtensionType.MetadataPointer,
];

const mintLen = getMintLen(extensions);

// Order matters: initialize each extension, THEN call InitializeMint last
const transaction = new Transaction().add(
  SystemProgram.createAccount({
    space: mintLen,
    programId: TOKEN_2022_PROGRAM_ID /* ... */,
  }),
  createInitializeTransferFeeConfigInstruction(/* ... */),
  createInitializeMintCloseAuthorityInstruction(
    mint.publicKey,
    closeAuthority.publicKey,
    TOKEN_2022_PROGRAM_ID,
  ),
  createInitializeMetadataPointerInstruction(
    mint.publicKey,
    updateAuthority.publicKey,
    metadataAddress,
    TOKEN_2022_PROGRAM_ID,
  ),
  createInitializeMintInstruction(
    mint.publicKey,
    DECIMALS,
    mintAuthority.publicKey,
    null,
    TOKEN_2022_PROGRAM_ID,
  ),
);
```

---

## Confidential Transfers (ZK)

For privacy-preserving transfers using ZK proofs. Wallet support is limited in 2026 — only use if privacy is a core requirement.

```typescript
import {
  ExtensionType,
  createInitializeConfidentialTransferMintInstruction,
} from "@solana/spl-token";

// auto-approve = any account can enable confidential transfers without admin approval
const AUTO_APPROVE = true;

const transaction = new Transaction().add(
  SystemProgram.createAccount({
    /* ... */
  }),
  createInitializeConfidentialTransferMintInstruction(
    mint.publicKey,
    confidentialTransferAuthority.publicKey,
    AUTO_APPROVE,
    TOKEN_2022_PROGRAM_ID,
  ),
  createInitializeMintInstruction(/* ... */),
);
```

**Limitations**: Users must configure their token account for confidential transfers before receiving. Not all wallets support the proof generation UX yet.

---

## Extension Audit Checklist

Before mainnet with any Token-2022 extension:

- [ ] `PermanentDelegate` disclosed in docs / website? (required for community trust)
- [ ] `TransferFee` fee rate and authority documented?
- [ ] `TransferHook` program non-upgradeable or authority locked?
- [ ] `DefaultAccountState` (frozen) — KYC flow documented?
- [ ] All extension authorities transferred to multisig?
- [ ] Tested against Jupiter, Raydium, Orca for routing compatibility?
- [ ] `getMintLen` matches actual account size? (wrong size = init failure)
