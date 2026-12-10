namespace AuditGen.Shard_AbOgcrAr1511971

def instrumentId : String := "ab-ogcr-ar-151-1971"
def sourceSha256 : String := "99f4f0d33e7d4a620d0e4ed1addb4909252a69944d32d6497241741b2889b757"
def sourceUrl : String := "https://kings-printer.alberta.ca/1266.cfm?page=1971_151.cfm&leg_type=Regs&isbncln=9780779865482&display=html"
def sectionCount : Nat := 334
def definitionCount : Nat := 79
def crossReferenceCount : Nat := 247
def faultCount : Nat := 3

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0002", "dangling_internal_ref", "s.1.030", "ab-ogcr-ar-151-1971", "91"),
  ("F-0003", "dangling_internal_ref", "s.15.005", "ab-ogcr-ar-151-1971", "50"),
  ("F-0004", "dangling_internal_ref", "s.16.540", "ab-ogcr-ar-151-1971", "76")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AbOgcrAr1511971
