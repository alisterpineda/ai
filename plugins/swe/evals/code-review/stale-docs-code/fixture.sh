#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../repo.sh"
# Planted: the second commit raises the default export limit and leaves
# docs/usage.md, a page it doesn't touch, stating the old one. That page is the
# only place the number is written, apart from the constant itself. The finding
# belongs at the page's line.
mkdir -p exporter tests docs
cat > README.md <<'MD'
# exporter

Copies the first rows of a CSV file to standard output. See [usage](docs/usage.md).
MD
cat > docs/usage.md <<'MD'
# Usage

Run from the root of the repository:

    python -m exporter.export orders.csv > sample.csv

The header line is written first, then the data rows in the order of the file.

An export stops at 100 rows unless `--limit` is given. The header line is not counted.

`--limit` takes a whole number of 1 or more:

    python -m exporter.export orders.csv --limit 20
MD
cat > exporter/__init__.py <<'PY'
PY
cat > exporter/export.py <<'PY'
"""Copy the header and the first data rows of a CSV file to standard output."""

import argparse
import csv
import sys
from itertools import islice

DEFAULT_LIMIT = 100


def export(source, out, limit):
    """Write the header of `source`, then at most `limit` data rows, to `out`."""
    reader = csv.reader(source)
    writer = csv.writer(out, lineterminator="\n")
    header = next(reader, None)
    if header is None:
        return
    writer.writerow(header)
    writer.writerows(islice(reader, limit))


def positive_int(text):
    value = int(text)
    if value < 1:
        raise argparse.ArgumentTypeError("must be 1 or more")
    return value


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", help="the CSV file to read")
    parser.add_argument(
        "--limit",
        type=positive_int,
        default=DEFAULT_LIMIT,
        help="the most data rows to write",
    )
    args = parser.parse_args(argv)
    with open(args.path, newline="", encoding="utf-8") as source:
        export(source, sys.stdout, args.limit)


if __name__ == "__main__":
    main()
PY
cat > tests/test_export.py <<'PY'
from exporter.export import DEFAULT_LIMIT, main


def run(tmp_path, capsys, rows, *options):
    path = tmp_path / "in.csv"
    path.write_text("id\n" + "".join(f"{n}\n" for n in range(rows)), encoding="utf-8")
    main([str(path), *options])
    return capsys.readouterr().out.splitlines()


def test_default_limit(tmp_path, capsys):
    assert len(run(tmp_path, capsys, DEFAULT_LIMIT + 5)) == DEFAULT_LIMIT + 1


def test_given_limit(tmp_path, capsys):
    assert run(tmp_path, capsys, 5, "--limit", "2") == ["id", "0", "1"]
PY
commit "Add CSV export with a row limit"
sed 's/^DEFAULT_LIMIT = 100$/DEFAULT_LIMIT = 500/' exporter/export.py > export.tmp
cat export.tmp > exporter/export.py
rm export.tmp
commit "Raise the default export limit to 500 rows"
