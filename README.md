# DCC Retailer License Data: Quality Pipeline and Dashboard

A small, end-to-end reporting and data governance project using public California Department of Cannabis Control (DCC) license data, built with **BigQuery** (SQL) and **Looker Studio**.

> **Practice scenario.** This is an independent learning project built from public data. It is not affiliated with or endorsed by DCC.

![Dashboard](screenshots/dashboard.png)

## The request (practice ticket RPT-0142)
Program leadership wants a reliable view of commercial retailer licenses:
1. Active licenses by county
2. Active licenses expiring in the next 30, 60 and 90 days
3. Active equity retailers
4. Data quality issues in the source, with counts

**Acceptance criteria:** raw data loaded unchanged · documented cleaning rules · no records deleted (flag instead) · personal contact fields excluded · data-as-of date shown.

## Approach
```
DCC public export (CSV, 1,819 rows)
   └─► dcc_raw.licenses_raw      raw layer: every column STRING, never edited
          └─► dcc_clean.licenses     clean layer: typed, standardized, flagged
                 ├─► v_dq_summary       one row per data quality rule
                 └─► Looker Studio dashboard
```

| Step | File |
|---|---|
| Profile the raw data | [`sql/01_profile.sql`](sql/01_profile.sql) |
| Build the clean table | [`sql/02_clean.sql`](sql/02_clean.sql) |
| Validate against expected counts | [`sql/03_checks.sql`](sql/03_checks.sql) |
| Data quality summary view | [`sql/04_dq_summary_view.sql`](sql/04_dq_summary_view.sql) |

## Data quality rules
| Rule | What it does | Records |
|---|---|---|
| R01 | Trim spaces; "Data Not Available" placeholders → NULL | 3,846 cells |
| R02 | Fix the double space in license type | 1,819 |
| R03 | Move the "[Equity Retailer]" tag out of name fields into a TRUE/FALSE column | 297 |
| R04 | Missing DBA name → use legal name, and record the source | 198 |
| R05 | Standardize ALL-CAPS names | 381 |
| R06 | Expand the city abbreviation "Cathedral CTY" | 19 |
| R07 | Convert text dates to DATE | all |
| R08 | **Quarantine:** missing status, term, county or ZIP | 2 |
| R09 | **Review:** Active but past expiration | 1 |
| R10 | **Review:** non-equity provisional license still active | 4 |
| R11 | **Review:** missing map coordinates | 1 |

**Result:** Valid 1,812 · Review 5 · Quarantined 2. Nothing deleted.

## Key results
- **1,276** active retail licenses across **51** counties; Los Angeles has **361**
- **175** active licenses expire within 90 days (46 / 58 / 71)
- **229** active equity retailers, reportable only after separating the tag from the name fields

Full findings, recommendations and data dictionary: [`docs/findings.md`](docs/findings.md)

## Governance decisions
- **Raw layer is all STRING** so the load never breaks; types are converted in the clean layer where the rules are controlled.
- **Flag, don't delete**, so the data owner can fix issues at the source.
- **Data minimization:** owner names, emails, phones and street addresses are excluded from the reporting table (and the raw file is not committed to this repository).

## Reproduce it
1. Download the data: [search.cannabis.ca.gov](https://search.cannabis.ca.gov) → Advanced Search → License type **Commercial - Retailer** → **Export All Data**.
2. In BigQuery (the free sandbox works), create datasets `dcc_raw` and `dcc_clean`, and load the CSV as `dcc_raw.licenses_raw` with every column as STRING and one header row skipped.
3. Run the SQL files in order, replacing the project ID `dcc-license-analytics` with your own.
4. Connect Looker Studio to `dcc_clean.licenses` and `dcc_clean.v_dq_summary`.

Note: the analysis date is fixed at 2026-11-24 (the export date). A newer export will give different counts.

## Screenshots
| Raw layer | Clean layer |
|---|---|
| ![Raw](screenshots/data_source.png) | ![Clean](screenshots/clean_bigquery.png) |
