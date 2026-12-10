import AbEnergy.Rules

namespace AbEnergy.Theorems

private theorem summarizeJurisdiction_fail_of_mem {evals : List AbEnergy.Rules.ClauseEval}
    {e : AbEnergy.Rules.ClauseEval} (hm : e ∈ evals) (hf : e.hardFail = true) :
    (AbEnergy.Rules.summarizeJurisdiction evals).outcome = .FAIL := by
  have ha : evals.any (fun x => x.hardFail) = true := List.any_eq_true.mpr ⟨e, hm, hf⟩
  simp [AbEnergy.Rules.summarizeJurisdiction, ha]

private theorem summarizeJurisdiction_ne_pass_of_cond {evals : List AbEnergy.Rules.ClauseEval}
    {e : AbEnergy.Rules.ClauseEval} (hm : e ∈ evals) (hc : e.conditional = true) :
    (AbEnergy.Rules.summarizeJurisdiction evals).outcome ≠ .PASS := by
  have ha : evals.any (fun x => x.conditional) = true := List.any_eq_true.mpr ⟨e, hm, hc⟩
  simp [AbEnergy.Rules.summarizeJurisdiction, ha]
  split <;> simp

/-- Theorem 1: In Peace River (Directive 084), any positive routine venting (`ignition = .none`, `flare_vent > 0`) fails AER even when <= 500 m³/day, whereas the identical facility passes AER in General Alberta under pre-2030 OVG rules. -/
theorem peace_river_strictly_stricter_than_general
    (asset : AssetType)
    (evalDate instDate : EffectiveDate)
    (vol : M3PerDay)
    (h2s : MolPerKmol)
    (h_pos : M3PerDay.zero < vol)
    (h_cap : vol ≤ M3PerDay.ovgRoutineVentCap)
    (h_sweet : h2s < MolPerKmol.sourGasH2S)
    (h_pre2030 : evalDate < EffectiveDate.phaseIn2030) :
    let base : PreFlightInput := {
      evaluated_date := evalDate
      asset_type := asset
      region := .general_alberta
      installed_date := instDate
      flare_vent_m3_per_day := vol
      h2s_mol_per_kmol := h2s
      flare_ignition_type := .none
      has_glycol_dehydrator := false
      dehydrator_controlled := none
      conservation_attested := .pending
    }
    let pr : PreFlightInput := { base with region := .peace_river }
    (AbEnergy.Rules.evaluate base).aer_status.outcome = .PASS ∧
    (AbEnergy.Rules.evaluate pr).aer_status.outcome = .FAIL := by
  have h_not_cons : ¬(M3PerDay.conservationEvalThreshold < vol) := by
    change ¬(900000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_ovg : ¬(M3PerDay.ovgRoutineVentCap < vol) := by
    change ¬(500000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_sour : ¬(MolPerKmol.sourGasH2S ≤ h2s) := by
    change ¬(10000 ≤ h2s.milliMol)
    have h1 : h2s.milliMol < 10000 := h_sweet
    omega
  have h_not_2030 : ¬(EffectiveDate.phaseIn2030 ≤ evalDate) := by
    change ¬(EffectiveDate.phaseIn2030.toOrdinal ≤ evalDate.toOrdinal)
    have h1 : evalDate.toOrdinal < EffectiveDate.phaseIn2030.toOrdinal := h_pre2030
    omega
  have h_pos_b := decide_eq_true h_pos
  have h_not_cons_b := decide_eq_false h_not_cons
  have h_not_ovg_b := decide_eq_false h_not_ovg
  have h_not_sour_b := decide_eq_false h_not_sour
  have h_not_2030_b := decide_eq_false h_not_2030
  simp [AbEnergy.Rules.evaluate, AbEnergy.Rules.summarizeJurisdiction,
    AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent,
    AbEnergy.Rules.evalD060OvgRoutineVentLimit, AbEnergy.Rules.evalD060SolutionGasConservation,
    AbEnergy.Rules.evalD060SourGasCombustion, AbEnergy.Rules.evalD060_2030AutoIgnition,
    AbEnergy.Rules.evalD060_2030GlycolDehydrator, h_pos_b, h_not_cons_b, h_not_ovg_b,
    h_not_sour_b, h_not_2030_b]
  decide

/-- Theorem 2: On or after 2030-01-01, any newly installed facility (`installed_date >= 2030-01-01`) with active flaring/venting and manual ignition fails AER Directive 060 s. 7.1.2. -/
theorem d060_2030_manual_ignition_rejected
    (inp : PreFlightInput)
    (h_eval : EffectiveDate.phaseIn2030 ≤ inp.evaluated_date)
    (h_inst : EffectiveDate.phaseIn2030 ≤ inp.installed_date)
    (h_pos : M3PerDay.zero < inp.flare_vent_m3_per_day)
    (h_man : inp.flare_ignition_type = .manual) :
    (AbEnergy.Rules.evaluate inp).aer_status.outcome = .FAIL := by
  let e := AbEnergy.Rules.evalD060_2030AutoIgnition inp
  have hm : e ∈ [ AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent inp
                , AbEnergy.Rules.evalD060OvgRoutineVentLimit inp
                , some (AbEnergy.Rules.evalD060SolutionGasConservation inp)
                , some (AbEnergy.Rules.evalD060SourGasCombustion inp)
                , some e
                , AbEnergy.Rules.evalD060_2030GlycolDehydrator inp
                ].filterMap id := by
    simp [e]
  have hf : e.hardFail = true := by
    have h1 := decide_eq_true h_eval
    have h2 := decide_eq_true h_inst
    have h3 := decide_eq_true h_pos
    simp [e, AbEnergy.Rules.evalD060_2030AutoIgnition, h1, h2, h3, h_man]
    decide
  exact summarizeJurisdiction_fail_of_mem hm hf

/-- Theorem 3: In 2028-2029, a new General Alberta facility (`installed_date >= 2028-01-01`) routinely venting <= 500 m³/day passes AER Directive 060 s. 8.1 yet fails Federal CEPA SOR/2025-280 s. 26, proving a statutory equivalency conflict. -/
theorem federal_2028_new_facility_equivalency_conflict
    (asset : AssetType)
    (evalDate instDate : EffectiveDate)
    (vol : M3PerDay)
    (h2s : MolPerKmol)
    (h_eval28 : EffectiveDate.fedNewFacility2028 ≤ evalDate)
    (h_eval_pre30 : evalDate < EffectiveDate.phaseIn2030)
    (h_inst28 : EffectiveDate.fedNewFacility2028 ≤ instDate)
    (h_pos : M3PerDay.zero < vol)
    (h_cap : vol ≤ M3PerDay.ovgRoutineVentCap)
    (h_sweet : h2s < MolPerKmol.sourGasH2S) :
    let inp : PreFlightInput := {
      evaluated_date := evalDate
      asset_type := asset
      region := .general_alberta
      installed_date := instDate
      flare_vent_m3_per_day := vol
      h2s_mol_per_kmol := h2s
      flare_ignition_type := .none
      has_glycol_dehydrator := false
      dehydrator_controlled := none
      conservation_attested := .pending
    }
    let v := AbEnergy.Rules.evaluate inp
    v.aer_status.outcome = .PASS ∧
    v.federal_status.outcome = .FAIL ∧
    v.equivalency_conflict.has_conflict = true := by
  have h_not_30 : ¬(EffectiveDate.phaseIn2030 ≤ evalDate) := by
    change ¬(EffectiveDate.phaseIn2030.toOrdinal ≤ evalDate.toOrdinal)
    have h1 : evalDate.toOrdinal < EffectiveDate.phaseIn2030.toOrdinal := h_eval_pre30
    omega
  have h_not_ovg : ¬(M3PerDay.ovgRoutineVentCap < vol) := by
    change ¬(500000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_900 : ¬(M3PerDay.conservationEvalThreshold < vol) := by
    change ¬(900000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_sour : ¬(MolPerKmol.sourGasH2S ≤ h2s) := by
    change ¬(10000 ≤ h2s.milliMol)
    have h1 : h2s.milliMol < 10000 := h_sweet
    omega
  have h_eval28_b := decide_eq_true h_eval28
  have h_inst28_b := decide_eq_true h_inst28
  have h_pos_b := decide_eq_true h_pos
  have h_not_30_b := decide_eq_false h_not_30
  have h_not_ovg_b := decide_eq_false h_not_ovg
  have h_not_900_b := decide_eq_false h_not_900
  have h_not_sour_b := decide_eq_false h_not_sour
  have h_none : (FlareIgnitionType.none == FlareIgnitionType.none) = true := rfl
  have h_ga_pr : (Region.general_alberta == Region.peace_river) = false := rfl
  have h_ga_ga : (Region.general_alberta == Region.general_alberta) = true := rfl
  have h_pend : (HumanAttestation.pending == HumanAttestation.attested) = false := rfl
  have h_pf : (Outcome.PASS != Outcome.FAIL) = true := rfl
  have h_ff : (Outcome.FAIL != Outcome.FAIL) = false := rfl
  simp [AbEnergy.Rules.evaluate, AbEnergy.Rules.summarizeJurisdiction,
    AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent,
    AbEnergy.Rules.evalD060OvgRoutineVentLimit, AbEnergy.Rules.evalD060SolutionGasConservation,
    AbEnergy.Rules.evalD060SourGasCombustion, AbEnergy.Rules.evalD060_2030AutoIgnition,
    AbEnergy.Rules.evalD060_2030GlycolDehydrator, AbEnergy.Rules.evalFederal2028NewFacilityZeroVent,
    AbEnergy.Rules.evalFederal2030RoutineVentBan, AbEnergy.Rules.evalFederal2030DehydratorControl,
    h_eval28_b, h_inst28_b, h_pos_b, h_not_30_b, h_not_ovg_b, h_not_900_b, h_not_sour_b,
    h_none, h_ga_pr, h_ga_ga, h_pend, h_pf, h_ff]

/-- Theorem 4: On or after 2030-01-01, a legacy General Alberta facility (`installed_date < 2030-01-01`) routinely venting <= 500 m³/day still satisfies AER Directive 060 s. 8.1 OVG cap (and 2030 new-unit grandfathering) while failing Federal CEPA SOR/2025-280 s. 30, proving a post-2030 legacy-vintage equivalency conflict. -/
theorem federal_2030_legacy_venting_equivalency_conflict
    (asset : AssetType)
    (evalDate instDate : EffectiveDate)
    (vol : M3PerDay)
    (h2s : MolPerKmol)
    (h_eval30 : EffectiveDate.phaseIn2030 ≤ evalDate)
    (h_inst_legacy : instDate < EffectiveDate.phaseIn2030)
    (h_pos : M3PerDay.zero < vol)
    (h_cap : vol ≤ M3PerDay.ovgRoutineVentCap)
    (h_sweet : h2s < MolPerKmol.sourGasH2S) :
    let inp : PreFlightInput := {
      evaluated_date := evalDate
      asset_type := asset
      region := .general_alberta
      installed_date := instDate
      flare_vent_m3_per_day := vol
      h2s_mol_per_kmol := h2s
      flare_ignition_type := .none
      has_glycol_dehydrator := false
      dehydrator_controlled := none
      conservation_attested := .pending
    }
    let v := AbEnergy.Rules.evaluate inp
    v.aer_status.outcome = .PASS ∧
    v.federal_status.outcome = .FAIL ∧
    v.equivalency_conflict.has_conflict = true := by
  have h_not_inst30 : ¬(EffectiveDate.phaseIn2030 ≤ instDate) := by
    change ¬(EffectiveDate.phaseIn2030.toOrdinal ≤ instDate.toOrdinal)
    have h1 : instDate.toOrdinal < EffectiveDate.phaseIn2030.toOrdinal := h_inst_legacy
    omega
  have h_not_ovg : ¬(M3PerDay.ovgRoutineVentCap < vol) := by
    change ¬(500000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_900 : ¬(M3PerDay.conservationEvalThreshold < vol) := by
    change ¬(900000 < vol.milliM3)
    have h1 : vol.milliM3 ≤ 500000 := h_cap
    omega
  have h_not_sour : ¬(MolPerKmol.sourGasH2S ≤ h2s) := by
    change ¬(10000 ≤ h2s.milliMol)
    have h1 : h2s.milliMol < 10000 := h_sweet
    omega
  have h_eval30_b := decide_eq_true h_eval30
  have h_not_inst30_b := decide_eq_false h_not_inst30
  have h_pos_b := decide_eq_true h_pos
  have h_not_ovg_b := decide_eq_false h_not_ovg
  have h_not_900_b := decide_eq_false h_not_900
  have h_not_sour_b := decide_eq_false h_not_sour
  have h_eval28_b : decide (EffectiveDate.fedNewFacility2028 ≤ evalDate) = true := by
    apply decide_eq_true
    change EffectiveDate.fedNewFacility2028.toOrdinal ≤ evalDate.toOrdinal
    have h1 : EffectiveDate.phaseIn2030.toOrdinal ≤ evalDate.toOrdinal := h_eval30
    change 20280101 ≤ evalDate.toOrdinal
    change 20300101 ≤ evalDate.toOrdinal at h1
    omega
  have h_none : (FlareIgnitionType.none == FlareIgnitionType.none) = true := rfl
  have h_ga_pr : (Region.general_alberta == Region.peace_river) = false := rfl
  have h_ga_ga : (Region.general_alberta == Region.general_alberta) = true := rfl
  have h_pend : (HumanAttestation.pending == HumanAttestation.attested) = false := rfl
  have h_pf : (Outcome.PASS != Outcome.FAIL) = true := rfl
  have h_ff : (Outcome.FAIL != Outcome.FAIL) = false := rfl
  simp [AbEnergy.Rules.evaluate, AbEnergy.Rules.summarizeJurisdiction,
    AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent,
    AbEnergy.Rules.evalD060OvgRoutineVentLimit, AbEnergy.Rules.evalD060SolutionGasConservation,
    AbEnergy.Rules.evalD060SourGasCombustion, AbEnergy.Rules.evalD060_2030AutoIgnition,
    AbEnergy.Rules.evalD060_2030GlycolDehydrator, AbEnergy.Rules.evalFederal2028NewFacilityZeroVent,
    AbEnergy.Rules.evalFederal2030RoutineVentBan, AbEnergy.Rules.evalFederal2030DehydratorControl,
    h_eval30_b, h_not_inst30_b, h_pos_b, h_not_ovg_b, h_not_900_b, h_not_sour_b, h_eval28_b,
    h_none, h_ga_pr, h_ga_ga, h_pend, h_pf, h_ff]

/-- Theorem 5: Sour gas (>= 10 mol/kmol H2S) with active flow cannot use manual ignition. -/
theorem sour_gas_rejects_manual_ignition
    (inp : PreFlightInput)
    (h_sour : MolPerKmol.sourGasH2S ≤ inp.h2s_mol_per_kmol)
    (h_pos : M3PerDay.zero < inp.flare_vent_m3_per_day)
    (h_man : inp.flare_ignition_type = .manual) :
    (AbEnergy.Rules.evaluate inp).aer_status.outcome = .FAIL := by
  let e := AbEnergy.Rules.evalD060SourGasCombustion inp
  have hm : e ∈ [ AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent inp
                , AbEnergy.Rules.evalD060OvgRoutineVentLimit inp
                , some (AbEnergy.Rules.evalD060SolutionGasConservation inp)
                , some e
                , some (AbEnergy.Rules.evalD060_2030AutoIgnition inp)
                , AbEnergy.Rules.evalD060_2030GlycolDehydrator inp
                ].filterMap id := by
    simp [e]
  have hf : e.hardFail = true := by
    have h1 := decide_eq_true h_sour
    have h2 := decide_eq_true h_pos
    simp [e, AbEnergy.Rules.evalD060SourGasCombustion, h1, h2, h_man]
    decide
  exact summarizeJurisdiction_fail_of_mem hm hf

/-- Theorem 6: Every facility receives at least the baseline Petrinex monthly and OneStop annual reporting routes. -/
theorem reporting_routes_nonempty (inp : PreFlightInput) :
    2 ≤ (AbEnergy.Rules.resolveReportingRoutes inp).length := by
  cases inp.region <;> cases inp.has_glycol_dehydrator <;>
    simp [AbEnergy.Rules.resolveReportingRoutes]

/-- Theorem 7: When > 900 m³/day is unattested (and no hard fail exists), AER outcome is never PASS (requires human conservation attestation). -/
theorem conservation_threshold_conditional_when_unattested
    (inp : PreFlightInput)
    (h_over : M3PerDay.conservationEvalThreshold < inp.flare_vent_m3_per_day)
    (h_pend : inp.conservation_attested = .pending) :
    (AbEnergy.Rules.evaluate inp).aer_status.outcome ≠ .PASS := by
  let e := AbEnergy.Rules.evalD060SolutionGasConservation inp
  have hm : e ∈ [ AbEnergy.Rules.evalD084PeaceRiverNoRoutineVent inp
                , AbEnergy.Rules.evalD060OvgRoutineVentLimit inp
                , some e
                , some (AbEnergy.Rules.evalD060SourGasCombustion inp)
                , some (AbEnergy.Rules.evalD060_2030AutoIgnition inp)
                , AbEnergy.Rules.evalD060_2030GlycolDehydrator inp
                ].filterMap id := by
    simp [e]
  have hc : e.conditional = true := by
    have h1 := decide_eq_true h_over
    simp [e, AbEnergy.Rules.evalD060SolutionGasConservation, h1, h_pend]
    decide
  exact summarizeJurisdiction_ne_pass_of_cond hm hc

end AbEnergy.Theorems
