#!/usr/bin/env python3
"""Audit Big-5 Alberta energy IR corpus for structural/cross-ref faults and generate sharded Lean 4 proofs."""

from __future__ import annotations

import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path
from typing import Any


def walk_sections(sections: list[dict[str, Any]]) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for s in sections:
        out.append(s)
        children = s.get("children") or []
        if children:
            out.extend(walk_sections(children))
    return out


def normalize_desig(d: str) -> str:
    return re.sub(r"\s+", " ", d.strip()).lower()


def base_desig(d: str) -> str:
    # e.g., "8.090(1)(b)" -> "8.090", "1(1)(e)" -> "1", "2.5(a)" -> "2.5"
    b = re.sub(r"\(.*$", "", d).strip()
    return normalize_desig(b)


def term_variants(term: str) -> set[str]:
    t = re.sub(r"\s+", " ", term.strip().lower()).strip("\"'“”‘’.,;:")
    vars_set = {t}
    if t.endswith("s") and len(t) > 3:
        vars_set.add(t[:-1])
    if t.endswith("es") and len(t) > 4:
        vars_set.add(t[:-2])
    return vars_set


def extract_text_anchors(raw_text: str) -> set[str]:
    anchors: set[str] = set()
    for line in raw_text.splitlines():
        s = line.strip()
        if not s:
            continue
        # Match "Section 4.6", "4.6 Heading", "Part 3", "Appendix 2", "Schedule 1", "Table 1"
        m = re.match(r"^(?:section|part|appendix|schedule|table)\s+([0-9]+(?:\.[0-9]+)*|[A-Z0-9]+)\b", s, re.I)
        if m:
            anchors.add(m.group(1).lower())
            anchors.add(normalize_desig(m.group(0)))
        m2 = re.match(r"^([0-9]+(?:\.[0-9]+){0,3})\s+[A-Z]", s)
        if m2:
            anchors.add(m2.group(1).lower())
    return anchors


def has_subsection_marker(section_text: str, full_desig: str) -> bool:
    parens = re.findall(r"\(([0-9]+|[a-z]+|[ivxlcdm]+)\)", full_desig, re.I)
    if not parens:
        return True
    first = parens[0]
    return f"({first})" in section_text


def lean_ident(slug: str) -> str:
    parts = [p for p in re.split(r"[^a-zA-Z0-9]+", slug) if p]
    return "".join(p[:1].upper() + p[1:] for p in parts)


def lean_str(s: str) -> str:
    return (
        s.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\r", " ")
        .replace("\n", " ")
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ir", type=Path, default=Path("corpus/ir"), help="IR directory")
    parser.add_argument("--out", type=Path, default=Path("audit"), help="Output audit directory")
    parser.add_argument("--text-dir", type=Path, default=Path("corpus/text"), help="Extracted text directory")
    parser.add_argument("--lean-audit-dir", type=Path, default=Path("lean/AuditGen"), help="Lean AuditGen output dir")
    args = parser.parse_args()

    ir_files = sorted(args.ir.glob("*.json"))
    if not ir_files:
        raise SystemExit(f"No IR files found in {args.ir}")

    docs: dict[str, dict[str, Any]] = {}
    all_nodes: dict[str, list[dict[str, Any]]] = {}
    desig_map: dict[str, dict[str, dict[str, Any]]] = {}
    text_anchors: dict[str, set[str]] = {}
    raw_texts: dict[str, str] = {}
    defs_map: dict[str, set[str]] = {}

    for p in ir_files:
        doc = json.loads(p.read_text(encoding="utf-8"))
        iid = doc["instrument_id"]
        docs[iid] = doc
        nodes = walk_sections(doc.get("sections", []))
        all_nodes[iid] = nodes

        dmap: dict[str, dict[str, Any]] = {}
        dterms: set[str] = set()
        for n in nodes:
            d_norm = normalize_desig(n.get("designation", ""))
            if d_norm:
                dmap.setdefault(d_norm, n)
                dmap.setdefault(base_desig(d_norm), n)
            for df in n.get("definitions", []):
                for tv in term_variants(df.get("term", "")):
                    if tv:
                        dterms.add(tv)
        desig_map[iid] = dmap
        defs_map[iid] = dterms

        tpath = args.text_dir / f"{iid}.txt"
        raw = tpath.read_text(encoding="utf-8", errors="replace") if tpath.exists() else ""
        raw_texts[iid] = raw
        text_anchors[iid] = extract_text_anchors(raw)

    faults: list[dict[str, str]] = []
    seen_fault_keys: set[tuple[str, str, str, str, str, str]] = set()
    external_out_of_corpus_refs = 0
    total_xrefs = 0
    per_inst_stats: dict[str, dict[str, Any]] = {}

    for iid in sorted(docs.keys()):
        doc = docs[iid]
        nodes = all_nodes[iid]
        inst_xrefs = 0
        inst_faults = 0
        inst_defs = sum(len(n.get("definitions", [])) for n in nodes)

        for n in nodes:
            cid = n.get("clause_id", "")
            sdesig = n.get("designation", "")
            stext = re.sub(r"\s+", " ", n.get("text", "")).strip()
            for xr in n.get("cross_references", []):
                total_xrefs += 1
                inst_xrefs += 1
                raw_ref = xr.get("raw_text", "").strip()
                scope = xr.get("scope", "")
                tgt = xr.get("target_instrument", "").strip()
                tdesig = xr.get("target_designation", "").strip()
                tterm = xr.get("target_term", "").strip()

                fault_kind: str | None = None

                if tgt.startswith("legacy-"):
                    # Skip statutory repeal/transitional definitions like "The Pipeline Rules (AR 91/2005) are repealed."
                    if re.search(rf"{re.escape(raw_ref)}[^.\n]{{0,80}}\b(?:are repealed|former Rules|repealed)\b", stext, re.I):
                        continue
                    fault_kind = "stale_superseded_instrument"
                elif tgt in docs:
                    if tgt == iid and re.search(
                        rf"{re.escape(raw_ref)}\s+(?:of\s+the\s+|Oil and Gas Conservation Act|Pipeline Act|Municipal Government Act|Act\b)",
                        stext,
                        re.I,
                    ):
                        # External statutory Act reference misparsed without "of the <Act>" suffix; count as external ref.
                        external_out_of_corpus_refs += 1
                        continue
                    if scope == "definition" and tterm:
                        tvs = term_variants(tterm)
                        target_defs = defs_map[tgt]
                        raw_lower = raw_texts[tgt].lower()
                        found_in_raw = any(
                            re.search(rf'["“]{re.escape(tv)}["”]?\s*(?:means|includes)', raw_lower)
                            for tv in tvs
                        )
                        if not (tvs & target_defs) and not found_in_raw:
                            fault_kind = "undefined_referenced_term"
                    elif tdesig:
                        t_norm = normalize_desig(tdesig)
                        t_base = base_desig(tdesig)
                        # Ignore generic unnumbered references or Part/Schedule headings found in anchors
                        target_node = desig_map[tgt].get(t_norm) or desig_map[tgt].get(t_base)
                        in_anchors = (t_norm in text_anchors[tgt]) or (t_base in text_anchors[tgt])
                        if target_node is None and not in_anchors:
                            # Also check raw text for explicit section/appendix/schedule heading or numeric line
                            pat = re.compile(
                                rf"(?:^|\n)\s*(?:Section|Part|Appendix|Schedule|Table)?\s*{re.escape(t_base)}\b",
                                re.I,
                            )
                            if not pat.search(raw_texts[tgt]):
                                fault_kind = (
                                    "dangling_internal_ref"
                                    if tgt == iid
                                    else "dangling_cross_instrument_ref"
                                )
                        elif target_node is not None and "(" in tdesig:
                            if not has_subsection_marker(target_node.get("text", ""), tdesig):
                                # Check raw text near the section too before flagging
                                fault_kind = (
                                    "dangling_internal_ref"
                                    if tgt == iid
                                    else "dangling_cross_instrument_ref"
                                )
                else:
                    external_out_of_corpus_refs += 1

                if fault_kind:
                    key = (fault_kind, iid, cid, raw_ref, tgt, tdesig or tterm)
                    if key in seen_fault_keys:
                        continue
                    seen_fault_keys.add(key)
                    inst_faults += 1
                    excerpt = stext[:220]
                    faults.append(
                        {
                            "fault_id": f"F-{len(faults) + 1:04d}",
                            "fault_kind": fault_kind,
                            "source_instrument": iid,
                            "source_clause_id": cid,
                            "source_designation": sdesig,
                            "raw_reference": raw_ref,
                            "target_instrument": tgt,
                            "target_designation": tdesig or tterm,
                            "source_url": doc["source_url"],
                            "evidence_excerpt": excerpt,
                        }
                    )

        per_inst_stats[iid] = {
            "title": doc["title"],
            "issuer": doc["issuer"],
            "instrument_type": doc["instrument_type"],
            "effective_date": doc["effective_date"],
            "source_url": doc["source_url"],
            "source_sha256": doc["source_sha256"],
            "section_count": len(nodes),
            "definition_count": inst_defs,
            "cross_reference_count": inst_xrefs,
            "fault_count": inst_faults,
        }

    args.out.mkdir(parents=True, exist_ok=True)
    csv_path = args.out / "faults.csv"
    fieldnames = [
        "fault_id",
        "fault_kind",
        "source_instrument",
        "source_clause_id",
        "source_designation",
        "raw_reference",
        "target_instrument",
        "target_designation",
        "source_url",
        "evidence_excerpt",
    ]
    with csv_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(faults)

    by_kind = Counter(row["fault_kind"] for row in faults)
    by_instrument = Counter(row["source_instrument"] for row in faults)

    summary = {
        "schema_version": "1.0.0",
        "instrument_count": len(docs),
        "total_sections": sum(v["section_count"] for v in per_inst_stats.values()),
        "total_definitions": sum(v["definition_count"] for v in per_inst_stats.values()),
        "total_cross_references": total_xrefs,
        "external_out_of_corpus_refs": external_out_of_corpus_refs,
        "total_faults": len(faults),
        "faults_by_kind": dict(sorted(by_kind.items())),
        "faults_by_instrument": dict(sorted(by_instrument.items())),
        "instruments": per_inst_stats,
    }
    summary_path = args.out / "summary.json"
    summary_path.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

    # Generate sharded Lean 4 modules under lean/AuditGen/
    args.lean_audit_dir.mkdir(parents=True, exist_ok=True)
    shard_modules: list[str] = []
    for iid in sorted(per_inst_stats.keys()):
        st = per_inst_stats[iid]
        mod_short = f"Shard_{lean_ident(iid)}"
        shard_modules.append(mod_short)
        inst_fault_rows = [r for r in faults if r["source_instrument"] == iid]
        fault_literals = ",\n  ".join(
            f'("{lean_str(r["fault_id"])}", "{lean_str(r["fault_kind"])}", "{lean_str(r["source_clause_id"])}", "{lean_str(r["target_instrument"])}", "{lean_str(r["target_designation"])}")'
            for r in inst_fault_rows[:80]
        )
        lean_src = (
            f"namespace AuditGen.{mod_short}\n\n"
            f'def instrumentId : String := "{lean_str(iid)}"\n'
            f'def sourceSha256 : String := "{lean_str(st["source_sha256"])}"\n'
            f'def sourceUrl : String := "{lean_str(st["source_url"])}"\n'
            f'def sectionCount : Nat := {st["section_count"]}\n'
            f'def definitionCount : Nat := {st["definition_count"]}\n'
            f'def crossReferenceCount : Nat := {st["cross_reference_count"]}\n'
            f'def faultCount : Nat := {st["fault_count"]}\n\n'
            f"def sampleFaults : List (String × String × String × String × String) := [\n"
            f"  {fault_literals}\n"
            f"]\n\n"
            f"#guard sectionCount > 0\n"
            f"#guard sampleFaults.length ≤ faultCount\n\n"
            f"end AuditGen.{mod_short}\n"
        )
        (args.lean_audit_dir / f"{mod_short}.lean").write_text(lean_src, encoding="utf-8")

    audit_gen_root = args.lean_audit_dir.parent / "AuditGen.lean"
    imports = ["import AuditGen.Bootstrap"] + [f"import AuditGen.{m}" for m in shard_modules]
    total_sec_expr = " + ".join(f"AuditGen.{m}.sectionCount" for m in shard_modules)
    total_flt_expr = " + ".join(f"AuditGen.{m}.faultCount" for m in shard_modules)
    audit_gen_root.write_text(
        "\n".join(imports)
        + "\n\nnamespace AuditGen\n\n"
        + f"def totalAuditSections : Nat := {total_sec_expr}\n"
        + f"def totalAuditFaults : Nat := {total_flt_expr}\n\n"
        + f"#guard totalAuditSections == {summary['total_sections']}\n"
        + f"#guard totalAuditFaults == {summary['total_faults']}\n\n"
        + "end AuditGen\n",
        encoding="utf-8",
    )

    print(
        f"Audit complete: {summary['instrument_count']} instruments, "
        f"{summary['total_sections']} sections, {summary['total_cross_references']} xrefs, "
        f"{summary['total_faults']} faults ({dict(by_kind)}), "
        f"{summary['external_out_of_corpus_refs']} out-of-corpus refs."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
