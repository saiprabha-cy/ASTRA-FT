#!/usr/bin/env python3

import json
import re
from pathlib import Path
from datetime import datetime

ROOT = Path.cwd()
RUN = ROOT / "asic/openlane/runs/RUN_2026-11-26_17-07-12"
OUT = ROOT / "reports/advanced/day1/analysis"

OUT.mkdir(parents=True, exist_ok=True)

def load_json(path):
    try:
        return json.loads(path.read_text(errors="replace"))
    except Exception:
        return None

def find_files(directory, patterns):
    files = []
    if not directory.exists():
        return files

    for pattern in patterns:
        files.extend(directory.rglob(pattern))

    return sorted(set(files))

def extract_metrics():
    metrics = {}

    metric_files = find_files(
        RUN,
        ["or_metrics_out.json", "metrics.json", "metrics_out.json"]
    )

    for path in metric_files:
        data = load_json(path)
        if isinstance(data, dict):
            metrics[str(path.relative_to(ROOT))] = data

    # Capture state JSON files containing physical-design metrics
    state_files = find_files(RUN, ["state_out.json", "state_in.json"])

    state_data = {}

    for path in state_files:
        data = load_json(path)
        if isinstance(data, dict):
            state_data[str(path.relative_to(ROOT))] = data

    return metrics, state_data, metric_files, state_files

def flatten(obj, prefix=""):
    output = {}

    if isinstance(obj, dict):
        for key, value in obj.items():
            new_key = f"{prefix}.{key}" if prefix else str(key)
            output.update(flatten(value, new_key))

    elif isinstance(obj, list):
        for index, value in enumerate(obj):
            new_key = f"{prefix}[{index}]"
            output.update(flatten(value, new_key))

    else:
        output[prefix] = obj

    return output

def find_violation_metrics(data):
    results = {}

    for source, obj in data.items():
        flat = flatten(obj)

        for key, value in flat.items():
            lower = key.lower()

            if any(token in lower for token in [
                "antenna",
                "max_slew",
                "max_fanout",
                "max_cap",
                "drc",
                "setup",
                "hold",
                "slack",
                "violation",
                "wirelength",
                "area"
            ]):
                results[f"{source}:{key}"] = value

    return results

def analyze_reports():
    report_dirs = [
        RUN / "reports",
        RUN / "results",
        ROOT / "reports/advanced/day1"
    ]

    report_files = []

    for directory in report_dirs:
        if directory.exists():
            report_files.extend(
                directory.rglob("*.rpt")
            )

    report_files = sorted(set(report_files))

    keywords = [
        "antenna",
        "slew",
        "fanout",
        "capacitance",
        "max capacitance",
        "drc",
        "setup",
        "hold",
        "slack",
        "violation"
    ]

    report_summary = []

    for path in report_files:
        try:
            text = path.read_text(errors="replace")
        except Exception:
            continue

        lines = text.splitlines()
        matched = []

        for number, line in enumerate(lines, 1):
            if any(word in line.lower() for word in keywords):
                matched.append({
                    "line": number,
                    "text": line[:500]
                })

        report_summary.append({
            "file": str(path.relative_to(ROOT)),
            "bytes": path.stat().st_size,
            "keyword_matches": matched[:1000]
        })

    return report_summary

def inspect_configuration():
    config_files = find_files(
        RUN,
        ["config.json", "state_in.json", "state_out.json"]
    )

    configurations = {}

    for path in config_files:
        data = load_json(path)
        if isinstance(data, dict):
            configurations[str(path.relative_to(ROOT))] = data

    return configurations

metrics, states, metric_files, state_files = extract_metrics()

all_data = {}
all_data.update(metrics)
all_data.update(states)

violation_metrics = find_violation_metrics(all_data)
report_summary = analyze_reports()
configurations = inspect_configuration()

result = {
    "generated_at": datetime.now().isoformat(),
    "baseline_run": str(RUN.relative_to(ROOT)),
    "metrics_files": [str(p.relative_to(ROOT)) for p in metric_files],
    "state_files": [str(p.relative_to(ROOT)) for p in state_files],
    "metric_data": metrics,
    "state_data": states,
    "violation_metrics": violation_metrics,
    "reports": report_summary,
    "configurations": configurations
}

json_path = OUT / "baseline_audit.json"
json_path.write_text(json.dumps(result, indent=2, default=str))

md = []
md.append("# ASTRA-FT Advanced Day 1 — Baseline Physical Audit")
md.append("")
md.append(f"Generated: {result['generated_at']}")
md.append("")
md.append(f"Baseline run: `{result['baseline_run']}`")
md.append("")
md.append("## Metric sources")
md.append("")

for path in metric_files:
    md.append(f"- `{path.relative_to(ROOT)}`")

md.append("")
md.append("## Violation / physical metric values")
md.append("")
md.append("| Metric path | Value |")
md.append("|---|---:|")

for key, value in sorted(violation_metrics.items()):
    md.append(f"| `{key}` | `{value}` |")

md.append("")
md.append("## Reports searched")
md.append("")

for report in report_summary:
    md.append(f"### `{report['file']}`")
    md.append("")
    md.append(f"File size: {report['bytes']} bytes")
    md.append("")

    for match in report["keyword_matches"]:
        safe_text = match["text"].replace("|", " / ")
        md.append(
            f"- Line {match['line']}: `{safe_text}`"
        )

    md.append("")

md.append("## Configuration files")
md.append("")

for path in configurations:
    md.append(f"- `{path}`")

md.append("")
md.append("## Audit limitations")
md.append("")
md.append("- Metrics are collected from files present in the baseline run.")
md.append("- This script does not assume that a missing metric is zero.")
md.append("- A metric from an intermediate flow stage is not treated as a final metric.")
md.append("- Report keyword matches are discovery evidence, not automatic root-cause conclusions.")
md.append("- Antenna, max-slew, fanout, timing, DRC and LVS are separate checks.")

md_path = OUT / "baseline_audit.md"
md_path.write_text("\n".join(md))

print("BASELINE AUDIT COMPLETE")
print(f"JSON: {json_path}")
print(f"Markdown: {md_path}")
print(f"Metric files: {len(metric_files)}")
print(f"State files: {len(state_files)}")
print(f"Reports searched: {len(report_summary)}")
print(f"Violation metrics discovered: {len(violation_metrics)}")
