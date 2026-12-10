namespace AuditGen.Shard_AerDirective060

def instrumentId : String := "aer-directive-060"
def sourceSha256 : String := "7eb972f7ea0776e0aa045547ec36093b55aa8e732d1065dc59666657f4fe32f0"
def sourceUrl : String := "https://static.aer.ca/prd/documents/directives/Directive060.pdf"
def sectionCount : Nat := 116
def definitionCount : Nat := 37
def crossReferenceCount : Nat := 173
def faultCount : Nat := 4

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0016", "stale_superseded_instrument", "s.2.1", "legacy-aer-id-2001-03", ""),
  ("F-0017", "dangling_internal_ref", "s.7.4", "aer-directive-060", "6.2.4"),
  ("F-0018", "stale_superseded_instrument", "s.8.11", "legacy-aer-id-2001-03", ""),
  ("F-0019", "stale_superseded_instrument", "s.9.1", "legacy-aer-id-2001-03", "")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerDirective060
