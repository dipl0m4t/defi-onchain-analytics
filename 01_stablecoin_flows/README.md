# Ethereum Stablecoin Flows: Organic Demand vs. Concentration Noise (USDC vs. USDT)

A reproducible BigQuery SQL + Python (`pandas`, `matplotlib`) analysis of Ethereum L1 ERC-20 transfers comparing **USDC** and **USDT** over a 14-day reporting window (**2026-12-08 to 2026-12-21**, with a trailing 7-day baseline from **2026-12-01 to 2026-12-07**).

## Key Question
How much of reported stablecoin transfer volume on Ethereum comes from a handful of recurring high-volume addresses, and how do USDC and USDT differ across intraday patterns and ticket-size cohorts?

## Methodology
- **Source:** `bigquery-public-data.crypto_ethereum.token_transfers` (mint/burn `0x0` transfers excluded; `BIGNUMERIC` scaling by `1e6`; lowercase contract filters).
- **No look-ahead bias:** For each reporting day `D`, the **top 10 addresses by total volume** (inbound + outbound) are computed strictly over the **prior 7 days (`D-7` to `D-1`)**, then transactions touching any of those addresses are flagged and removed from `D`.
- **Two compact SQL extracts** (`~31.19 GB` total scanned):
  - `01_raw_flows.sql` → `data/hourly_flows.csv` (`672` rows: `14 days × 24 hours × 2 tokens`).
  - `02_daily_cohorts.sql` → `data/daily_cohorts.csv` (`112` rows: `14 days × 2 tokens × 4 cohorts`).
- **Cohort definitions (per transfer):** `Dust` (`<$100`), `Retail` (`$100–$10k`), `Mid` (`$10k–$100k`), `Whale` (`>=$100k`).

## Key Findings (14-Day Window: Dec 8–21, 2026)

### 1. Raw vs. Cleaned Volume (Trailing 7d Top-10 Filter)

| Token | Raw Volume ($B) | Clean Volume ($B) | Volume Removed (%) | Txs Removed (%) |
| :--- | ---: | ---: | ---: | ---: |
| **USDC** | 396.13 | 179.14 | 54.78% | 6.49% |
| **USDT** | 133.23 | 83.24 | 37.52% | 17.75% |

- On raw data, USDC appears **2.97×** larger than USDT (`$396.13B` vs `$133.23B`). After removing the trailing top 10 addresses, the gap narrows to **2.15×** (`$179.14B` vs `$83.24B`).
- Top-10 addresses remove a larger share of **volume** in USDC (`54.78%` vs `37.52%`), but a larger share of **transactions** in USDT (`17.75%` vs `6.49%`).

### 2. Cohort Breakdown

| Token | Cohort | Volume ($B) | Volume Share (%) | Transfer Share (%) | Transfers / Tx |
| :--- | :--- | ---: | ---: | ---: | ---: |
| **USDC** | Dust | 0.07 | 0.02% | 48.57% | 1.91 |
| **USDC** | Retail | 4.25 | 1.07% | 43.40% | 1.46 |
| **USDC** | Mid | 13.02 | 3.29% | 5.43% | 1.51 |
| **USDC** | Whale | 378.78 | 95.62% | 2.60% | 1.40 |
| **USDT** | Dust | 0.11 | 0.08% | 54.52% | 1.58 |
| **USDT** | Retail | 4.38 | 3.28% | 40.16% | 1.21 |
| **USDT** | Mid | 10.44 | 7.84% | 3.89% | 1.30 |
| **USDT** | Whale | 118.31 | 88.80% | 1.43% | 1.23 |

- Non-whale volume (`Dust + Retail + Mid`) is nearly identical: **`$17.34B` (USDC) vs `$14.93B` (USDT)**. Almost the entire headline gap sits inside the **Whale** cohort (`$378.78B` vs `$118.31B`, **3.20×**).
- `Dust + Retail` represent **91.97%** of USDC transfers (**1.09%** of volume) and **94.68%** of USDT transfers (**3.36%** of volume).
- **Transfers per transaction** are higher for USDC across every cohort — consistent with heavier multi-transfer bundling (hypothesis; contract labels are not joined in this extract).

### 3. Temporal Patterns
- **Weekends (Dec 12–13 & Dec 19–20):** USDC clean daily volume drops sharply from weekday levels (`~$11B–$23B`) to `~$3.4B–$4.8B`, while USDT drops from `~$6B–$9B` to `~$1.8B–$2.5B`.
- **Intraday profile (UTC):** Raw USDC exhibits sharp overnight spikes (`00:00`, `02:00`, `23:00 UTC`); filtering collapses them and highlights a `10:00–18:00 UTC` activity window (peaks near `10:00` and `14:00 UTC`). USDT displays a smoother bell curve peaking around `13:00–15:00 UTC` in both raw and clean series.

## Limitations
- **No entity labels:** Top-10 addresses are flagged purely by trailing volume, not labeled by entity type (DEX router, lending pool, CEX hot wallet, or custodian).
- **Ethereum L1 only:** Excludes L2 networks (Arbitrum, Base) and Tron, where significant retail stablecoin transfer volume occurs.
- **Mean intraday profile:** Average hourly values over 14 days can be pulled upward by 1–2 high-volume days; median comparisons are left for future iteration.
- **Short window:** Two pre-holiday weeks (`2026-12-08` to `2026-12-21`).

## Files
- `01_raw_flows.sql` — BigQuery query for hourly raw vs. clean flows (trailing 7d filter).
- `02_daily_cohorts.sql` — BigQuery query for daily USDC vs. USDT cohort aggregates.
- `02_analysis.ipynb` — Python notebook (`pandas`, `matplotlib`) with summary tables and charts.
- `data/` — Exported CSV datasets used by the notebook.

