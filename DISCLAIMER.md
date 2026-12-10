# Verification Scope & Non-Legal-Advice Disclaimer

`ab-energy-lean` is an open-source technical and structural verification tool. It is **not** legal, regulatory, or engineering advice, and it does not replace official filings with the Alberta Energy Regulator (AER), Environment and Climate Change Canada (ECCC), Petrinex, or OneStop.

## What Is Formally Verified vs. What Requires Human Judgment

1. **Deterministic Rules (`lean/AbEnergy/`):** Physical thresholds (`m3_per_day`, `mol_per_kmol` H2S), regional Peace River overrides (`Directive 084`), effective dates (`2026`, `2028`, `2030`), and Petrinex/OneStop reporting route triggers are encoded in Lean 4.36.0 with zero `sorry` and zero custom `axiom` declarations.
2. **Discretionary & Site-Specific Clauses (`HumanAttestation`):** Legal determinations that depend on economic conservation evaluations, public safety consultation, or site-specific engineering equivalence (such as Directive 060 s. 2.5 / s. 3.5 above 900 m3/day and 500 m resident setbacks) are modeled explicitly as `HumanAttestation` inputs. The software never claims to formally prove a discretionary legal finding.
3. **Cross-Reference Audit (`audit/faults.csv`):** Every fault row is deterministically extracted from the downloaded public PDFs and King's Printer HTML consolidations recorded in `corpus/manifest.json` with SHA-256 checksums. Regulatory drafters and legal counsel should verify each citation directly against the linked official source URL.
