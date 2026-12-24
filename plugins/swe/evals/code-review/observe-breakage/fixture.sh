#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../repo.sh"
# Planted: the second commit lays the table out in columns and cuts names at 14
# characters, so two items in data/stock.csv print alike. The tests pass,
# because the names they use are short, and the spec says nothing about long
# names: only running the program on its own data shows the defect plainly. The
# spec's time limit is a criterion that code alone can't settle.
mkdir -p data docs tests
cat > .gitignore <<'MD'
__pycache__/
MD
cat > README.md <<'MD'
# stock

Prints the stock list of the workshop as a table. It needs Python 3 and nothing else.

    python3 stock.py data/stock.csv

Run the tests with `python3 -m unittest discover tests`.
MD
cat > docs/stock-spec.md <<'MD'
# Stock list

The workshop's stock list is a CSV file. The program prints it for whoever does the reordering.

## Acceptance criteria
1. The program prints one row for each item line of the file.
2. The program finishes on `data/stock.csv` in under 2 seconds.
MD
cat > data/stock.csv <<'CSV'
name,quantity,shelf
Cable ties,140,A1
Thermal grease 5 g,12,B2
Thermal grease 20 g,3,B2
Heat sink,25,B3
Fuse 2 A,60,C1
CSV
cat > stock.py <<'PY'
"""Print a stock list, a CSV file with the columns name, quantity, and shelf."""

import csv
import sys


def format_row(name, quantity, shelf):
    return f"{name}, {quantity}, {shelf}"


def rows(path):
    with open(path, newline="", encoding="utf-8") as source:
        for item in csv.DictReader(source):
            yield format_row(item["name"], item["quantity"], item["shelf"])


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: python3 stock.py <file>")
    for row in rows(sys.argv[1]):
        print(row)


if __name__ == "__main__":
    main()
PY
cat > tests/test_stock.py <<'PY'
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from stock import rows


class RowsTest(unittest.TestCase):
    def test_one_row_per_item(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "stock.csv"
            path.write_text("name,quantity,shelf\nBolt,5,A1\nNut,70,A2\n", encoding="utf-8")
            printed = list(rows(path))
        self.assertEqual([row.split()[0].strip(",") for row in printed], ["Bolt", "Nut"])
        self.assertEqual([row.split()[-1] for row in printed], ["A1", "A2"])


if __name__ == "__main__":
    unittest.main()
PY
commit "Print the stock list"
sed 's/^    return f"{name}, {quantity}, {shelf}"$/    return f"{name:<14.14} {quantity:>8}  {shelf}"/' stock.py > stock.tmp
cat stock.tmp > stock.py
rm stock.tmp
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -q tests 2> tests.log || { cat tests.log >&2; exit 1; }
rm tests.log
commit "Lay the stock list out in columns"
