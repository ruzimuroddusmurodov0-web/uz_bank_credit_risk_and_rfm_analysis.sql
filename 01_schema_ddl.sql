-- ============================================================================
-- PROJECT: Retail Bank: Credit Risk, Transactions and Customer Analytics (SQL)
-- FILE: 01_schema_ddl.sql
-- DATABASE: PostgreSQL
-- NOTE: All tables are created in a separate "uz_bank" schema and do not touch
--       other schemas. Only the uz_bank schema is dropped and recreated.
-- ============================================================================

DROP SCHEMA IF EXISTS uz_bank CASCADE;
CREATE SCHEMA uz_bank;

-- 1. Branches
CREATE TABLE uz_bank.branches (
    branch_id       SERIAL PRIMARY KEY,
    branch_name     VARCHAR(100) NOT NULL,
    region          VARCHAR(50)  NOT NULL,
    opened_date     DATE         NOT NULL
);

-- 2. Customers
CREATE TABLE uz_bank.customers (
    customer_id     SERIAL PRIMARY KEY,
    full_name       VARCHAR(120) NOT NULL,
    birth_date      DATE         NOT NULL,
    gender          VARCHAR(10)  NOT NULL CHECK (gender IN ('Male', 'Female')),
    monthly_income  NUMERIC(14, 2) NOT NULL CHECK (monthly_income >= 0),   -- in UZS
    credit_score    INT          NOT NULL CHECK (credit_score BETWEEN 300 AND 850),
    branch_id       INT          NOT NULL REFERENCES uz_bank.branches(branch_id),
    registered_at   DATE         NOT NULL
);

-- 3. Accounts
CREATE TABLE uz_bank.accounts (
    account_id      SERIAL PRIMARY KEY,
    customer_id     INT          NOT NULL REFERENCES uz_bank.customers(customer_id),
    account_type    VARCHAR(30)  NOT NULL CHECK (account_type IN ('Checking', 'Savings', 'Debit Card')),
    currency        VARCHAR(3)   NOT NULL CHECK (currency IN ('UZS', 'USD')),
    balance         NUMERIC(16, 2) NOT NULL DEFAULT 0,                      -- in account currency
    status          VARCHAR(20)  NOT NULL CHECK (status IN ('Active', 'Frozen', 'Closed')),
    opened_at       DATE         NOT NULL
);

-- 4. Transactions
CREATE TABLE uz_bank.transactions (
    transaction_id  SERIAL PRIMARY KEY,
    account_id      INT          NOT NULL REFERENCES uz_bank.accounts(account_id),
    txn_type        VARCHAR(20)  NOT NULL CHECK (txn_type IN ('Deposit', 'Withdrawal', 'Transfer', 'POS Payment')),
    category        VARCHAR(40)  NOT NULL,
    amount          NUMERIC(16, 2) NOT NULL CHECK (amount > 0),             -- in account currency
    amount_uzs      NUMERIC(18, 2) NOT NULL CHECK (amount_uzs > 0),         -- in UZS (1 USD = 12,500 UZS)
    txn_date        TIMESTAMP    NOT NULL,
    status          VARCHAR(20)  NOT NULL CHECK (status IN ('Completed', 'Failed', 'Pending'))
);

-- 5. Loans
CREATE TABLE uz_bank.loans (
    loan_id           SERIAL PRIMARY KEY,
    customer_id       INT          NOT NULL REFERENCES uz_bank.customers(customer_id),
    loan_type         VARCHAR(30)  NOT NULL CHECK (loan_type IN ('Consumer', 'Auto', 'Mortgage', 'Microloan')),
    principal_amount  NUMERIC(16, 2) NOT NULL CHECK (principal_amount > 0), -- in UZS
    interest_rate     NUMERIC(5, 2)  NOT NULL CHECK (interest_rate > 0),    -- annual %
    term_months       INT          NOT NULL CHECK (term_months > 0),
    issued_date       DATE         NOT NULL,
    status            VARCHAR(20)  NOT NULL CHECK (status IN ('Active', 'Paid Off', 'Defaulted')),
    days_past_due     INT          NOT NULL DEFAULT 0 CHECK (days_past_due >= 0)
);

-- Performance indexes
CREATE INDEX idx_customers_branch       ON uz_bank.customers(branch_id);
CREATE INDEX idx_accounts_customer      ON uz_bank.accounts(customer_id);
CREATE INDEX idx_transactions_acc_date  ON uz_bank.transactions(account_id, txn_date);
CREATE INDEX idx_loans_customer_status  ON uz_bank.loans(customer_id, status);
