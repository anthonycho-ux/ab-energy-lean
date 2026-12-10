# `ab-energy-lean` — Alberta Energy Rules-as-Code & Big-5 Lean 4 Audit

Formal Lean 4.36.0 verification kernel and structural cross-reference audit for Alberta's upstream oil and gas regulatory stack (AER Directives 056, 060, 084, 088; Manuals 012, 023; OGCA; OGCR; Pipeline Act; Pipeline Rules) plus Canada's finalized Federal Enhanced Methane Regulations (`CEPA SOR/2025-280`).

> Read the narrative essay behind this project in [`docs/STORY.md`](./docs/STORY.md) and the verification boundaries in [`DISCLAIMER.md`](./DISCLAIMER.md).

![ab-energy-lean Pre-Flight Checker](./audit/ab-energy-preflight.png)

## Why This Exists

Operators in Alberta navigate overlapping provincial statutes, AER directives, regional Peace River overrides (`Directive 084`), and federal methane mandates (`SOR/2025-280`) via static PDFs. `ab-energy-lean` treats the regulatory stack like source code:

1. **Layer 1 — Big-5 Structural & Cross-Reference Audit (`corpus/`, `scripts/run_audit.py`, `audit/faults.csv`):**
   - Ingests all **10 official King's Printer & AER instruments** (`1,393` sections, `360` definitions, `1,448` cross-references) with verified SHA-256 digests in [`corpus/manifest.json`](./corpus/manifest.json).
   - Compiles 10 sharded Lean 4 modules (`lean/AuditGen/`) proving **`65` verified reference faults** (`42` dangling internal pointers, `20` live citations to legacy Interim Directives / Informational Letters such as `ID 91-03`, `ID 2001-03`, `IL 93-09`, and `3` broken cross-instrument links), while separating `421` valid external directive references (`Directive 017`, `Directive 039`, `EPEA`) so there are zero false positives.
2. **Layer 2 — Executable Directive 060 + Directive 084 + Federal Methane Kernel (`lean/AbEnergy/`):**
   - Formalizes typed physical units (`M3PerDay`, `MolPerKmol`, `EffectiveDate`), Jan 1, 2030 phase-in gates, Peace River overrides, Petrinex vs. OneStop reporting routes, and explicit `HumanAttestation` inputs for discretionary clauses.
   - Proves **7 theorems** in [`lean/AbEnergy/Theorems.lean`](./lean/AbEnergy/Theorems.lean) with **zero `sorry`** and **zero `axiom`**, including `federal_2028_new_facility_equivalency_conflict` and `federal_2030_legacy_venting_equivalency_conflict`.
3. **Layer 3 — Zero-Install Pre-Flight Checker UI & 7-Slide Launch Pack (`web/`, `launch/`):**
   - Static 4-input web checker bit-for-bit parity-tested against all `16` compiled `ab-energy-cli` verdicts, complete with an **Inspect Lean Proof Trace** drawer and **Big-5 Audit Browser**.

## Quick Verification (For AER Staff & Operators)

### Option A — Use the Browser Pre-Flight Checker (No Install)
Open the hosted static site on GitHub Pages (`https://anthonycho-ux.github.io/ab-energy-lean/`) or serve `web/dist/` locally:

```bash
cd web && npm run build
python3 -m http.server 8080 --directory dist
```

### Option B — Reproduce Every Lean Proof & CSV Audit Locally

Prerequisites: [Lean 4 (`elan`)](https://leanprover.github.io/lean4/doc/setup.html), Python 3.11+, Node.js 20+.

```bash
python3 -m venv .venv
.venv/bin/pip install jsonschema beautifulsoup4 lxml requests reportlab pypdf

# 1. Validate all 10 parsed regulatory IR files against schema/ir.schema.json
make validate-ir

# 2. Build the Lean 4 kernel & 10 sharded AuditGen proof modules (zero sorry/axiom)
make build-lean

# 3. Run all 13 kernel & AuditGen tests
make test-lean

# 4. Re-run the Big-5 audit -> audit/faults.csv & audit/summary.json
make audit

# 5. Export 16 CLI verdicts & validate against schema/verdict.schema.json
./lean/.lake/build/bin/ab-energy-cli --export-matrix audit/verdicts
make validate-verdicts

# 6. Build static web bundle & verify 16/16 JS-to-Lean parity
make web-build && (cd web && npm test)
```

### Run the Lean CLI for a Custom Facility

```bash
./lean/.lake/build/bin/ab-energy-cli \
  --evaluated-date 2028-06-01 \
  --asset-type battery \
  --region general_alberta \
  --installed-date 2028-02-01 \
  --flare-vent 300 \
  --h2s 0.5 \
  --ignition none \
  --has-dehydrator false
```

## Repository Map

- `schema/` — JSON Schema (Draft 2020-12) contracts for regulatory IR (`ir.schema.json`) and pre-flight verdicts (`verdict.schema.json`).
- `corpus/` — Verified download manifest (`manifest.json`), extracted plain text (`text/`), and schema-valid IR (`ir/`).
- `scripts/` — Reproducible corpus fetcher, IR parser, cross-reference auditor, and schema validators.
- `lean/` — Lean 4.36.0 formalization (`AbEnergy/`), generated audit shards (`AuditGen/`), CLI (`Main.lean`), and test suite (`Tests.lean`).
- `audit/` — Traced output `faults.csv`, `summary.json`, 16 canonical `ab-energy-cli` verdicts, and independent cross-family critic report (`critic-review.md`).
- `web/` — Static zero-bundler Pre-Flight Checker + Big-5 Audit Browser + 16-scenario parity test + Chromium E2E test.
- `launch/` — 7-slide LinkedIn PDF carousel (`linkedin-carousel.pdf`) and AER constructive outreach note (`aer-heads-up-note.md`).

## License

Licensed under the [Apache License, Version 2.0](./LICENSE) — matching the Lean 4 toolchain, preserving clear attribution and modification notices if anyone adapts these rules, and providing an express patent grant for industry and regulatory adopters. See [`DISCLAIMER.md`](./DISCLAIMER.md) for non-legal-advice scope.
