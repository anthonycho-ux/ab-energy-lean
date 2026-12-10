import AbEnergy.Types

namespace AbEnergy.Rules

def d060SourceUrl : String := "https://static.aer.ca/prd/documents/directives/Directive060.pdf"
def d084SourceUrl : String := "https://static.aer.ca/prd/documents/directives/Directive084.pdf"
def fedSourceUrl : String := "https://canadagazette.gc.ca/rp-pr/p2/2025/2025-12-17/html/sor-dors280-eng.html"

structure ClauseEval where
  step : ProofStep
  citation : String
  hardFail : Bool
  conditional : Bool
  deriving Repr, BEq

def evalD084PeaceRiverNoRoutineVent (inp : PreFlightInput) : Option ClauseEval :=
  if inp.region == .peace_river then
    let fails := inp.flare_ignition_type == .none && M3PerDay.zero < inp.flare_vent_m3_per_day
    some {
      step := {
        rule_id := "D084-S3.1-PEACE-RIVER-NO-ROUTINE-VENT"
        instrument := "AER Directive 084"
        sectionRef := "s. 2.1 & s. 3.1 (" ++ d084SourceUrl ++ ")"
        satisfied := !fails
        note :=
          if fails then
            "Peace River Area override: Directive 084 prohibits routine venting; solution gas must be conserved or combusted."
          else
            "Peace River Area routine venting ban satisfied (no unlit/uncontrolled routine venting)."
        lean_theorem := "AbEnergy.Theorems.peace_river_strictly_stricter_than_general"
      }
      citation := "AER Directive 084 s. 2.1 & s. 3.1"
      hardFail := fails
      conditional := false
    }
  else
    none

def evalD060OvgRoutineVentLimit (inp : PreFlightInput) : Option ClauseEval :=
  if inp.region == .general_alberta then
    let fails := inp.flare_ignition_type == .none && M3PerDay.ovgRoutineVentCap < inp.flare_vent_m3_per_day
    some {
      step := {
        rule_id := "D060-S8.1-OVG-ROUTINE-VENT-LIMIT"
        instrument := "AER Directive 060 (Mar 2026)"
        sectionRef := "s. 8.1 (" ++ d060SourceUrl ++ ")"
        satisfied := !fails
        note :=
          if fails then
            "Routine vent volume exceeds 500 m3/day (15,000 m3/month Overall Vent Gas cap)."
          else if inp.flare_ignition_type == .none && M3PerDay.zero < inp.flare_vent_m3_per_day then
            "Routine vent volume <= 500 m3/day fits pre-2030 Directive 060 OVG cap (subject to Federal CEPA check)."
          else
            "Directive 060 s. 8.1 OVG routine vent limit satisfied."
        lean_theorem := "AbEnergy.Theorems.peace_river_strictly_stricter_than_general"
      }
      citation := "AER Directive 060 s. 8.1"
      hardFail := fails
      conditional := false
    }
  else
    none

def evalD060SolutionGasConservation (inp : PreFlightInput) : ClauseEval :=
  let triggered := M3PerDay.conservationEvalThreshold < inp.flare_vent_m3_per_day
  let attested := inp.conservation_attested == .attested
  let cond := triggered && !attested
  {
    step := {
      rule_id := "D060-S2.5-SOLUTION-GAS-CONSERVATION"
      instrument := "AER Directive 060 (Mar 2026)"
      sectionRef := "s. 2.5 & s. 3.5 (" ++ d060SourceUrl ++ ")"
      satisfied := !cond
      note :=
        if !triggered then
          "Flare/vent volume <= 900 m3/day; mandatory economic conservation evaluation threshold not exceeded."
        else if attested then
          "Volume > 900 m3/day; human attestation confirms economic conservation & 500 m resident setback compliance."
        else
          "Volume > 900 m3/day requires documented economic conservation evaluation & 500 m resident notification (HumanAttestation pending)."
      lean_theorem := "AbEnergy.Theorems.conservation_threshold_conditional_when_unattested"
    }
    citation := "AER Directive 060 s. 2.5 & s. 3.5"
    hardFail := false
    conditional := cond
  }

def evalD060SourGasCombustion (inp : PreFlightInput) : ClauseEval :=
  let isSour := MolPerKmol.sourGasH2S ≤ inp.h2s_mol_per_kmol
  let hasGas := M3PerDay.zero < inp.flare_vent_m3_per_day
  let badIgn := inp.flare_ignition_type == .none || inp.flare_ignition_type == .manual
  let fails := isSour && hasGas && badIgn
  {
    step := {
      rule_id := "D060-S3.3-SOUR-GAS-COMBUSTION"
      instrument := "AER Directive 060 (Mar 2026)"
      sectionRef := "s. 3.3 & s. 7.1 (" ++ d060SourceUrl ++ ")"
      satisfied := !fails
      note :=
        if fails then
          "H2S >= 10 mol/kmol (1% sour gas) with active flow requires automatic or continuous ignition; manual/none is prohibited."
        else if isSour then
          "Sour gas (>= 10 mol/kmol H2S) ignition requirement satisfied."
        else
          "H2S < 10 mol/kmol; sour-gas continuous/auto ignition escalation not triggered."
      lean_theorem := "AbEnergy.Theorems.sour_gas_rejects_manual_ignition"
    }
    citation := "AER Directive 060 s. 3.3 & s. 7.1"
    hardFail := fails
    conditional := false
  }

def evalD060_2030AutoIgnition (inp : PreFlightInput) : ClauseEval :=
  let active2030 := EffectiveDate.phaseIn2030 ≤ inp.evaluated_date
  let newVintage2030 := EffectiveDate.phaseIn2030 ≤ inp.installed_date
  let hasGas := M3PerDay.zero < inp.flare_vent_m3_per_day
  let autoOrCont := inp.flare_ignition_type == .automatic || inp.flare_ignition_type == .continuous
  let fails := active2030 && newVintage2030 && hasGas && !autoOrCont
  {
    step := {
      rule_id := "D060-2030-S7.1.2-AUTO-IGNITION"
      instrument := "AER Directive 060 (Mar 2026 / Bulletin 2026-12)"
      sectionRef := "s. 7.1.2 (" ++ d060SourceUrl ++ ")"
      satisfied := !fails
      note :=
        if fails then
          "Post-2030-01-01 installation: continuous or automatic flare ignition is mandatory; biweekly fugitive flare screening also applies unless continuous."
        else if active2030 && hasGas && inp.flare_ignition_type != .continuous then
          "Legacy pre-2030 installation satisfies s. 7.1.2 ignition grandfathering, subject to biweekly flare-stack fugitive screening & monthly unlit flare reporting."
        else
          "Directive 060 Jan 1, 2030 automatic/continuous ignition gate satisfied."
      lean_theorem := "AbEnergy.Theorems.d060_2030_manual_ignition_rejected"
    }
    citation := "AER Directive 060 s. 7.1.2 (2030)"
    hardFail := fails
    conditional := false
  }

def evalD060_2030GlycolDehydrator (inp : PreFlightInput) : Option ClauseEval :=
  if inp.has_glycol_dehydrator then
    let active2030 := EffectiveDate.phaseIn2030 ≤ inp.evaluated_date
    let newVintage2030 := EffectiveDate.phaseIn2030 ≤ inp.installed_date
    let (hardFail, cond, note) :=
      if active2030 && newVintage2030 then
        match inp.dehydrator_controlled with
        | some true => (false, false, "Post-2030 glycol dehydrator has engineered methane/benzene emission control.")
        | some false => (true, false, "Post-2030-01-01 glycol dehydrator requires methane emission capture/control.")
        | none => (false, true, "Glycol dehydrator control status unspecified for post-2030-01-01 installation.")
      else
        (false, false, "Pre-2030 glycol dehydrator exempt from 2030 AER new-unit control gate (Directive 039 benzene reporting still applies).")
    some {
      step := {
        rule_id := "D060-2030-S8.4-GLYCOL-DEHYDRATOR"
        instrument := "AER Directive 060 (Mar 2026 / Bulletin 2026-12)"
        sectionRef := "s. 8.4 (" ++ d060SourceUrl ++ ")"
        satisfied := !hardFail && !cond
        note := note
        lean_theorem := "AbEnergy.Theorems.d060_2030_manual_ignition_rejected"
      }
      citation := "AER Directive 060 s. 8.4 (2030)"
      hardFail := hardFail
      conditional := cond
    }
  else
    none

def evalFederal2028NewFacilityZeroVent (inp : PreFlightInput) : ClauseEval :=
  let active2028 := EffectiveDate.fedNewFacility2028 ≤ inp.evaluated_date
  let new2028 := EffectiveDate.fedNewFacility2028 ≤ inp.installed_date
  let venting := inp.flare_ignition_type == .none && M3PerDay.zero < inp.flare_vent_m3_per_day
  let fails := active2028 && new2028 && venting
  {
    step := {
      rule_id := "FED-SOR-2025-280-S26-2028-NEW-FACILITY-ZERO-VENT"
      instrument := "Federal Enhanced Methane Regs (CEPA SOR/2025-280)"
      sectionRef := "s. 26 (" ++ fedSourceUrl ++ ")"
      satisfied := !fails
      note :=
        if fails then
          "Federal SOR/2025-280: facilities starting operations on/after 2028-01-01 are prohibited from routine hydrocarbon venting."
        else
          "Federal 2028 new-facility zero-venting gate satisfied."
      lean_theorem := "AbEnergy.Theorems.federal_2028_new_facility_equivalency_conflict"
    }
    citation := "CEPA SOR/2025-280 s. 26 (2028)"
    hardFail := fails
    conditional := false
  }

def evalFederal2030RoutineVentBan (inp : PreFlightInput) : ClauseEval :=
  let active2030 := EffectiveDate.phaseIn2030 ≤ inp.evaluated_date
  let venting := inp.flare_ignition_type == .none && M3PerDay.zero < inp.flare_vent_m3_per_day
  let fails := active2030 && venting
  {
    step := {
      rule_id := "FED-SOR-2025-280-S30-2030-ROUTINE-VENT-BAN"
      instrument := "Federal Enhanced Methane Regs (CEPA SOR/2025-280)"
      sectionRef := "s. 30 (" ++ fedSourceUrl ++ ")"
      satisfied := !fails
      note :=
        if fails then
          "Federal SOR/2025-280: effective 2030-01-01, routine methane venting is prohibited for ALL facilities regardless of vintage."
        else
          "Federal 2030 all-facility routine venting ban satisfied."
      lean_theorem := "AbEnergy.Theorems.federal_2030_legacy_venting_equivalency_conflict"
    }
    citation := "CEPA SOR/2025-280 s. 30 (2030)"
    hardFail := fails
    conditional := false
  }

def evalFederal2030DehydratorControl (inp : PreFlightInput) : Option ClauseEval :=
  if inp.has_glycol_dehydrator then
    let active2030 := EffectiveDate.phaseIn2030 ≤ inp.evaluated_date
    let (hardFail, cond, note) :=
      if active2030 then
        match inp.dehydrator_controlled with
        | some true => (false, false, "Federal SOR/2025-280 s. 34: glycol dehydrator emission control confirmed.")
        | some false => (true, false, "Federal SOR/2025-280 s. 34: effective 2030-01-01, uncontrolled glycol dehydrators are prohibited across all vintages.")
        | none => (false, true, "Federal SOR/2025-280 s. 34: glycol dehydrator control attestation pending for 2030 target.")
      else
        (false, false, "Federal 2030 glycol dehydrator control mandate not yet active on evaluated_date.")
    some {
      step := {
        rule_id := "FED-SOR-2025-280-S34-2030-DEHYDRATOR-CONTROL"
        instrument := "Federal Enhanced Methane Regs (CEPA SOR/2025-280)"
        sectionRef := "s. 34 (" ++ fedSourceUrl ++ ")"
        satisfied := !hardFail && !cond
        note := note
        lean_theorem := "AbEnergy.Theorems.federal_2030_legacy_venting_equivalency_conflict"
      }
      citation := "CEPA SOR/2025-280 s. 34 (2030)"
      hardFail := hardFail
      conditional := cond
    }
  else
    none

def summarizeJurisdiction (evals : List ClauseEval) : JurisdictionVerdict :=
  let hasFail := evals.any (fun e => e.hardFail)
  let hasCond := evals.any (fun e => e.conditional)
  let outcome :=
    if hasFail then .FAIL
    else if hasCond then .CONDITIONAL
    else .PASS
  let citations := evals.map (fun e => e.citation)
  let failing := (evals.filter (fun e => e.hardFail || e.conditional)).map (fun e => e.step.rule_id)
  { outcome := outcome, citations := citations, failing_clauses := failing }

def resolveReportingRoutes (inp : PreFlightInput) : List ReportingRoute :=
  let base : List ReportingRoute := [
    {
      system := .Petrinex
      directive := "Directive 007 & Directive 060"
      cadence := .monthly
      reason :=
        if EffectiveDate.phaseIn2030 ≤ inp.evaluated_date then
          "Monthly volumetric flare, vent, and post-2030 unlit flare gas disposition reporting."
        else
          "Monthly volumetric flare, incinerating, and vent disposition reporting."
    },
    {
      system := .OneStop
      directive := "Directive 060 (s. 8.10)"
      cadence := .annual
      reason := "Annual methane emissions inventory and Fugitive Emissions Management Program (FEMP) summary."
    }
  ]
  let peaceRiverRoute : List ReportingRoute :=
    if inp.region == .peace_river then [
      {
        system := .OneStop
        directive := "Directive 084"
        cadence := .monthly
        reason := "Peace River Area monthly LDAR/leak & venting upload plus annual conservation performance survey."
      }
    ] else []
  let dehyRoute : List ReportingRoute :=
    if inp.has_glycol_dehydrator then [
      {
        system := .OneStop
        directive := "Directive 039 & Directive 060"
        cadence := .annual
        reason := "Annual glycol dehydrator benzene and methane emission control inventory."
      }
    ] else []
  base ++ peaceRiverRoute ++ dehyRoute

def evaluate (inp : PreFlightInput) : PreFlightVerdict :=
  let aerEvals : List ClauseEval :=
    [ evalD084PeaceRiverNoRoutineVent inp
    , evalD060OvgRoutineVentLimit inp
    , some (evalD060SolutionGasConservation inp)
    , some (evalD060SourGasCombustion inp)
    , some (evalD060_2030AutoIgnition inp)
    , evalD060_2030GlycolDehydrator inp
    ].filterMap id
  let fedEvals : List ClauseEval :=
    [ some (evalFederal2028NewFacilityZeroVent inp)
    , some (evalFederal2030RoutineVentBan inp)
    , evalFederal2030DehydratorControl inp
    ].filterMap id
  let aerStatus := summarizeJurisdiction aerEvals
  let fedStatus := summarizeJurisdiction fedEvals
  let aerPermits := aerStatus.outcome != .FAIL
  let fedPermits := fedStatus.outcome != .FAIL
  let conflict : EquivalencyConflict :=
    if aerPermits && !fedPermits then
      {
        has_conflict := true
        summary :=
          "Equivalency conflict: AER permits operation (" ++ aerStatus.outcome.toString ++
          ") while Federal CEPA SOR/2025-280 fails (" ++ String.intercalate ", " fedStatus.failing_clauses ++ ")."
      }
    else if !aerPermits && fedPermits then
      {
        has_conflict := true
        summary :=
          "Equivalency divergence: Federal CEPA SOR/2025-280 passes while AER fails (" ++
          String.intercalate ", " aerStatus.failing_clauses ++ ")."
      }
    else
      {
        has_conflict := false
        summary :=
          "AER (" ++ aerStatus.outcome.toString ++ ") and Federal CEPA SOR/2025-280 (" ++
          fedStatus.outcome.toString ++ ") are aligned on " ++ inp.evaluated_date.toIso ++ "."
      }
  {
    schema_version := "1.0.0"
    evaluated_date := inp.evaluated_date
    input := inp
    aer_status := aerStatus
    federal_status := fedStatus
    equivalency_conflict := conflict
    reporting_routes := resolveReportingRoutes inp
    proof_trace := (aerEvals ++ fedEvals).map (fun e => e.step)
  }

end AbEnergy.Rules
