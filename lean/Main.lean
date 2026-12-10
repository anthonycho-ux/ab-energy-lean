import AbEnergy

open AbEnergy

private def parseDecimalMilli? (s : String) : Option Nat :=
  match s.trimAscii.toString.splitOn "." with
  | [wholeStr] =>
    wholeStr.toNat?.map (fun w => w * 1000)
  | [wholeStr, fracStr] =>
    match wholeStr.toNat? with
    | none => none
    | some w =>
      let padded := (fracStr ++ "000").take 3 |>.toString
      match padded.toNat? with
      | some f => some (w * 1000 + f)
      | none => none
  | _ => none

private def parseBool? : String → Option Bool
  | "true" => some true
  | "1" => some true
  | "yes" => some true
  | "false" => some false
  | "0" => some false
  | "no" => some false
  | _ => none

structure ScenarioSpec where
  id : String
  label : String
  input : PreFlightInput

def canonicalMatrix : List ScenarioSpec := [
  { id := "scenario_01"
    label := "General Alberta · 2026 · Legacy Sweet Battery (350 m³/d vent)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .general_alberta, installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_02"
    label := "Peace River D084 Override · 2026 · Sweet Battery (350 m³/d vent)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .peace_river, installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_03"
    label := "Peace River D084 · 2026 · Continuous Flare (350 m³/d)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .peace_river, installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_04"
    label := "General Alberta · 2026 · OVG Vent Limit Exceeded (650 m³/d)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .well, region := .general_alberta, installed_date := ⟨2023, 3, 15⟩, flare_vent_m3_per_day := M3PerDay.fromNat 650, h2s_mol_per_kmol := ⟨0⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_05"
    label := "General Alberta · 2026 · >900 m³/d Flare Unattested (Conditional)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .compressor_station, region := .general_alberta, installed_date := ⟨2021, 9, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1200, h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_06"
    label := "General Alberta · 2026 · >900 m³/d Flare Attested (Pass)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .compressor_station, region := .general_alberta, installed_date := ⟨2021, 9, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1200, h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .attested } },
  { id := "scenario_07"
    label := "General Alberta · 2026 · Sour Gas (15 mol/kmol) Manual Ignition (Fail)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .gas_plant_s10, region := .general_alberta, installed_date := ⟨2020, 4, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400, h2s_mol_per_kmol := M3PerDay.fromNat 15 |>.milliM3 |> fun m => ⟨m⟩, flare_ignition_type := .manual, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_08"
    label := "General Alberta · 2026 · Sour Gas (15 mol/kmol) Auto Ignition (Pass)"
    input := { evaluated_date := ⟨2026, 12, 10⟩, asset_type := .gas_plant_s10, region := .general_alberta, installed_date := ⟨2020, 4, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400, h2s_mol_per_kmol := MolPerKmol.fromNat 15, flare_ignition_type := .automatic, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_09"
    label := "2028 Equivalency Conflict · New Facility Routine Venting (300 m³/d)"
    input := { evaluated_date := ⟨2028, 6, 1⟩, asset_type := .battery, region := .general_alberta, installed_date := ⟨2028, 2, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 300, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_10"
    label := "2028 Aligned · Pre-2028 Legacy Facility Venting (300 m³/d)"
    input := { evaluated_date := ⟨2028, 6, 1⟩, asset_type := .battery, region := .general_alberta, installed_date := ⟨2026, 5, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 300, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_11"
    label := "2030 Equivalency Conflict · Legacy Facility Routine Venting (300 m³/d)"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .well, region := .general_alberta, installed_date := ⟨2024, 1, 15⟩, flare_vent_m3_per_day := M3PerDay.fromNat 300, h2s_mol_per_kmol := ⟨200⟩, flare_ignition_type := .none, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_12"
    label := "2030 AER D060 Fail · New Facility Manual Ignition (400 m³/d)"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .battery, region := .general_alberta, installed_date := ⟨2030, 2, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .manual, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_13"
    label := "2030 AER + Federal Pass · New Facility Automatic Ignition (400 m³/d)"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .battery, region := .general_alberta, installed_date := ⟨2030, 2, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 400, h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .automatic, has_glycol_dehydrator := false, dehydrator_controlled := none, conservation_attested := .pending } },
  { id := "scenario_14"
    label := "2030 Equivalency Conflict · Legacy Uncontrolled Glycol Dehydrator"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .gas_plant_s10, region := .general_alberta, installed_date := ⟨2025, 3, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 250, h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := true, dehydrator_controlled := some false, conservation_attested := .pending } },
  { id := "scenario_15"
    label := "2030 Aligned Fail · New Uncontrolled Glycol Dehydrator"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .pipeline_installation, region := .general_alberta, installed_date := ⟨2030, 3, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 250, h2s_mol_per_kmol := ⟨1000⟩, flare_ignition_type := .continuous, has_glycol_dehydrator := true, dehydrator_controlled := some false, conservation_attested := .pending } },
  { id := "scenario_16"
    label := "2030 Peace River + Controlled Dehydrator (Full 4 Reporting Routes)"
    input := { evaluated_date := ⟨2030, 6, 1⟩, asset_type := .compressor_station, region := .peace_river, installed_date := ⟨2030, 4, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 1100, h2s_mol_per_kmol := MolPerKmol.fromNat 12, flare_ignition_type := .continuous, has_glycol_dehydrator := true, dehydrator_controlled := some true, conservation_attested := .attested } }
]

private def parseArgs (args : List String) (inp : PreFlightInput) (matrixDir : Option String) : Except String (PreFlightInput × Option String) :=
  match args with
  | [] => .ok (inp, matrixDir)
  | "--export-matrix" :: dir :: rest => parseArgs rest inp (some dir)
  | "--evaluated-date" :: v :: rest =>
    match EffectiveDate.parse? v with
    | some d => parseArgs rest { inp with evaluated_date := d } matrixDir
    | none => .error s!"invalid --evaluated-date: {v}"
  | "--installed-date" :: v :: rest =>
    match EffectiveDate.parse? v with
    | some d => parseArgs rest { inp with installed_date := d } matrixDir
    | none => .error s!"invalid --installed-date: {v}"
  | "--asset-type" :: v :: rest =>
    match AssetType.parse? v with
    | some a => parseArgs rest { inp with asset_type := a } matrixDir
    | none => .error s!"invalid --asset-type: {v}"
  | "--region" :: v :: rest =>
    match Region.parse? v with
    | some r => parseArgs rest { inp with region := r } matrixDir
    | none => .error s!"invalid --region: {v}"
  | "--flare-vent" :: v :: rest =>
    match parseDecimalMilli? v with
    | some m => parseArgs rest { inp with flare_vent_m3_per_day := ⟨m⟩ } matrixDir
    | none => .error s!"invalid --flare-vent: {v}"
  | "--h2s" :: v :: rest =>
    match parseDecimalMilli? v with
    | some m => parseArgs rest { inp with h2s_mol_per_kmol := ⟨m⟩ } matrixDir
    | none => .error s!"invalid --h2s: {v}"
  | "--ignition" :: v :: rest =>
    match FlareIgnitionType.parse? v with
    | some ig => parseArgs rest { inp with flare_ignition_type := ig } matrixDir
    | none => .error s!"invalid --ignition: {v}"
  | "--has-dehydrator" :: v :: rest =>
    match parseBool? v with
    | some b => parseArgs rest { inp with has_glycol_dehydrator := b } matrixDir
    | none => .error s!"invalid --has-dehydrator: {v}"
  | "--dehydrator-controlled" :: v :: rest =>
    if v == "none" then parseArgs rest { inp with dehydrator_controlled := none } matrixDir
    else match parseBool? v with
      | some b => parseArgs rest { inp with dehydrator_controlled := some b } matrixDir
      | none => .error s!"invalid --dehydrator-controlled: {v}"
  | "--attested" :: v :: rest =>
    match parseBool? v with
    | some true => parseArgs rest { inp with conservation_attested := .attested } matrixDir
    | some false => parseArgs rest { inp with conservation_attested := .pending } matrixDir
    | none => .error s!"invalid --attested: {v}"
  | flag :: _ => .error s!"unknown or incomplete flag: {flag}"

def main (args : List String) : IO UInt32 := do
  let defaultInput : PreFlightInput := {
    evaluated_date := ⟨2026, 12, 10⟩, asset_type := .battery, region := .general_alberta,
    installed_date := ⟨2022, 6, 1⟩, flare_vent_m3_per_day := M3PerDay.fromNat 350,
    h2s_mol_per_kmol := ⟨500⟩, flare_ignition_type := .none, has_glycol_dehydrator := false,
    dehydrator_controlled := none, conservation_attested := .pending
  }
  match parseArgs args defaultInput none with
  | .error msg =>
    IO.eprintln s!"Error: {msg}"
    return 1
  | .ok (inp, some dir) =>
    let dirPath := System.FilePath.mk dir
    IO.FS.createDirAll dirPath
    let mut entries : List String := []
    for spec in canonicalMatrix do
      let verdictJson := AbEnergy.Json.renderVerdict (AbEnergy.Rules.evaluate spec.input)
      IO.FS.writeFile (dirPath / s!"{spec.id}.json") (verdictJson ++ "\n")
      entries := entries ++ [
        "  {\n" ++
        s!"    \"id\": {AbEnergy.Json.quote spec.id},\n" ++
        s!"    \"label\": {AbEnergy.Json.quote spec.label},\n" ++
        s!"    \"verdict\": {verdictJson}\n" ++
        "  }"
      ]
    let matrixPath := dirPath.parent.getD dirPath / "verdicts-matrix.json"
    IO.FS.writeFile matrixPath ("[\n" ++ String.intercalate ",\n" entries ++ "\n]\n")
    IO.println s!"Exported {canonicalMatrix.length} verified verdicts to {dir}"
    return 0
  | .ok (inp, none) =>
    let verdict := AbEnergy.Rules.evaluate inp
    IO.println (AbEnergy.Json.renderVerdict verdict)
    return 0
