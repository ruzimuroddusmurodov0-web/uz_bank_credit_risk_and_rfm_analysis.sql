-- ============================================================================
-- 1. SCHEMA & TABLES CREATION (uz_bank)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS uz_bank;

DROP TABLE IF EXISTS uz_bank.transactions;
DROP TABLE IF EXISTS uz_bank.loans;
DROP TABLE IF EXISTS uz_bank.accounts;
DROP TABLE IF EXISTS uz_bank.customers;
DROP TABLE IF EXISTS uz_bank.branches;

CREATE TABLE uz_bank.branches (
    branch_id SERIAL PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL,
    region VARCHAR(100) NOT NULL
);

CREATE TABLE uz_bank.customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    branch_id INT REFERENCES uz_bank.branches(branch_id),
    credit_score INT NOT NULL,
    monthly_income NUMERIC(15, 2) NOT NULL
);

CREATE TABLE uz_bank.accounts (
    account_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES uz_bank.customers(customer_id),
    currency VARCHAR(10) NOT NULL, -- 'UZS', 'USD'
    status VARCHAR(20) NOT NULL,   -- 'Active', 'Closed', 'Frozen'
    balance NUMERIC(18, 2) NOT NULL DEFAULT 0
);

CREATE TABLE uz_bank.loans (
    loan_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES uz_bank.customers(customer_id),
    loan_type VARCHAR(50) NOT NULL,
    principal_amount NUMERIC(18, 2) NOT NULL,
    interest_rate NUMERIC(5, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,   -- 'Active', 'Closed', 'Defaulted'
    days_past_due INT NOT NULL DEFAULT 0
);

CREATE TABLE uz_bank.transactions (
    transaction_id SERIAL PRIMARY KEY,
    account_id INT REFERENCES uz_bank.accounts(account_id),
    txn_type VARCHAR(50) NOT NULL, -- 'Transfer', 'Payment', 'Withdrawal', 'Deposit'
    amount_uzs NUMERIC(18, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,   -- 'Completed', 'Failed', 'Pending'
    txn_date TIMESTAMP NOT NULL
);

-- ============================================================================
-- 2. SAMPLE DATA INSERTION (INSERT INTO)
-- ============================================================================
INSERT INTO uz_bank.branches (branch_name, region) VALUES
('Toshkent Markaziy', 'Toshkent shahri'),
('Chilonzor Filiali', 'Toshkent shahri'),
('Samarqand Registon', 'Samarqand'),
('Buxoro Ark', 'Buxoro'),
('Fargona Vodiy', 'Fargona');

INSERT INTO uz_bank.customers (full_name, branch_id, credit_score, monthly_income) VALUES
('Alisher Karimov', 1, 740, 18500000),
('Dilnoza Rahmonova', 1, 680, 12000000),
('Sardor Toshmatov', 2, 540, 7500000),
('Malika Sobirova', 3, 790, 22000000),
('Javohir Qodirov', 3, 470, 5200000),
('Nodira Islomova', 4, 630, 9800000),
('Bekzod Tursunov', 5, 710, 15000000),
('Zarina Yusupova', 2, 580, 6400000);

INSERT INTO uz_bank.accounts (customer_id, currency, status, balance) VALUES
(1, 'UZS', 'Active', 45000000),
(1, 'USD', 'Active', 3200),
(2, 'UZS', 'Active', 11500000),
(3, 'UZS', 'Frozen', 450000),
(4, 'UZS', 'Active', 89000000),
(4, 'USD', 'Active', 12500),
(5, 'UZS', 'Closed', 0),
(6, 'UZS', 'Active', 7300000),
(7, 'UZS', 'Active', 19400000),
(8, 'UZS', 'Closed', 0);

INSERT INTO uz_bank.loans (customer_id, loan_type, principal_amount, interest_rate, status, days_past_due) VALUES
(1, 'Mortgage', 350000000, 18.5, 'Active', 0),
(2, 'Auto Loan', 140000000, 22.0, 'Active', 45),
(3, 'Consumer Loan', 35000000, 26.5, 'Defaulted', 120),
(4, 'Business Loan', 500000000, 20.0, 'Active', 0),
(5, 'Microloan', 15000000, 29.0, 'Defaulted', 165),
(6, 'Auto Loan', 110000000, 23.0, 'Closed', 0),
(7, 'Consumer Loan', 45000000, 24.5, 'Active', 15);

INSERT INTO uz_bank.transactions (account_id, txn_type, amount_uzs, status, txn_date) VALUES
(1, 'Transfer', 12000000, 'Completed', '2025-05-14 10:20:00'),
(1, 'Payment', 4500000, 'Completed', '2026-04-10 14:15:00'),
(1, 'Transfer', 25000000, 'Completed', '2026-10-18 09:40:00'),
(3, 'Payment', 3200000, 'Completed', '2026-09-22 16:05:00'),
(3, 'Withdrawal', 1500000, 'Failed', '2026-10-01 11:30:00'),
(5, 'Transfer', 60000000, 'Completed', '2025-08-19 12:00:00'),
(5, 'Payment', 18500000, 'Completed', '2026-09-15 17:45:00'),
(5, 'Deposit', 40000000, 'Completed', '2026-10-25 13:10:00'),
(8, 'Payment', 2100000, 'Completed', '2026-08-11 15:20:00'),
(9, 'Transfer', 8500000, 'Completed', '2026-10-12 18:00:00');