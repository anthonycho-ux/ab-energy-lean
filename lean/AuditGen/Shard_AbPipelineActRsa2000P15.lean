namespace AuditGen.Shard_AbPipelineActRsa2000P15

def instrumentId : String := "ab-pipeline-act-rsa-2000-p-15"
def sourceSha256 : String := "954bc4c32295fd9b5d97931b8ff603b1be5f6b363a686f01b30770f88150fa32"
def sourceUrl : String := "https://kings-printer.alberta.ca/1266.cfm?page=P15.cfm&leg_type=Acts&isbncln=9780779862733&display=html"
def sectionCount : Nat := 57
def definitionCount : Nat := 33
def crossReferenceCount : Nat := 25
def faultCount : Nat := 0

def sampleFaults : List (String × String × String × String × String) := [
  
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AbPipelineActRsa2000P15
