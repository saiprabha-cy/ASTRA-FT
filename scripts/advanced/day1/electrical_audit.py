#!/usr/bin/env python3

import json
import re
import csv
from pathlib import Path

ROOT = Path.cwd()
RUN = ROOT / "asic/openlane/runs/RUN_2026-11-26_17-07-12"

OUT = ROOT / "reports/advanced/day1/analysis"
OUT.mkdir(parents=True, exist_ok=True)

KEYWORDS = [
    "max_slew",
    "max slew",
    "slew violation",
    "transition violation",
    "max_fanout",
    "max fanout",
    "fanout violation",
    "max_cap",
    "max capacitance",
    "capacitance violation",
    "transition",
    "fanout",
    "capacitance"
]

def load_json(path):
    try:
        return json.loads(path.read_text(errors="replace"))
    except Exception:
        return None

def flatten(obj, prefix=""):
    result = {}

    if isinstance(obj, dict):
        for key, value in obj.items():
            path = f"{prefix}.{key}" if prefix else str(key)
            result.update(flatten(value, path))

    elif isinstance(obj, list):
        for index, value in enumerate(obj):
            path = f"{prefix}[{index}]"
            result.update(flatten(value, path))

    else:
        result[prefix] = obj

    return result

def classify(key, value):
    lower = key.lower()

    if "slew" in lower or "transition" in lower:
        return "SLEW_TRANSITION"

    if "fanout" in lower:
        return "FANOUT"

    if "cap" in lower:
        return "CAPACITANCE"

    if "antenna" in lower:
        return "ANTENNA"

    if "drc" in lower:
        return "DRC"

    if "slack" in lower or "timing" in lower:
        return "TIMING"

    return "OTHER"

records = []

# Metrics and state JSON
json_files = list(RUN.rglob("*.json"))

for path in json_files:
    data = load_json(path)

    if not isinstance(data, (dict, list)):
        continue

    flat = flatten(data)

    for key, value in flat.items():
        lower = key.lower()

        if any(keyword in lower for keyword in [
            "max_slew",
            "max_fanout",
            "max_cap",
            "antenna",
            "transition",
            "capacitance",
            "fanout"
        ]):
            records.append({
                "source": str(path.relative_to(ROOT)),
                "category": classify(key, value),
                "metric": key,
                "value": value,
                "raw_line": ""
            })

# Reports/logs/text files
search_dirs = [
    RUN / "reports",
    RUN / "logs",
    ROOT / "reports/advanced/day1"
]

text_files = []

for directory in search_dirs:
    if directory.exists():
        for pattern in ["*.rpt", "*.log", "*.txt"]:
            text_files.extend(directory.rglob(pattern))

for path in sorted(set(text_files)):
    try:
        lines = path.read_text(errors="replace").splitlines()
    except Exception:
        continue

    for line_number, line in enumerate(lines, 1):
        lower = line.lower()

        if not any(keyword in lower for keyword in KEYWORDS):
            continue

        records.append({
            "source": str(path.relative_to(ROOT)),
            "category": classify(line, ""),
            "metric": f"line_{line_number}",
            "value": "",
            "raw_line": line.strip()
        })

csv_path = OUT / "electrical_violation_evidence.csv"

with csv_path.open("w", newline="") as handle:
    writer = csv.DictWriter(
        handle,
        fieldnames=[
            "source",
            "category",
            "metric",
            "value",
            "raw_line"
        ]
    )

    writer.writeheader()
    writer.writerows(records)

counts = {}

for record in records:
    category = record["category"]
    counts[category] = counts.get(category, 0) + 1

md = [
    "# Max-Slew / Fanout / Capacitance Audit",
    "",
    "This report collects electrical and timing-related evidence from",
    "the baseline physical-design run.",
    "",
    "## Evidence record counts",
    "",
    "| Category | Evidence records |",
    "|---|---:|"
]

for category, count in sorted(counts.items()):
    md.append(f"| {category} | {count} |")

md.extend([
    "",
    "## Interpretation",
    "",
    "- Evidence record counts are not necessarily unique violations.",
    "- State files may contain metrics from different flow stages.",
    "- Intermediate-stage metrics must not be compared directly with final-stage metrics.",
    "- A max-slew violation may result from load, fanout, driver strength, wiring, or placement.",
    "- Fanout violations and slew violations are related but are not interchangeable.",
    "- Capacitance violations are a separate check.",
    "- Root causes require net/cell-specific reports and physical context."
])

md_path = OUT / "electrical_audit.md"
md_path.write_text("\n".join(md))

print("ELECTRICAL AUDIT COMPLETE")
print(f"Records: {len(records)}")
print(f"CSV: {csv_path}")
print(f"Markdown: {md_path}")
print("Category counts:", counts)
