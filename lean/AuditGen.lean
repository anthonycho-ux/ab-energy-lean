import AuditGen.Bootstrap
import AuditGen.Shard_AbOgcaRsa2000O6
import AuditGen.Shard_AbOgcrAr1511971
import AuditGen.Shard_AbPipelineActRsa2000P15
import AuditGen.Shard_AbPipelineRulesAr1252023
import AuditGen.Shard_AerDirective056
import AuditGen.Shard_AerDirective060
import AuditGen.Shard_AerDirective084
import AuditGen.Shard_AerDirective088
import AuditGen.Shard_AerManual012
import AuditGen.Shard_AerManual023

namespace AuditGen

def totalAuditSections : Nat := AuditGen.Shard_AbOgcaRsa2000O6.sectionCount + AuditGen.Shard_AbOgcrAr1511971.sectionCount + AuditGen.Shard_AbPipelineActRsa2000P15.sectionCount + AuditGen.Shard_AbPipelineRulesAr1252023.sectionCount + AuditGen.Shard_AerDirective056.sectionCount + AuditGen.Shard_AerDirective060.sectionCount + AuditGen.Shard_AerDirective084.sectionCount + AuditGen.Shard_AerDirective088.sectionCount + AuditGen.Shard_AerManual012.sectionCount + AuditGen.Shard_AerManual023.sectionCount
def totalAuditFaults : Nat := AuditGen.Shard_AbOgcaRsa2000O6.faultCount + AuditGen.Shard_AbOgcrAr1511971.faultCount + AuditGen.Shard_AbPipelineActRsa2000P15.faultCount + AuditGen.Shard_AbPipelineRulesAr1252023.faultCount + AuditGen.Shard_AerDirective056.faultCount + AuditGen.Shard_AerDirective060.faultCount + AuditGen.Shard_AerDirective084.faultCount + AuditGen.Shard_AerDirective088.faultCount + AuditGen.Shard_AerManual012.faultCount + AuditGen.Shard_AerManual023.faultCount

#guard totalAuditSections == 1393
#guard totalAuditFaults == 65

end AuditGen
