-- 02_clean.sql
-- Purpose: build the clean reporting table from the raw layer.
-- Rules (document these):
--   R01 Trim spaces; turn "Data Not Available" and empty values into NULL
--   R02 Fix the double space in license type
--   R03 Move the "[Equity Retailer]" tag out of the name fields into a TRUE/FALSE column
--   R04 If DBA name is missing, use the legal name (and record that in dba_source)
--   R05 Standardize ALL-CAPS names to Title Case
--   R06 Expand the city abbreviation "Cathedral CTY"
--   R07 Convert text dates to real DATE values
--   R08 Quarantine records missing a critical field (status, stage, county, ZIP)
--   R09 Flag for review: Active but already past expiration
--   R10 Flag for review: non-equity Provisional license still Active
--   R11 Flag for review: missing map coordinates
-- Data minimization: owner name, email, phone and street address are NOT carried over.
-- Nothing is deleted: problem rows are flagged, not removed.
-- Project ID already filled in: dcc-license-analytics

CREATE OR REPLACE TABLE `dcc-license-analytics.dcc_clean.licenses` AS

WITH base AS (   -- Step 1: tidy every column (R01, R02, R03, R06, R07)
  SELECT
    TRIM(licenseNumber)                                                AS license_number,
    REGEXP_REPLACE(TRIM(licenseType), r'\s+', ' ')                     AS license_type,
    NULLIF(NULLIF(TRIM(licenseStatus), 'Data Not Available'), '')      AS license_status,
    NULLIF(NULLIF(TRIM(licenseTerm), 'Data Not Available'), '')        AS license_stage,
    NULLIF(NULLIF(TRIM(licenseDesignation), 'Data Not Available'), '') AS license_designation,

    STRPOS(CONCAT(IFNULL(businessLegalName, ''), IFNULL(businessDbaName, '')),
           '[Equity Retailer]') > 0                                    AS is_equity_retailer,
    NULLIF(NULLIF(TRIM(REPLACE(businessDbaName,   '[Equity Retailer]', '')), 'Data Not Available'), '') AS dba_clean,
    NULLIF(NULLIF(TRIM(REPLACE(businessLegalName, '[Equity Retailer]', '')), 'Data Not Available'), '') AS legal_clean,
    NULLIF(NULLIF(TRIM(businessStructure), 'Data Not Available'), '')  AS business_structure,

    REPLACE(TRIM(premiseCity), 'Cathedral CTY', 'Cathedral City')      AS city,
    NULLIF(NULLIF(TRIM(premiseCounty), 'Data Not Available'), '')      AS county,
    NULLIF(NULLIF(TRIM(premiseZipCode), 'Data Not Available'), '')     AS zip_code,
    SAFE_CAST(NULLIF(TRIM(PremiseLatitude),  'Data Not Available') AS FLOAT64) AS latitude,
    SAFE_CAST(NULLIF(TRIM(PremiseLongitude), 'Data Not Available') AS FLOAT64) AS longitude,

    DATE(SAFE.PARSE_DATETIME('%m/%d/%Y %H:%M:%S', TRIM(issueDate)))      AS issue_date,
    DATE(SAFE.PARSE_DATETIME('%m/%d/%Y %H:%M:%S', TRIM(expirationDate))) AS expiration_date
  FROM `dcc-license-analytics.dcc_raw.licenses_raw`
),

named AS (   -- Step 2: names and derived fields (R04, R05)
  SELECT
    *,
    COALESCE(dba_clean, legal_clean)                                   AS dba_pick,
    IF(dba_clean IS NULL, 'Legal name (DBA missing)', 'DBA')           AS dba_source,
    DATE_DIFF(expiration_date, DATE '2026-11-24', DAY)                 AS days_until_expiration
  FROM base
),

flagged AS (   -- Step 3: data quality flags (R08–R11)
  SELECT
    *,
    (license_status IS NULL OR license_stage IS NULL
       OR county IS NULL OR zip_code IS NULL)                          AS is_missing_critical,
    ARRAY_TO_STRING([
      IF(dba_clean IS NULL, 'DBA missing', NULL),
      IF(license_status IS NULL OR license_stage IS NULL OR county IS NULL OR zip_code IS NULL,
         'Missing critical field', NULL),
      IF(license_status = 'Active' AND expiration_date < DATE '2026-11-24',
         'Active but expired', NULL),
      IF(license_status = 'Active' AND license_stage = 'Provisional' AND NOT is_equity_retailer,
         'Non-equity provisional still active', NULL),
      IF(latitude IS NULL OR longitude IS NULL, 'Missing coordinates', NULL)
    ], '; ')                                                           AS dq_flags
  FROM named
)

SELECT   -- Step 4: final columns in a reporting-friendly order
  license_number,
  license_type,
  license_status,
  license_stage,
  license_designation,
  is_equity_retailer,
  IF(dba_pick = UPPER(dba_pick), INITCAP(dba_pick), dba_pick)          AS dba_name,
  dba_source,
  IF(legal_clean = UPPER(legal_clean), INITCAP(legal_clean), legal_clean) AS legal_business_name,
  business_structure,
  city,
  county,
  zip_code,
  latitude,
  longitude,
  issue_date,
  expiration_date,
  EXTRACT(YEAR FROM issue_date)                                        AS issue_year,
  days_until_expiration,
  CASE
    WHEN days_until_expiration IS NULL THEN NULL
    WHEN days_until_expiration < 0     THEN 'Expired'
    WHEN days_until_expiration <= 30   THEN '0-30 days'
    WHEN days_until_expiration <= 60   THEN '31-60 days'
    WHEN days_until_expiration <= 90   THEN '61-90 days'
    ELSE 'Over 90 days'
  END                                                                  AS expiration_bucket,
  CASE
    WHEN is_missing_critical THEN 'Quarantined'
    WHEN dq_flags != '' AND dq_flags != 'DBA missing' THEN 'Review'
    ELSE 'Valid'
  END                                                                  AS dq_status,
  NULLIF(dq_flags, '')                                                 AS dq_flags,
  DATE '2026-11-24'                                                    AS data_as_of
FROM flagged;
