import AbEnergy.Types

namespace AbEnergy.Json

def escapeString (s : String) : String :=
  s.foldl (fun acc c =>
    if c == '"' then acc ++ "\\\""
    else if c == '\\' then acc ++ "\\\\"
    else if c == '\n' then acc ++ "\\n"
    else if c == '\r' then acc ++ "\\r"
    else if c == '\t' then acc ++ "\\t"
    else acc.push c
  ) ""

def quote (s : String) : String :=
  "\"" ++ escapeString s ++ "\""

def jsonBool (b : Bool) : String :=
  if b then "true" else "false"

def jsonStringArray (xs : List String) : String :=
  "[" ++ String.intercalate ", " (xs.map quote) ++ "]"

def renderInput (inp : PreFlightInput) : String :=
  let dehyField := match inp.dehydrator_controlled with
    | some b => [s!"\"dehydrator_controlled\": {jsonBool b}"]
    | none => []
  let fields : List String := [
    s!"\"asset_type\": {quote inp.asset_type.toString}",
    s!"\"region\": {quote inp.region.toString}",
    s!"\"installed_date\": {quote inp.installed_date.toIso}",
    s!"\"flare_vent_m3_per_day\": {inp.flare_vent_m3_per_day.toDecimalString}",
    s!"\"h2s_mol_per_kmol\": {inp.h2s_mol_per_kmol.toDecimalString}",
    s!"\"flare_ignition_type\": {quote inp.flare_ignition_type.toString}",
    s!"\"has_glycol_dehydrator\": {jsonBool inp.has_glycol_dehydrator}"
  ] ++ dehyField
  "{" ++ String.intercalate ", " fields ++ "}"

def renderJurisdiction (jv : JurisdictionVerdict) : String :=
  "{" ++ String.intercalate ", " [
    s!"\"outcome\": {quote jv.outcome.toString}",
    s!"\"citations\": {jsonStringArray jv.citations}",
    s!"\"failing_clauses\": {jsonStringArray jv.failing_clauses}"
  ] ++ "}"

def renderConflict (c : EquivalencyConflict) : String :=
  "{" ++ String.intercalate ", " [
    s!"\"has_conflict\": {jsonBool c.has_conflict}",
    s!"\"summary\": {quote c.summary}"
  ] ++ "}"

def renderRoute (r : ReportingRoute) : String :=
  "{" ++ String.intercalate ", " [
    s!"\"system\": {quote r.system.toString}",
    s!"\"directive\": {quote r.directive}",
    s!"\"cadence\": {quote r.cadence.toString}",
    s!"\"reason\": {quote r.reason}"
  ] ++ "}"

def renderProofStep (p : ProofStep) : String :=
  "{" ++ String.intercalate ", " [
    s!"\"rule_id\": {quote p.rule_id}",
    s!"\"instrument\": {quote p.instrument}",
    s!"\"section\": {quote p.sectionRef}",
    s!"\"satisfied\": {jsonBool p.satisfied}",
    s!"\"note\": {quote p.note}",
    s!"\"lean_theorem\": {quote p.lean_theorem}"
  ] ++ "}"

def renderVerdict (v : PreFlightVerdict) : String :=
  "{\n" ++
  s!"  \"schema_version\": {quote v.schema_version},\n" ++
  s!"  \"evaluated_date\": {quote v.evaluated_date.toIso},\n" ++
  s!"  \"input\": {renderInput v.input},\n" ++
  s!"  \"aer_status\": {renderJurisdiction v.aer_status},\n" ++
  s!"  \"federal_status\": {renderJurisdiction v.federal_status},\n" ++
  s!"  \"equivalency_conflict\": {renderConflict v.equivalency_conflict},\n" ++
  s!"  \"reporting_routes\": [{String.intercalate ", " (v.reporting_routes.map renderRoute)}],\n" ++
  s!"  \"proof_trace\": [\n    " ++
  String.intercalate ",\n    " (v.proof_trace.map renderProofStep) ++
  "\n  ]\n}"

end AbEnergy.Json
