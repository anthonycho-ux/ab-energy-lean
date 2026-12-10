namespace AuditGen.Shard_AerDirective056

def instrumentId : String := "aer-directive-056"
def sourceSha256 : String := "22db6144f87fdf02dee472cdc6dd710845bd857f7006c2eb21cc71999fe733a2"
def sourceUrl : String := "https://static.aer.ca/prd/documents/directives/directive-056.pdf"
def sectionCount : Nat := 294
def definitionCount : Nat := 76
def crossReferenceCount : Nat := 260
def faultCount : Nat := 9

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0007", "dangling_internal_ref", "s.2.3", "aer-directive-056", "Part 4"),
  ("F-0008", "dangling_internal_ref", "s.2.3", "aer-directive-056", "Part 2"),
  ("F-0009", "stale_superseded_instrument", "s.5.6.4", "legacy-aer-id-91-03", ""),
  ("F-0010", "stale_superseded_instrument", "s.5.6.5", "legacy-aer-id-2001-03", ""),
  ("F-0011", "stale_superseded_instrument", "s.5.6.10", "legacy-aer-id-91-03", ""),
  ("F-0012", "dangling_internal_ref", "s.5.6.10", "aer-directive-056", "Part 1"),
  ("F-0013", "dangling_internal_ref", "s.7.7.7", "aer-directive-056", "2.020"),
  ("F-0014", "dangling_cross_instrument_ref", "s.7.7.15", "ab-ogcr-ar-151-1971", "95"),
  ("F-0015", "stale_superseded_instrument", "s.8.6", "legacy-aer-il-93-09", "")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerDirective056
