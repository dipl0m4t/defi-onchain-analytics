# DeFi & On-Chain Analytics Portfolio

Reproducible SQL (BigQuery) and Python (`pandas`, `matplotlib`) case studies focused on stablecoin flows, market microstructure, and DeFi protocol risk.

*(Earlier interactive SQL dashboards remain available as view-only snapshots on [Dune](https://dune.com/0xesco), as Dune moved its free tier to view-only in September 2026.)*

## Case Studies

### 1. [Ethereum Stablecoin Flows: Organic Demand vs. Concentration Noise](./01_stablecoin_flows)
- **Stack:** Google BigQuery SQL, Python (`pandas`, `matplotlib`)
- **Takeaway:** Over Dec 8–21, 2026, a trailing 7-day top-10 address filter (no look-ahead bias) removes **54.78%** of USDC volume vs **37.52%** of USDT volume, compressing the headline USDC/USDT ratio from **2.97×** to **2.15×**. Almost the entire gap lives in the Whale cohort (`$378.78B` vs `$118.31B`), while non-whale volume is nearly equal (`$17.34B` vs `$14.93B`).
