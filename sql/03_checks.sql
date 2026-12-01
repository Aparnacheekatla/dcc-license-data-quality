-- 03_checks.sql
-- Purpose: validate the clean table against the check numbers.
-- Project ID: dcc-license-analytics. Run each query separately.

-- 1. Nothing deleted (expect 1,819)
SELECT COUNT(*) AS clean_rows
FROM `dcc-license-analytics.dcc_clean.licenses`;

-- 2. Data quality status (expect Valid 1,812 · Review 5 · Quarantined 2)
SELECT dq_status, COUNT(*) AS licenses
FROM `dcc-license-analytics.dcc_clean.licenses`
GROUP BY dq_status
ORDER BY licenses DESC;

-- 3. Active licenses, counties and equity (expect 1,276 · 51 · 229 active equity · 297 equity total)
SELECT
  COUNTIF(license_status = 'Active')                          AS active_licenses,
  COUNT(DISTINCT IF(license_status = 'Active', county, NULL)) AS active_counties,
  COUNTIF(license_status = 'Active' AND is_equity_retailer)   AS active_equity,
  COUNTIF(is_equity_retailer)                                 AS equity_total
FROM `dcc-license-analytics.dcc_clean.licenses`;

-- 4. Renewal workload: active licenses by expiration bucket (expect 46 · 58 · 71)
SELECT expiration_bucket, COUNT(*) AS active_licenses
FROM `dcc-license-analytics.dcc_clean.licenses`
WHERE license_status = 'Active'
GROUP BY expiration_bucket
ORDER BY expiration_bucket;

-- 5. Top counties for active licenses (expect Los Angeles 361 at the top)
SELECT county, COUNT(*) AS active_licenses
FROM `dcc-license-analytics.dcc_clean.licenses`
WHERE license_status = 'Active'
GROUP BY county
ORDER BY active_licenses DESC
LIMIT 10;

-- 6. The records that need attention
SELECT license_number, dba_name, license_status, license_stage, dq_status, dq_flags
FROM `dcc-license-analytics.dcc_clean.licenses`
WHERE dq_status != 'Valid';

-- 7. No equity tags left in names (expect 0)
SELECT COUNT(*) AS tags_left
FROM `dcc-license-analytics.dcc_clean.licenses`
WHERE STRPOS(CONCAT(IFNULL(dba_name, ''), IFNULL(legal_business_name, '')), '[Equity Retailer]') > 0;
