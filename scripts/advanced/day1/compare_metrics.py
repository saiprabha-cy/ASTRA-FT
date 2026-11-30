#!/usr/bin/env python3

import argparse
import json
import csv
from pathlib import Path

def load_json(path):
    with open(path) as handle:
        return json.load(handle)

def flatten(obj, prefix=""):
    result = {}

    if isinstance(obj, dict):
        for key, value in obj.items():
            name = f"{prefix}.{key}" if prefix else str(key)
            result.update(flatten(value, name))

    elif isinstance(obj, list):
        for index, value in enumerate(obj):
            name = f"{prefix}[{index}]"
            result.update(flatten(value, name))

    else:
        result[prefix] = obj

    return result

def numeric(value):
    if isinstance(value, bool):
        return None

    if isinstance(value, (int, float)):
        return float(value)

    return None

parser = argparse.ArgumentParser(
    description="Compare matching baseline and repaired physical-design metrics."
)

parser.add_argument("--baseline", required=True, help="Baseline JSON metrics file")
parser.add_argument("--repaired", required=True, help="Repaired JSON metrics file")
parser.add_argument("--stage", required=True, help="Stage/corner identifier")
parser.add_argument("--out", required=True, help="Output directory")

args = parser.parse_args()

baseline_path = Path(args.baseline)
repaired_path = Path(args.repaired)
out = Path(args.out)

out.mkdir(parents=True, exist_ok=True)

baseline = flatten(load_json(baseline_path))
repaired = flatten(load_json(repaired_path))

keys = sorted(set(baseline) | set(repaired))

records = []

for key in keys:
    b = baseline.get(key)
    r = repaired.get(key)

    bn = numeric(b)
    rn = numeric(r)

    if bn is not None and rn is not None:
        delta = rn - bn

        if bn != 0:
            pct = (delta / abs(bn)) * 100
        else:
            pct = None
    else:
        delta = None
        pct = None

    if key not in baseline:
        status = "NEW_IN_REPAIRED"
    elif key not in repaired:
        status = "MISSING_IN_REPAIRED"
    else:
        status = "MATCHED"

    records.append({
        "stage": args.stage,
        "metric": key,
        "baseline": b,
        "repaired": r,
        "delta": delta,
        "delta_percent": pct,
        "status": status
    })

csv_path = out / "metric_comparison.csv"

with csv_path.open("w", newline="") as handle:
    writer = csv.DictWriter(
        handle,
        fieldnames=[
            "stage",
            "metric",
            "baseline",
            "repaired",
            "delta",
            "delta_percent",
            "status"
        ]
    )
    writer.writeheader()
    writer.writerows(records)

md = [
    "# Physical Design Metric Comparison",
    "",
    f"Stage/corner: `{args.stage}`",
    "",
    f"Baseline file: `{baseline_path}`",
    "",
    f"Repaired file: `{repaired_path}`",
    "",
    "## Comparison",
    "",
    "| Metric | Baseline | Repaired | Delta | Delta % | Status |",
    "|---|---:|---:|---:|---:|---|"
]

for record in records:
    delta = record["delta"]
    pct = record["delta_percent"]

    delta_text = "" if delta is None else f"{delta:.6g}"
    pct_text = "" if pct is None else f"{pct:.4f}%"

    md.append(
        f"| `{record['metric']}` | "
        f"`{record['baseline']}` | "
        f"`{record['repaired']}` | "
        f"{delta_text} | "
        f"{pct_text} | "
        f"{record['status']} |"
    )

md.extend([
    "",
    "## Interpretation rules",
    "",
    "- A negative delta is not automatically an improvement.",
    "- For violation counts, lower is generally better.",
    "- For area, lower may be desirable but must be evaluated against timing and reliability.",
    "- For slack, higher is generally better.",
    "- Missing metrics are not zero.",
    "- Stage/corner must match before comparison is considered valid.",
    "- Final physical signoff requires separate DRC, LVS, antenna, timing and electrical checks."
])

md_path = out / "metric_comparison.md"
md_path.write_text("\n".join(md))

print("COMPARISON COMPLETE")
print(f"Metrics compared: {len(records)}")
print(f"CSV: {csv_path}")
print(f"Markdown: {md_path}")
