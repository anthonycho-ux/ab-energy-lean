import AbEnergy
import AuditGen

open AbEnergy

private def check (name : String) (cond : Bool) : IO Unit := do
  if !cond then
    throw <| IO.userError s!"TEST FAILED: {name}"

def main : IO UInt32 := do
  -- 1. General Alberta legacy sweet <= 500 m3/d passes AER & Federal in 2026
  let s1 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .general_alberta,
    installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false
  }
  check "01_general_2026_pass" (s1.aer_status.outcome == .PASS && s1.federal_status.outcome == .PASS && !s1.equivalency_conflict.has_conflict)

  -- 2. Peace River D084 override fails routine venting even at 350 m3/d
  let s2 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .peace_river,
    installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false
  }
  check "02_peace_river_d084_fail" (s2.aer_status.outcome == .FAIL && s2.aer_status.failing_clauses.contains "D084-S3.1-PEACE-RIVER-NO-ROUTINE-VENT")

  -- 3. Peace River with continuous flare passes
  let s3 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .peace_river,
    installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false
  }
  check "03_peace_river_continuous_pass" (s3.aer_status.outcome == .PASS)

  -- 4. General Alberta OVG > 500 m3/d fails D060 s. 8.1
  let s4 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .well, region := .general_alberta,
    installed_date := ⟨2023, 3, 15⟩, flare_vent_m3_per_day := M3PerDay.fromNat 650,
    h2s_mol_per_kmol := ⟨0⟩, flare_ignition_type := .none, has_glycol_dehydrator := false
  }
  check "04_ovg_650_fail" (s4.aer_status.outcome == .FAIL && s4.aer_status.failing_clauses.contains "D060-S8.1-OVG-ROUTINE-VENT-LIMIT")

  -- 5. > 900 m3/d flare with pending HumanAttestation produces CONDITIONAL
  let s5 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .compressor_station, region := .general_alberta,
    installed_date := ⟨2021, 9, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1200,
    h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false,
    conservation_attested := .pending
  }
  check "05_over_900_conditional" (s5.aer_status.outcome == .CONDITIONAL)

  -- 6. > 900 m3/d flare with attested HumanAttestation produces PASS
  let s6 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .compressor_station, region := .general_alberta,
    installed_date := ⟨2021, 9, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1200,
    h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false,
    conservation_attested := .attested
  }
  check "06_over_900_attested_pass" (s6.aer_status.outcome == .PASS)

  -- 7. Sour gas >= 10 mol/kmol with manual ignition fails
  let s7 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .gas_plant_s10, region := .general_alberta,
    installed_date := ⟨2020, 4, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400,
    h2s_mol_per_kmol := MolPerKmol.fromNat 15, flare_ignition_type := .manual, has_glycol_dehydrator := false
  }
  check "07_sour_manual_fail" (s7.aer_status.outcome == .FAIL && s7.aer_status.failing_clauses.contains "D060-S3.3-SOUR-GAS-COMBUSTION")

  -- 8. 2028 new facility routine venting triggers Federal vs AER equivalency conflict
  let s8 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2028, 6, 1⟩, asset_type := .battery, region := .general_alberta,
    installed_date := ⟨2028, 2, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 300,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false
  }
  check "08_2028_equivalency_conflict" (s8.aer_status.outcome == .PASS && s8.federal_status.outcome == .FAIL && s8.equivalency_conflict.has_conflict)

  -- 9. 2030 legacy facility routine venting triggers Federal vs AER equivalency conflict
  let s9 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2030, 6, 1⟩, asset_type := .well, region := .general_alberta,
    installed_date := ⟨2024, 1, 15⟩, flare_vent_m3_per_day := M3PerDay.fromNat 300,
    h2s_mol_per_kmol := ⟨200⟩, flare_ignition_type := .none, has_glycol_dehydrator := false
  }
  check "09_2030_legacy_conflict" (s9.aer_status.outcome == .PASS && s9.federal_status.outcome == .FAIL && s9.equivalency_conflict.has_conflict)

  -- 10. 2030 new facility manual ignition fails AER s. 7.1.2
  let s10 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2030, 6, 1⟩, asset_type := .battery, region := .general_alberta,
    installed_date := ⟨2030, 2, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .manual, has_glycol_dehydrator := false
  }
  check "10_2030_manual_ignition_fail" (s10.aer_status.outcome == .FAIL && s10.aer_status.failing_clauses.contains "D060-2030-S7.1.2-AUTO-IGNITION")

  -- 11. 2030 new uncontrolled glycol dehydrator fails both AER & Federal
  let s11 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2030, 6, 1⟩, asset_type := .pipeline_installation, region := .general_alberta,
    installed_date := ⟨2030, 3, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 250,
    h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous,
    has_glycol_dehydrator := true, dehydrator_controlled := some false
  }
  check "11_2030_new_dehy_fail" (s11.aer_status.outcome == .FAIL && s11.federal_status.outcome == .FAIL && !s11.equivalency_conflict.has_conflict)

  -- 12. Peace River + glycol dehydrator triggers 4 reporting routes (Petrinex + 3 OneStop)
  let s12 := AbEnergy.Rules.evaluate {
    evaluated_date := ⟨2030, 6, 1⟩, asset_type := .compressor_station, region := .peace_river,
    installed_date := ⟨2030, 4, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1100,
    h2s_mol_per_kmol := MolPerKmol.fromNat 12, flare_ignition_type := .continuous,
    has_glycol_dehydrator := true, dehydrator_controlled := some true, conservation_attested := .attested
  }
  check "12_reporting_routes_4" (s12.aer_status.outcome == .PASS && s12.federal_status.outcome == .PASS && s12.reporting_routes.length == 4)

  -- 13. AuditGen shard totals are positive
  check "13_auditgen_nonempty" (AuditGen.totalAuditSections > 0)

  IO.println s!"All 13 Lean kernel & AuditGen tests passed (sections={AuditGen.totalAuditSections}, faults={AuditGen.totalAuditFaults})."
  return 0
