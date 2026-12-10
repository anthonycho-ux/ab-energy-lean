# Fact Pack — `ab-energy-lean` Narrative

Every factual claim in `docs/STORY.md` must trace to an entry below or remain fenced as a human slot.

## 1. Author Thesis & Origin (Supplied by User & Verified Live)

| Claim | Source |
| --- | --- |
| Author's premise: Alberta's regulatory red tape makes it nearly impossible to promote innovation compared with US states such as Arizona | Direct user statement (2026-12-10) |
| Inspiration trigger: Tobi Lutke (`@tobi`, 2026-12-09) posted "We've got some work to do" quoting Richardson Dackam (`@RichardsonDx`, 2026-12-08) formalizing Canadian federal law in Lean (`266,332` sections, `987,199` subdivisions, `207,638` cross-references checked, `2,854` broken references found) | Direct user statement + live X post `2130509588881354954` quoting `2130363393156739131` (verified via Aside `twitter.getTweet`) |

## 2. Verified Regulatory Corpus & Audit Numbers (`omarchy:~/Projects/ab-energy-lean`)

| Claim | Source |
| --- | --- |
| 10 official instruments ingested: OGCA, OGCR (AR 151/1971), Pipeline Act, Pipeline Rules (AR 125/2023), AER Directives 056, 060 (Mar 2026), 084, 088, and Manuals 012, 023 | `corpus/manifest.json`, `audit/summary.json` |
| 1,393 total sections, 360 definitions, 1,448 cross-references parsed and validated against `schema/ir.schema.json` | `audit/summary.json`, `scripts/validate_ir.py` |
| 65 verified structural & stale-citation faults: 42 `dangling_internal_ref`, 20 `stale_superseded_instrument`, 3 `dangling_cross_instrument_ref`; 421 active out-of-corpus refs kept separate | `audit/summary.json`, `audit/faults.csv` |
| Specific real examples: `Directive 056` cites `ID 91-03` (`s.5.6.4`, `s.5.6.10`) and `IL 93-09` (`s.8.6`); `Directive 060` cites `Interim Directive (ID) 2001-03` (`s.2.1`, `s.8.11`, `s.9.1`) and `section 6.2.4` (`s.7.4`); `Manual 012` cites `Directive 060, section 5.1` (`s.4.7.5.2`) and `Directive 056, section 5.9.3` (`s.5.6.1`); `Directive 088` cites `appendix 2` and `section 4.1.2` (`s.4.1`) | `audit/faults.csv` |
| Lean 4.36.0 kernel proves 7 theorems in `AbEnergy.Theorems` with zero `sorry` and zero `axiom`, including `peace_river_strictly_stricter_than_general`, `d060_2030_manual_ignition_rejected`, `federal_2028_new_facility_equivalency_conflict`, `federal_2030_legacy_venting_equivalency_conflict`, `sour_gas_rejects_manual_ignition`, `reporting_routes_nonempty`, `conservation_threshold_conditional_when_unattested` | `lean/AbEnergy/Theorems.lean`, `lake build`, `lake test` |
| Scenario `scenario_09`: General Alberta battery installed 2028-02-01 venting 300 m3/day sweet gas (0.5 mol/kmol H2S) evaluated on 2028-06-01 passes AER Directive 060 s. 8.1 (`<= 500 m3/day` OVG cap) and fails Federal CEPA SOR/2025-280 s. 26 (zero routine venting for 2028+ facilities) | `audit/verdicts/scenario_09.json` |
| Scenario `scenario_11`: Legacy well installed 2024-01-15 venting 300 m3/day evaluated on 2030-06-01 passes AER Directive 060 and fails Federal CEPA SOR/2025-280 s. 30 (zero routine venting for all facilities from 2030-01-01) | `audit/verdicts/scenario_11.json` |
| Scenario `scenario_02`: Same 350 m3/day sweet battery moved to Peace River fails AER Directive 084 s. 2.1 & s. 3.1 | `audit/verdicts/scenario_02.json` |

## 3. Jurisdiction Comparison Facts (Verified via Web Search)

| Claim | Source |
| --- | --- |
| Arizona pioneered statutory Regulatory Sandboxes allowing companies to test products under bounded oversight before full licensing, and issued Executive Order 2025-13 / Arizona Energy Promise Taskforce to streamline energy/grid permitting | `azgovernor.gov` / `az.gov` search results |
| Alberta rolled out its own administrative reforms ('Automatic Yes Toolkit' and Bill 30 120-day approval timelines), yet upstream energy operators still face overlapping AER Directives/Manuals, regional overrides (Directive 084), and federal CEPA SOR/2025-280 rules | `alberta.ca`, `cba.org`, `canada.ca` search results |

## 4. Explicitly NOT in This Fact Pack (Must Not Be Invented)

- Any claim about what individual AER, ECCC, or corporate staff members think privately.
- Any unverified benchmark of permitting approval days saved in Arizona vs. Alberta.
