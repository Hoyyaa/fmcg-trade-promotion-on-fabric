# Split transactions and causal into history (weeks 1-100), week 101 and week 102.
# Run: python scripts/split_weekly.py
from pathlib import Path

import duckdb

DATA = Path(__file__).resolve().parent.parent / "data"
FILES = ["transaction_data.csv", "causal_data.csv"]
DROPS = {
    "history": (1, 100),
    "week_101": (101, 101),
    "week_102": (102, 102),
}


def read(path):
    # everything as text, so values like TRANS_TIME 0005 stay as they are
    return f"read_csv('{path.as_posix()}', header = true, all_varchar = true)"


def count(source, where="true"):
    return duckdb.sql(f"SELECT COUNT(*) FROM {source} WHERE {where}").fetchall()[0][0]


for file in FILES:
    source = read(DATA / "raw" / file)
    print(f"\n{file}")
    total = 0

    for drop, (first, last) in DROPS.items():
        out = DATA / "drops" / drop / file
        out.parent.mkdir(parents=True, exist_ok=True)
        weeks = f"CAST(WEEK_NO AS INT) BETWEEN {first} AND {last}"

        # causal has no week 102, so no file for it
        if count(source, weeks) == 0:
            print(f"  {drop:<10} no data, no file")
            continue

        duckdb.execute(f"COPY (SELECT * FROM {source} WHERE {weeks}) TO '{out.as_posix()}' (HEADER)")
        rows = count(read(out))
        total += rows
        print(f"  {drop:<10} {rows:>12,}")

    expected = count(source)
    print(f"  {'total':<10} {total:>12,}   source {expected:,}   {'OK' if total == expected else 'NOT EQUAL'}")
