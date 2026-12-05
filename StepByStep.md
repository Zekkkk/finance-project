# Personal Finance Data Project: Step by Step

Run all commands in the Mac Terminal. Replace `yourpassword` with the password you chose.

---

## Part 1: Project Setup

### Step 1.1: Create the project folder and virtual environment

```bash
cd ~
mkdir -p Personal-Finance
cd Personal-Finance
python3 -m venv venv
source venv/bin/activate
```

You should see `(venv)` at the start of your terminal line.

### Step 1.2: Install the Python libraries

```bash
pip install pandas sqlalchemy psycopg2-binary
```

---

## Part 2: Get the Dataset

### Step 2.1: Download the dataset

1. Go to Kaggle and search for **"Synthetic Financial Datasets for Fraud Detection" (PaySim)**.
2. Download the CSV file.

### Step 2.2: Put the file in the project

```bash
mkdir -p data
mv ~/Downloads/*.csv data/transactions.csv
```

If the downloaded file has a different name, adjust the `*.csv` part.

### Step 2.3: Check the file

```bash
ls -lh data/
```

You should see `transactions.csv` (about 471 MB).

### Step 2.4: Explore the data

Create a file called `explore.py` in the project folder:

```bash
cat > explore.py << 'EOF'
import pandas as pd

df = pd.read_csv("data/transactions.csv")
print(df.head())
print(df.info())
EOF
```

Run it:

```bash
python explore.py
```

Expected result: 6,362,620 rows and 11 columns.

---

## Part 3: Set Up the Database (Docker + PostgreSQL)

### Step 3.1: Start Docker Desktop

Open Docker Desktop from Applications and wait until it says it is running.

### Step 3.2: Create the PostgreSQL container

```bash
docker run --name finance-db -e POSTGRES_PASSWORD=yourpassword -p 5432:5432 -d postgres:15
```

### Step 3.3: Create the `finance` database

```bash
docker exec -it finance-db psql -U postgres -c "CREATE DATABASE finance;"
```

You should see `CREATE DATABASE`.

> **Note:** If you already created your container as `finannce-db` (with the extra "n"), use that name everywhere below instead of `finance-db`.

### Step 3.4: Start the container later (only if it stopped)

```bash
docker start finance-db
```

### Step 3.5: Open the database shell

```bash
docker exec -it finance-db psql -U postgres -d finance
```

You will see the prompt `finance=#`.

### Step 3.6: Create the table

Paste this at the `finance=#` prompt. Press Enter at the end:

```sql
CREATE TABLE transactions (
    step              INT,
    type              VARCHAR(20),
    amount            NUMERIC(15,2),
    name_orig         VARCHAR(20),
    oldbalance_orig   NUMERIC(15,2),
    newbalance_orig   NUMERIC(15,2),
    name_dest         VARCHAR(20),
    oldbalance_dest   NUMERIC(15,2),
    newbalance_dest   NUMERIC(15,2),
    is_fraud          SMALLINT,
    is_flagged_fraud  SMALLINT
);
```

You should see `CREATE TABLE`.

### Step 3.7: Check the table

```sql
\dt
```

You should see `transactions` in the list.

### Step 3.8: Exit the database shell

```sql
\q
```

> **Tip:** If psql gets stuck waiting for input, press `Ctrl+C`, then type `\q`.

---

## Part 4: Put the Project on GitHub (Terminal Only)

### Step 4.1: Check that Git and GitHub CLI are installed

```bash
git --version
gh --version
```

If `gh` is missing, install it from https://cli.github.com, then log in:

```bash
gh auth login
```

Choose **GitHub.com**, **HTTPS**, and log in through the browser.

### Step 4.2: Create the `.gitignore` file

This keeps the large data file and the virtual environment out of GitHub:

```bash
printf "data/\nvenv/\n" > .gitignore
```

### Step 4.3: Create a README

```bash
echo "# Personal Finance Data Project" > README.md
echo "Dataset: Kaggle PaySim (Synthetic Financial Datasets for Fraud Detection). Save it as data/transactions.csv." >> README.md
```

### Step 4.4: Initialize Git and make the first commit

```bash
git init
git add .
git status
git commit -m "Initial commit: project setup"
```

Check the `git status` output before committing. `data/` and `venv/` should **not** be listed.

### Step 4.5: Create the GitHub repository and push

```bash
gh repo create finance-project --public --source=. --remote=origin --push
```

Use `--private` instead of `--public` if you want the repo to be private.

### Step 4.6: Verify

```bash
git remote -v
git log --oneline
```

---

## Part 5: Load the Data into PostgreSQL (Next Step)

This step is not written yet. It will load the 6.3 million rows from `data/transactions.csv` into the `transactions` table in chunks, so your Mac doesn't run out of memory.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `database "finannce" does not exist` | You used the wrong name. Use `finance`. |
| `No such container` | Run `docker ps -a` to see your container's real name. |
| `Did not find any relations` after creating a table | The table failed. Check for typos and run `CREATE TABLE` again. |
| `--push enabled but no commits found` | Run the Part 4.4 commands first, then Step 4.5. |
| psql is stuck | Press `Ctrl+C`, then type `\q`. |