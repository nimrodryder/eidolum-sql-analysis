"""Build the database from data/ and run every query in queries/.

    python run_all.py            # rebuild, run all queries, write results/*.csv
    python run_all.py --check    # rebuild, run all queries, fail if any result changed

Needs the PostgreSQL client (psql) on PATH. Connection settings come from the
standard PG* environment variables (PGHOST, PGUSER, PGDATABASE, ...).
"""
import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PSQL = ["psql", "-X", "-q", "-v", "ON_ERROR_STOP=1"]


def run_sql_file(path: Path, csv: bool = False) -> str:
    cmd = PSQL + (["--csv"] if csv else []) + ["-f", str(path.relative_to(ROOT))]
    done = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if done.returncode != 0:
        sys.exit(f"{path.name} failed:\n{done.stderr}")
    return done.stdout


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true",
                        help="compare with results/ instead of overwriting it")
    args = parser.parse_args()

    for setup in sorted((ROOT / "sql").glob("*.sql")):
        run_sql_file(setup)
        print(f"ran {setup.name}")

    changed = []
    for query in sorted((ROOT / "queries").glob("*.sql")):
        output = run_sql_file(query, csv=True)
        result_file = ROOT / "results" / f"{query.stem}.csv"
        if args.check:
            expected = result_file.read_text() if result_file.exists() else None
            status = "ok" if output == expected else "CHANGED"
            if status == "CHANGED":
                changed.append(query.name)
        else:
            result_file.write_text(output)
            status = "saved"
        print(f"{status:8} {query.name}")

    if changed:
        sys.exit(f"Results changed for: {', '.join(changed)}")


if __name__ == "__main__":
    main()
