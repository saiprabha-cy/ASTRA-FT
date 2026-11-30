#!/usr/bin/env python3

import re
import csv
from pathlib import Path

ROOT = Path.cwd()

REPORTS = [
    ROOT / "reports/advanced/day1/baseline/antenna/antenna.rpt",
    ROOT / "reports/advanced/day1/baseline/antenna/antenna_summary.rpt",
]

OUT = ROOT / "reports/advanced/day1/analysis"
OUT.mkdir(parents=True, exist_ok=True)

def read_report(path):
    if not path.exists():
        return ""

    return path.read_text(errors="replace")

def classify_line(line):
    text = line.lower()

    if "pin" in text and "antenna" in text:
        return "PIN_ANTENNA"

    if "net" in text and "antenna" in text:
        return "NET_ANTENNA"

    if "antenna" in text:
        return "ANTENNA_UNCLASSIFIED"

    return "OTHER"

def extract_identifier(line):
    # Preserve the complete line as the authoritative source.
    # Extract common identifiers only when identifiable.
    patterns = [
        r"\bnet\s*[:=]\s*([A-Za-z0-9_/$./-]+)",
        r"\bpin\s*[:=]\s*([A-Za-z0-9_/$./-]+)",
        r"\bcell\s*[:=]\s*([A-Za-z0-9_/$./-]+)",
        r"\binstance\s*[:=]\s*([A-Za-z0-9_/$./-]+)",
    ]

    for pattern in patterns:
        match = re.search(pattern, line, flags=re.IGNORECASE)
        if match:
            return match.group(1)

    return ""

records = []

for report_path in REPORTS:
    if not report_path.exists():
        print(f"MISSING REPORT: {report_path}")
        continue

    report_text = read_report(report_path)

    for line_number, line in enumerate(report_text.splitlines(), 1):
        if "antenna" not in line.lower():
            continue

        records.append({
            "source_report": str(report_path.relative_to(ROOT)),
            "line_number": line_number,
            "classification": classify_line(line),
            "identifier": extract_identifier(line),
            "raw_line": line.strip()
        })

csv_path = OUT / "antenna_lines.csv"

with csv_path.open("w", newline="") as handle:
    writer = csv.DictWriter(
        handle,
        fieldnames=[
            "source_report",
            "line_number",
            "classification",
            "identifier",
            "raw_line"
        ]
    )

    writer.writeheader()
    writer.writerows(records)

counts = {}

for record in records:
    category = record["classification"]
    counts[category] = counts.get(category, 0) + 1

md = [
    "# Antenna Report Analysis",
    "",
    "This report classifies report lines containing the antenna keyword.",
    "The classification is preliminary and does not replace detailed report interpretation.",
    "",
    "## Classification counts",
    "",
    "| Classification | Count |",
    "|---|---:|"
]

for category, count in sorted(counts.items()):
    md.append(f"| {category} | {count} |")

md.extend([
    "",
    "## Detailed records",
    "",
    "| Source | Line | Classification | Identifier | Report text |",
    "|---|---:|---|---|---|"
])

for record in records:
    raw = record["raw_line"].replace("|", "/")
    identifier = record["identifier"].replace("|", "/")

    md.append(
        f"| `{record['source_report']}` | "
        f"{record['line_number']} | "
        f"{record['classification']} | "
        f"`{identifier}` | `{raw}` |"
    )

md.extend([
    "",
    "## Limitations",
    "",
    "- This is keyword-based classification.",
    "- A report may include summary lines and individual violation records.",
    "- Counts here must not be interpreted as unique antenna violations.",
    "- Detailed pin/net identification must be verified against the report's native format.",
    "- Repair success must be checked in the fresh physical run."
])

md_path = OUT / "antenna_analysis.md"
md_path.write_text("\n".join(md))

print("ANTENNA ANALYSIS COMPLETE")
print(f"Lines captured: {len(records)}")
print(f"CSV: {csv_path}")
print(f"Markdown: {md_path}")
print("Counts:", counts)
