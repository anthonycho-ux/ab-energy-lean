#!/usr/bin/env python3
"""Validate verdict JSON file(s) against schema/verdict.schema.json."""

from __future__ import annotations

import argparse
import datetime
import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker


def build_format_checker() -> FormatChecker:
    fc = FormatChecker()

    @fc.checks("date")
    def _check_date(value: object) -> bool:
        if not isinstance(value, str):
            return False
        try:
            datetime.date.fromisoformat(value)
            return len(value) == 10
        except ValueError:
            return False

    return fc


def validate_file(path: Path, validator: Draft202012Validator) -> bool:
    data = json.loads(path.read_text(encoding="utf-8"))
    items = data if isinstance(data, list) else [data]
    ok = True
    for idx, item in enumerate(items):
        errors = sorted(validator.iter_errors(item), key=lambda e: list(e.path))
        if errors:
            ok = False
            label = f"{path}[{idx}]" if isinstance(data, list) else str(path)
            print(f"FAIL {label}: {len(errors)} schema error(s)", file=sys.stderr)
            for err in errors[:10]:
                loc = ".".join(str(p) for p in err.path) or "<root>"
                print(f"  - {loc}: {err.message}", file=sys.stderr)
    if ok:
        print(f"OK   {path} ({len(items)} verdict(s))")
    return ok


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--schema",
        type=Path,
        default=Path("schema/verdict.schema.json"),
        help="Path to verdict.schema.json",
    )
    parser.add_argument(
        "targets",
        nargs="*",
        type=Path,
        help="Verdict JSON file(s) (defaults to schema/fixtures/sample-verdict.json + audit/verdicts/*.json if present)",
    )
    args = parser.parse_args()

    schema = json.loads(args.schema.read_text(encoding="utf-8"))
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema, format_checker=build_format_checker())

    targets = list(args.targets)
    if not targets:
        fixture = Path("schema/fixtures/sample-verdict.json")
        if fixture.exists():
            targets.append(fixture)
        audit_verdicts = Path("audit/verdicts")
        if audit_verdicts.is_dir():
            targets.extend(sorted(audit_verdicts.glob("*.json")))

    if not targets:
        print("ERROR: No verdict files to validate", file=sys.stderr)
        return 1

    all_ok = True
    for t in targets:
        if not t.exists():
            print(f"ERROR: Missing verdict file: {t}", file=sys.stderr)
            all_ok = False
            continue
        if not validate_file(t, validator):
            all_ok = False
    return 0 if all_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
