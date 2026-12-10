# A Compiler for Red Tape: Why We Fed Alberta's Energy Rules Into a Mathematical Proof Checker

Picture an engineer sitting in Calgary with a perfectly ordinary sweet-gas battery. It vents 300 cubic metres a day, well below the 500-cubic-metre daily threshold baked into the Alberta Energy Regulator's Directive 060. The gauge is green. The paperwork checks out. On a Tuesday morning in June 2028, that facility is legal in Alberta.

Except it isn't. Sitting right on top of the same wellpad is Canada's enhanced federal methane rule, CEPA SOR/2025-280, finalized in December 2025. For any facility starting operations on or after January 1, 2028, routine venting is zero. Not 500 cubic metres. Zero. Move that exact same legacy battery a few hours northwest into Peace River, and Directive 084 bans routine venting there too, while adding a separate monthly OneStop reporting cadence on top of Petrinex.

Nobody sets out to build a maze like this. It grows the way legacy code grows when nobody owns a compiler.

<!-- INSERT_HUMAN_MEMORY
     Slot: A brief, specific memory or moment from your perspective illustrating how Alberta red tape slows down builders compared with US states like Arizona.
     Owner: the author, not an agent.
     Shape: 2 to 4 short sentences, first person, plain spoken.
     Constraint: No invented anecdotes. Leave this marker intact until the author fills it in.
     Sources an agent may NOT use to fill this: nothing in the repository.
-->

Try building anything new in Alberta and you feel the drag immediately. In the United States, states like Arizona built their pitch to founders and infrastructure builders around getting out of the way early: statutory regulatory sandboxes where new ideas can actually be tested under clear boundaries, and executive orders like 2025-13 aimed at clearing permitting logjams before projects die in review. Alberta has passed red-tape slogans of its own, from the Automatic Yes Toolkit to 120-day approval clocks under Bill 30. Yet on the ground in upstream energy, an operator still has to reconcile provincial statutes, provincial rules, AER directives, AER manuals, regional Peace River overrides, and federal CEPA mandates that do not even agree on what legal means in 2028.

So instead of writing another opinion piece complaining about Canadian red tape, we decided to treat the rulebook like software and try to compile it.

We downloaded ten live public instruments straight from the Alberta King's Printer and the AER website: the Oil and Gas Conservation Act, the Oil and Gas Conservation Rules (AR 151/1971), the Pipeline Act, the Pipeline Rules (AR 125/2023), Directives 056, 060 (March 2026 edition), 084, and 088, plus Manuals 012 and 023. Together they add up to 1,393 sections, 360 formal definitions, and 1,448 cross-references. Then we parsed every single line into a strict JSON intermediate representation and compiled the entire stack in Lean 4, a formal theorem prover usually reserved for verifying mathematical proofs and aerospace kernels.

The compiler found things a human skimming PDFs almost never catches.

Across those 1,393 live sections, 65 pointers fail basic structural type-checking. Manual 012, the handbook applicants are supposed to follow to get a licence approved, tells engineers in section 4.7.5.2 to follow Directive 060 section 5.1, a section that does not exist in the March 2026 edition, and points in section 5.6.1 to Directive 056 section 5.9.3. Directive 060 section 7.4 points internally to section 6.2.4. Directive 088 section 4.1 points to section 4.1.2 and appendix 2. Twenty times across live 2026 manuals and directives, applicants are still sent back to Interim Directives from 1991 (ID 91-03), 2001 (ID 2001-03), and an Informational Letter from 1993 (IL 93-09). None of the 421 valid references to active external rules like Directive 017 or EPEA were falsely flagged. What remained were 65 real, reproducible pointer bugs, each tied to the source PDF's SHA-256 hash and exact URL.

Then we formalized the compliance engine itself. We refused to let the software pretend to solve legal questions that belong to human judgment: whenever flare and vent volumes cross 900 cubic metres a day, economic conservation evaluations and 500-metre resident notices are modeled explicitly as a required human attestation rather than a fake proof. For the hard physical rules, though, we proved seven theorems in Lean 4 with zero placeholders and zero ungrounded axioms:

1. `peace_river_strictly_stricter_than_general`: proves the exact region where General Alberta passes and Peace River Directive 084 fails on identical operating specs.
2. `federal_2028_new_facility_equivalency_conflict`: proves the 2028 to 2029 trap where a new General Alberta battery passes AER Directive 060 s. 8.1 while failing CEPA SOR/2025-280 s. 26.
3. `federal_2030_legacy_venting_equivalency_conflict`: proves the 2030 cliff where legacy pre-2030 wells still inside Alberta's OVG cap fail CEPA SOR/2025-280 s. 30.
4. `d060_2030_manual_ignition_rejected` and `sour_gas_rejects_manual_ignition`: prove the exact ignition cutoffs for 2030 installations and >= 10 mol/kmol sour gas.
5. `reporting_routes_nonempty`: proves every facility resolves deterministically to Petrinex monthly and OneStop annual/regional reporting paths.

This is not an attack on the people writing rules inside the AER. Thirty years of PDF amendments will break any codebase on earth if there is no continuous integration pipeline checking the links. That is precisely why we are open-sourcing the entire verification suite under Apache 2.0.

AER policy staff can clone this repo, inspect `audit/faults.csv`, and fix broken section references before the next PDF edition ships. Alberta operators and engineering teams can run the zero-install Pre-Flight Checker or the Lean CLI before locking in 2027 to 2030 capital budgets, so nobody discovers a federal equivalency conflict after the steel is already in the ground. And if Canada wants the kind of builder speed states like Arizona take seriously, publishing laws that actually compile is the cheapest place to start.
