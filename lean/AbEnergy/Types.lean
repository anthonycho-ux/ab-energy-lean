namespace AbEnergy

/-- Calendar date with exact ordinal comparison (`YYYY-MM-DD`). -/
structure EffectiveDate where
  year : Nat
  month : Nat
  day : Nat
  deriving Repr, BEq, DecidableEq

namespace EffectiveDate

def toOrdinal (d : EffectiveDate) : Nat :=
  d.year * 10000 + d.month * 100 + d.day

instance : LE EffectiveDate where
  le a b := a.toOrdinal ≤ b.toOrdinal

instance : LT EffectiveDate where
  lt a b := a.toOrdinal < b.toOrdinal

instance (a b : EffectiveDate) : Decidable (a ≤ b) :=
  inferInstanceAs (Decidable (a.toOrdinal ≤ b.toOrdinal))

instance (a b : EffectiveDate) : Decidable (a < b) :=
  inferInstanceAs (Decidable (a.toOrdinal < b.toOrdinal))

private def pad2 (n : Nat) : String :=
  if n < 10 then s!"0{n}" else toString n

private def pad4 (n : Nat) : String :=
  if n < 10 then s!"000{n}"
  else if n < 100 then s!"00{n}"
  else if n < 1000 then s!"0{n}"
  else toString n

def toIso (d : EffectiveDate) : String :=
  s!"{pad4 d.year}-{pad2 d.month}-{pad2 d.day}"

def parse? (s : String) : Option EffectiveDate :=
  match s.trimAscii.toString.splitOn "-" with
  | [yStr, mStr, dStr] =>
    match yStr.toNat?, mStr.toNat?, dStr.toNat? with
    | some y, some m, some d =>
      if m ≥ 1 && m ≤ 12 && d ≥ 1 && d ≤ 31 then some ⟨y, m, d⟩ else none
    | _, _, _ => none
  | _ => none

def d060Mar2026 : EffectiveDate := ⟨2026, 3, 16⟩
def fedNewFacility2028 : EffectiveDate := ⟨2028, 1, 1⟩
def phaseIn2030 : EffectiveDate := ⟨2030, 1, 1⟩

end EffectiveDate

/-- Typed gas flow rate in milli-m³/day (`1 m³/day = 1000 milliM3`). -/
structure M3PerDay where
  milliM3 : Nat
  deriving Repr, BEq, DecidableEq

namespace M3PerDay

def fromNat (m3 : Nat) : M3PerDay := ⟨m3 * 1000⟩

instance : LE M3PerDay where
  le a b := a.milliM3 ≤ b.milliM3

instance : LT M3PerDay where
  lt a b := a.milliM3 < b.milliM3

instance (a b : M3PerDay) : Decidable (a ≤ b) :=
  inferInstanceAs (Decidable (a.milliM3 ≤ b.milliM3))

instance (a b : M3PerDay) : Decidable (a < b) :=
  inferInstanceAs (Decidable (a.milliM3 < b.milliM3))

def zero : M3PerDay := ⟨0⟩
/-- Directive 060 s. 8.1 routine overall vent gas limit: 15,000 m³/month ≈ 500 m³/day. -/
def ovgRoutineVentCap : M3PerDay := fromNat 500
/-- Directive 060 s. 2.5 solution gas conservation evaluation threshold: 900 m³/day. -/
def conservationEvalThreshold : M3PerDay := fromNat 900

def toDecimalString (v : M3PerDay) : String :=
  let whole := v.milliM3 / 1000
  let frac := v.milliM3 % 1000
  if frac == 0 then toString whole
  else if frac % 100 == 0 then s!"{whole}.{frac / 100}"
  else if frac % 10 == 0 then
    let f2 := frac / 10
    if f2 < 10 then s!"{whole}.0{f2}" else s!"{whole}.{f2}"
  else
    let fStr :=
      if frac < 10 then s!"00{frac}"
      else if frac < 100 then s!"0{frac}"
      else toString frac
    s!"{whole}.{fStr}"

end M3PerDay

/-- Typed H2S mole fraction in milli-(mol/kmol) (`10 mol/kmol = 10000 milliMol = 1% H2S`). -/
structure MolPerKmol where
  milliMol : Nat
  deriving Repr, BEq, DecidableEq

namespace MolPerKmol

def fromNat (mol : Nat) : MolPerKmol := ⟨mol * 1000⟩

instance : LE MolPerKmol where
  le a b := a.milliMol ≤ b.milliMol

instance : LT MolPerKmol where
  lt a b := a.milliMol < b.milliMol

instance (a b : MolPerKmol) : Decidable (a ≤ b) :=
  inferInstanceAs (Decidable (a.milliMol ≤ b.milliMol))

instance (a b : MolPerKmol) : Decidable (a < b) :=
  inferInstanceAs (Decidable (a.milliMol < b.milliMol))

/-- Directive 060 s. 3.3 sour gas combustion threshold: 10 mol/kmol (1% H2S). -/
def sourGasH2S : MolPerKmol := fromNat 10

def toDecimalString (v : MolPerKmol) : String :=
  let whole := v.milliMol / 1000
  let frac := v.milliMol % 1000
  if frac == 0 then toString whole
  else if frac % 100 == 0 then s!"{whole}.{frac / 100}"
  else if frac % 10 == 0 then
    let f2 := frac / 10
    if f2 < 10 then s!"{whole}.0{f2}" else s!"{whole}.{f2}"
  else
    let fStr :=
      if frac < 10 then s!"00{frac}"
      else if frac < 100 then s!"0{frac}"
      else toString frac
    s!"{whole}.{fStr}"

end MolPerKmol

inductive AssetType where
  | well
  | battery
  | compressor_station
  | gas_plant_s10
  | pipeline_installation
  deriving Repr, BEq, DecidableEq

namespace AssetType
def toString : AssetType → String
  | .well => "well"
  | .battery => "battery"
  | .compressor_station => "compressor_station"
  | .gas_plant_s10 => "gas_plant_s10"
  | .pipeline_installation => "pipeline_installation"

def parse? : String → Option AssetType
  | "well" => some .well
  | "battery" => some .battery
  | "compressor_station" => some .compressor_station
  | "gas_plant_s10" => some .gas_plant_s10
  | "pipeline_installation" => some .pipeline_installation
  | _ => none
end AssetType

inductive Region where
  | general_alberta
  | peace_river
  deriving Repr, BEq, DecidableEq

namespace Region
def toString : Region → String
  | .general_alberta => "general_alberta"
  | .peace_river => "peace_river"

def parse? : String → Option Region
  | "general_alberta" => some .general_alberta
  | "peace_river" => some .peace_river
  | _ => none
end Region

inductive FlareIgnitionType where
  | manual
  | automatic
  | continuous
  | none
  deriving Repr, BEq, DecidableEq

namespace FlareIgnitionType
def toString : FlareIgnitionType → String
  | .manual => "manual"
  | .automatic => "automatic"
  | .continuous => "continuous"
  | .none => "none"

def parse? : String → Option FlareIgnitionType
  | "manual" => some .manual
  | "automatic" => some .automatic
  | "continuous" => some .continuous
  | "none" => some .none
  | _ => Option.none
end FlareIgnitionType

/-- Discretionary regulatory findings (e.g. economic conservation evaluation & resident notification) must be attested by a human, never faked as formal proofs. -/
inductive HumanAttestation where
  | attested
  | pending
  deriving Repr, BEq, DecidableEq

inductive Outcome where
  | PASS
  | FAIL
  | CONDITIONAL
  deriving Repr, BEq, DecidableEq

namespace Outcome
def toString : Outcome → String
  | .PASS => "PASS"
  | .FAIL => "FAIL"
  | .CONDITIONAL => "CONDITIONAL"
end Outcome

inductive ReportingSystem where
  | Petrinex
  | OneStop
  deriving Repr, BEq, DecidableEq

namespace ReportingSystem
def toString : ReportingSystem → String
  | .Petrinex => "Petrinex"
  | .OneStop => "OneStop"
end ReportingSystem

inductive ReportingCadence where
  | monthly
  | annual
  | event
  deriving Repr, BEq, DecidableEq

namespace ReportingCadence
def toString : ReportingCadence → String
  | .monthly => "monthly"
  | .annual => "annual"
  | .event => "event"
end ReportingCadence

structure ReportingRoute where
  system : ReportingSystem
  directive : String
  cadence : ReportingCadence
  reason : String
  deriving Repr, BEq, DecidableEq

structure ProofStep where
  rule_id : String
  instrument : String
  sectionRef : String
  satisfied : Bool
  note : String
  lean_theorem : String
  deriving Repr, BEq, DecidableEq

structure JurisdictionVerdict where
  outcome : Outcome
  citations : List String
  failing_clauses : List String
  deriving Repr, BEq, DecidableEq

structure EquivalencyConflict where
  has_conflict : Bool
  summary : String
  deriving Repr, BEq, DecidableEq

structure PreFlightInput where
  evaluated_date : EffectiveDate
  asset_type : AssetType
  region : Region
  installed_date : EffectiveDate
  flare_vent_m3_per_day : M3PerDay
  h2s_mol_per_kmol : MolPerKmol
  flare_ignition_type : FlareIgnitionType
  has_glycol_dehydrator : Bool
  dehydrator_controlled : Option Bool := Option.none
  conservation_attested : HumanAttestation := .pending
  deriving Repr, BEq, DecidableEq

structure PreFlightVerdict where
  schema_version : String := "1.0.0"
  evaluated_date : EffectiveDate
  input : PreFlightInput
  aer_status : JurisdictionVerdict
  federal_status : JurisdictionVerdict
  equivalency_conflict : EquivalencyConflict
  reporting_routes : List ReportingRoute
  proof_trace : List ProofStep
  deriving Repr, BEq, DecidableEq

end AbEnergy
