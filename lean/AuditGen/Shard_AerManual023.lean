namespace AuditGen.Shard_AerManual023

def instrumentId : String := "aer-manual-023"
def sourceSha256 : String := "ad699add5d2fc1cf8e4c04e8d07980ff724edb5d07437a6bec25b1f4b8247c78"
def sourceUrl : String := "https://static.aer.ca/prd/documents/manuals/Manual023.pdf"
def sectionCount : Nat := 48
def definitionCount : Nat := 1
def crossReferenceCount : Nat := 153
def faultCount : Nat := 10

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0056", "dangling_internal_ref", "s.2.1.1", "aer-manual-023", "Schedule 3"),
  ("F-0057", "dangling_internal_ref", "s.2.1.2", "aer-manual-023", "2.1.2.2"),
  ("F-0058", "dangling_internal_ref", "s.4.1.5", "aer-manual-023", "4.1.5.2"),
  ("F-0059", "dangling_internal_ref", "s.4.2.4", "aer-manual-023", "4.2.5.2"),
  ("F-0060", "dangling_internal_ref", "s.4.2.5", "aer-manual-023", "4.2.6.3"),
  ("F-0061", "dangling_internal_ref", "s.4.2.5", "aer-manual-023", "4.2.5.3"),
  ("F-0062", "dangling_internal_ref", "s.6.1.2", "aer-manual-023", "2.1.2.4"),
  ("F-0063", "dangling_internal_ref", "s.6.1.2", "aer-manual-023", "Schedule 3"),
  ("F-0064", "dangling_internal_ref", "s.6.1.3", "aer-manual-023", "Schedule 3"),
  ("F-0065", "dangling_internal_ref", "app.4", "aer-manual-023", "Schedule 3")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerManual023
