-- 01_profile.sql
-- Purpose: understand the raw data BEFORE cleaning it.
-- Run each query separately (highlight it, then click Run).
-- Project ID already filled in: dcc-license-analytics

-- 1. How many rows and distinct license numbers? (expect 1,819 and 1,819)
SELECT
  COUNT(*)                      AS total_rows,
  COUNT(DISTINCT licenseNumber) AS distinct_licenses
FROM `dcc-license-analytics.dcc_raw.licenses_raw`;

-- 2. How many "Data Not Available" placeholder cells in the whole table? (expect 3,846)
--    TO_JSON_STRING turns each row into text so we can search every column at once.
SELECT
  SUM(ARRAY_LENGTH(REGEXP_EXTRACT_ALL(TO_JSON_STRING(t), r'"Data Not Available"'))) AS placeholder_cells
FROM `dcc-license-analytics.dcc_raw.licenses_raw` AS t;

-- 3. Placeholders per important column
SELECT
  COUNTIF(businessDbaName   = 'Data Not Available') AS dba_missing,
  COUNTIF(activity          = 'Data Not Available') AS activity_missing,
  COUNTIF(parcelNumber      = 'Data Not Available') AS parcel_missing,
  COUNTIF(premiseCounty     = 'Data Not Available') AS county_missing,
  COUNTIF(licenseStatusDate IS NULL)                AS status_date_blank
FROM `dcc-license-analytics.dcc_raw.licenses_raw`;

-- 4. License status breakdown
SELECT licenseStatus, COUNT(*) AS licenses
FROM `dcc-license-analytics.dcc_raw.licenses_raw`
GROUP BY licenseStatus
ORDER BY licenses DESC;

-- 5. Data quality issues to look at
SELECT
  COUNTIF(licenseType LIKE '%  %')                                   AS type_double_space,   -- expect all rows
  COUNTIF(STRPOS(CONCAT(IFNULL(businessLegalName, ''), IFNULL(businessDbaName, '')),
                 '[Equity Retailer]') > 0)                            AS equity_tag_in_names, -- expect 297
  COUNTIF(businessDbaName = UPPER(businessDbaName)
          AND REGEXP_CONTAINS(businessDbaName, r'[A-Z]'))             AS dba_all_caps,
  COUNTIF(premiseCity = 'Cathedral CTY')                              AS city_abbreviation    -- expect 19
FROM `dcc-license-analytics.dcc_raw.licenses_raw`;
