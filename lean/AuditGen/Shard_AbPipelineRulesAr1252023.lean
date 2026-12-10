namespace AuditGen.Shard_AbPipelineRulesAr1252023

def instrumentId : String := "ab-pipeline-rules-ar-125-2023"
def sourceSha256 : String := "3330b589b8abde2d47a2758a8ead85e4bf48eafb52247ed58458a85d834c2e5f"
def sourceUrl : String := "https://kings-printer.alberta.ca/1266.cfm?page=2023_125.cfm&leg_type=Regs&isbncln=9780779865406&display=html"
def sectionCount : Nat := 96
def definitionCount : Nat := 52
def crossReferenceCount : Nat := 109
def faultCount : Nat := 2

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0005", "dangling_internal_ref", "s.49", "ab-pipeline-rules-ar-125-2023", "117"),
  ("F-0006", "stale_superseded_instrument", "s.83", "legacy-pipeline-regulation-ar-91-2005", "")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AbPipelineRulesAr1252023
