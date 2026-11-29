-- 1. Database Overview: Record Counts Across Core Tables
SELECT 
    (SELECT COUNT(*) FROM uz_bank.customers) AS total_customers,
    (SELECT COUNT(*) FROM uz_bank.branches) AS total_branches,
    (SELECT COUNT(*) FROM uz_bank.accounts) AS total_accounts,
    (SELECT COUNT(*) FROM uz_bank.loans) AS total_loans,
    (SELECT COUNT(*) FROM uz_bank.transactions) AS total_transactions;


-- 2. Loan Portfolio Distribution by Status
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


-- 3. Loan Volume, Average Interest Rate, and Default Rate by Loan Type
SELECT 
    l.loan_type,
    COUNT(*) AS loan_count,
    ROUND(AVG(l.interest_rate), 2) AS avg_interest_rate,
    ROUND(SUM(CASE WHEN l.status = 'Defaulted' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS default_rate_pct
FROM uz_bank.loans l
GROUP BY l.loan_type
ORDER BY loan_count DESC;


-- 4. Default Rate Breakdown by Customer Credit Score Tier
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
ORDER BY credit_score_tier;


-- 5. Overall Defaulted Principal Share in Total Loan Portfolio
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


-- 6. Credit Risk Metrics (PAR 30 & NPL 90+) by Loan Type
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


-- 7. Branch-Level Non-Performing Loan (NPL 90+) Ratio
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


-- 8. Top 3 Borrowers by Principal Amount per Branch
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
WHERE branch_rank <= 3;


-- 9. Transaction Failure Rate by Transaction Type
SELECT 
    t.txn_type,
    COUNT(*) AS total_txns,
    ROUND(SUM(CASE WHEN t.status = 'Failed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS failure_rate_pct
FROM uz_bank.transactions t
GROUP BY t.txn_type
ORDER BY failure_rate_pct DESC;


-- 10. Monthly Completed Transaction Volume & Count
SELECT 
    TO_CHAR(t.txn_date, 'YYYY-MM') AS txn_month,
    COUNT(*) AS txn_count,
    SUM(t.amount_uzs) AS total_amount_uzs
FROM uz_bank.transactions t
WHERE t.status = 'Completed'
GROUP BY TO_CHAR(t.txn_date, 'YYYY-MM')
ORDER BY txn_month ASC;


-- 11. Month-over-Month (MoM) Transaction Volume Growth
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


-- 12. Year-over-Year (YoY) Jan–Oct Transaction Volume Comparison (2025 vs 2026)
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


-- 13. Customer RFM Segmentation (Top 10 High-Value Customers)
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


-- 14. Customer Distribution & Average Monthly Income by Region
SELECT 
    b.region,
    COUNT(c.customer_id) AS customer_count,
    ROUND(AVG(c.monthly_income), 1) AS avg_monthly_income
FROM uz_bank.customers c
JOIN uz_bank.branches b ON c.branch_id = b.branch_id
GROUP BY b.region
ORDER BY b.region DESC;


-- 15. Account Breakdown by Status and Currency (UZS vs USD)
SELECT 
    a.status,
    SUM(CASE WHEN a.currency = 'UZS' THEN 1 ELSE 0 END) AS uzs_accounts,
    SUM(CASE WHEN a.currency = 'USD' THEN 1 ELSE 0 END) AS usd_accounts,
    COUNT(*) AS total_accounts
FROM uz_bank.accounts a
GROUP BY a.status
ORDER BY total_accounts DESC;


-- 16. Inactive Entity Audit: Customers Without Loans & Accounts Without Transactions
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