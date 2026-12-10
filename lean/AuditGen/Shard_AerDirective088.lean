namespace AuditGen.Shard_AerDirective088

def instrumentId : String := "aer-directive-088"
def sourceSha256 : String := "a27296bf4d1358105f75cde6eb1a5e6897b6dc84ca08cf8ac76d9727a298288b"
def sourceUrl : String := "https://static.aer.ca/prd/documents/directives/Directive088.pdf"
def sectionCount : Nat := 17
def definitionCount : Nat := 0
def crossReferenceCount : Nat := 41
def faultCount : Nat := 2

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0020", "dangling_internal_ref", "s.4.1", "aer-directive-088", "Appendix 2"),
  ("F-0021", "dangling_internal_ref", "s.4.1", "aer-directive-088", "4.1.2")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerDirective088
