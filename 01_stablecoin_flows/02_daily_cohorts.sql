WITH base AS (
  SELECT
    DATE(block_timestamp) AS day,
    transaction_hash,
    from_address,
    CAST(value AS BIGNUMERIC) / 1e6 AS value_usd,
    CASE
      WHEN CAST(value AS BIGNUMERIC) / 1e6 < 100 THEN 'Dust'
      WHEN CAST(value AS BIGNUMERIC) / 1e6 < 10000 THEN 'Retail'
      WHEN CAST(value AS BIGNUMERIC) / 1e6 < 100000 THEN 'Mid'
      ELSE 'Whale'
    END AS cohort,
    CASE
      WHEN token_address = '0xdac17f958d2ee523a2206206994597c13d831ec7' THEN 'USDT'
      WHEN token_address = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48' THEN 'USDC'
    END AS token
  
  FROM `bigquery-public-data.crypto_ethereum.token_transfers`
  
  WHERE block_timestamp >= TIMESTAMP('2026-12-08 00:00:00')
    AND block_timestamp < TIMESTAMP('2026-12-22 00:00:00')
    AND CAST(value AS BIGNUMERIC) > 0
    AND token_address IN (
      '0xdac17f958d2ee523a2206206994597c13d831ec7',
      '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'
    )
    AND to_address != '0x0000000000000000000000000000000000000000'
    AND from_address != '0x0000000000000000000000000000000000000000'
),

daily_cohorts AS (
  SELECT
    day,
    token,
    cohort,
    COUNT(*) AS transfer_count,
    COUNT(DISTINCT transaction_hash) AS unique_tx_count,
    COUNT(DISTINCT from_address) AS unique_sender_count,
    SUM(value_usd) AS cohort_volume_usd
  FROM base
  GROUP BY 1, 2, 3
)

SELECT
  day,
  token,
  cohort,
  transfer_count,
  unique_tx_count,
  unique_sender_count,
  ROUND(cohort_volume_usd, 2) AS cohort_volume_usd,
  ROUND(transfer_count / NULLIF(unique_tx_count, 0), 2) AS transfers_per_tx,
  ROUND(100.0 * cohort_volume_usd / NULLIF(SUM(cohort_volume_usd) OVER (PARTITION BY day, token), 0), 2) AS volume_share_pct
  
FROM daily_cohorts
  
ORDER BY
  token,
  day,
  CASE cohort
    WHEN 'Dust' THEN 1
    WHEN 'Retail' THEN 2
    WHEN 'Mid' THEN 3
    ELSE 4
  END;
