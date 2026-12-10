namespace AuditGen.Shard_AerDirective084

def instrumentId : String := "aer-directive-084"
def sourceSha256 : String := "c833d0319236a66c2d2bd59402813591c2988789d3b4eade9a66d6665d953900"
def sourceUrl : String := "https://static.aer.ca/prd/documents/directives/Directive084.pdf"
def sectionCount : Nat := 46
def definitionCount : Nat := 14
def crossReferenceCount : Nat := 20
def faultCount : Nat := 0

def sampleFaults : List (String × String × String × String × String) := [
  
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerDirective084
