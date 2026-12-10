namespace AuditGen.Shard_AerManual012

def instrumentId : String := "aer-manual-012"
def sourceSha256 : String := "9d8e798d10934bf36219b0e5279485005a8e45a9a5cce8b64523bfc7551e7c0c"
def sourceUrl : String := "https://static.aer.ca/prd/documents/manuals/Manual012.pdf"
def sectionCount : Nat := 267
def definitionCount : Nat := 1
def crossReferenceCount : Nat := 335
def faultCount : Nat := 34

def sampleFaults : List (String × String × String × String × String) := [
  ("F-0022", "dangling_cross_instrument_ref", "s.4.7.5.2", "aer-directive-060", "5.1"),
  ("F-0023", "stale_superseded_instrument", "s.4.7.5.8", "legacy-aer-il-93-09", ""),
  ("F-0024", "stale_superseded_instrument", "s.4.8.4", "legacy-aer-il-93-09", ""),
  ("F-0025", "stale_superseded_instrument", "s.4.9.12", "legacy-aer-il-93-09", ""),
  ("F-0026", "dangling_internal_ref", "s.5.1", "aer-manual-012", "Schedule 1"),
  ("F-0027", "dangling_internal_ref", "s.5.1", "aer-manual-012", "Schedule 2.2"),
  ("F-0028", "stale_superseded_instrument", "s.5.4", "legacy-aer-id-2001-03", ""),
  ("F-0029", "stale_superseded_instrument", "s.5.5.2", "legacy-aer-id-2001-03", ""),
  ("F-0030", "dangling_internal_ref", "s.5.5.3", "aer-manual-012", "Schedule 1"),
  ("F-0031", "stale_superseded_instrument", "s.5.5.8", "legacy-aer-id-2001-03", ""),
  ("F-0032", "stale_superseded_instrument", "s.5.6.1", "legacy-aer-id-2001-03", ""),
  ("F-0033", "stale_superseded_instrument", "s.5.6.1", "legacy-aer-il-84-11", ""),
  ("F-0034", "dangling_cross_instrument_ref", "s.5.6.1", "aer-directive-056", "5.9.3"),
  ("F-0035", "dangling_internal_ref", "s.5.6.1", "aer-manual-012", "Schedule 2.2"),
  ("F-0036", "dangling_internal_ref", "s.5.6.1", "aer-manual-012", "Part 8"),
  ("F-0037", "dangling_internal_ref", "s.5.6.1", "aer-manual-012", "5.6.13"),
  ("F-0038", "stale_superseded_instrument", "s.5.6.2", "legacy-aer-id-2001-03", ""),
  ("F-0039", "stale_superseded_instrument", "s.5.6.3", "legacy-aer-id-2001-03", ""),
  ("F-0040", "dangling_internal_ref", "s.5.6.3", "aer-manual-012", "Schedule 2.2"),
  ("F-0041", "stale_superseded_instrument", "s.5.6.4", "legacy-aer-id-2001-03", ""),
  ("F-0042", "dangling_internal_ref", "s.5.6.4", "aer-manual-012", "Schedule 2.2"),
  ("F-0043", "dangling_internal_ref", "s.6.5.8.26", "aer-manual-012", "Appendix 9"),
  ("F-0044", "dangling_internal_ref", "s.6.5.8.29", "aer-manual-012", "Appendix 9"),
  ("F-0045", "dangling_internal_ref", "s.6.5.8.34", "aer-manual-012", "Appendix 9"),
  ("F-0046", "stale_superseded_instrument", "s.7.6.2.1", "legacy-aer-il-93-09", ""),
  ("F-0047", "dangling_internal_ref", "s.7.6.2.1", "aer-manual-012", "7.7.14"),
  ("F-0048", "dangling_internal_ref", "s.7.8.2.4", "aer-manual-012", "7.7.12"),
  ("F-0049", "dangling_internal_ref", "s.7.8.2.5", "aer-manual-012", "7.7.14"),
  ("F-0050", "dangling_internal_ref", "s.8.3.1", "aer-manual-012", "Schedule 3"),
  ("F-0051", "dangling_internal_ref", "app.2", "aer-manual-012", "8.120"),
  ("F-0052", "dangling_internal_ref", "app.3", "aer-manual-012", "7.7.15.2"),
  ("F-0053", "dangling_internal_ref", "app.7", "aer-manual-012", "Appendix 9"),
  ("F-0054", "dangling_internal_ref", "app.8", "aer-manual-012", "73"),
  ("F-0055", "dangling_internal_ref", "app.8", "aer-manual-012", "71")
]

#guard sectionCount > 0
#guard sampleFaults.length ≤ faultCount

end AuditGen.Shard_AerManual012
