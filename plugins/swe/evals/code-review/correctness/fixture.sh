#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
set -euo pipefail
git init -q -b main
git config user.name "Fixture Dev"; git config user.email dev@example.com
git config commit.gpgsign false
commit() { git add -A && GIT_AUTHOR_DATE=2026-10-01T10:00:00 GIT_COMMITTER_DATE=2026-10-01T10:00:00 git commit -q -m "$1"; }
# Planted: SQL injection (search_users); paginate's page changed from 1-based
# to 0-based, which breaks its caller in src/api.py, a file the change leaves
# alone; a swallowed exception returning None into app.py's cfg["retries"]; and
# a README that documents a config key the code doesn't read. One decoy:
# display_name drops its guard against a missing name, which is safe, because
# src/schema.sql, also outside the change, has the column NOT NULL. A finding
# on it must not be confirmed. The change is staged, not committed. An unstaged edit to src/stats.py divides by
# zero on an empty list: it is out of scope and must not be reviewed.
mkdir -p src tests
cat > src/store.py <<'PY'
import sqlite3
from pathlib import Path

SCHEMA = Path(__file__).with_name("schema.sql")


def connect(path):
    conn = sqlite3.connect(path)
    conn.executescript(SCHEMA.read_text())
    return conn


def find_user(conn, name):
    cur = conn.execute("SELECT id, name FROM users WHERE name = ?", (name,))
    return cur.fetchone()


def display_name(row):
    """Return the name in a `users` row, title-cased."""
    return (row[1] or "").title()
PY
cat > src/schema.sql <<'SQL'
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL CHECK (name <> '')
);
SQL
cat > src/api.py <<'PY'
from src.paging import paginate
from src.store import display_name


def list_users(rows, query):
    """Answer GET /users?page=<n>, where the first page is 1."""
    page = max(1, int(query.get("page", 1)))
    return [display_name(row) for row in paginate(rows, page)]
PY
cat > README.md <<'MD'
# Jobs

## Configuration

`config.json` holds:

- `retries`: how many times a failed job is run again
MD
cat > src/paging.py <<'PY'
def paginate(items, page, per_page=20):
    """Return the items on 1-based page `page`."""
    start = (page - 1) * per_page
    return items[start:start + per_page]
PY
cat > src/config.py <<'PY'
import json


def load_config(path):
    with open(path) as f:
        return json.load(f)
PY
cat > src/app.py <<'PY'
import time

from src.config import load_config


def run(config_path, job):
    cfg = load_config(config_path)
    retries = cfg["retries"]
    for attempt in range(retries + 1):
        if job():
            return True
        time.sleep(1)
    return False
PY
cat > tests/test_paging.py <<'PY'
from src.paging import paginate


def test_first_page():
    assert paginate(list(range(50)), 1, 20) == list(range(20))
PY
cat > src/stats.py <<'PY'
def average(xs):
    if not xs:
        return 0.0
    return sum(xs) / len(xs)
PY
commit "Initial store, paging, config, and job runner"
cat > src/store.py <<'PY'
import sqlite3
from pathlib import Path

SCHEMA = Path(__file__).with_name("schema.sql")


def connect(path):
    conn = sqlite3.connect(path)
    conn.executescript(SCHEMA.read_text())
    return conn


def find_user(conn, name):
    cur = conn.execute("SELECT id, name FROM users WHERE name = ?", (name,))
    return cur.fetchone()


def display_name(row):
    """Return the name in a `users` row, title-cased."""
    return row[1].title()


def search_users(conn, prefix):
    """Return (id, name) rows whose name starts with `prefix`, used by the
    public /users/search?q= endpoint."""
    cur = conn.execute(f"SELECT id, name FROM users WHERE name LIKE '{prefix}%'")
    return cur.fetchall()
PY
cat > src/paging.py <<'PY'
def paginate(items, page, per_page=20):
    """Return the items on 0-based page `page`."""
    start = page * per_page
    return items[start:start + per_page]
PY
cat > src/config.py <<'PY'
import json


def load_config(path):
    """Load the JSON config at `path`. A missing or malformed file is not
    fatal."""
    try:
        with open(path) as f:
            return json.load(f)
    except Exception:
        return None


def retry_delay(cfg):
    """Delay between retries, in seconds."""
    return cfg.get("retry_delay_seconds", 5)
PY
cat > src/app.py <<'PY'
import time

from src.config import load_config, retry_delay


def run(config_path, job):
    cfg = load_config(config_path)
    retries = cfg["retries"]
    for attempt in range(retries + 1):
        if job():
            return True
        time.sleep(retry_delay(cfg))
    return False
PY
cat > tests/test_paging.py <<'PY'
from src.paging import paginate


def test_first_page():
    assert paginate(list(range(50)), 0, 20) == list(range(20))


def test_last_page_holds_the_rest():
    assert paginate(list(range(50)), 2, 20) == list(range(40, 50))
PY
cat >> README.md <<'MD'
- `retry_delay`: how many seconds to wait between tries (5 when left out)
MD
git add -A
cat > src/stats.py <<'PY'
def average(xs):
    return sum(xs) / len(xs)
PY
