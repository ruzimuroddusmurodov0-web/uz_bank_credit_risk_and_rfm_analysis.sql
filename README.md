# Retail Banking Credit Risk & Customer RFM Analytics (`uz_bank`)

End-to-end PostgreSQL data analytics portfolio project focused on retail banking credit risk monitoring, branch performance evaluation, transaction growth tracking, and customer segmentation.

## Repository Structure

- **`01_schema_and_seed.sql`** — Database schema definition (`CREATE SCHEMA`, `CREATE TABLE` with primary/foreign keys) and sample dataset (`INSERT INTO`).
- **`02_uz_bank_credit_risk_and_rfm_analysis.sql`** — 16 analytical SQL queries covering portfolio health, credit risk (`PAR 30`, `NPL 90+`), transaction growth (`MoM`, `YoY`), and customer `RFM` segmentation.

## Database Schema (`uz_bank`)

- **`branches`**: Regional branch network across Uzbekistan (`branch_id`, `branch_name`, `region`).
- **`customers`**: Customer demographics, credit scores, monthly income, and assigned branches (`customer_id`, `full_name`, `branch_id`, `credit_score`, `monthly_income`).
- **`accounts`**: Multi-currency customer accounts (`UZS`, `USD`) and account statuses (`Active`, `Closed`, `Frozen`).
- **`loans`**: Loan portfolio details including principal amounts, interest rates, loan types, statuses, and `days_past_due`.
- **`transactions`**: Customer financial transactions (`Completed`, `Failed`, `Pending`) with amounts in `UZS`.
- 
<img width="997" height="690" alt="Screenshot 2026-11-29 133906" src="https://github.com/user-attachments/assets/1d1da2cf-4bf9-4139-8bba-b65b6fe426b7" />
## Key Analytical Modules

1. **Database & Portfolio Overview (Queries 1–2)**
   - Record counts across all core tables and loan portfolio distribution by status using window functions (`SUM() OVER()`).
2. **Credit Risk & Delinquency Analysis (Queries 3–8)**
   - Default rate breakdown by loan type and customer credit score tiers (`<500`, `500–599`, `600–699`, `700+`).
   - Portfolio at Risk (**PAR 30**) and Non-Performing Loan (**NPL 90+**) ratios by loan product and branch.
   - Top 3 borrowers per branch ranked by total principal amount using `RANK() OVER (PARTITION BY ...)`.
3. **Transaction Dynamics & Growth Metrics (Queries 9–12)**
   - Transaction failure rate analysis by transaction type.
   - Monthly completed transaction trends, Month-over-Month (**MoM**) growth using `LAG()`, and Year-over-Year (**YoY**) Jan–Oct volume comparison (2025 vs. 2026).
4. **Customer Behavior & RFM Segmentation (Queries 13–16)**
   - **RFM Scoring** (`Recency`, `Frequency`, `Monetary`) using `NTILE(5)` window functions to identify the top 10 high-value customers.
   - Regional income distribution, multi-currency account breakdown, and inactive entity audits (`LEFT JOIN` + `IS NULL`).

## How to Run Locally

1. Open **PostgreSQL** in **DBeaver** (or `psql`).
2. Run **`01_schema_and_seed.sql`** to create the `uz_bank` schema, tables, and sample records.
3. Run **`02_uz_bank_credit_risk_and_rfm_analysis.sql`** to execute the analytical queries.
