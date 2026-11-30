-- ============================================================================
-- PROJECT: Retail Bank: Credit Risk, Transactions and Customer Analytics (SQL)
-- FILE: 03_analysis.sql
-- DATABASE: PostgreSQL, schema: uz_bank
-- NOTE: The data is synthetic. Conclusions are patterns visible in this data,
--       not results of a real bank.
--
-- TERMS:
--   PAR 30 - share of loans more than 30 days overdue (days_past_due > 30)
--   NPL    - share of non-performing loans, more than 90 days overdue (days_past_due > 90)
--   MoM    - change versus the previous month
--   YoY    - change versus the same period of the previous year
--   RFM    - customer score: Recency (when last seen), Frequency (how often),
--            Monetary (how much money)
--   Outstanding balance is not in the data, so PAR 30 and NPL are approximated
--   by the loan principal (principal_amount).
--
-- Run 01_schema_ddl.sql and 02_seed_data.sql first.
-- ============================================================================


-- ############################################################################
-- START
-- ############################################################################

-- ===== 1. Database overview =====
-- Question: How many customers, branches, accounts, loans and transactions are in the database?
-- Purpose: Get a general sense of the data size.
-- Method: COUNT, subqueries

SELECT
    (SELECT COUNT(*) FROM uz_bank.customers)    AS total_customers,
    (SELECT COUNT(*) FROM uz_bank.branches)     AS total_branches,
    (SELECT COUNT(*) FROM uz_bank.accounts)     AS total_accounts,
    (SELECT COUNT(*) FROM uz_bank.loans)        AS total_loans,
    (SELECT COUNT(*) FROM uz_bank.transactions) AS total_transactions;

-- Conclusion: The database has 2,000 customers, 12 branches, 3,087 accounts, 1,500 loans and 35,334
--   transactions. On average each customer has about 1.5 accounts and 0.75 loans.


-- ############################################################################
-- A. LOAN PORTFOLIO AND RISK
-- ############################################################################

-- ===== 2. Loan portfolio by status =====
-- Question: How many loans are in each status, and what share of all loans is that?
-- Purpose: Assess the health of the loan portfolio.
-- Method: GROUP BY, window function (SUM OVER), percentage

SELECT
    status,
    loan_count,
    SUM(loan_count) OVER () AS total_loans,
    ROUND(loan_count * 100.0 / SUM(loan_count) OVER (), 1) AS share_pct
FROM (
    SELECT
        l.status,
        COUNT(*) AS loan_count
    FROM uz_bank.loans l
    GROUP BY l.status
) sub
ORDER BY loan_count DESC;

-- Conclusion: Of 1,500 loans, 69.5% (1,043) are active, 25.5% (382) are paid off and 5.0% (75) are in
--   default. Most of the portfolio is healthy.

-- ===== 3. Loan type: volume, interest rate and default rate =====
-- Question: For each loan type: how many loans, what average interest rate and what share is in default?
-- Purpose: Find out which loan type is riskier.
-- Method: GROUP BY, AVG, SUM + CASE

SELECT
    l.loan_type,
    COUNT(*) AS loan_count,
    ROUND(AVG(l.interest_rate), 2) AS avg_interest_rate,
    ROUND(SUM(CASE WHEN l.status = 'Defaulted' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS default_rate_pct
FROM uz_bank.loans l
GROUP BY l.loan_type
ORDER BY loan_count DESC;

-- Conclusion: Interest rate and default rate rise together: mortgages are lowest (rate 17.08%, default
--   1.4%) and microloans highest (rate 29.68%, default 7.6%). In this data the bank appears to
--   charge higher rates on riskier loans. Mortgages have only about 2 defaults out of 142 loans,
--   so that rate rests on a small number.

-- ===== 4. Default rate by credit score tier =====
-- Question: What is the default rate in each credit score tier (<500, 500-599, 600-699, 700+)?
-- Purpose: Check whether credit score is related to risk.
-- Method: JOIN, CASE grouping, SUM + CASE

SELECT
    CASE
        WHEN c.credit_score < 500 THEN '<500'
        WHEN c.credit_score BETWEEN 500 AND 599 THEN '500-599'
        WHEN c.credit_score BETWEEN 600 AND 699 THEN '600-699'
        ELSE '700+'
    END AS credit_score_tier,
    COUNT(*) AS loan_count,
    ROUND(SUM(CASE WHEN l.status = 'Defaulted' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS default_rate_pct
FROM uz_bank.loans l
JOIN uz_bank.customers c ON l.customer_id = c.customer_id
GROUP BY 1
ORDER BY MIN(c.credit_score);

-- Conclusion: Default rates are 11.7-13.0% for scores below 600 and drop sharply above that: 4.1% for
--   600-699 and 1.6% for 700+. Risk falls about threefold around a score of 600. Note that the
--   below-500 tier has only 23 loans.

-- ===== 5. Defaulted share of the loan amount =====
-- Question: What share of the total loan amount is in default?
-- Purpose: Estimate the loss risk of the portfolio by amount.
-- Method: SUM + CASE, subquery

SELECT
    defaulted_principal,
    total_principal,
    ROUND(defaulted_principal * 100.0 / total_principal, 1) AS default_principal_pct
FROM (
    SELECT
        SUM(CASE WHEN l.status = 'Defaulted' THEN l.principal_amount ELSE 0 END) AS defaulted_principal,
        SUM(l.principal_amount) AS total_principal
    FROM uz_bank.loans l
) sub;

-- Conclusion: Defaulted loans total 4.5 bn UZS out of 174.1 bn UZS, which is 2.6%. By count the default
--   share is 5.0%, so defaulted loans look smaller than average (microloans, for example).

-- ===== 6. PAR 30 and NPL by loan type =====
-- Question: Among active and defaulted loans (paid-off loans excluded), for each loan type: loan count,
--   PAR 30 share (more than 30 days overdue) and NPL share (more than 90 days overdue), by
--   amount?
-- Purpose: Show which loan type has the most overdue loans.
-- Method: WHERE, GROUP BY, SUM + CASE

SELECT
    l.loan_type,
    COUNT(*) AS loan_count,
    SUM(l.principal_amount) AS total_portfolio_principal,
    ROUND(SUM(CASE WHEN l.days_past_due > 30 THEN l.principal_amount ELSE 0 END) * 100.0 / SUM(l.principal_amount), 1) AS par_30_pct,
    ROUND(SUM(CASE WHEN l.days_past_due > 90 THEN l.principal_amount ELSE 0 END) * 100.0 / SUM(l.principal_amount), 1) AS npl_90_pct
FROM uz_bank.loans l
WHERE l.status IN ('Defaulted', 'Active')
GROUP BY l.loan_type
ORDER BY total_portfolio_principal DESC;

-- Conclusion: Among active and defaulted loans, delinquency is highest in microloans: PAR 30 = 15.2%, NPL
--   = 12.7%. It is lowest in mortgages: PAR 30 = 5.8%, NPL = 1.0%. But mortgages are the largest
--   part of the portfolio (67.9 bn UZS, about 45%) while microloans are only 3.9 bn UZS (about
--   3%). For the whole portfolio PAR 30 = 7.4% and NPL = 3.0%. Note: outstanding balance is not
--   in the data, so amounts use the loan principal and are approximate.

-- ===== 7. NPL by branch =====
-- Question: For each branch: how many active and defaulted loans, and what is the NPL share (more than
--   90 days overdue) by amount?
-- Purpose: Find the branches with low loan quality.
-- Method: 3-table JOIN, GROUP BY, SUM + CASE

SELECT
    b.branch_name,
    COUNT(*) AS loan_count,
    SUM(l.principal_amount) AS total_portfolio_principal,
    ROUND(SUM(CASE WHEN l.days_past_due > 90 THEN l.principal_amount ELSE 0 END) * 100.0 / SUM(l.principal_amount), 1) AS npl_90_pct
FROM uz_bank.loans l
JOIN uz_bank.customers c ON l.customer_id = c.customer_id
JOIN uz_bank.branches b ON c.branch_id = b.branch_id
WHERE l.status IN ('Defaulted', 'Active')
GROUP BY b.branch_name
ORDER BY npl_90_pct DESC;

-- Conclusion: NPL ranges from 0.1% (Qarshi) to 7.8% (Yunusabad) across branches, against 3.0% overall.
--   Yunusabad has one of the largest portfolios (20.1 bn UZS) and the highest NPL; Bukhara is
--   second (5.8%). Branches have 53-152 loans and the ratio is by amount, so one large defaulted
--   loan can move it noticeably.

-- ===== 8. Top 3 borrowers per branch =====
-- Question: Who are the 3 customers with the largest total loan amount in each branch?
-- Purpose: Identify the main borrowers of each branch.
-- Method: Window function RANK() OVER (PARTITION BY ...)

SELECT
    full_name,
    branch_name,
    total_principal,
    branch_rank
FROM (
    SELECT
        c.full_name,
        b.branch_name,
        SUM(l.principal_amount) AS total_principal,
        RANK() OVER (PARTITION BY b.branch_name ORDER BY SUM(l.principal_amount) DESC) AS branch_rank
    FROM uz_bank.loans l
    JOIN uz_bank.customers c ON l.customer_id = c.customer_id
    JOIN uz_bank.branches b ON c.branch_id = b.branch_id
    GROUP BY b.branch_name, c.full_name, c.customer_id
) sub
WHERE branch_rank <= 3
ORDER BY branch_name, branch_rank;

-- Conclusion: The 3 largest borrowers of each branch are listed (36 rows). The largest borrower is Malika
--   Yoqubova (Samarkand Registan) with 1.365 bn UZS in loans. Note: names can repeat (e.g.
--   Madina Aliyeva), so customers are separated by customer_id.


-- ############################################################################
-- B. TRANSACTIONS AND VOLUME DYNAMICS
-- ############################################################################

-- ===== 9. Transaction failure rate =====
-- Question: What share of transactions failed, for each transaction type?
-- Purpose: Find which operation has the most problems.
-- Method: GROUP BY, SUM + CASE, percentage

SELECT
    t.txn_type,
    COUNT(*) AS total_txns,
    ROUND(SUM(CASE WHEN t.status = 'Failed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS failure_rate_pct
FROM uz_bank.transactions t
GROUP BY t.txn_type
ORDER BY failure_rate_pct DESC;

-- Conclusion: The failure rate is 4.0% for Transfer and POS Payment and 3.0% for Withdrawal. Deposits
--   almost never fail (0.1%). Problems are concentrated in operations where money leaves the
--   account.

-- ===== 10. Monthly transactions =====
-- Question: How many completed transactions are there each month and what is their total amount (in
--   UZS)?
-- Purpose: See how activity changes over time.
-- Method: TO_CHAR, GROUP BY, amount_uzs

SELECT
    TO_CHAR(t.txn_date, 'YYYY-MM') AS txn_month,
    COUNT(*) AS txn_count,
    SUM(t.amount_uzs) AS total_amount_uzs
FROM uz_bank.transactions t
WHERE t.status = 'Completed'
GROUP BY TO_CHAR(t.txn_date, 'YYYY-MM')
ORDER BY txn_month ASC;

-- Conclusion: Over 22 months the monthly completed amount grew from 6.2 bn UZS (Jan 2025) to 9.5 bn UZS
--   (Oct 2026), and the count from 1,196 to 2,491. The count rose in Nov and Dec 2025 (1,545 and
--   1,658).

-- ===== 11. Month-over-month growth (MoM) =====
-- Question: By what percent did the monthly transaction amount change compared with the previous month?
-- Purpose: Find the months of growth and decline.
-- Method: Window function LAG() OVER (ORDER BY ...)

SELECT
    TO_CHAR(t.txn_date, 'YYYY-MM') AS txn_month,
    SUM(t.amount_uzs) AS current_month_uzs,
    LAG(SUM(t.amount_uzs)) OVER (ORDER BY TO_CHAR(t.txn_date, 'YYYY-MM')) AS previous_month_uzs,
    ROUND(
        (SUM(t.amount_uzs) - LAG(SUM(t.amount_uzs)) OVER (ORDER BY TO_CHAR(t.txn_date, 'YYYY-MM'))) * 100.0
        / LAG(SUM(t.amount_uzs)) OVER (ORDER BY TO_CHAR(t.txn_date, 'YYYY-MM')),
    1) AS mom_growth_pct
FROM uz_bank.transactions t
WHERE t.status = 'Completed'
GROUP BY TO_CHAR(t.txn_date, 'YYYY-MM')
ORDER BY txn_month;

-- Conclusion: The monthly amount rose versus the previous month in 19 of 21 months, usually by 0.4% to
--   4.3%. The biggest rise was in Jan 2026 (+7.6%). There were only two declines: May 2025
--   (-2.8%) and Jul 2025 (-0.6%).

-- ===== 12. Year-over-year growth (YoY) =====
-- Question: By what percent did the completed transaction amount of Jan-Oct 2026 change compared with
--   the same period of 2025?
-- Purpose: Estimate the annual growth rate.
-- Method: SUM inside CASE, subquery

SELECT
    volume_2025_uzs,
    volume_2026_uzs,
    ROUND((volume_2026_uzs - volume_2025_uzs) * 100.0 / volume_2025_uzs, 1) AS yoy_growth_pct
FROM (
    SELECT
        SUM(CASE WHEN t.txn_date >= '2025-01-01' AND t.txn_date < '2025-11-01' THEN t.amount_uzs ELSE 0 END) AS volume_2025_uzs,
        SUM(CASE WHEN t.txn_date >= '2026-01-01' AND t.txn_date < '2026-11-01' THEN t.amount_uzs ELSE 0 END) AS volume_2026_uzs
    FROM uz_bank.transactions t
    WHERE t.status = 'Completed'
) sub;

-- Conclusion: Completed transactions in Jan-Oct 2026 total 86.1 bn UZS, against 67.0 bn UZS in the same
--   period of 2025, which is +28.4%. The data is synthetic, so this growth does not reflect real
--   bank growth.

-- ===== 13. RFM: top customers =====
-- Question: Score each customer 1-5 on last transaction date, number of transactions and total amount
--   (completed, in UZS), then list the 10 customers with the highest total score.
-- Purpose: Find the most valuable and most active customers.
-- Method: CTE (WITH), NTILE(5) OVER (ORDER BY ...)

WITH customer_rfm AS (
    SELECT
        a.customer_id,
        MAX(t.txn_date)::date AS last_txn_date,
        COUNT(*) AS txn_count,
        ROUND(SUM(t.amount_uzs)) AS total_amount_uzs,
        NTILE(5) OVER (ORDER BY MAX(t.txn_date)) AS recency_score,
        NTILE(5) OVER (ORDER BY COUNT(*), SUM(t.amount_uzs)) AS frequency_score,
        NTILE(5) OVER (ORDER BY SUM(t.amount_uzs)) AS monetary_score
    FROM uz_bank.transactions t
    JOIN uz_bank.accounts a ON t.account_id = a.account_id
    WHERE t.status = 'Completed'
    GROUP BY a.customer_id
)
SELECT
    customer_id,
    last_txn_date,
    txn_count,
    total_amount_uzs,
    recency_score,
    frequency_score,
    monetary_score,
    (recency_score + frequency_score + monetary_score) AS total_rfm_score
FROM customer_rfm
ORDER BY total_rfm_score DESC, total_amount_uzs DESC
LIMIT 10;

-- Conclusion: Among 1,974 customers, the top 10 by RFM score all reached 15 out of 15: last transaction in
--   Oct 2026, 28 to 58 transactions and 397 to 633 mln UZS in total. Because many customers
--   share a score of 15, they were ordered by total amount. Such customers could be offered
--   dedicated service.


-- ############################################################################
-- C. CUSTOMERS AND ACTIVITY
-- ############################################################################

-- ===== 14. Customers by region =====
-- Question: How many customers does each region have and what is the average monthly income?
-- Purpose: See the geography of the customer base.
-- Method: JOIN, GROUP BY, AVG

SELECT
    b.region,
    COUNT(c.customer_id) AS customer_count,
    ROUND(AVG(c.monthly_income), 1) AS avg_monthly_income
FROM uz_bank.customers c
JOIN uz_bank.branches b ON c.branch_id = b.branch_id
GROUP BY b.region
ORDER BY b.region DESC;

-- Conclusion: Most customers are in Tashkent: 712 (35.6% of 2,000). Other regions have 87 to 197
--   customers. Average monthly income ranges from 6.9 mln UZS (Karakalpakstan) to 8.1 mln UZS
--   (Fergana).

-- ===== 15. Accounts by status and currency =====
-- Question: For each account status (Active, Frozen, Closed): how many UZS and how many USD accounts are
--   there?
-- Purpose: Understand the structure of accounts.
-- Method: GROUP BY, SUM + CASE

SELECT
    a.status,
    SUM(CASE WHEN a.currency = 'UZS' THEN 1 ELSE 0 END) AS uzs_accounts,
    SUM(CASE WHEN a.currency = 'USD' THEN 1 ELSE 0 END) AS usd_accounts,
    COUNT(*) AS total_accounts
FROM uz_bank.accounts a
GROUP BY a.status
ORDER BY total_accounts DESC;

-- Conclusion: Of 3,087 accounts, 93.6% are active (2,889), 4.5% closed (139) and 1.9% frozen (59). There
--   are 248 USD accounts (8.0%). The UZS/USD split is similar across statuses.

-- ===== 16. Inactive customers and accounts =====
-- Question: How many customers never took a loan and how many accounts have no transactions?
-- Purpose: Find inactive customers (a chance to sell new products).
-- Method: LEFT JOIN, IS NULL, UNION ALL

SELECT
    'Customers without loans' AS metric_name,
    COUNT(DISTINCT c.customer_id) AS entity_count
FROM uz_bank.customers c
LEFT JOIN uz_bank.loans l ON l.customer_id = c.customer_id
WHERE l.loan_id IS NULL

UNION ALL

SELECT
    'Accounts without transactions' AS metric_name,
    COUNT(DISTINCT a.account_id) AS entity_count
FROM uz_bank.accounts a
LEFT JOIN uz_bank.transactions t ON t.account_id = a.account_id
WHERE t.transaction_id IS NULL;

-- Conclusion: 981 customers (49.1%) never took a loan, which is an opportunity to sell new credit
--   products. 209 accounts (6.8%) have no transactions at all.

-- ===== 17. Monthly active customers =====
-- Question: How many customers made at least one completed transaction in each month?
-- Purpose: See whether the number of active customers is growing or falling.
-- Method: COUNT(DISTINCT), JOIN, TO_CHAR

SELECT
    TO_CHAR(t.txn_date, 'YYYY-MM') AS txn_month,
    COUNT(DISTINCT a.customer_id) AS active_customers
FROM uz_bank.transactions t
JOIN uz_bank.accounts a ON t.account_id = a.account_id
WHERE t.status = 'Completed'
GROUP BY TO_CHAR(t.txn_date, 'YYYY-MM')
ORDER BY txn_month;

-- Conclusion: Monthly active customers (at least one completed transaction) grew from 932 (Jan 2025) to
--   1,369 (Oct 2026), which is +46.9%. There were small dips in Jul and Oct 2025 and in Jan and
--   Feb 2026.
