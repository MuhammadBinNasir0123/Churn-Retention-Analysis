# Data

## Source
IBM "Telco customer churn" sample dataset (fictional telecom customers in California; sample data, not real customer records).
File used: `raw/Telco_customer_churn.xlsx` (single sheet, 7,043 rows, 33 columns). Currency: US dollars.

- Public mirrors: Kaggle (blastchar/telco-customer-churn) and IBM Cognos Analytics sample data. Confirm the licence of the copy you download before republishing the raw file.
- Churn period: IBM's documentation describes the churn flag both as "this quarter" and "within the last month". The notebook treats it as one observation period and never annualises churn.

## Rules
- `raw/` is never edited by hand. All cleaning happens in the notebook.
- `processed/` holds files the notebook generates: `telco_enriched.csv` (cleaned data plus engineered features and `risk_segment`) and `telco.db` (SQLite).

## Quirks found during profiling (handled in notebook section 2)
| Issue | Detail |
|---|---|
| `Total Charges` stored as text | 11 blank values, all customers with 0 months of tenure |
| Redundant categories | "No internet service" (1,526 rows) in six service columns; "No phone service" (682 rows) in `Multiple Lines` |
| Constant columns | `Count`, `Country`, `State` never vary |
| Duplicate column | `Lat Long` repeats `Latitude` and `Longitude` |
| 20 distinct churn reasons | Grouped into 6 categories |
| Billing mismatch | 59 rows (0.8%) where total charges differ from tenure x monthly charges by more than 20%; kept, churn rate 23.7% vs 26.5% overall |
| Leakage columns | `Churn Score` and `Churn Reason` are consequences of churn and are never used as drivers |

## Engineered features (added to the dataset in section 2 and 5)
`tenure_cohort`, `avg_monthly_spend`, `charge_tier`, `protection_count`, `streaming_count`, `addon_count`, `is_month_to_month`, `is_fiber`, `is_electronic_check`, `auto_pay`, `has_family`, `mrr_lost`, `risk_segment`. The file also carries `data_split` (train/test, 70/30 stratified on churn, seed 42), used only for the holdout validation in section 5b.
