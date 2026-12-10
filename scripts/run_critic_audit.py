#!/usr/bin/env python3
"""Phase 4 Independent Cross-Family Critic Gate via magpie (groq/openai/gpt-oss-120b) & hermes."""

from __future__ import annotations

import csv
import json
import subprocess
import sys
from pathlib import Path
import requests


def sh(cmd: str, cwd: Path) -> str:
    p = subprocess.run(["bash", "-lc", cmd], cwd=cwd, text=True, capture_output=True)
    return (p.stdout + p.stderr).strip()


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    lean_dir = root / "lean"

    sorry_scan = sh('grep -rnw --exclude-dir=.lake -E "sorry|axiom" lean/ || echo "CLEAN_ZERO_SORRY_ZERO_AXIOM"', root)
    git_log = sh("git log --oneline -n 10", root)
    summary_obj = json.loads((root / "audit" / "summary.json").read_text(encoding="utf-8"))
    rules = (lean_dir / "AbEnergy" / "Rules.lean").read_text(encoding="utf-8")
    theorems = (lean_dir / "AbEnergy" / "Theorems.lean").read_text(encoding="utf-8")
    make_res = sh('export PATH="$PWD/.venv/bin:$HOME/.elan/bin:$PATH" && make all', root)
    e2e_res = sh("cd web && npm test && node tests/e2e.mjs", root)

    sample_faults = []
    with (root / "audit" / "faults.csv").open(encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for i, row in enumerate(reader):
            if i >= 6:
                break
            sample_faults.append(
                {
                    "fault_kind": row.get("fault_kind"),
                    "source": f"{row.get('source_instrument')} {row.get('source_designation')}",
                    "target": f"{row.get('target_instrument')} {row.get('target_designation')}",
                    "source_url": row.get("source_url"),
                }
            )

    theorem_names = [
        line.strip()
        for line in theorems.splitlines()
        if line.strip().startswith("theorem ")
    ]

    # Keep prompt compact (< 14,000 chars / ~3,500 tokens) to stay well within Groq's 8,000 TPM limit.
    prompt = f"""You are an independent Cross-Family Critic (OpenAI GPT-OSS 120B) auditing `ab-energy-lean`.
Check strictly:
1. Zero `sorry` and zero `axiom` in `lean/`.
2. `make all` and Playwright Chromium E2E both exited cleanly and passed.
3. AER Directive 060 (Mar 2026), Directive 084 (Peace River override), 2030 ignition/dehydrator gates, Federal CEPA SOR/2025-280 (2028 new facility & 2030 all-facility zero routine venting), equivalency conflict detection, and Petrinex/OneStop reporting logic in `Rules.lean` & `Theorems.lean` are sound.
4. `audit/summary.json` and sample rows of `audit/faults.csv` cite real `aer.ca` / `kings-printer.alberta.ca` URLs without mislabeling out-of-corpus active directives as broken links.

--- GIT LOG ---
{git_log}

--- SORRY / AXIOM SCAN ---
{sorry_scan}

--- MAKE ALL (tail 25 lines) ---
{chr(10).join(make_res.splitlines()[-25:])}

--- WEB PARITY & PLAYWRIGHT E2E (tail 25 lines) ---
{chr(10).join(e2e_res.splitlines()[-25:])}

--- AUDIT SUMMARY ---
{json.dumps(summary_obj, indent=2)[:2800]}

--- SAMPLE FAULTS (6) ---
{json.dumps(sample_faults, indent=2)}

--- THEOREMS ---
{chr(10).join(theorem_names)}

--- Rules.lean (first 4500 chars) ---
{rules[:4500]}

Reply with a concise structured technical audit. End your response with an exact standalone line:
VERDICT: PASS
or
VERDICT: FAIL
"""

    resp = requests.post(
        "http://127.0.0.1:3425/v1/chat/completions",
        headers={"Authorization": "Bearer magpie", "Content-Type": "application/json"},
        json={
            "model": "groq/openai/gpt-oss-120b",
            "messages": [{"role": "user", "content": prompt}],
            "temperature": 0.1,
            "max_tokens": 1200,
        },
        timeout=90,
    )
    resp.raise_for_status()
    data = resp.json()
    critic_text = data["choices"][0]["message"]["content"]

    hermes_check = sh(
        'timeout 30 "$HOME/.local/bin/hermes" -z "Summarize in 2 sentences whether an audit with zero sorry/axiom, passing make all, and passing Playwright E2E is ready for release." < /dev/null | tail -n 5 || true',
        root,
    )

    out_md = root / "audit" / "critic-review.md"
    out_md.write_text(
        f"# Phase 4 Independent Cross-Family Critic Review\n\n"
        f"- **Primary Critic Model:** `groq/openai/gpt-oss-120b` (via `magpie` gateway)\n"
        f"- **Secondary Check:** `hermes` (`~/.local/bin/hermes`)\n"
        f"- **Sorry/Axiom Scan:** `{sorry_scan}`\n\n"
        f"## Critic Output\n\n{critic_text}\n\n"
        f"## Secondary Hermes Check\n\n```\n{hermes_check}\n```\n",
        encoding="utf-8",
    )
    print(critic_text)
    if "VERDICT: PASS" not in critic_text:
        print("CRITIC_GATE_FAILED", file=sys.stderr)
        return 1
    print("CRITIC_GATE_PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
