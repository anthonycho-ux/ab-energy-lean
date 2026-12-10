#!/usr/bin/env python3
"""Generate 7-slide 1080x1350 pt LinkedIn PDF carousel from verified Lean 4 theorems and Big-5 audit JSON."""

from __future__ import annotations

import csv
import json
from pathlib import Path
from reportlab.lib.colors import HexColor
from reportlab.pdfgen import canvas


W, H = 1080, 1350
BG = HexColor("#FFFFFF")
SURFACE = HexColor("#F8FAFC")
BORDER = HexColor("#D4D4D8")
INK = HexColor("#111827")
MUTED = HexColor("#4B5563")
NAVY = HexColor("#1E3A8A")
RED = HexColor("#991B1B")
GREEN = HexColor("#166534")
AMBER = HexColor("#92400E")


def draw_frame(c: canvas.Canvas, slide_num: int, kicker: str, title: str) -> float:
    c.setFillColor(BG)
    c.rect(0, 0, W, H, fill=1, stroke=0)

    c.setStrokeColor(BORDER)
    c.setLineWidth(2)
    c.rect(48, 48, W - 96, H - 96, fill=0, stroke=1)

    c.setFillColor(NAVY)
    c.setFont("Helvetica-Bold", 20)
    c.drawString(84, H - 104, kicker)

    c.setFillColor(MUTED)
    c.setFont("Helvetica", 20)
    c.drawRightString(W - 84, H - 104, f"{slide_num} / 7")

    c.setFillColor(INK)
    c.setFont("Helvetica-Bold", 42)
    y = H - 175
    for line in wrap_text(title, 34):
        c.drawString(84, y, line)
        y -= 52

    c.setStrokeColor(BORDER)
    c.line(84, y + 14, W - 84, y + 14)

    c.setFillColor(MUTED)
    c.setFont("Helvetica", 18)
    c.drawString(84, 78, "ab-energy-lean · Lean 4.36.0 Formal Kernel · Alberta Upstream Rules-as-Code")
    return y - 28


def wrap_text(text: str, max_chars: int) -> list[str]:
    words = text.split()
    lines: list[str] = []
    cur: list[str] = []
    for w in words:
        if sum(len(x) for x in cur) + len(cur) + len(w) > max_chars:
            lines.append(" ".join(cur))
            cur = [w]
        else:
            cur.append(w)
    if cur:
        lines.append(" ".join(cur))
    return lines


def draw_box(c: canvas.Canvas, x: float, y: float, w: float, h: float, title: str, lines: list[str], accent=NAVY):
    c.setFillColor(SURFACE)
    c.setStrokeColor(BORDER)
    c.setLineWidth(1.5)
    c.rect(x, y - h, w, h, fill=1, stroke=1)
    c.setFillColor(accent)
    c.setFont("Helvetica-Bold", 24)
    c.drawString(x + 24, y - 38, title)
    c.setFillColor(INK)
    c.setFont("Helvetica", 21)
    cy = y - 76
    for raw in lines:
        for wl in wrap_text(raw, int((w - 48) / 10.5)):
            c.drawString(x + 24, cy, wl)
            cy -= 30


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    summary = json.loads((root / "audit" / "summary.json").read_text(encoding="utf-8"))
    with (root / "audit" / "faults.csv").open(encoding="utf-8") as f:
        faults = list(csv.DictReader(f))

    by_kind = summary["faults_by_kind"]
    out_pdf = root / "launch" / "linkedin-carousel.pdf"
    c = canvas.Canvas(str(out_pdf), pagesize=(W, H))

    # Slide 1: Cover
    y = draw_frame(c, 1, "ALBERTA ENERGY RULES-AS-CODE", "We Compiled Alberta's Upstream Oil & Gas Rules in Lean 4")
    draw_box(
        c, 84, y, W - 168, 300,
        "What We Built & Proved (Zero sorry, Zero Unverified Citations)",
        [
            f"1. Big-5 Structural Audit: {summary['instrument_count']} official statutes, rules, directives, and manuals ({summary['total_sections']} sections, {summary['total_cross_references']} cross-references).",
            f"2. Verified Reference Audit: {summary['total_faults']} structural & stale-citation faults traced to King's Printer & AER URLs.",
            "3. Executable Directive 060 (Mar 2026) + Directive 084 + Federal CEPA SOR/2025-280 Pre-Flight Kernel."
        ],
    )
    draw_box(
        c, 84, y - 340, W - 168, 280,
        "Mutual Value for Regulator & Operator",
        [
            "For AER: exact line-level map of dangling internal pointers and decades-old Interim Directive references.",
            "For Operators: deterministic 2026 / 2028 / 2030 flaring, venting, and Petrinex vs. OneStop route checks."
        ],
        accent=GREEN,
    )
    c.showPage()

    # Slide 2: Big-5 Audit Numbers
    y = draw_frame(c, 2, "LAYER 1 · BIG-5 STRUCTURAL AUDIT", "What Happens When You Type-Check 1,393 Sections")
    draw_box(
        c, 84, y, W - 168, 330,
        "Verified Cross-Reference Findings (audit/faults.csv)",
        [
            f"Dangling internal section/appendix pointers: {by_kind.get('dangling_internal_ref', 0)}",
            f"Stale superseded instruments (ID 91-03, ID 2001-03, IL 93-09): {by_kind.get('stale_superseded_instrument', 0)}",
            f"Dangling cross-instrument pointers: {by_kind.get('dangling_cross_instrument_ref', 0)}",
            f"Active external directives kept separate (no false positives): {summary['external_out_of_corpus_refs']}"
        ],
        accent=RED,
    )
    sample_lines = [
        f"{r['fault_id']} · {r['source_instrument']} ({r['source_clause_id']}): cites {r['raw_reference']}"
        for r in faults[:4]
    ]
    draw_box(c, 84, y - 360, W - 168, 310, "Real Examples Traced to Source PDFs", sample_lines)
    c.showPage()

    # Slide 3: Peace River D084 Override
    y = draw_frame(c, 3, "LAYER 2 · REGIONAL OVERRIDE", "Why General Alberta Compliance Still Fails in Peace River")
    draw_box(
        c, 84, y, W - 168, 290,
        "Theorem: AbEnergy.Theorems.peace_river_strictly_stricter_than_general",
        [
            "In General Alberta (pre-2030), routine sweet venting <= 500 m3/day (15,000 m3/month OVG cap) satisfies Directive 060 s. 8.1.",
            "Move the exact same battery to Peace River: Directive 084 s. 2.1 & s. 3.1 prohibit routine venting outright and require OneStop monthly reporting."
        ],
        accent=AMBER,
    )
    draw_box(
        c, 84, y - 320, W - 168, 280,
        "Typed Units Prevent Silent Unit Bugs",
        [
            "Lean 4 enforces M3PerDay (milli-m3/day), MolPerKmol (H2S >= 10 mol/kmol sour threshold), and EffectiveDate comparisons.",
            "Subjective clauses (> 900 m3/day conservation economics & 500m notice) require explicit HumanAttestation rather than fake proofs."
        ],
    )
    c.showPage()

    # Slide 4: 2028 & 2030 Equivalency Gap
    y = draw_frame(c, 4, "LAYER 2 · FEDERAL EQUIVALENCY GAP", "AER Directive 060 Passes. Federal CEPA SOR/2025-280 Fails.")
    draw_box(
        c, 84, y, W - 168, 320,
        "Two Formal Conflict Theorems Proven in Lean 4",
        [
            "1. AbEnergy.Theorems.federal_2028_new_facility_equivalency_conflict: Facilities built >= 2028-01-01 routinely venting <= 500 m3/d pass D060 s. 8.1 yet fail CEPA SOR/2025-280 s. 26.",
            "2. AbEnergy.Theorems.federal_2030_legacy_venting_equivalency_conflict: Legacy pre-2030 wells venting <= 500 m3/d fail CEPA SOR/2025-280 s. 30 on 2030-01-01."
        ],
        accent=RED,
    )
    draw_box(
        c, 84, y - 350, W - 168, 260,
        "Why Operators Care Before 2028",
        [
            "Alberta's equivalency negotiations hinge on matching federal zero-routine-venting outcomes.",
            "Dual-evaluating both rulebooks surfaces compliance stranded-asset risk years ahead of capital spend."
        ],
    )
    c.showPage()

    # Slide 5: Jan 1, 2030 Phase-In Gates
    y = draw_frame(c, 5, "LAYER 2 · MARCH 2026 EDITION", "Preparing for Directive 060's Jan 1, 2030 Phase-In")
    draw_box(
        c, 84, y, W - 168, 330,
        "AER Bulletin 2026-12 / MO 10/2026 Rules Formalized",
        [
            "Automatic or continuous flare ignition mandatory for flares installed/relocated >= 2030-01-01 (d060_2030_manual_ignition_rejected).",
            "Glycol dehydrator methane controls required for new/relocated 2030 units (plus federal all-vintage mandate).",
            "Biweekly fugitive screening on active flares unless continuously lit + monthly unlit flare gas reporting."
        ],
    )
    draw_box(
        c, 84, y - 360, W - 168, 230,
        "Petrinex vs. OneStop Route Resolver",
        [
            "Theorem reporting_routes_nonempty proves deterministic routing across Petrinex (D007/D060 monthly) and OneStop (D060 annual, D084 monthly, D039 dehydrator)."
        ],
        accent=GREEN,
    )
    c.showPage()

    # Slide 6: Zero-Install Pre-Flight UI
    y = draw_frame(c, 6, "LAYER 3 · VERIFIED TOOLING", "Zero-Install Pre-Flight Checker + Proof Trace Drawer")
    draw_box(
        c, 84, y, W - 168, 330,
        "100% Parity Against Compiled Lean 4 CLI",
        [
            "4 inputs: Asset & Vintage, Region, Operating Specs, Target Compliance Date (2026 / 2028 / 2030).",
            "Tested bit-for-bit against all 16 ab-energy-cli Lean verdicts and validated against schema/verdict.schema.json.",
            "Click 'Inspect Lean Proof Trace' to inspect exact theorem names and official regulator PDF links."
        ],
    )
    draw_box(
        c, 84, y - 360, W - 168, 230,
        "End-to-End Verification Gate",
        [
            "lake build + lake test (13 kernel checks) + 10 sharded AuditGen modules + Playwright Chromium E2E + cross-family critic audit."
        ],
        accent=NAVY,
    )
    c.showPage()

    # Slide 7: Next Steps
    y = draw_frame(c, 7, "OPEN COLLABORATION", "Inspect the Audit, Run Your Assets, & Verify Every Line")
    draw_box(
        c, 84, y, W - 168, 340,
        "Constructive Regulatory & Industry Path",
        [
            "1. Every fault row in audit/faults.csv includes the exact source URL, SHA-256 digest, clause ID, and verbatim text excerpt.",
            "2. Every Pre-Flight verdict maps directly to a Lean 4 theorem with zero sorry and zero ungrounded axioms.",
            "3. Links to the interactive Pre-Flight Checker and Big-5 Audit Browser are in the first comment."
        ],
        accent=GREEN,
    )
    c.showPage()

    c.save()
    print(f"Generated {out_pdf} (7 slides)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
