# Telecom Churn & Retention Analysis: Protecting Recurring Revenue

An end-to-end analysis of why telecom subscribers leave, how much monthly revenue is at risk, and which retention offers pay back, combining pandas, SQL, statistical testing, holdout validation and an ROI simulation on 7,043 customers.

![Churn rate and revenue loss by risk segment](reports/figures/chart_09_risk_segments.png)

**At a glance:** 7,043 customers · 14 charts · 8 SQL queries · 13 engineered features · 70/30 holdout validation · 1,304-customer retention call list

## Problem

Churn removes recurring revenue, and a flat discount sent to every customer pays out to people who were never leaving. A retention team with a limited budget needs to know three things: who is most likely to leave, how much revenue that puts at risk, and which offers earn back more than they cost. This project answers all three and ends with a funding decision.

*Data: IBM's Telco customer churn sample (fictional California customers, not real records). It demonstrates the method, not real market behaviour.*

## Key Findings

| Question | Finding | Chart |
|---|---|---|
| How big is the problem? | 1,869 of 7,043 customers (26.5%) churned, removing **$139,131** of monthly recurring revenue (MRR), 30.5% of the base | |
| Who leaves? | Month-to-month **42.7%** vs two-year 2.8%; electronic check **45.3%** vs auto-pay 16.0%; fiber **41.9%** vs DSL 19.0% | 1, 3 |
| Where does it concentrate? | The **Critical** segment (month-to-month + fiber + electronic check) is 18.6% of customers, churns at **60.4%**, and holds **49.1%** of lost MRR | 9 |
| When do they leave? | **52.9%** churn in the first 6 months vs 9.5% after four years; the first 12 months hold 49.6% of lost MRR | 2 |
| Why? | Competitor offers (33.5%) and support quality (28.9%) explain **62.4%** of lost MRR; life events only 3.3% | 7, 11 |
| Is it price? | No. Churners look pricier overall ($74 vs $61) only because they cluster on fiber; **within each service tier they pay less** | 5 |
| What is still at stake? | **$71,588** of $316,986 active MRR is expected at risk; Critical alone is 38.5% of it from 10% of active customers | 12 |

## The Decision

Fund a targeted, A/B-tested retention programme for the Critical segment now, use a cheaper non-discount play for High, and spend nothing on Moderate or Stable customers.

| Segment | Active customers | Churn | Action | Break-even save rate | Verdict (12-month, $10/month credit) |
|---|---|---|---|---|---|
| **Critical** | 518 | 60.4% | Contract upgrade + auto-pay credit | 18.8% | **Fund now:** base case +113% ROI ($14,033 net), worst case +6% |
| High | 786 | 42.4% | Free tech-support / security trial | 33.9% | Do not discount: loses 41% in the worst case |
| Moderate | 916 | 23.9% | None | 106% | Do not discount: cannot pay back |
| Stable | 2,954 | 6.8% | None | n/a | Leave alone |

![ROI scenarios by segment](reports/figures/chart_13_roi_scenarios.png)

## Analysis Overview

| Step | What it does | Tools |
|---|---|---|
| Data engineering | Audits 33 columns, logs 6 data issues with a decision for each, adds 13 engineered features to the dataset | pandas, numpy |
| Exploratory analysis | 14 charts, each followed by a What / So what / Now what reading | matplotlib, seaborn, plotly |
| Statistical validation | Chi-square with Cramér's V on 16 features; Welch t-tests with Cohen's d | scipy |
| Segmentation | Four risk tiers built from customer features only, never from the churn flag | pandas, numpy |
| Holdout validation | Stratified 70/30 split, 95% Wilson intervals, 500 repeated splits | numpy |
| SQL analysis | CTEs, window functions, RANK, NTILE, ROW_NUMBER, plus a SQL-vs-pandas reconciliation | SQLite |
| ROI simulation | Worst / base / best scenarios and break-even save rates per segment | pandas, numpy |

## Key Design Decisions

**Segments use features, not outcomes.** The risk tiers are built only from contract, service and payment behaviour, so the same rules score customers who are still active.

**Holdout test on the segments.** Critical churns at 60.5% on training data and 60.0% on a held-out 30%, and the segment order (Critical, High, Moderate, Stable) held in all 500 random splits.

![Train vs test churn by segment](reports/figures/chart_09b_holdout_validation.png)

**Avoiding a misleading comparison.** Comparing average bills across all customers suggests churners pay more. Splitting by service tier shows the opposite, so the recommendation is to fix fiber value, not to cut prices across the board.

**Break-even instead of a single ROI number.** The accept and save rates are planning assumptions, so the model reports the save rate each offer needs to pay for itself, which an A/B test can then check.

## Results

### Contract and payment method

Contract type and payment method together separate low-risk from high-risk customers more than any other pair of variables. Month-to-month customers paying by electronic check churn at 53.7%; two-year customers paying by mailed check at 0.8%.

![Churn by contract and payment method](reports/figures/chart_03_contract_x_payment.png)

### Churn drivers

![Churn drivers](reports/figures/chart_01_core_drivers.png)

## Live Notebook & Code

| Item | Link |
|---|---|
| Full notebook (outputs included) | [Open on GitHub](notebook/telco_churn_retention_analysis.ipynb) |
| Notebook with interactive charts | [Open on nbviewer](https://nbviewer.org/github/MuhammadBinNasir0123/Churn-Retention-Analysis-/blob/main/notebook/telco_churn_retention_analysis.ipynb) |
| SQL queries | [sql/queries.sql](sql/queries.sql) |
| Retention call list | [outputs/at_risk_customers.csv](outputs/at_risk_customers.csv) |

## Sample Code

```python
# Risk segments from customer features only (never from the churn flag)
segment_conditions = [
    (df["is_month_to_month"] == 1) & (df["is_fiber"] == 1) & (df["is_electronic_check"] == 1),
    (df["is_month_to_month"] == 1) & ((df["is_fiber"] == 1) | (df["is_electronic_check"] == 1)),
    (df["is_month_to_month"] == 1),
]
df["risk_segment"] = pd.Categorical(
    np.select(segment_conditions, ["Critical", "High", "Moderate"], default="Stable"),
    categories=["Critical", "High", "Moderate", "Stable"], ordered=True,
)

# Share of would-be churners an offer must save to pay for itself
def break_even_save_rate(avg_monthly_revenue, baseline_churn_rate, monthly_discount):
    return monthly_discount / (baseline_churn_rate * avg_monthly_revenue)
```

## Tools & Technology

| Tool | Purpose |
|---|---|
| pandas, numpy | Cleaning, feature engineering, segmentation, simulation |
| matplotlib, seaborn, plotly | Static and interactive charts |
| scipy | Hypothesis tests and effect sizes |
| SQLite | Business queries on a five-table schema |

## Outputs

| File | Description |
|---|---|
| `data/processed/telco.db` | SQLite database the SQL queries run on, built by the notebook |
| `data/processed/telco_enriched.csv` | Cleaned data with engineered features, risk segment and train/test flag |
| `notebook/telco_churn_retention_analysis.ipynb` | Full analysis with the closing decision and storytelling |
| `outputs/at_risk_customers.csv` | 1,304 active Critical and High customers ($100,447 MRR), ranked with a recommended action |
| `reports/telco_churn_retention_analysis.html` | HTML export of the notebook |
| `sql/queries.sql` | 8 standalone queries (same as notebook section 6) |

## Limitations

- Sample data from a single snapshot, so the findings show method rather than real market behaviour.
- The ROI accept and save rates are assumptions. An A/B test on the Critical segment replaces them with measured values.
- The segment rules were written after exploring the full dataset. The holdout shows the rates are stable, but the rule choice itself was not blind.
- Observational data shows association, not cause, so every action needs an A/B test before rollout.

## How to Use

1. Clone the repo: `git clone https://github.com/MuhammadBinNasir0123/Churn-Retention-Analysis-.git`
2. Install the libraries: `pip install "pandas>=2.0" "seaborn>=0.13" matplotlib plotly scipy openpyxl jupyter`
3. Open the project folder in VS Code or Jupyter (File > Open Folder).
4. Open `notebook/telco_churn_retention_analysis.ipynb` and run all cells.
5. Interactive charts load from the internet, so run them while online.

## Project Structure

```
Churn-Retention-Analysis-/
├── data/
│   ├── processed/
│   │   ├── telco.db                       # SQLite database built by the notebook
│   │   └── telco_enriched.csv             # Cleaned data with features, risk segment and train/test flag
│   ├── raw/
│   │   └── Telco_customer_churn.xlsx      # Source data, never edited
│   └── data_README.md                     # Source, quirks and engineered features
├── notebook/
│   └── telco_churn_retention_analysis.ipynb
├── outputs/
│   └── at_risk_customers.csv              # Ranked retention call list
├── reports/
│   ├── figures/                           # Charts used in this README
│   └── telco_churn_retention_analysis.html
├── sql/
│   └── queries.sql
└── README.md
```

## Author

[Your name] | [LinkedIn] | [Email]
