#!/usr/bin/env python3
"""Parse downloaded Alberta Energy HTML/PDF instruments into normalized JSON IR."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

from bs4 import BeautifulSoup

IN_CORPUS_PATTERNS: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r"\bOil and Gas Conservation Act\b|\bOGCA\b", re.I), "ab-ogca-rsa-2000-o-6"),
    (re.compile(r"\bOil and Gas Conservation Rules\b|\bOGCR\b", re.I), "ab-ogcr-ar-151-1971"),
    (re.compile(r"\bPipeline Act\b", re.I), "ab-pipeline-act-rsa-2000-p-15"),
    (re.compile(r"\bPipeline Rules\b(?!\s*\(\s*AR\s*91/2005\s*\))", re.I), "ab-pipeline-rules-ar-125-2023"),
    (re.compile(r"\bDirective\s+0?56\b", re.I), "aer-directive-056"),
    (re.compile(r"\bManual\s+0?12\b", re.I), "aer-manual-012"),
    (re.compile(r"\bDirective\s+0?60\b", re.I), "aer-directive-060"),
    (re.compile(r"\bDirective\s+0?84\b", re.I), "aer-directive-084"),
    (re.compile(r"\bDirective\s+0?88\b", re.I), "aer-directive-088"),
    (re.compile(r"\bManual\s+0?23\b", re.I), "aer-manual-023"),
]

OUT_OF_CORPUS_ACTS: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r"\bEnvironmental Protection and Enhancement Act\b|\bEPEA\b", re.I), "ab-epea"),
    (re.compile(r"\bResponsible Energy Development Act\b|\bREDA\b", re.I), "ab-reda"),
    (re.compile(r"\bPublic Lands Act\b", re.I), "ab-public-lands-act"),
    (re.compile(r"\bWater Act\b", re.I), "ab-water-act"),
    (re.compile(r"\bMines and Minerals Act\b", re.I), "ab-mines-and-minerals-act"),
    (re.compile(r"\bSafety Codes Act\b", re.I), "ab-safety-codes-act"),
    (re.compile(r"\bMunicipal Government Act\b", re.I), "ab-municipal-government-act"),
    (re.compile(r"\bGeothermal Resource Development Act\b", re.I), "ab-geothermal-act"),
    (re.compile(r"\bMineral Resource Development Act\b", re.I), "ab-mineral-resource-act"),
]

LEGACY_PATTERNS: list[tuple[re.Pattern[str], str]] = [
    (
        re.compile(r"\bPipeline Regulation\b|\bPipeline Rules\s*\(\s*AR\s*91/2005\s*\)|\bAR\s*91/2005\b", re.I),
        "legacy-pipeline-regulation-ar-91-2005",
    ),
    (
        re.compile(r"\bInterim Directive\s*(?:\(\s*ID\s*\)\s*)?(\d{2,4}[-–]\d+)|\bID\s+(\d{2,4}[-–]\d+)\b"),
        "legacy-aer-id",
    ),
    (
        re.compile(r"\bInformational Letter\s*(?:\(\s*IL\s*\)\s*)?(\d{2,4}[-–]\d+)|\bIL\s+(\d{2,4}[-–]\d+)\b"),
        "legacy-aer-il",
    ),
    (
        re.compile(r"\bERCB\b|\bEnergy Resources Conservation Board\b"),
        "legacy-regulator-ercb",
    ),
    (
        re.compile(r"\bEUB\b|\bEnergy and Utilities Board\b"),
        "legacy-regulator-eub",
    ),
]


def norm_text(s: str) -> str:
    s = s.replace("\u00a0", " ").replace("\u2011", "-").replace("\u2010", "-")
    s = s.replace("\u2013", "-").replace("\u2014", "-")
    return re.sub(r"\s+", " ", s).strip()


def make_clause_id(designation: str) -> str:
    d = designation.strip()
    if d.lower().startswith("appendix "):
        slug = re.sub(r"[^a-z0-9]+", ".", d[9:].strip().lower()).strip(".")
        return f"app.{slug}"
    if d.lower().startswith("schedule "):
        slug = re.sub(r"[^a-z0-9]+", ".", d[9:].strip().lower()).strip(".")
        return f"sched.{slug}"
    if d.lower().startswith("part "):
        slug = re.sub(r"[^a-z0-9]+", ".", d[5:].strip().lower()).strip(".")
        return f"part.{slug}"
    return f"s.{d}"


def resolve_instrument_phrase(phrase: str, self_id: str) -> str | None:
    p = norm_text(phrase)
    if re.match(r"^(?:the\s+)?Act$", p, re.I):
        if self_id == "ab-ogcr-ar-151-1971":
            return "ab-ogca-rsa-2000-o-6"
        if self_id == "ab-pipeline-rules-ar-125-2023":
            return "ab-pipeline-act-rsa-2000-p-15"
        if self_id in ("ab-ogca-rsa-2000-o-6", "ab-pipeline-act-rsa-2000-p-15"):
            return self_id
        return None
    if re.match(r"^(?:these|the)\s+Rules$", p, re.I):
        if self_id in ("ab-ogcr-ar-151-1971", "ab-pipeline-rules-ar-125-2023"):
            return self_id
        return None
    for rx, slug in IN_CORPUS_PATTERNS:
        if rx.search(p):
            return slug
    m_dir = re.search(r"\bDirective\s+0?(\d{1,3})\b", p, re.I)
    if m_dir:
        num = int(m_dir.group(1))
        return f"aer-directive-{num:03d}"
    m_man = re.search(r"\bManual\s+0?(\d{1,3})\b", p, re.I)
    if m_man:
        num = int(m_man.group(1))
        return f"aer-manual-{num:03d}"
    for rx, slug in OUT_OF_CORPUS_ACTS:
        if rx.search(p):
            return slug
    return None


def extract_inline_definitions(text: str) -> list[dict[str, str]]:
    defs: list[dict[str, str]] = []
    seen: set[str] = set()
    # Pattern: “term” (or “alias”) means ...
    rx = re.compile(
        r'[“"]([^"”\n]{2,80})[”"]\s*(?:or\s+[“"]([^"”\n]{2,60})[”"]\s*)?means\s+([^\n;]{5,600})',
        re.I,
    )
    for m in rx.finditer(text):
        t1 = norm_text(m.group(1)).lower()
        t2 = norm_text(m.group(2)).lower() if m.group(2) else None
        defn = norm_text(m.group(3)).rstrip(".;")
        for term in (t1, t2):
            if term and term not in seen and "repealed" not in term:
                seen.add(term)
                defs.append({"term": term, "definition_text": defn})
    return defs


def extract_glossary_definitions(lines: list[str]) -> list[dict[str, str]]:
    defs: list[dict[str, str]] = []
    seen: set[str] = set()
    cur_term: list[str] = []
    cur_def: list[str] = []
    def_col = 18

    def flush() -> None:
        nonlocal cur_term, cur_def
        if cur_term and cur_def:
            term = norm_text(" ".join(cur_term)).rstrip(":").lower()
            defn = norm_text(" ".join(cur_def))
            if term and defn and len(term) <= 90 and term not in seen:
                seen.add(term)
                defs.append({"term": term, "definition_text": defn})
        cur_term = []
        cur_def = []

    for raw in lines:
        s = raw.rstrip()
        if not s.strip():
            continue
        stripped = s.lstrip(" ")
        indent = len(s) - len(stripped)
        if re.match(
            r"^(?:\d+\s+)?(?:Directive|Manual)\s+\d{3}\b|^Alberta Energy Regulator$|^Security Classification:|^Appendix\s+\d+",
            stripped,
        ):
            continue
        m = re.match(r"^(\s{0,8})(\S.*?\S|\S)\s{3,}(\S.*)$", s)
        if m and (len(m.group(1)) + len(m.group(2)) + 3) >= 16:
            left = norm_text(m.group(2))
            right = norm_text(m.group(3))
            if "=" in left or len(left) > 45:
                if cur_def:
                    cur_def.append(norm_text(s))
                continue
            # If right-hand column starts lowercase and we have an open definition,
            # this is a wrapped term continuation + wrapped definition line.
            if cur_def and re.match(r"^[a-z(]", right) and not re.match(r"^(?:see|refer)\b", right, re.I):
                cur_term.append(left)
                cur_def.append(right)
                continue
            flush()
            cur_term = [left]
            cur_def = [right]
            def_col = len(s) - len(m.group(3))
        elif indent >= max(14, def_col - 4) and cur_def:
            cur_def.append(norm_text(stripped))
        elif indent <= 8 and cur_term and not cur_def:
            cur_term.append(norm_text(stripped))
        elif indent <= 8 and cur_def and len(stripped) < 40 and not stripped.endswith("."):
            cur_term.append(norm_text(stripped))
        else:
            if cur_def:
                cur_def.append(norm_text(stripped))

    flush()
    return defs


def normalize_designation_target(raw_des: str) -> str:
    s = norm_text(raw_des)
    m = re.match(r"^(appendix|schedule|part)\s+(.+)$", s, re.I)
    if m:
        return f"{m.group(1).capitalize()} {m.group(2).strip()}"
    s = re.sub(r"^(?:section|sections|s\.|ss\.|subsection)\s+", "", s, flags=re.I).strip()
    return s


def extract_cross_references(text: str, self_id: str) -> list[dict[str, Any]]:
    t = norm_text(text)
    refs: list[dict[str, Any]] = []
    seen_keys: set[tuple[str, str, str, str]] = set()
    masked_spans: list[tuple[int, int]] = []

    def add_ref(
        raw_text: str,
        scope: str,
        target_instrument: str,
        target_designation: str,
        span: tuple[int, int] | None = None,
        target_term: str | None = None,
    ) -> None:
        key = (scope, target_instrument, target_designation, target_term or "")
        if key in seen_keys:
            return
        seen_keys.add(key)
        item: dict[str, Any] = {
            "raw_text": raw_text[:200],
            "scope": scope,
            "target_instrument": target_instrument,
            "target_designation": target_designation,
        }
        if target_term:
            item["target_term"] = target_term
        refs.append(item)
        if span is not None:
            masked_spans.append(span)

    def is_masked(start: int, end: int) -> bool:
        for ms, me in masked_spans:
            if not (end <= ms or start >= me):
                return True
        return False

    # 1. Explicit term definition references: "term" as defined in <Instrument>
    rx_term_def = re.compile(
        r'[“"]([^"”\n]{2,60})[”"]\s*(?:\(\s*)?as\s+defined\s+in\s+'
        r'((?:the\s+)?(?:Oil and Gas Conservation (?:Act|Rules)|Pipeline (?:Act|Rules)|'
        r'Directive\s+0?\d{1,3}|Manual\s+0?\d{1,3}|Act|these Rules))',
        re.I,
    )
    for m in rx_term_def.finditer(t):
        inst = resolve_instrument_phrase(m.group(2), self_id)
        if inst:
            add_ref(
                m.group(0),
                "definition",
                inst,
                "",
                m.span(),
                target_term=m.group(1).strip().lower(),
            )

    # 2. Legacy / superseded instrument citations
    for rx, base_slug in LEGACY_PATTERNS:
        for m in rx.finditer(t):
            slug = base_slug
            if base_slug in ("legacy-aer-id", "legacy-aer-il"):
                code = (m.group(1) or m.group(2) or "").strip()
                slug = f"{base_slug}-{code}"
            add_ref(m.group(0), "external", slug, "", m.span())

    # 3. Cross-instrument refs: "<des> of [the] <Instrument>"
    inst_union = (
        r"(?:the\s+)?(?:"
        r"Oil and Gas Conservation (?:Act|Rules)|OGCA|OGCR|"
        r"Pipeline (?:Act|Rules)|"
        r"Directive\s+0?\d{1,3}|Manual\s+0?\d{1,3}|"
        r"Environmental Protection and Enhancement Act|EPEA|"
        r"Responsible Energy Development Act|REDA|"
        r"Public Lands Act|Water Act|Mines and Minerals Act|Safety Codes Act|Municipal Government Act|"
        r"Act|these Rules"
        r")"
    )
    des_pat = r"(?:section|sections|s\.|ss\.|subsection|appendix|schedule|part)\s+([0-9]+(?:\.[0-9]+)*(?:\([0-9a-zA-Z]+\))*|[A-Za-z0-9]+)"

    rx_des_of_inst = re.compile(
        rf"(?P<def>defined\s+in\s+|meaning\s+assigned\s+to\s+[^.]{{0,40}}in\s+)?(?P<des>{des_pat})\s+of\s+(?P<inst>{inst_union})\b",
        re.I,
    )
    for m in rx_des_of_inst.finditer(t):
        if is_masked(*m.span()):
            continue
        inst = resolve_instrument_phrase(m.group("inst"), self_id)
        if not inst:
            continue
        des_val = normalize_designation_target(m.group("des"))
        scope = "definition" if m.group("def") else ("internal" if inst == self_id else "external")
        add_ref(m.group(0), scope, inst, des_val, m.span())

    # 4. Cross-instrument refs: "<Instrument>, <des>"
    rx_inst_comma_des = re.compile(
        rf"(?P<def>defined\s+in\s+)?(?P<inst>{inst_union})\s*,?\s+(?P<des>(?:section|sections|s\.|appendix|schedule|part)\s+[0-9]+(?:\.[0-9]+)*(?:\([0-9a-zA-Z]+\))*)",
        re.I,
    )
    for m in rx_inst_comma_des.finditer(t):
        if is_masked(*m.span()):
            continue
        inst = resolve_instrument_phrase(m.group("inst"), self_id)
        if not inst:
            continue
        des_val = normalize_designation_target(m.group("des"))
        scope = "definition" if m.group("def") else ("internal" if inst == self_id else "external")
        add_ref(m.group(0), scope, inst, des_val, m.span())

    # 5. Whole-instrument external mentions (not already masked)
    rx_whole_inst = re.compile(
        r"\b(?:"
        r"Oil and Gas Conservation (?:Act|Rules)|OGCA|OGCR|"
        r"Pipeline (?:Act|Rules)|"
        r"Directive\s+0?\d{1,3}|Manual\s+0?\d{1,3}|"
        r"Environmental Protection and Enhancement Act|EPEA|"
        r"Responsible Energy Development Act|REDA|"
        r"Public Lands Act|Water Act|Mines and Minerals Act|Safety Codes Act"
        r")\b",
        re.I,
    )
    for m in rx_whole_inst.finditer(t):
        if is_masked(*m.span()):
            continue
        inst = resolve_instrument_phrase(m.group(0), self_id)
        if not inst or inst == self_id:
            continue
        add_ref(m.group(0), "external", inst, "", m.span())

    # 6. Internal references (section X, Appendix X, Schedule X, Part X) in unmasked text
    rx_internal = re.compile(
        r"\b(?P<kind>section|s\.|appendix|schedule|part)\s+(?P<num>\d+(?:\.\d+)*(?:[A-Z])?(?:\([0-9a-zA-Z]+\))*)\b",
        re.I,
    )
    for m in rx_internal.finditer(t):
        if is_masked(*m.span()):
            continue
        after = t[m.end() : m.end() + 45]
        if re.match(r"^\s+of\s+(?:the\s+)?[A-Z]", after) or re.match(r"^\s+of\s+(?:ID|IL)\b", after):
            continue
        kind = m.group("kind").lower()
        num = m.group("num")
        if kind in ("appendix", "schedule", "part"):
            des_val = f"{kind.capitalize()} {num}"
        else:
            des_val = num
        add_ref(m.group(0), "internal", self_id, des_val, m.span())

    return refs


def parse_html_instrument(meta: dict[str, Any], raw_path: Path) -> list[dict[str, Any]]:
    iid = meta["instrument_id"]
    soup = BeautifulSoup(raw_path.read_text(encoding="utf-8", errors="replace"), "lxml")

    sections: list[dict[str, Any]] = []
    current: dict[str, Any] | None = None
    pending_heading: str = ""
    current_part: str = ""

    body = soup.body or soup
    for el in body.find_all(["p", "table"], recursive=True):
        if el.name == "p" and el.find_parent("table") is not None:
            continue
        if el.name == "table":
            if current is not None:
                tbl_txt = norm_text(el.get_text(" "))
                if tbl_txt:
                    current["_lines"].append(tbl_txt)
            continue

        cls = set(el.get("class", []))
        if any(c.startswith("TOC") for c in cls) or cls & {
            "TOCTitle", "Title", "Title0", "Chapter", "Consolidate", "Regnumber", "Actname", "Enacting"
        }:
            continue

        txt = norm_text(el.get_text(" "))
        if not txt:
            continue

        if cls & {"PartTitle"}:
            current_part = txt
            # Record Part as a section node only if repealed, or keep Part designation in a lightweight node?
            # Actually let's record Part nodes as top-level or track them? Wait: if we emit Part nodes,
            # let's check if Part references resolve cleanly. Emitting Part X as a structural node OR keeping
            # flat sections: let's emit Part X only as structural marker? No, if Part 12 is referenced, having
            # Part 12 as a section node or mapping Parts in run_audit works. Let's emit PartTitle as section
            # ONLY if repealed, and otherwise record current_part on each section or emit Part nodes?
            # Wait: keeping sections clean as statutory sections (1, 2, ..., Schedule 1) is much cleaner;
            # let's check Part refs in run_audit separately or add Part headings into text!
            continue

        if cls & {"Sidenote", "Sidenote2", "SidenoteXSB", "Heading"}:
            m_sched = re.match(r"^(Schedule\s+\d+[A-Za-z]?)\b(.*)$", txt, re.I)
            if m_sched:
                des = m_sched.group(1)
                rest = norm_text(m_sched.group(2).lstrip(": "))
                current = {
                    "clause_id": make_clause_id(des),
                    "designation": des,
                    "heading": rest or des,
                    "_lines": [txt],
                }
                sections.append(current)
                pending_heading = ""
                continue
            pending_heading = txt
            continue

        m_sched2 = re.match(r"^(Schedules?\s+\d+[A-Za-z]?(?:\s+and\s+\d+[A-Za-z]?)?)\b[:\s]*(.*)$", txt, re.I)
        if m_sched2 and (cls & {"Section", "SectionXSB", "Subsection"}):
            des = m_sched2.group(1)
            current = {
                "clause_id": make_clause_id(des),
                "designation": des,
                "heading": pending_heading or des,
                "_lines": [txt],
            }
            sections.append(current)
            pending_heading = ""
            continue

        if not (cls & {"Clause", "Subclause", "Paragraph", "Citation", "Amendingtext", "andoror"}):
            if iid == "ab-ogcr-ar-151-1971":
                m_sec = re.match(r"^(\d+\.\d{2,})(?:\s*\(\d|\s|$)", txt)
            else:
                m_sec = re.match(
                    r"^(\d+(?:\.\d+)*)(?:\s*\(\d|\s+(?:[A-Z]|Repealed|and\s+\d+\s+Repealed|to\s+\d+\s+Repealed)|$)",
                    txt,
                )
            if m_sec and (cls & {"Section", "SectionXSB", "Subsection", "SectionNumber", "SectionNumbernew"}):
                des = m_sec.group(1)
                if iid != "ab-ogcr-ar-151-1971" and int(des.split(".")[0]) > 250:
                    pass
                else:
                    m_rng_to = re.match(r"^(\d+)\s+to\s+(\d+)\s+Repealed\b", txt, re.I)
                    m_rng_and = re.match(r"^(\d+)\s+and\s+(\d+)\s+Repealed\b", txt, re.I)
                    if m_rng_to:
                        start_n, end_n = int(m_rng_to.group(1)), int(m_rng_to.group(2))
                        for n in range(start_n, end_n + 1):
                            sec = {
                                "clause_id": make_clause_id(str(n)),
                                "designation": str(n),
                                "heading": pending_heading or "Repealed",
                                "_lines": [txt],
                            }
                            sections.append(sec)
                            current = sec
                        pending_heading = ""
                        continue
                    if m_rng_and:
                        for n in (m_rng_and.group(1), m_rng_and.group(2)):
                            sec = {
                                "clause_id": make_clause_id(n),
                                "designation": n,
                                "heading": pending_heading or "Repealed",
                                "_lines": [txt],
                            }
                            sections.append(sec)
                            current = sec
                        pending_heading = ""
                        continue
                    if current is None or current["designation"] != des:
                        current = {
                            "clause_id": make_clause_id(des),
                            "designation": des,
                            "heading": pending_heading or current_part,
                            "_lines": [txt],
                        }
                        sections.append(current)
                        pending_heading = ""
                        continue

        if current is not None:
            current["_lines"].append(txt)

    out: list[dict[str, Any]] = []
    for sec in sections:
        full_text = "\n".join(sec.pop("_lines"))
        defs = extract_inline_definitions(full_text)
        refs = extract_cross_references(full_text, iid)
        node: dict[str, Any] = {
            "clause_id": sec["clause_id"],
            "designation": sec["designation"],
            "text": full_text,
            "definitions": defs,
            "cross_references": refs,
        }
        if sec.get("heading"):
            node["heading"] = sec["heading"]
        out.append(node)
    return out


PAGE_HDR_RX = re.compile(
    r"^\s*(?:\d+\s+)?(?:Directive|Manual)\s+\d{3}\s*:.*$"
    r"|^\s*Alberta Energy Regulator\s*$"
    r"|^\s*Security Classification:\s*Protected A\s*$"
    r"|^\s*\d{1,3}\s*$"
)


def parse_pdf_instrument(meta: dict[str, Any], text_path: Path) -> list[dict[str, Any]]:
    iid = meta["instrument_id"]
    raw_lines = text_path.read_text(encoding="utf-8", errors="replace").splitlines()

    body_start = 0
    for i, l in enumerate(raw_lines):
        s = l.strip()
        if re.match(r"^1\s+Introduction\s*$", s) and "...." not in l:
            body_start = i
            break

    flat_sections: list[dict[str, Any]] = []
    current: dict[str, Any] | None = None

    for i in range(body_start, len(raw_lines)):
        raw = raw_lines[i].replace("\x0c", "")
        s = raw.strip()
        if not s:
            continue
        if PAGE_HDR_RX.match(s):
            continue

        m_app = re.match(r"^(Appendix\s+\d+[A-Za-z]?)\s{2,}(.+)$", s)
        if m_app:
            des = norm_text(m_app.group(1))
            heading = norm_text(m_app.group(2))
            if not heading.endswith(".") and "...." not in heading:
                current = {
                    "clause_id": make_clause_id(des),
                    "designation": des,
                    "heading": heading,
                    "_raw_lines": [],
                    "_lines": [f"{des} {heading}"],
                    "is_appendix": True,
                }
                flat_sections.append(current)
                continue

        m_num = re.match(r"^(\d+(?:\.\d+){0,3})(\s+)(.+)$", s)
        if m_num:
            des, spaces, title = m_num.group(1), m_num.group(2), norm_text(m_num.group(3))
            top_num = int(des.split(".")[0])
            is_valid_top = 1 <= top_num <= 25
            has_multi_space = len(spaces) >= 2
            has_dot = "." in des
            starts_upper = bool(re.match(r"^[A-Z]", title))
            not_month = not re.match(
                r"^(?:January|February|March|April|May|June|July|August|September|October|November|December)\b",
                title,
            )
            not_sentence = not title.endswith(".") and not title.endswith(",")
            not_hdr = not re.match(r"^(?:Directive|Manual)\s+\d{3}\s*:", title)
            reasonable_len = 3 <= len(title) <= 115
            not_table_row = not re.search(r"\s{4,}(?:Yes|No|N/A|Required|Optional)\b", m_num.group(3))
            if (
                is_valid_top
                and (has_multi_space or has_dot)
                and starts_upper
                and not_month
                and not_sentence
                and not_hdr
                and reasonable_len
                and not_table_row
            ):
                in_appendix = current is not None and current.get("is_appendix", False)
                if not (in_appendix and not has_dot):
                    existing_des = {x["designation"] for x in flat_sections}
                    if des not in existing_des:
                        current = {
                            "clause_id": make_clause_id(des),
                            "designation": des,
                            "heading": title,
                            "_raw_lines": [],
                            "_lines": [f"{des} {title}"],
                            "is_appendix": False,
                        }
                        flat_sections.append(current)
                        continue

        if current is not None:
            current["_raw_lines"].append(raw)
            current["_lines"].append(norm_text(s))

    nodes_by_des: dict[str, dict[str, Any]] = {}
    roots: list[dict[str, Any]] = []

    for sec in flat_sections:
        raw_sec_lines = sec.pop("_raw_lines")
        full_text = "\n".join(sec.pop("_lines"))
        is_app = sec.pop("is_appendix")
        heading_l = sec["heading"].lower()

        defs: list[dict[str, str]] = []
        if is_app and ("glossary" in heading_l or "definition" in heading_l):
            defs = extract_glossary_definitions(raw_sec_lines)
        if not defs:
            defs = extract_inline_definitions(full_text)

        refs = extract_cross_references(full_text, iid)
        node: dict[str, Any] = {
            "clause_id": sec["clause_id"],
            "designation": sec["designation"],
            "heading": sec["heading"],
            "text": full_text,
            "definitions": defs,
            "cross_references": refs,
        }
        nodes_by_des[sec["designation"]] = node

        placed = False
        if "." in sec["designation"]:
            parent_des = sec["designation"].rsplit(".", 1)[0]
            if parent_des in nodes_by_des:
                nodes_by_des[parent_des].setdefault("children", []).append(node)
                placed = True
        if not placed:
            roots.append(node)

    return roots


def parse_all(corpus_dir: Path, out_dir: Path) -> None:
    manifest = json.loads((corpus_dir / "manifest.json").read_text(encoding="utf-8"))
    out_dir.mkdir(parents=True, exist_ok=True)

    for entry in manifest["instruments"]:
        iid = entry["instrument_id"]
        fmt = entry["format"]
        if fmt == "html":
            sections = parse_html_instrument(entry, Path(entry["raw_path"]))
        else:
            sections = parse_pdf_instrument(entry, Path(entry["text_path"]))

        ir_doc = {
            "instrument_id": iid,
            "title": entry["title"],
            "issuer": entry["issuer"],
            "instrument_type": entry["instrument_type"],
            "effective_date": entry["effective_date"],
            "source_url": entry["source_url"],
            "source_sha256": entry["source_sha256"],
            "enabling_authority": entry["enabling_authority"],
            "sections": sections,
        }
        out_path = out_dir / f"{iid}.json"
        out_path.write_text(json.dumps(ir_doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

        def count_tree(secs: list[dict[str, Any]]) -> tuple[int, int, int]:
            sc, dc, rc = 0, 0, 0
            for s in secs:
                sc += 1
                dc += len(s.get("definitions", []))
                rc += len(s.get("cross_references", []))
                cs, cd, cr = count_tree(s.get("children", []))
                sc += cs
                dc += cd
                rc += cr
            return sc, dc, rc

        total_s, total_d, total_r = count_tree(sections)
        print(
            f"Parsed {iid}: top_sections={len(sections)} total_sections={total_s} defs={total_d} xrefs={total_r}"
        )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--corpus", type=Path, default=Path("corpus"), help="Corpus root")
    parser.add_argument("--out", type=Path, default=Path("corpus/ir"), help="Output IR directory")
    args = parser.parse_args()
    parse_all(args.corpus, args.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
