#!/usr/bin/env python3
"""Validate regulatory IR JSON file(s) against schema/ir.schema.json."""

from __future__ import annotations

import argparse
import datetime
import json
import sys
from pathlib import Path
from urllib.parse import urlparse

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

    @fc.checks("uri")
    def _check_uri(value: object) -> bool:
        if not isinstance(value, str):
            return False
        parsed = urlparse(value)
        return parsed.scheme in ("http", "https") and bool(parsed.netloc)

    return fc


def validate_path(target: Path, validator: Draft202012Validator) -> int:
    if target.is_dir():
        files = sorted(target.glob("*.json"))
    elif target.is_file():
        files = [target]
    else:
        print(f"ERROR: IR target does not exist: {target}", file=sys.stderr)
        return 1

    if not files:
        print(f"ERROR: No JSON files found under {target}", file=sys.stderr)
        return 1

    failures = 0
    for f in files:
        data = json.loads(f.read_text(encoding="utf-8"))
        errors = sorted(validator.iter_errors(data), key=lambda e: list(e.path))
        if errors:
            failures += 1
            print(f"FAIL {f}: {len(errors)} schema error(s)", file=sys.stderr)
            for err in errors[:10]:
                loc = ".".join(str(p) for p in err.path) or "<root>"
                print(f"  - {loc}: {err.message}", file=sys.stderr)
        else:
            sec_count = len(data.get("sections", []))
            print(f"OK   {f} ({data.get('instrument_id')}, {sec_count} top-level sections)")

    return 1 if failures else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ir_target", type=Path, help="IR directory or single JSON file")
    parser.add_argument("schema_path", type=Path, help="Path to ir.schema.json")
    args = parser.parse_args()

    schema = json.loads(args.schema_path.read_text(encoding="utf-8"))
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema, format_checker=build_format_checker())
    return validate_path(args.ir_target, validator)


if __name__ == "__main__":
    raise SystemExit(main())
