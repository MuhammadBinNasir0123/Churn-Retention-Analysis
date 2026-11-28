-- Telecom churn analysis: SQL queries
-- Database: SQLite (data/processed/telco.db), built in notebook section 6.
-- Tables: customers, location, services, billing, churn_status (all keyed by customer_id)
-- Notes: standard SQL except NTILE/RANK windows need SQLite 3.25+ (or any modern PostgreSQL/MySQL 8+).

-- Q1. Churn rate and share of lost MRR by contract type (JOIN + aggregation + window over an aggregate)
SELECT b.contract,
       COUNT(*) AS customers,
       ROUND(100.0 * AVG(c.churn), 1) AS churn_rate_pct,
       ROUND(SUM(CASE WHEN c.churn = 1 THEN b.monthly_charges ELSE 0 END), 0) AS mrr_lost,
       ROUND(100.0 * SUM(CASE WHEN c.churn = 1 THEN b.monthly_charges ELSE 0 END)
             / SUM(SUM(CASE WHEN c.churn = 1 THEN b.monthly_charges ELSE 0 END)) OVER (), 1) AS pct_of_total_mrr_lost
FROM billing b
JOIN churn_status c USING (customer_id)
GROUP BY b.contract
ORDER BY churn_rate_pct DESC;

-- Q2. Churn by tenure cohort and each cohort's share of lost MRR (CTE + window function)
WITH cohort AS (
    SELECT cu.tenure_cohort,
           COUNT(*) AS customers,
           SUM(ch.churn) AS churned,
           SUM(CASE WHEN ch.churn = 1 THEN b.monthly_charges ELSE 0 END) AS lost_mrr
    FROM customers cu
    JOIN churn_status ch USING (customer_id)
    JOIN billing b USING (customer_id)
    GROUP BY cu.tenure_cohort
)
SELECT tenure_cohort,
       customers,
       churned,
       ROUND(100.0 * churned / customers, 1) AS churn_rate_pct,
       ROUND(100.0 * lost_mrr / SUM(lost_mrr) OVER (), 1) AS pct_of_lost_mrr
FROM cohort
ORDER BY churn_rate_pct DESC;

-- Q3. Contract x payment method hot spots, with lift versus overall churn (groups under 30 customers excluded) (CTE + HAVING + RANK())
WITH overall AS (
    SELECT AVG(churn) AS overall_rate FROM churn_status
)
SELECT b.contract,
       b.payment_method,
       COUNT(*) AS customers,
       ROUND(100.0 * AVG(c.churn), 1) AS churn_rate_pct,
       ROUND(AVG(c.churn) / o.overall_rate, 2) AS lift_vs_overall,
       ROUND(SUM(CASE WHEN c.churn = 1 THEN b.monthly_charges ELSE 0 END), 0) AS mrr_lost,
       RANK() OVER (ORDER BY AVG(c.churn) DESC) AS risk_rank
FROM billing b
JOIN churn_status c USING (customer_id)
CROSS JOIN overall o
GROUP BY b.contract, b.payment_method, o.overall_rate
HAVING COUNT(*) >= 30
ORDER BY risk_rank;

-- Q4. Churn reason groups ranked by lost MRR, with cumulative share (CTE + RANK() + running-total window)
WITH reason_loss AS (
    SELECT c.churn_reason_group,
           COUNT(*) AS churned_customers,
           SUM(b.monthly_charges) AS mrr_lost
    FROM churn_status c
    JOIN billing b USING (customer_id)
    WHERE c.churn = 1
    GROUP BY c.churn_reason_group
)
SELECT churn_reason_group,
       churned_customers,
       ROUND(mrr_lost, 0) AS mrr_lost,
       RANK() OVER (ORDER BY mrr_lost DESC) AS loss_rank,
       ROUND(100.0 * mrr_lost / SUM(mrr_lost) OVER (), 1) AS pct_of_loss,
       ROUND(100.0 * SUM(mrr_lost) OVER (ORDER BY mrr_lost DESC) / SUM(mrr_lost) OVER (), 1) AS cumulative_pct
FROM reason_loss
ORDER BY loss_rank;

-- Q5. Churn rate by monthly-charge quartile (CTE + NTILE(4))
WITH priced AS (
    SELECT b.customer_id,
           b.monthly_charges,
           c.churn,
           NTILE(4) OVER (ORDER BY b.monthly_charges) AS charge_quartile
    FROM billing b
    JOIN churn_status c USING (customer_id)
)
SELECT charge_quartile,
       COUNT(*) AS customers,
       ROUND(MIN(monthly_charges), 2) AS min_charge,
       ROUND(MAX(monthly_charges), 2) AS max_charge,
       ROUND(100.0 * AVG(churn), 1) AS churn_rate_pct
FROM priced
GROUP BY charge_quartile
ORDER BY charge_quartile;

-- Q6. Active customers and expected MRR at risk per risk segment (Two CTEs + join + window share)
WITH segment_churn AS (
    SELECT cu.risk_segment, AVG(ch.churn) AS churn_rate
    FROM customers cu
    JOIN churn_status ch USING (customer_id)
    GROUP BY cu.risk_segment
),
active_base AS (
    SELECT cu.risk_segment,
           COUNT(*) AS active_customers,
           SUM(b.monthly_charges) AS active_mrr,
           ROUND(AVG(b.monthly_charges), 2) AS avg_charge
    FROM customers cu
    JOIN churn_status ch USING (customer_id)
    JOIN billing b USING (customer_id)
    WHERE ch.churn = 0
    GROUP BY cu.risk_segment
)
SELECT a.risk_segment,
       a.active_customers,
       ROUND(a.active_mrr, 0) AS active_mrr,
       a.avg_charge,
       ROUND(100.0 * s.churn_rate, 1) AS segment_churn_rate_pct,
       ROUND(a.active_mrr * s.churn_rate, 0) AS expected_mrr_at_risk,
       ROUND(100.0 * a.active_mrr * s.churn_rate / SUM(a.active_mrr * s.churn_rate) OVER (), 1) AS pct_of_total_risk
FROM active_base a
JOIN segment_churn s USING (risk_segment)
ORDER BY expected_mrr_at_risk DESC;

-- Q7. Five highest-paying active month-to-month customers per payment method (ROW_NUMBER() OVER (PARTITION BY ...))
WITH ranked AS (
    SELECT cu.customer_id,
           cu.risk_segment,
           b.payment_method,
           b.monthly_charges,
           cu.tenure_months,
           ROW_NUMBER() OVER (PARTITION BY b.payment_method
                              ORDER BY b.monthly_charges DESC, cu.tenure_months) AS rank_in_method
    FROM customers cu
    JOIN billing b USING (customer_id)
    JOIN churn_status ch USING (customer_id)
    WHERE ch.churn = 0
      AND b.contract = 'Month-to-month'
)
SELECT *
FROM ranked
WHERE rank_in_method <= 5
ORDER BY payment_method, rank_in_method;

-- Q8. Validation: SQL totals must match pandas (Reconciliation)
SELECT COUNT(*) AS customers,
       SUM(c.churn) AS churned,
       ROUND(SUM(CASE WHEN c.churn = 1 THEN b.monthly_charges ELSE 0 END), 2) AS mrr_lost
FROM churn_status c
JOIN billing b USING (customer_id);

