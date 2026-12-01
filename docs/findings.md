# Findings and Recommendations

**Ticket:** RPT-0142 (practice scenario) · **Data as of:** 2026-11-24 · **Source:** DCC Unified License Search, Commercial - Retailer export (1,819 licenses)

## Insights
1. **Concentration.** Los Angeles County has 361 of 1,276 active retail licenses (about 28%). Riverside (118) and San Diego (86) follow. Active licenses span 51 counties.
2. **Renewal workload.** 175 active licenses expire within 90 days: 46 in 0–30 days, 58 in 31–60 days and 71 in 61–90 days. This can help plan renewal processing and outreach.
3. **Equity retailers.** 297 licenses carry the equity retailer designation, 229 of them active. The designation was stored inside the business name fields, so it could not be reported until it was separated into its own field.
4. **Data quality.** 1,812 of 1,819 records (99.6%) passed all rules. 5 records need review and 2 are quarantined for missing critical fields.

## Recommendations to the data owner
1. Store the equity retailer designation as a **dedicated field** in the licensing system, instead of inside the business name.
2. Review the **5 flagged records** with the program team: 4 non-equity provisional licenses still active, and 1 license marked Active after its expiration date.
3. Complete the **2 quarantined records**, which are missing a critical field (status, license term, county or ZIP).
4. Replace the "Data Not Available" placeholder text (3,846 cells) with true empty values, so missing data is easier to measure.
5. Fix the double space in the license type value at the source ("Commercial -  Retailer").

## Data dictionary (key reporting fields)
| Field | Definition | Source | Rule |
|---|---|---|---|
| license_number | Unique license identifier | licenseNumber | Trimmed; verified unique (1,819 of 1,819) |
| license_status | Current status of the license | licenseStatus | Trimmed; placeholder → NULL |
| is_equity_retailer | TRUE if the licensee is an equity retailer | "[Equity Retailer]" tag in legal or DBA name | Tag removed from names, stored here |
| dba_name | Name the business operates under | businessDbaName, or legal name if missing | dba_source records which was used |
| expiration_bucket | Time until expiration, as of the data date | expirationDate | Expired / 0–30 / 31–60 / 61–90 / Over 90 days |
| dq_status | Overall data quality result | Rules R08–R11 | Quarantined, Review or Valid |
| dq_flags | Every rule the record triggered | Rules R04, R08–R11 | Semicolon-separated list |

## Governance decisions
- **Nothing deleted.** Problem records are flagged, so the data owner can fix them at the source.
- **Data minimization.** Owner names, emails, phone numbers and street addresses are not carried into the reporting table, because the report doesn't need them, even though they are public.
- **Raw is never edited.** All changes happen in version-controlled SQL, so they are documented and repeatable.
- **Validated before release.** The clean table was checked against expected counts (`sql/03_checks.sql`) before the dashboard was built.
