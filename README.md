# Alberta Energy Rules-as-Code (`ab-energy-lean`)

**Verify Alberta provincial and Canadian federal methane compliance before locking in wellpad, battery, or A&D capital.**

Live tool (no install): **[Open the Pre-Flight Checker](https://anthonycho-ux.github.io/ab-energy-lean/)** | **[7-Slide Executive Summary (PDF)](./launch/linkedin-carousel.pdf)** | **[Read the Project Story](./docs/STORY.md)**

![Pre-Flight Checker showing a 2028 battery passing AER Directive 060 while failing Federal CEPA SOR/2025-280](./audit/ab-energy-preflight.png)

## Why Calgary and Houston Leaders Care

Upstream operators, A&D deal teams, and engineering firms active in Western Canada work under two rulebooks that no longer agree on every compliance date.

For Calgary operations and regulatory teams, provincial rules and federal methane mandates (`CEPA SOR/2025-280`) diverge starting January 1, 2028. A new facility can pass Alberta Energy Regulator (AER) Directive 060 on paper and still fail federal zero-venting rules. Regional overrides in the Peace River area (`Directive 084`) add tighter venting limits and separate reporting triggers on top.

In Houston, US operators and cross-border buyers evaluating Alberta assets often model compliance on historical provincial standards. That misses upcoming `2028` and `2030` retrofit obligations, automatic ignition mandates, and glycol dehydrator emission controls that change capital budgets and asset valuations.

This project turns those overlapping rules, effective dates, and reporting routes into one deterministic checker, paired with a line-by-line audit of the provincial rulebook.

## What You Get in 60 Seconds

The browser tool requires zero installation and tests a facility against `16` benchmark scenarios or custom inputs across `2026`, `2028`, and `2030` rule cutoffs. Enter asset type, install date, region, flare or vent volume, H2S level, ignition type, and dehydrator controls to get separate AER and federal verdicts alongside exact Petrinex and OneStop reporting triggers.

Rules with fixed physical cutoffs (`500 m3/day` Directive 060 vent limits, `10 mol/kmol` sour gas ignition thresholds, and federal zero-venting dates) are verified mathematically in Lean 4. Discretionary calls above `900 m3/day`, including economic conservation evaluations and `500 m` resident notifications, are flagged explicitly for human engineering and legal sign-off rather than automated away.

Every section and cross-reference across `1,393` live clauses was also audited against official Alberta statutory and AER publications. That check uncovered **`65` broken or outdated citations** still sitting in active documents, each linked back to its source URL and SHA-256 document hash.

![Big-5 Audit Browser showing 10 instruments audited and 65 verified citation faults](./audit/ab-energy-audit-browser.png)

## Key Findings at a Glance

| Metric | Verified Result | Business Impact |
| --- | --- | --- |
| Instruments audited | `10` official Alberta statutes plus AER directives and manuals | Covers upstream licensing, flaring/venting, Peace River, and lifecycle rules |
| Clauses and links checked | `1,393` sections, `1,448` cross-references | Full structural coverage tied to SHA-256 document hashes |
| Broken internal pointers | `42` dangling section references | Applicants and engineers sent to sections that do not exist |
| Retired directives still cited | `20` live links to pre-2002 documents (`ID 91-03`, `ID 2001-03`, `IL 93-09`) | Active manuals point teams toward superseded guidance |
| Broken cross-document links | `3` mismatched directive-to-manual pointers | Licensing handbooks (`Manual 012`) reference missing Directive 056/060 sections |
| Valid external references | `421` checked cleanly | Zero false alarms on active rules such as `Directive 017` and `EPEA` |
| Formal compliance theorems | `7` proved in Lean 4 with zero ungrounded assumptions | Locks down `2028` and `2030` provincial-federal traps across `16` benchmark scenarios |

## Example Conflicts This Tool Catches

| Scenario | Provincial AER Result | Federal / Regional Reality |
| --- | --- | --- |
| **2028 New Battery Trap** (`300 m3/day` sweet gas, installed Feb 2028, General Alberta) | Passes AER Directive 060 (`<= 500 m3/day` vent limit) | Fails Federal `CEPA SOR/2025-280 s. 26` (zero routine venting on new sites from 2028) |
| **2030 Legacy Well Cliff** (`300 m3/day` sweet gas, installed Jan 2024, General Alberta) | Passes AER Directive 060 OVG cap before 2030 | Fails Federal `CEPA SOR/2025-280 s. 30` on January 1, 2030 |
| **Peace River Override** (`350 m3/day` sweet battery moved from General Alberta) | Passes General Alberta Directive 060 | Fails Peace River `Directive 084` and triggers monthly OneStop reporting on top of Petrinex |

## Scope and Disclaimer

`ab-energy-lean` is an open-source technical and regulatory verification aid. It is not legal or engineering advice and does not replace official provincial or federal filings through the AER, ECCC, Petrinex, or OneStop. See [`DISCLAIMER.md`](./DISCLAIMER.md) for verification boundaries.

---

## Technical Verification and Local Reproduction

Engineering and regulatory policy teams can inspect the formal proofs or re-run the entire audit locally.

### Option A: Serve the Pre-Flight Checker Locally

```bash
cd web && npm run build
python3 -m http.server 8080 --directory dist
```

### Option B: Reproduce the Lean 4 Proofs and Audit CSV

Prerequisites: [Lean 4 (`elan`)](https://leanprover.github.io/lean4/doc/setup.html), Python 3.11+, Node.js 20+.

```bash
python3 -m venv .venv
.venv/bin/pip install jsonschema beautifulsoup4 lxml requests reportlab pypdf

# 1. Validate all 10 parsed regulatory IR files against schema/ir.schema.json
make validate-ir

# 2. Build the Lean 4 kernel & 10 sharded AuditGen proof modules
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

| Folder | Contents |
| --- | --- |
| `audit/` | Traced `faults.csv`, `summary.json`, `16` canonical CLI verdicts, and cross-family critic report (`critic-review.md`) |
| `corpus/` | Verified download manifest (`manifest.json`), extracted text (`text/`), and schema-valid regulatory IR (`ir/`) |
| `docs/` | Narrative project story (`STORY.md`) and sourced fact pack (`FACT_PACK.md`) |
| `launch/` | 7-slide LinkedIn executive PDF (`linkedin-carousel.pdf`) and AER outreach note (`aer-heads-up-note.md`) |
| `lean/` | Lean 4.36.0 formalization (`AbEnergy/`), generated audit shards (`AuditGen/`), CLI (`Main.lean`), and test suite (`Tests.lean`) |
| `schema/` | JSON Schema (Draft 2020-12) contracts for regulatory IR (`ir.schema.json`) and pre-flight verdicts (`verdict.schema.json`) |
| `scripts/` | Corpus fetcher, IR parser, cross-reference auditor, and schema validators |
| `web/` | Static zero-bundler Pre-Flight Checker, Big-5 Audit Browser, 16-scenario parity test, and Chromium E2E test |

## License

Licensed under the [Apache License, Version 2.0](./LICENSE), matching the Lean 4 toolchain and including an express patent grant for industry and regulatory adopters.
