#!/usr/bin/env python3
"""Download official Alberta Energy regulatory instruments and extract text."""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import re
import subprocess
from pathlib import Path
from typing import Any

import requests
from bs4 import BeautifulSoup

USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) "
    "Chrome/124.0.0.0 Safari/537.36"
)

INSTRUMENTS: list[dict[str, Any]] = [
    {
        "instrument_id": "ab-ogca-rsa-2000-o-6",
        "title": "Oil and Gas Conservation Act, RSA 2000, c O-6",
        "issuer": "AB_KINGS_PRINTER",
        "instrument_type": "act",
        "format": "html",
        "source_url": "https://kings-printer.alberta.ca/1266.cfm?page=O06.cfm&leg_type=Acts&isbncln=9780779862719&display=html",
        "enabling_authority": "Province of Alberta",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "ab-ogcr-ar-151-1971",
        "title": "Oil and Gas Conservation Rules, AR 151/1971",
        "issuer": "AB_KINGS_PRINTER",
        "instrument_type": "regulation",
        "format": "html",
        "source_url": "https://kings-printer.alberta.ca/1266.cfm?page=1971_151.cfm&leg_type=Regs&isbncln=9780779865482&display=html",
        "enabling_authority": "Oil and Gas Conservation Act, RSA 2000, c O-6",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "ab-pipeline-act-rsa-2000-p-15",
        "title": "Pipeline Act, RSA 2000, c P-15",
        "issuer": "AB_KINGS_PRINTER",
        "instrument_type": "act",
        "format": "html",
        "source_url": "https://kings-printer.alberta.ca/1266.cfm?page=P15.cfm&leg_type=Acts&isbncln=9780779862733&display=html",
        "enabling_authority": "Province of Alberta",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "ab-pipeline-rules-ar-125-2023",
        "title": "Pipeline Rules, AR 125/2023",
        "issuer": "AB_KINGS_PRINTER",
        "instrument_type": "regulation",
        "format": "html",
        "source_url": "https://kings-printer.alberta.ca/1266.cfm?page=2023_125.cfm&leg_type=Regs&isbncln=9780779865406&display=html",
        "enabling_authority": "Pipeline Act, RSA 2000, c P-15",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "aer-directive-056",
        "title": "AER Directive 056: Energy Development Applications and Schedules",
        "issuer": "AER",
        "instrument_type": "directive",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/directives/directive-056.pdf",
        "enabling_authority": "Oil and Gas Conservation Act, RSA 2000, c O-6; Pipeline Act, RSA 2000, c P-15",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "aer-manual-012",
        "title": "AER Manual 012: Energy Development Applications: Procedures and Schedules",
        "issuer": "AER",
        "instrument_type": "manual",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/manuals/Manual012.pdf",
        "enabling_authority": "AER Directive 056",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "aer-directive-060",
        "title": "AER Directive 060: Upstream Petroleum Industry Flaring, Incinerating, and Venting",
        "issuer": "AER",
        "instrument_type": "directive",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/directives/Directive060.pdf",
        "enabling_authority": "Oil and Gas Conservation Act, RSA 2000, c O-6",
        "default_effective_date": "2026-03-16",
    },
    {
        "instrument_id": "aer-directive-084",
        "title": "AER Directive 084: Requirements for Hydrocarbon Emission Controls and Gas Conservation in the Peace River Area",
        "issuer": "AER",
        "instrument_type": "directive",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/directives/Directive084.pdf",
        "enabling_authority": "Oil and Gas Conservation Act, RSA 2000, c O-6",
        "default_effective_date": "2026-01-01",
    },
    {
        "instrument_id": "aer-directive-088",
        "title": "AER Directive 088: Licensee Life-Cycle Management",
        "issuer": "AER",
        "instrument_type": "directive",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/directives/Directive088.pdf",
        "enabling_authority": "Oil and Gas Conservation Act, RSA 2000, c O-6; Pipeline Act, RSA 2000, c P-15",
        "default_effective_date": "2026-10-01",
    },
    {
        "instrument_id": "aer-manual-023",
        "title": "AER Manual 023: Licensee Life-Cycle Management",
        "issuer": "AER",
        "instrument_type": "manual",
        "format": "pdf",
        "source_url": "https://static.aer.ca/prd/documents/manuals/Manual023.pdf",
        "enabling_authority": "AER Directive 088",
        "default_effective_date": "2026-10-01",
    },
]

MONTHS = {
    "january": 1, "february": 2, "march": 3, "april": 4,
    "may": 5, "june": 6, "july": 7, "august": 8,
    "september": 9, "october": 10, "november": 11, "december": 12,
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def extract_pdf_text(raw_path: Path, text_path: Path) -> None:
    cmd = ["/usr/bin/pdftotext", "-layout", str(raw_path), str(text_path)]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0 or not text_path.exists() or text_path.stat().st_size == 0:
        cmd_fallback = ["/usr/bin/pdftotext", str(raw_path), str(text_path)]
        res2 = subprocess.run(cmd_fallback, capture_output=True, text=True)
        if res2.returncode != 0:
            raise RuntimeError(
                f"pdftotext failed for {raw_path}: {res.stderr} / {res2.stderr}"
            )


def extract_html_text(raw_path: Path, text_path: Path) -> None:
    html = raw_path.read_text(encoding="utf-8", errors="replace")
    soup = BeautifulSoup(html, "lxml")
    for tag in soup(["script", "style", "noscript"]):
        tag.decompose()
    body = soup.body or soup
    lines = []
    for raw_line in body.get_text("\n").splitlines():
        line = re.sub(r"[ \t]+", " ", raw_line).strip()
        if line:
            lines.append(line)
    text_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def infer_effective_date(text: str, default_date: str) -> str:
    head = text[:5000]
    m = re.search(
        r"(?:Effective\s+date|Release\s+date|Effective|Current as of|Consolidation[^.\n]{0,40}as of|Revised|Updated|Edition)\s*[:\-]?\s*"
        r"(January|February|March|April|May|June|July|August|September|October|November|December)\s+(\d{1,2}),?\s+(20\d{2})",
        head,
        re.IGNORECASE,
    )
    if m:
        month = MONTHS[m.group(1).lower()]
        day = int(m.group(2))
        year = int(m.group(3))
        try:
            return datetime.date(year, month, day).isoformat()
        except ValueError:
            pass
    m2 = re.search(
        r"^\s*(January|February|March|April|May|June|July|August|September|October|November|December)\s+(20\d{2})\s*$",
        head,
        re.IGNORECASE | re.MULTILINE,
    )
    if m2:
        month = MONTHS[m2.group(1).lower()]
        year = int(m2.group(2))
        return datetime.date(year, month, 1).isoformat()
    return default_date


def fetch_all(corpus_dir: Path, force: bool = False) -> dict[str, Any]:
    raw_dir = corpus_dir / "raw"
    text_dir = corpus_dir / "text"
    raw_dir.mkdir(parents=True, exist_ok=True)
    text_dir.mkdir(parents=True, exist_ok=True)

    session = requests.Session()
    session.headers.update({"User-Agent": USER_AGENT})

    manifest_entries: list[dict[str, Any]] = []

    for inst in INSTRUMENTS:
        iid = inst["instrument_id"]
        fmt = inst["format"]
        raw_path = raw_dir / f"{iid}.{fmt}"
        text_path = text_dir / f"{iid}.txt"

        if force or not raw_path.exists() or raw_path.stat().st_size == 0:
            print(f"Downloading {iid} from {inst['source_url']} ...", flush=True)
            resp = session.get(inst["source_url"], timeout=60, allow_redirects=True)
            resp.raise_for_status()
            content = resp.content
            if fmt == "pdf" and not content.lstrip().startswith(b"%PDF"):
                raise RuntimeError(f"{iid}: expected PDF from {inst['source_url']}")
            if fmt == "html" and b"<html" not in content.lower() and b"<!doctype" not in content.lower():
                raise RuntimeError(f"{iid}: expected HTML from {inst['source_url']}")
            raw_path.write_bytes(content)
        else:
            print(f"Using cached {raw_path}", flush=True)

        digest = sha256_file(raw_path)
        if fmt == "pdf":
            extract_pdf_text(raw_path, text_path)
        else:
            extract_html_text(raw_path, text_path)

        text_content = text_path.read_text(encoding="utf-8", errors="replace")
        eff_date = infer_effective_date(text_content, inst["default_effective_date"])

        entry = {
            "instrument_id": iid,
            "title": inst["title"],
            "issuer": inst["issuer"],
            "instrument_type": inst["instrument_type"],
            "format": fmt,
            "source_url": inst["source_url"],
            "source_sha256": digest,
            "effective_date": eff_date,
            "enabling_authority": inst["enabling_authority"],
            "raw_path": str(raw_path.as_posix()),
            "text_path": str(text_path.as_posix()),
            "raw_bytes": raw_path.stat().st_size,
            "text_bytes": text_path.stat().st_size,
            "text_lines": len(text_content.splitlines()),
            "fetched_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        }
        manifest_entries.append(entry)
        print(
            f"  OK {iid}: sha256={digest[:12]}... raw={entry['raw_bytes']}B lines={entry['text_lines']} eff={eff_date}",
            flush=True,
        )

    manifest = {
        "schema_version": "1.0.0",
        "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "instrument_count": len(manifest_entries),
        "instruments": manifest_entries,
    }
    manifest_path = corpus_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--corpus", type=Path, default=Path("corpus"), help="Corpus root directory")
    parser.add_argument("--force", action="store_true", help="Re-download existing raw files")
    args = parser.parse_args()
    fetch_all(args.corpus, force=args.force)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
