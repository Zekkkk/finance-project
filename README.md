# Personal Finance Data Pipeline

This project puts about 6.3 million simulated mobile money transactions into PostgreSQL, then uses SQL to see if there are any patterns in fraud.

## Dataset

The dataset is [PaySim: Synthetic Financial Datasets for Fraud Detection](https://www.kaggle.com/datasets/ealaxi/paysim1), available on Kaggle. Download the CSV and save it as `data/transactions.csv`. It is about 471 MB, which is why it is not included in this repository.

## Requirements

- Python 3.10 or later
- Docker Desktop
- PostgreSQL 15, running in Docker

## Setup

1. Start by cloning the repository and moving into the project folder:

   ```bash
   git clone https://github.com/Zekkkk/finance-project.git
   cd finance-project
   ```

2. Set up a virtual environment and install the Python packages:

   ```bash
   python3 -m venv venv
   source venv/bin/activate
   pip install pandas sqlalchemy psycopg2-binary
   ```

3. Start PostgreSQL in Docker. Port 5434 is used so it does not conflict with a local PostgreSQL installation. Replace `yourpassword` with whatever password you want:

   ```bash
   docker run --name finance-db -e POSTGRES_PASSWORD=yourpassword -p 5434:5432 -d postgres:15
   ```

4. Create the database and the table:

   ```bash
   docker exec -it finance-db psql -U postgres -c "CREATE DATABASE finance;"
   docker exec -it finance-db psql -U postgres -d finance -c "CREATE TABLE transactions (step INT, type VARCHAR(20), amount NUMERIC(15,2), name_orig VARCHAR(20), oldbalance_orig NUMERIC(15,2), newbalance_orig NUMERIC(15,2), name_dest VARCHAR(20), oldbalance_dest NUMERIC(15,2), newbalance_dest NUMERIC(15,2), is_fraud SMALLINT, is_flagged_fraud SMALLINT);"
   ```

5. Before running it, make sure `load_data.py` uses the same password.

## Load the Data

`load_data.py` reads the CSV 50,000 rows at a time and inserts each chunk into the `transactions` table. That way, the full file does not need to fit in memory all at once.

```bash
python3 load_data.py
```

Loading the data usually takes 10 to 30 minutes. After it is done, you can check the row count:

```bash
docker exec -it finance-db psql -U postgres -d finance -c "SELECT COUNT(*) FROM transactions;"
```

The result should be `6362620`.

## Analysis

The queries below come from `queries.sql`. You can run the whole file with:

```bash
docker exec -i finance-db psql -U postgres -d finance < queries.sql
```

One small detail: the loader makes the `amount` column a float instead of `NUMERIC`, so the average query casts it before rounding.

### Transactions by type

Payments and cash-outs make up most of the transactions.

| Type | Count |
|---|---|
| CASH_OUT | 2,237,500 |
| PAYMENT | 2,151,495 |
| CASH_IN | 1,399,284 |
| TRANSFER | 532,909 |
| DEBIT | 41,432 |

### Fraud by type

Fraud in this dataset only shows up in transfers and cash-outs.

| Type | Total | Fraud | Fraud rate |
|---|---|---|---|
| TRANSFER | 532,909 | 4,097 | 0.77% |
| CASH_OUT | 2,237,500 | 4,116 | 0.18% |
| CASH_IN, DEBIT, PAYMENT | 3,624,211 | 0 | 0% |

### How well the built-in flag works

PaySim includes a built-in fraud flag in the `is_flagged_fraud` column. Here is how that flag compares with the actual `is_fraud` label:

| is_fraud | is_flagged_fraud | Transactions |
|---|---|---|
| 0 | 0 | 6,354,407 |
| 1 | 0 | 8,197 |
| 1 | 1 | 16 |

The flag caught 16 of 8,213 fraudulent transactions, or about 0.2%. It never flagged a legitimate transaction, so its precision is perfect. It still missed almost all of the fraud, which means its recall is very low.

### Average transaction size by type

| Type | Average amount |
|---|---|
| TRANSFER | 910,647.01 |
| CASH_OUT | 176,273.96 |
| CASH_IN | 168,920.24 |
| PAYMENT | 13,057.60 |
| DEBIT | 5,483.67 |

Transfers are much larger than the other transaction types. Fraud only appears in transfers and cash-outs, so the fraudulent transactions are among the biggest ones.

### Fraud that empties the account

Out of 8,213 fraudulent transactions, 8,053 (about 98%) leave the originating account with a balance of zero. In this dataset, fraud is mostly about draining an account in one step.

## Example Queries

The SQL used for the analysis is in `queries.sql`.

## Project Structure

```
finance-project/
├── data/                # Dataset (not committed)
├── explore.py           # Initial look at the CSV
├── load_data.py         # Loads the CSV into PostgreSQL
├── queries.sql          # Analysis queries
└── README.md
```