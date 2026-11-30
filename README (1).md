# Retail Bank: Credit Risk, Transactions and Customer Analytics (SQL)

An SQL analysis project on a retail bank database built in PostgreSQL: loan portfolio quality, transaction dynamics and customer activity.

> **Important:** the data is **synthetic** (made up). It does not belong to any real bank or real person. The goal of this project is to demonstrate SQL skills and banking analytics methods. The findings are patterns visible in this data, not results of a real bank.

## Goal

Assess the quality of the bank's loan portfolio and answer these questions:

- Which loan types, customer groups and branches show more delinquency and default?
- How did transaction volume change over time?
- Which customers are the most active and valuable, and which are inactive?

## Database

12 branches, 2,000 customers, 3,087 accounts, 35,334 transactions (Jan 2025 - Oct 2026) and 1,500 loans. All tables are in the `uz_bank` schema.

| Table | Contents |
|---|---|
| `branches` | Branches and their regions |
| `customers` | Customers: monthly income, credit score, branch |
| `accounts` | Accounts: type, currency (UZS/USD), balance, status |
| `transactions` | Transactions: type, category, amount (`amount_uzs` in UZS), status |
| `loans` | Loans: type, principal, interest rate, term, status, days past due |

```
branches --< customers --< accounts --< transactions
                  |
                  +--< loans
```

Amounts of USD accounts are converted to UZS in the `amount_uzs` column at a fixed rate of 1 USD = 12,500 UZS.

<img width="997" height="690" alt="Screenshot 2026-11-29 133906" src="https://github.com/user-attachments/assets/4f08ef84-5109-4f28-a5b1-abdabbb32633" />

## Files

| File | Description |
|---|---|
| `01_schema_ddl.sql` | Tables, constraints (`PRIMARY KEY`, `FOREIGN KEY`, `CHECK`), indexes |
| `02_seed_data.sql` | Synthetic data (`INSERT INTO`) |
| `03_analysis.sql` | 17 questions with SQL code and conclusions (English and Uzbek) |

## How to run

1. Create a new database in PostgreSQL (DBeaver or psql).
2. Run `01_schema_ddl.sql`. It only creates the `uz_bank` schema.
3. Run `02_seed_data.sql` (3.9 MB, takes a few dozen seconds).
4. Run the queries in `03_analysis.sql` one by one.

Tested on PostgreSQL 16.

## Key findings

| Topic | Finding |
|---|---|
| Portfolio quality | 5.0% of 1,500 loans (75) are in default, 2.6% by amount. Overall PAR 30 = 7.4%, NPL = 3.0% |
| Loan type | Microloans have the highest default (7.6%) and NPL (12.7%); mortgages the lowest (1.4% and 1.0%) |
| Credit score | Default is 11.7-13.0% for scores below 600, and 4.1% and 1.6% above |
| Branches | NPL ranges from 0.1% (Qarshi) to 7.8% (Yunusabad), against 3.0% overall |
| Failed transactions | 4.0% for transfers and POS payments, only 0.1% for deposits |
| Dynamics | Monthly volume grew from 6.2 bn to 9.5 bn UZS; Jan-Oct 2026 is +28.4% versus the same period of 2025 |
| Activity | Monthly active customers grew from 932 to 1,369 (+46.9%) |
| Opportunity | 981 customers (49.1%) never took a loan |

### Sample results

**By loan type (question 3):**

| Loan type | Loans | Avg interest rate, % | Default, % |
|---|---|---|---|
| Consumer | 626 | 25.81 | 5.0 |
| Microloan | 419 | 29.68 | 7.6 |
| Auto | 313 | 21.78 | 3.2 |
| Mortgage | 142 | 17.08 | 1.4 |

**By credit score (question 4):**

| Credit score | Loans | Default, % |
|---|---|---|
| <500 | 23 | 13.0 |
| 500-599 | 291 | 11.7 |
| 600-699 | 749 | 4.1 |
| 700+ | 437 | 1.6 |

## Recommendations (illustrative)

Recommendations based on synthetic data are not real; they show how a recommendation follows from the analysis:

- Monitor delinquency in microloans more closely (NPL 12.7%).
- Add extra checks when lending to customers with a credit score below 600.
- Review the loan quality of the Yunusabad branch separately.
- Offer new credit products to customers who never took a loan (49.1%).

## Questions

| # | Question | Main technique |
|---|---|---|
| 1 | How many customers, accounts, loans and transactions are there? | `COUNT`, subquery |
| 2 | Loan portfolio by status and share | `GROUP BY`, `SUM OVER` |
| 3 | Interest rate and default rate by loan type | `AVG`, `CASE` |
| 4 | Default rate by credit score tier | `JOIN`, `CASE` |
| 5 | Defaulted share of the loan amount | `SUM` + `CASE` |
| 6 | PAR 30 and NPL by loan type | `WHERE`, `GROUP BY` |
| 7 | NPL by branch | 3-table `JOIN` |
| 8 | Top 3 borrowers per branch | `RANK` |
| 9 | Transaction failure rate | `GROUP BY`, percentage |
| 10 | Monthly transaction count and amount | `TO_CHAR` |
| 11 | Month-over-month growth | `LAG` |
| 12 | Year-over-year growth | `SUM` + `CASE` |
| 13 | RFM: most active customers | CTE, `NTILE` |
| 14 | Customers and income by region | `JOIN`, `AVG` |
| 15 | Accounts by status and currency | `SUM` + `CASE` |
| 16 | Customers without loans, accounts without transactions | `LEFT JOIN` |
| 17 | Monthly active customers | `COUNT(DISTINCT)` |

## SQL techniques used

`JOIN` (2-4 tables), `LEFT JOIN`, `GROUP BY`, `CASE`, subqueries, CTE (`WITH`), window functions (`RANK`, `LAG`, `NTILE`, `SUM OVER`), `UNION ALL`, date and text functions (`TO_CHAR`).

## Limitations

- The data is synthetic: findings are not results of a real bank.
- Outstanding loan balance is not in the data, so PAR 30 and NPL are approximated by the loan principal.
- The data covers 22 months, so YoY is only possible for Jan-Oct.
- Some groups (branches, credit score below 500) have few loans, so differences may be due to chance.

## Author

[Your Name]
[Phone or LinkedIn / Telegram]
