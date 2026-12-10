# LinkedIn 3-Post Launch Sequence (`ab-energy-lean`)

**Cadence:** Tuesday 7:30 AM MT launch (post native PDF carousel directly; put external links in the first comment; send `launch/aer-heads-up-note.md` 48 hours beforehand).

---

## Post 1 — Tuesday 7:30 AM MT (Native 7-Slide PDF Carousel Launch)

We compiled Alberta's core upstream oil & gas regulatory stack into Lean 4 — and ran a formal cross-reference audit across 1,393 sections of live statutes, rules, directives, and manuals.

Two things stand out immediately:

First, on the structural side: 65 verifiable cross-reference and stale-citation issues surfaced across the "Big 5" stack (OGCA, OGCR, Pipeline Act, Pipeline Rules, and AER Directives 056, 060, 084, 088 + Manuals 012, 023) — including live directives still pointing to repealed or decades-old Interim Directives and Informational Letters (like ID 91-03, ID 2001-03, and IL 93-09) and dangling section pointers.

Second, on the operator side: we built a deterministic Pre-Flight Kernel for AER Directive 060 (March 2026 edition), Directive 084 (Peace River), and Canada's finalized Federal Enhanced Methane Regulations (CEPA SOR/2025-280). Every verdict traces back to a formally proven Lean 4 theorem with zero `sorry` placeholders and typed physical units (`m3_per_day`, `mol_per_kmol` H2S, `EffectiveDate`).

Swipe through the 7 slides for the exact numbers, and check the first comment to download the open-source verification repo or run the zero-install Pre-Flight Checker yourself.

**First Comment (Post 1):**
- Interactive Pre-Flight Checker & Big-5 Audit Browser: https://anthonycho-ux.github.io/ab-energy-lean/
- Open-Source Repo (Apache-2.0, Lean 4 proofs + traced CSV): https://github.com/anthonycho-ux/ab-energy-lean
- Narrative Essay (*A Compiler for Red Tape*): https://github.com/anthonycho-ux/ab-energy-lean/blob/main/docs/STORY.md

---

## Post 2 — Thursday 7:30 AM MT (The 2028 & 2030 Federal vs. AER Equivalency Gap)

If an Alberta battery routinely vents 300 m³/day of sweet gas, is it compliant?

Under AER Directive 060 s. 8.1 (March 2026), in General Alberta (outside Peace River's Directive 084 ban), 300 m³/day fits under the 15,000 m³/month (~500 m³/day) Overall Vent Gas cap.

Under Canada's enhanced federal methane regulations (CEPA SOR/2025-280, finalized December 2025), any new facility starting operations on or after Jan 1, 2028 is prohibited from routine hydrocarbon venting — and on Jan 1, 2030, that prohibition expands to legacy facilities too.

In our Lean 4 formalization (`AbEnergy.Theorems`), both `federal_2028_new_facility_equivalency_conflict` and `federal_2030_legacy_venting_equivalency_conflict` prove the exact parameter regions where AER passes and Federal fails. For operators planning 2027 to 2030 capital turnarounds, running both rulebooks side-by-side matters before equipment gets ordered.

---

## Post 3 — Following Tuesday 7:30 AM MT (Why Rules-as-Code Helps Both Regulator & Industry)

Lawyers and engineers rarely get a compiler error when a manual renumbers a section.

Across Alberta's 10 core upstream instruments, we extracted 1,448 cross-references while separating out 421 valid references to external active directives (like Directive 017 and Directive 039) so there is zero noise. What remained was 65 crisp pointers — dangling internal sections, cross-directive mismatches (e.g., Manual 012 pointing to Directive 060 s. 5.1), and 20 live references to superseded IDs/ILs.

Every row in `audit/faults.csv` carries the official SHA-256 hash, source URL, and verbatim excerpt so regulatory drafters can verify or fix a pointer in two minutes — and operators get deterministic Petrinex vs. OneStop reporting routes at the same time.
