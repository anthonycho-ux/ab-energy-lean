namespace AuditGen.Shard_AbOgcaRsa2000O6

def instrumentId : String := "ab-ogca-rsa-2000-o-6"
def sourceSha256 : String := "7ef77f69f2dc7d270c32d9da6fa99eacfeb2b36fb654ebfd6bf07e2ca52de896"
def sourceUrl : String := "https://kings-printer.alberta.ca/1266.cfm?page=O06.cfm&leg_type=Acts&isbncln=9780779862719&display=html"
def sectionCount : Nat := 118
def definitionCount : Nat := 67
def crossReferenceCount : Nat := 85
def faultCount : Nat := 1

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0001", "dangling_internal_ref", "s.77", "ab-ogca-rsa-2000-o-6", "Schedule 10")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AbOgcaRsa2000O6
