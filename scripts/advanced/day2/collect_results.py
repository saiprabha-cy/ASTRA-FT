#!/usr/bin/env python3

from pathlib import Path
import csv
import json
from datetime import datetime

ROOT = Path.cwd()
RESULTS = ROOT / "advanced/day2/results"
OUT = ROOT / "reports/advanced/day2"

OUT.mkdir(parents=True, exist_ok=True)

rows = []

if RESULTS.exists():
    for status_file in sorted(RESULTS.glob("*/status.txt")):
        proof_dir = status_file.parent
        status = status_file.read_text().strip()

        metadata_file = proof_dir / "metadata.txt"
        log_file = proof_dir / "proof.log"
        yosys_log = proof_dir / "yosys.log"

        metadata = (
            metadata_file.read_text(errors="replace")
            if metadata_file.exists() else ""
        )

        log = (
            log_file.read_text(errors="replace")
            if log_file.exists() else ""
        )

        yosys_text = (
            yosys_log.read_text(errors="replace")
            if yosys_log.exists() else ""
        )

        rows.append({
            "proof": proof_dir.name,
            "status": status,
            "metadata": metadata[:4000],
            "proof_log": str(log_file.relative_to(ROOT)) if log_file.exists() else "",
            "yosys_log": str(yosys_log.relative_to(ROOT)) if yosys_log.exists() else "",
            "counterexample": (
                str((proof_dir / "counterexample.vcd").relative_to(ROOT))
                if (proof_dir / "counterexample.vcd").exists()
                else ""
            ),
            "log_tail": "\n".join(log.splitlines()[-15:]),
            "yosys_log_tail": "\n".join(yosys_text.splitlines()[-10:])
        })

csv_path = OUT / "proof_results.csv"

with csv_path.open("w", newline="") as handle:
    writer = csv.DictWriter(
        handle,
        fieldnames=[
            "proof",
            "status",
            "metadata",
            "proof_log",
            "yosys_log",
            "counterexample",
            "log_tail",
            "yosys_log_tail"
        ]
    )
    writer.writeheader()
    writer.writerows(rows)

json_path = OUT / "proof_results.json"
json_path.write_text(json.dumps({
    "generated_at": datetime.now().isoformat(),
    "proof_count": len(rows),
    "results": rows
}, indent=2))

counts = {}

for row in rows:
    counts[row["status"]] = counts.get(row["status"], 0) + 1

md = [
    "# ASTRA-FT Advanced Day 2 — Formal Results",
    "",
    f"Generated: {datetime.now().isoformat()}",
    "",
    f"Total proof attempts: {len(rows)}",
    "",
    "## Status summary",
    "",
    "| Status | Count |",
    "|---|---:|"
]

for status, count in sorted(counts.items()):
    md.append(f"| {status} | {count} |")

md.extend([
    "",
    "## Individual proof attempts",
    "",
    "| Proof | Status | Log | Counterexample |",
    "|---|---|---|---|"
])

for row in rows:
    md.append(
        f"| `{row['proof']}` | **{row['status']}** | "
        f"`{row['proof_log']}` | `{row['counterexample']}` |"
    )

md.extend([
    "",
    "## Interpretation",
    "",
    "- PASS means the configured formal property was proven for the modeled design.",
    "- FAIL means a counterexample was found.",
    "- UNKNOWN means the solver did not establish either result.",
    "- TIMEOUT means the configured runtime limit expired.",
    "- ERROR means elaboration or tool execution failed.",
    "- No result is inferred from a missing status file.",
    "- A bounded proof is not automatically an unbounded proof.",
    "- Individual module proofs do not establish whole-system correctness."
])

md_path = OUT / "formal_results.md"
md_path.write_text("\n".join(md))

print("FORMAL RESULTS COLLECTED")
print(f"Proof attempts: {len(rows)}")
print(f"Status counts: {counts}")
print(f"CSV: {csv_path}")
print(f"JSON: {json_path}")
print(f"Markdown: {md_path}")
