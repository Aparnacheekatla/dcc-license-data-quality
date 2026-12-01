-- 04_dq_summary_view.sql
-- Purpose: one row per data quality rule with how many records it affected.
-- Used by the dashboard's "Data quality" table.
-- Project ID already filled in: dcc-license-analytics

CREATE OR REPLACE VIEW `dcc-license-analytics.dcc_clean.v_dq_summary` AS
SELECT 'R02 License type double space fixed' AS rule,
       COUNTIF(licenseType LIKE '%  %') AS rows_affected
FROM `dcc-license-analytics.dcc_raw.licenses_raw`
UNION ALL
SELECT 'R03 Equity tag moved out of name fields',
       COUNTIF(STRPOS(CONCAT(IFNULL(businessLegalName, ''), IFNULL(businessDbaName, '')), '[Equity Retailer]') > 0)
FROM `dcc-license-analytics.dcc_raw.licenses_raw`
UNION ALL
SELECT 'R04 Missing DBA filled from legal name',
       COUNTIF(dba_source != 'DBA')
FROM `dcc-license-analytics.dcc_clean.licenses`
UNION ALL
SELECT 'R06 City abbreviation expanded',
       COUNTIF(premiseCity = 'Cathedral CTY')
FROM `dcc-license-analytics.dcc_raw.licenses_raw`
UNION ALL
SELECT 'R08 Missing critical field (quarantined)',
       COUNTIF(dq_status = 'Quarantined')
FROM `dcc-license-analytics.dcc_clean.licenses`
UNION ALL
SELECT 'R09 Active but past expiration',
       COUNTIF(dq_flags LIKE '%Active but expired%')
FROM `dcc-license-analytics.dcc_clean.licenses`
UNION ALL
SELECT 'R10 Non-equity provisional still active',
       COUNTIF(dq_flags LIKE '%Non-equity provisional%')
FROM `dcc-license-analytics.dcc_clean.licenses`
UNION ALL
SELECT 'R11 Missing map coordinates',
       COUNTIF(dq_flags LIKE '%Missing coordinates%')
FROM `dcc-license-analytics.dcc_clean.licenses`;
