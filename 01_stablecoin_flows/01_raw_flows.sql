WITH base_transfers AS (
  SELECT
    DATE(block_timestamp) AS day,
    EXTRACT(HOUR FROM block_timestamp) AS hour,
    CASE
      WHEN token_address = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48' THEN 'USDC'
      WHEN token_address = '0xdac17f958d2ee523a2206206994597c13d831ec7' THEN 'USDT'
    END AS token,
    transaction_hash,
    from_address,
    to_address,
    CAST(value AS BIGNUMERIC) / 1e6 AS value_usd
  
  FROM `bigquery-public-data.crypto_ethereum.token_transfers`
  
  WHERE block_timestamp >= TIMESTAMP('2026-12-01 00:00:00')
    AND block_timestamp < TIMESTAMP('2026-12-22 00:00:00')
    AND CAST(value AS BIGNUMERIC) > 0
    AND token_address IN (
      '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48',
      '0xdac17f958d2ee523a2206206994597c13d831ec7'
    )
    AND to_address != '0x0000000000000000000000000000000000000000'
    AND from_address != '0x0000000000000000000000000000000000000000'
),

daily_address_flows AS (
  SELECT day, token, to_address AS address, SUM(value_usd) AS address_volume
  FROM base_transfers
  GROUP BY 1, 2, 3

  UNION ALL

  SELECT day, token, from_address AS address, SUM(value_usd) AS address_volume
  FROM base_transfers
  GROUP BY 1, 2, 3
),

daily_address_totals AS (
  SELECT day, token, address, SUM(address_volume) AS day_volume
  FROM daily_address_flows
  GROUP BY 1, 2, 3
),

report_days AS (
  SELECT DISTINCT day
  FROM base_transfers
  WHERE day >= DATE('2026-12-08')
),

-- Топ-10 адресов строго за предыдущие 7 дней (без look-ahead bias)
trailing_top_noise AS (
  SELECT
    rd.day AS report_day,
    d.token,
    d.address,
    SUM(d.day_volume) AS trailing_7d_volume
  
  FROM report_days rd
  
  JOIN daily_address_totals d
    ON d.day BETWEEN DATE_SUB(rd.day, INTERVAL 7 DAY) AND DATE_SUB(rd.day, INTERVAL 1 DAY)
  
  GROUP BY 1, 2, 3
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY rd.day, d.token
    ORDER BY SUM(d.day_volume) DESC
  ) <= 10
),

flagged AS (
  SELECT
    b.day,
    b.hour,
    b.token,
    b.transaction_hash,
    b.from_address,
    b.to_address,
    b.value_usd,
    (nf.address IS NOT NULL OR nt.address IS NOT NULL) AS is_noise
  
  FROM base_transfers b
  
  LEFT JOIN trailing_top_noise nf
    ON b.day = nf.report_day AND b.token = nf.token AND b.from_address = nf.address
  LEFT JOIN trailing_top_noise nt
    ON b.day = nt.report_day AND b.token = nt.token AND b.to_address = nt.address
  WHERE b.day >= DATE('2026-12-08')
)

SELECT
  day,
  hour,
  token,
  COUNT(DISTINCT transaction_hash) AS raw_unique_txs,
  COUNT(DISTINCT IF(NOT is_noise, transaction_hash, NULL)) AS clean_unique_txs,
  ROUND(SUM(value_usd), 2) AS raw_volume_usd,
  ROUND(SUM(IF(NOT is_noise, value_usd, 0)), 2) AS clean_volume_usd,
  ROUND(100.0 * (1 - SUM(IF(NOT is_noise, value_usd, 0)) / NULLIF(SUM(value_usd), 0)), 2) AS volume_removed_pct
FROM flagged
GROUP BY 1, 2, 3
ORDER BY token, day, hour;

