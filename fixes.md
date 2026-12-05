# Docker and Database Setup: Commands, Fixes, and Why

This covers every Docker and database command  used, what it did, and the problems  fixed along the way.

---

## 1. Checking Docker

**`docker ps`**
Lists containers that are currently running. Use it to confirm your database is up.

**`docker ps -a`**
Lists all containers, including stopped ones. Use it when a container is missing or you're not sure of its state.

**Problem:** `failed to connect to the docker API`
**Why:** Docker Desktop wasn't running.
**Fix:** Open Docker Desktop and wait for it to finish starting.

---

## 2. Creating the PostgreSQL Container

**`docker run --name finance-db -e POSTGRES_PASSWORD=3452 -p 5434:5432 -d postgres:15`**

| Part | Meaning |
|---|---|
| `docker run` | Create and start a new container |
| `--name finance-db` | Give it a name you can use in later commands |
| `-e POSTGRES_PASSWORD=3452` | Set the password for the `postgres` user |
| `-p 5434:5432` | Connect port 5434 on your Mac to port 5432 inside the container |
| `-d` | Run in the background |
| `postgres:15` | The PostgreSQL 15 image to use |

**Problem:** `docker start finannce-db` and `docker exec ... finance` gave "does not exist" errors.
**Why:** The container and database names had typos (`finannce` with two n's). The database name must be `finance`.
**Fix:** Use the correct name everywhere, or check the name with `docker ps -a`.

**Problem:** The database was never created, and `OSTGRES_DB` was misspelled in the original `docker run` command.
**Why:** The variable is `POSTGRES_DB`, so the setting was ignored.
**Fix:** Create the database manually:
```bash
docker exec -it finance-db psql -U postgres -c "CREATE DATABASE finance;"
```

**Problem:** `Error response from daemon: No such container: finance-db`
**Why:** The container had a different name at that point.
**Fix:** Use `docker ps -a` to see the real name.

**Problem:** `ports are not available: bind: address already in use` on port 5433
**Why:** Another program was using that port.
**Fix:** Use a different host port. We used 5434.

**Problem:** `Conflict. The container name "/finance-db" is already in use`
**Why:** A container with that name still existed, even though it was never running.
**Fix:**
```bash
docker rm -f finance-db
```

---

## 3. Using the Database

**`docker exec -it <container> psql -U postgres -d finance`**
Opens the PostgreSQL shell inside the container.
- `docker exec` runs a command inside a running container
- `-it` makes it interactive
- `psql` is the PostgreSQL command-line tool
- `-U postgres` logs in as the `postgres` user
- `-d finance` connects to the `finance` database

**`docker exec -it <container> psql -U postgres -c "SQL"`**
Runs one SQL command without opening the shell. We used this to create the database and check row counts.

**`\dt`**
Lists tables inside psql. Used to confirm `transactions` existed.

**`\q`**
Exits psql.

**Problem:** psql got stuck after a typo in `CREATE TABLE`
**Why:** The missing parenthesis made psql wait for the rest of the statement. The shell also doesn't understand `clear` inside psql.
**Fix:** Press `Ctrl+C`, then type `\q`. Paste SQL statements in full.

---

## 4. Port Conflicts with Your Mac's PostgreSQL

**`lsof -nP -iTCP:5432 -sTCP:LISTEN`**
Shows which program is using port 5432.

**Problem:** A `postgres` process (from Homebrew PostgreSQL 14) kept taking port 5432, so the Python loader connected to the wrong server and said `database "finance" does not exist`.
**Why:** The Mac's own PostgreSQL was running alongside Docker. Both were trying to use the same port.

**Commands used while troubleshooting:**
- `brew services stop postgresql@15`: wrong name. The installed version was 14.
- `pg_ctl -D <data directory> stop`: stopped the server, but it restarted.
- `kill -9 <PID>`: forced the process to stop, but it restarted with a new PID.
- `launchctl list`: used to find a background service that restarts it. Not needed in the end.

**Fix:** Move Docker to a port that wasn't in use (5434), so it no longer competes with the Mac's PostgreSQL.

---

## 5. Python Connection Errors

**Problem:** `ModuleNotFoundError: No module named 'psycopg'`
**Why:** SQLAlchemy defaults to the `psycopg` driver, but we installed `psycopg2-binary`.
**Fix:** Change the URL prefix:
```python
DB_URL = "postgresql+psycopg2://..."
```

**Problem:** `SyntaxError` on `DB_URL` line
**Why:** Pasting joined two lines into one, so `DB_URL` and `CSV_PATH` ended up on the same line.
**Fix:** Put a line break between them. Check with `cat -n load_data.py`.

**Problem:** `database "finannce" does not exist` even after fixing the name
**Why:** The URL still had the typo.
**Fix:** Check the file with `grep DB_URL load_data.py` and correct it.

**Final working URL:**
```python
DB_URL = "postgresql+psycopg2://postgres:3452@localhost:5434/finance"
```

---

## 6. Verification Commands

**Row count:**
```bash
docker exec -it finance-db psql -U postgres -d finance -c "SELECT COUNT(*) FROM transactions;"
```
Expected result: `6362620`

**Count by transaction type:**
```bash
docker exec -it finance-db psql -U postgres -d finance -c "SELECT type, COUNT(*) FROM transactions GROUP BY type ORDER BY COUNT(*) DESC;"
```

**Fraud rate by type:**
```bash
docker exec -it finance-db psql -U postgres -d finance -c "SELECT type, COUNT(*) AS total, SUM(is_fraud) AS fraud_count, ROUND(100.0 * SUM(is_fraud) / COUNT(*), 3) AS fraud_pct FROM transactions GROUP BY type ORDER BY fraud_pct DESC;"
```

**Clear the table before reloading:**
```bash
docker exec -it finance-db psql -U postgres -d finance -c "TRUNCATE transactions;"
```

---

## 7. Quick Reference

| Task | Command |
|---|---|
| Check running containers | `docker ps` |
| Check all containers | `docker ps -a` |
| Start a stopped container | `docker start finance-db` |
| Stop a container | `docker stop finance-db` |
| Delete a container | `docker rm -f finance-db` |
| Open database shell | `docker exec -it finance-db psql -U postgres -d finance` |
| See what's using a port | `lsof -nP -iTCP:5434 -sTCP:LISTEN` |