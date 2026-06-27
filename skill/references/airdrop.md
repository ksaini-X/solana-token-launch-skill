# LP Bootstrapping

Adding liquidity is how your token becomes tradeable. Wrong choices here destroy launches.

## Which DEX for Initial Liquidity?

| DEX                 | Pool Type           | Best For                                   | Fee           |
| ------------------- | ------------------- | ------------------------------------------ | ------------- |
| Meteora Dynamic AMM | Constant product    | Standard token launches, deepest liquidity | 0.25% default |
| Meteora DLMM        | Concentrated (bins) | Stable pairs, targeted price range         | Configurable  |
| Raydium CPMM        | Constant product    | Large cap launches, CEX-like UX            | 0.25%         |
| Raydium CLMM        | Concentrated        | Experienced LPs, existing tokens           | Configurable  |
| Orca Whirlpools     | Concentrated        | DeFi-native tokens                         | Configurable  |

**For new token launches**: **Meteora Dynamic AMM** is the current standard (2026). Deepest integrations, best Jupiter routing, LM rewards available.

---

## Meteora Dynamic AMM — Creating Pool at Launch

```typescript
import { Connection, PublicKey, Keypair } from "@solana/web3.js";
import AmmImpl from "@mercurial-finance/dynamic-amm-sdk";
import { BN } from "@coral-xyz/anchor";

const connection = new Connection("https://api.mainnet-beta.solana.com");

// Token amounts for initial liquidity
// Rule of thumb: price = USDC_amount / TOKEN_amount
// e.g. 10,000 USDC + 10,000,000 tokens = $0.001 per token
const TOKEN_AMOUNT = new BN(10_000_000 * 1e6); // 10M tokens (6 decimals)
const USDC_AMOUNT = new BN(10_000 * 1e6); // $10,000 USDC

// Create pool
const pool = await AmmImpl.createPermissionlessPool(
  connection,
  payer,
  new PublicKey(TOKEN_MINT),
  new PublicKey(USDC_MINT), // quote token — USDC or SOL
  TOKEN_AMOUNT,
  USDC_AMOUNT,
  {
    tradeFeeNumerator: 25, // 0.25% fee
    tradeFeeDenominator: 10000,
    ownerTradeFeeNumerator: 0,
    ownerTradeFeeDenominator: 0,
  },
);

console.log("Pool address:", pool.address.toString());
console.log("LP token mint:", pool.lpMint.toString());
```

---

## LP Token Strategy — To Lock or Not?

**You MUST decide what to do with LP tokens immediately. This is the #1 rug-pull signal.**

### Option A: Lock LP Tokens (Community Standard for New Projects)

```typescript
// Use Meteora's built-in lock or a locker like Streamflow
// Lock period: minimum 6 months for credibility, 1-2 years is standard

import { lockLpTokens } from "@mercurial-finance/dynamic-amm-sdk";

await lockLpTokens(
  connection,
  payer,
  lpTokenAccount,
  lockDurationSeconds: 365 * 24 * 60 * 60, // 1 year
);
```

### Option B: Burn LP Tokens (Most Trustless)

```typescript
// Burns LP tokens permanently — removes any ability to rug-pull
// Only viable if you never want to remove liquidity

import { burn } from "@solana/spl-token";

await burn(
  connection,
  payer,
  lpTokenAccount, // your LP token account
  lpMint, // LP token mint
  payer, // owner
  lpTokenAmount, // burn all of them
);

// Verify burn on-chain and announce TX to community
```

### Option C: Keep LP (Protocol-Owned Liquidity)

Acceptable only for established DAOs with multisig treasury control. Announce explicitly.

---

## Initial Liquidity Amount — How Much?

| Launch Size       | Min Initial Liquidity | Notes                                  |
| ----------------- | --------------------- | -------------------------------------- |
| Meme / community  | $5,000 - $20,000      | Expect high slippage, price volatility |
| Small protocol    | $50,000 - $200,000    | Enough for Jupiter to route            |
| Mid-size protocol | $200,000 - $1M        | Competitive with established tokens    |
| Large launch      | $1M+                  | Multiple pools, incentivized LM        |

**Under-liquidity warning**: < $5,000 initial LP causes extreme slippage, bot sandwiching, and community frustration. Better to launch smaller supply at higher price.

---

## Raydium CPMM (Alternative)

```typescript
import { Raydium, TxVersion } from "@raydium-io/raydium-sdk-v2";

const raydium = await Raydium.load({
  connection,
  owner: payer,
  cluster: "mainnet",
});

const { execute, extInfo } = await raydium.cpmm.createPool({
  programId: CREATE_CPMM_POOL_PROGRAM,
  poolFeeAccount: CREATE_CPMM_POOL_FEE_ACC,
  mintA: {
    address: TOKEN_MINT,
    decimals: 6,
    programId: TOKEN_2022_PROGRAM_ID,
  },
  mintB: {
    address: USDC_MINT,
    decimals: 6,
    programId: TOKEN_PROGRAM_ID,
  },
  mintAAmount: new BN(10_000_000 * 1e6),
  mintBAmount: new BN(10_000 * 1e6),
  startTime: new BN(Math.floor(Date.now() / 1000)), // 0 = immediately tradeable
  feeConfig: {
    id: RAYDIUM_FEE_CONFIGS["25"], // 0.25% fee tier
    feeRate: 2500,
  },
  txVersion: TxVersion.V0,
});

const { txId } = await execute({ sendAndConfirm: true });
```

---

## Anti-Bot Launch Strategies

Sniper bots attack new pools within milliseconds of creation. Options:

### 1. Delayed Open (Most Common)

```typescript
// Set startTime in the future when creating pool
startTime: new BN(Math.floor(Date.now() / 1000) + 3600), // open in 1 hour
// Announce time publicly, let community prepare
```

### 2. Meteora Alpha Vault (Whitelist Launch)

Meteora's Alpha Vault allows whitelisted addresses to buy at a fixed price before the pool opens to public. Best for fair launches with known community.

### 3. Price Discovery via LBP (Liquidity Bootstrapping Pool)

Start with high price, gradually lower over time. Discourages bots, enables price discovery. Available via Meteora or custom implementation.

---

## Post-Launch LP Monitoring

```typescript
import AmmImpl from "@mercurial-finance/dynamic-amm-sdk";

const pool = await AmmImpl.create(connection, new PublicKey(POOL_ADDRESS));
const poolState = await pool.getPoolState();

console.log({
  tokenAAmount: poolState.tokenAAmount.toString(),
  tokenBAmount: poolState.tokenBAmount.toString(),
  price: poolState.tokenBAmount / poolState.tokenAAmount, // price in quote token
  lpSupply: poolState.lpSupply.toString(),
  tradingVolume24h: poolState.tradingVolume?.toString(),
});
```

---

## LP Bootstrap Checklist

- [ ] Mint and metadata fully set up before creating pool
- [ ] Initial liquidity amount matches tokenomics doc
- [ ] LP token strategy decided (lock / burn / POL) and announced
- [ ] LP lock/burn TX shared publicly
- [ ] Pool address shared with community
- [ ] Jupiter routing verified (search your token on jup.ag)
- [ ] Anti-bot strategy documented if applicable
- [ ] Birdeye/DexScreener profile claimed
