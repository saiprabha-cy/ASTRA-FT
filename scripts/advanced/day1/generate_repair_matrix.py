#!/usr/bin/env python3

from pathlib import Path
import json
import csv

ROOT = Path.cwd()
OUT = ROOT / "reports/advanced/day1/repair"

OUT.mkdir(parents=True, exist_ok=True)

audit_json = ROOT / "reports/advanced/day1/analysis/baseline_audit.json"
electrical_csv = ROOT / "reports/advanced/day1/analysis/electrical_violation_evidence.csv"
antenna_csv = ROOT / "reports/advanced/day1/analysis/antenna_lines.csv"

if audit_json.exists():
    audit = json.loads(audit_json.read_text())
else:
    audit = {}

def csv_records(path):
    if not path.exists():
        return []

    with path.open(newline="") as handle:
        return list(csv.DictReader(handle))

electrical = csv_records(electrical_csv)
antenna = csv_records(antenna_csv)

def count_category(records, category_field, category):
    return sum(
        record.get(category_field) == category
        for record in records
    )

antenna_types = {}

for record in antenna:
    category = record.get("classification", "UNKNOWN")
    antenna_types[category] = antenna_types.get(category, 0) + 1

electrical_types = {}

for record in electrical:
    category = record.get("category", "UNKNOWN")
    electrical_types[category] = electrical_types.get(category, 0) + 1

repair_rows = [
    {
        "problem": "Antenna violations",
        "evidence": "Baseline antenna reports exist; exact violations must be parsed and correlated to physical nets.",
        "possible_actions": "Antenna diode insertion; routing-layer changes; antenna-aware routing; rerouting.",
        "required_verification": "Fresh antenna report; per-net/per-pin violations; final count.",
        "risk": "Diode insertion may change area, connectivity, parasitics, placement and routing.",
        "status": "INVESTIGATION"
    },
    {
        "problem": "Max-slew violations",
        "evidence": "Baseline metrics/state reports indicate transition violations; cell/net-specific evidence required.",
        "possible_actions": "Driver resizing; buffer insertion; load reduction; fanout splitting; routing changes.",
        "required_verification": "Fresh max-slew report and metric; cell/net correlation; timing analysis.",
        "risk": "Buffering/resizing may increase area and congestion or alter timing.",
        "status": "INVESTIGATION"
    },
    {
        "problem": "Fanout violations",
        "evidence": "Baseline metric reports fanout violations; identify violating nets and sinks.",
        "possible_actions": "Buffer tree; driver resizing; logic restructuring if justified.",
        "required_verification": "Fanout report; net topology; timing; area comparison.",
        "risk": "Additional buffers and routing can create new congestion and delay.",
        "status": "INVESTIGATION"
    },
    {
        "problem": "Capacitance violations",
        "evidence": "Baseline max-cap metric must be checked at the same stage and corner as repaired metrics.",
        "possible_actions": "Buffering; driver sizing; load reduction; routing improvements.",
        "required_verification": "Fresh max-cap metric and detailed violation report.",
        "risk": "Changes can move violations to other electrical constraints.",
        "status": "INVESTIGATION"
    },
    {
        "problem": "Timing / critical path",
        "evidence": "Existing timing evidence must be separated by stage and corner.",
        "possible_actions": "Sizing; buffering; placement/routing optimization; architecture changes only if needed.",
        "required_verification": "STA reports, setup/hold, critical paths, slack and TNS.",
        "risk": "Optimization may trade area, power, congestion and timing.",
        "status": "INVESTIGATION"
    },
    {
        "problem": "Physical DRC",
        "evidence": "Baseline route DRC metric reported zero at the final route stage; verify all final checks.",
        "possible_actions": "Flow-specific DRC repair; rerouting; placement adjustments.",
        "required_verification": "Fresh final DRC report and final metric.",
        "risk": "A repaired antenna/slew condition can introduce new DRCs.",
        "status": "BASELINE REFERENCE"
    }
]

csv_path = OUT / "repair_decision_matrix.csv"

with csv_path.open("w", newline="") as handle:
    writer = csv.DictWriter(
        handle,
        fieldnames=[
            "problem",
            "evidence",
            "possible_actions",
            "required_verification",
            "risk",
            "status"
        ]
    )
    writer.writeheader()
    writer.writerows(repair_rows)

md = [
    "# ASTRA-FT Advanced Day 1 — Repair Decision Matrix",
    "",
    "## Objective",
    "",
    "Investigate baseline physical-design violations and apply only repairs",
    "supported by actual reports, installed tool capabilities and the flow configuration.",
    "",
    "## Evidence collection summary",
    "",
    f"- Antenna records collected: {len(antenna)}",
    f"- Electrical evidence records collected: {len(electrical)}",
    "",
    "### Antenna report classifications",
    "",
    "| Classification | Records |",
    "|---|---:|"
]

for category, count in sorted(antenna_types.items()):
    md.append(f"| {category} | {count} |")

md.extend([
    "",
    "### Electrical report classifications",
    "",
    "| Classification | Records |",
    "|---|---:|"
])

for category, count in sorted(electrical_types.items()):
    md.append(f"| {category} | {count} |")

md.extend([
    "",
    "## Repair matrix",
    "",
    "| Problem | Investigation evidence | Possible repair | Required verification | Risk |",
    "|---|---|---|---|---|"
])

for row in repair_rows:
    md.append(
        "| " + " | ".join([
            row["problem"],
            row["evidence"],
            row["possible_actions"],
            row["required_verification"],
            row["risk"]
        ]) + " |"
    )

md.extend([
    "",
    "## Repair selection rules",
    "",
    "1. Preserve baseline files and metrics.",
    "2. Identify individual offending nets, pins, cells and stages.",
    "3. Identify actual repair commands supported by the installed tool.",
    "4. Confirm repair cells and libraries are available.",
    "5. Confirm the flow stage where repair can safely be applied.",
    "6. Use a separate repair attempt directory.",
    "7. Run a fresh physical flow.",
    "8. Compare baseline and repaired results using matching stages/corners.",
    "9. Recheck antenna, max-slew, fanout, capacitance, timing, DRC and LVS.",
    "10. Never call a repair successful based solely on command execution."
])

md_path = OUT / "repair_decision_matrix.md"
md_path.write_text("\n".join(md))

print("REPAIR MATRIX GENERATED")
print(f"CSV: {csv_path}")
print(f"Markdown: {md_path}")
print(f"Antenna records: {len(antenna)}")
print(f"Electrical records: {len(electrical)}")
