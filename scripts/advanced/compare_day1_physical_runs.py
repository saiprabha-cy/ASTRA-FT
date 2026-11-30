#!/usr/bin/env python3

import argparse
import json
import re
from pathlib import Path
from datetime import datetime, timezone


KEYWORDS = (
    "antenna",
    "slew",
    "transition",
    "fanout",
    "capacitance",
    "max_cap",
    "setup",
    "hold",
    "wns",
    "tns",
    "area",
    "diode",
    "drc",
    "lvs",
    "timing",
)


def load_json(path):
    if not path.exists():
        return None

    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:
        return {"_read_error": str(exc)}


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


def relevant_metrics(metrics):
    if not isinstance(metrics, dict):
        return {}

    flat = flatten(metrics)

    selected = {}

    for key, value in flat.items():
        if any(word in key.lower() for word in KEYWORDS):
            if isinstance(value, (str, int, float, bool)) or value is None:
                selected[key] = value

    return selected


def latest_antenna_summary(run_dir):
    files = list(run_dir.glob("**/antenna_summary.rpt"))

    if not files:
        return None

    return sorted(files, key=lambda p: str(p))[-1]


def antenna_rows(path):
    if path is None or not path.exists():
        return None

    lines = path.read_text(
        encoding="utf-8",
        errors="replace"
    ).splitlines()

    rows = []

    for line in lines:
        stripped = line.strip()

        if not stripped.startswith("│"):
            continue

        if "P / R" in stripped:
            continue

        rows.append(stripped)

    return rows


def latest_state_file(run_dir, stage_pattern):
    candidates = list(run_dir.glob(f"**/{stage_pattern}/state_out.json"))

    if not candidates:
        return None

    return sorted(candidates, key=lambda p: str(p))[-1]


def state_metrics(run_dir, stage_pattern):
    path = latest_state_file(run_dir, stage_pattern)

    if path is None:
        return None, None

    data = load_json(path)

    return path, relevant_metrics(data)


def find_artifacts(run_dir):
    names = [
        "final/def/astra_ft_system.def",
        "final/gds/astra_ft_system.gds",
        "final/lef/astra_ft_system.lef",
        "final/spef/astra_ft_system.nom_tt_025C_1v80.spef",
        "final/metrics.json",
        "final/metrics.csv",
    ]

    result = {}

    for name in names:
        path = run_dir / name
        result[name] = {
            "exists": path.exists(),
            "size_bytes": path.stat().st_size if path.exists() else None,
        }

    return result


def load_run(run_dir):
    metrics_path = run_dir / "final/metrics.json"
    metrics = load_json(metrics_path)

    antenna_path = latest_antenna_summary(run_dir)
    antenna = antenna_rows(antenna_path)

    states = {}

    for label, pattern in [
        ("setup", "*checker-setupviolations"),
        ("hold", "*checker-holdviolations"),
        ("max_slew", "*checker-maxslewviolations"),
        ("max_cap", "*checker-maxcapviolations"),
    ]:
        path, values = state_metrics(run_dir, pattern)

        states[label] = {
            "path": str(path) if path else None,
            "metrics": values,
        }

    return {
        "run_dir": str(run_dir),
        "metrics_path_exists": metrics_path.exists(),
        "metrics": relevant_metrics(metrics),
        "antenna_summary": str(antenna_path) if antenna_path else None,
        "antenna_rows": antenna,
        "antenna_count": len(antenna) if antenna is not None else None,
        "checker_states": states,
        "artifacts": find_artifacts(run_dir),
    }


def md_table(title, data):
    lines = [f"### {title}", ""]

    if not data:
        lines.append("No matching metrics were available.")
        lines.append("")
        return lines

    lines.extend([
        "| Metric | Value |",
        "|---|---:|",
    ])

    for key, value in sorted(data.items()):
        lines.append(f"| `{key}` | `{value}` |")

    lines.append("")
    return lines


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument("--baseline", required=True, type=Path)
    parser.add_argument("--candidate", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)

    args = parser.parse_args()

    baseline_dir = args.baseline.resolve()
    candidate_dir = args.candidate.resolve()
    output_dir = args.output.resolve()

    if not baseline_dir.is_dir():
        raise SystemExit(f"Baseline directory missing: {baseline_dir}")

    if not candidate_dir.is_dir():
        raise SystemExit(
            "Candidate run directory does not exist yet: "
            f"{candidate_dir}"
        )

    output_dir.mkdir(parents=True, exist_ok=True)

    baseline = load_run(baseline_dir)
    candidate = load_run(candidate_dir)

    comparison = {
        "generated_utc": datetime.now(timezone.utc).isoformat(),
        "baseline": baseline,
        "candidate": candidate,
    }

    tag = candidate_dir.name

    json_path = output_dir / f"{tag}_comparison.json"
    md_path = output_dir / f"{tag}_comparison.md"

    json_path.write_text(
        json.dumps(comparison, indent=2),
        encoding="utf-8"
    )

    lines = [
        "# ASTRA-FT Physical Design Comparison",
        "",
        f"Generated UTC: {comparison['generated_utc']}",
        "",
        f"Baseline: `{baseline_dir}`",
        "",
        f"Candidate: `{candidate_dir}`",
        "",
        "## Antenna comparison",
        "",
        "| Run | Antenna summary rows | Summary file |",
        "|---|---:|---|",
        (
            f"| Baseline | {baseline['antenna_count']} "
            f"| `{baseline['antenna_summary']}` |"
        ),
        (
            f"| Candidate | {candidate['antenna_count']} "
            f"| `{candidate['antenna_summary']}` |"
        ),
        "",
    ]

    if baseline["antenna_rows"] is not None:
        lines.extend([
            "### Baseline antenna entries",
            "",
            *[f"- `{row}`" for row in baseline["antenna_rows"]],
            "",
        ])

    if candidate["antenna_rows"] is not None:
        lines.extend([
            "### Candidate antenna entries",
            "",
            *[f"- `{row}`" for row in candidate["antenna_rows"]],
            "",
        ])

    lines.extend(md_table(
        "Baseline final metrics",
        baseline["metrics"]
    ))

    lines.extend(md_table(
        "Candidate final metrics",
        candidate["metrics"]
    ))

    for label in ("setup", "hold", "max_slew", "max_cap"):
        lines.extend(md_table(
            f"Baseline {label} checker",
            baseline["checker_states"][label]["metrics"]
        ))

        lines.extend(md_table(
            f"Candidate {label} checker",
            candidate["checker_states"][label]["metrics"]
        ))

    lines.extend([
        "## Physical artifacts",
        "",
        "| Artifact | Baseline | Candidate |",
        "|---|---|---|",
    ])

    for artifact in baseline["artifacts"]:
        b = baseline["artifacts"][artifact]
        c = candidate["artifacts"][artifact]

        lines.append(
            f"| `{artifact}` | "
            f"{'Present' if b['exists'] else 'Missing'} | "
            f"{'Present' if c['exists'] else 'Missing'} |"
        )

    lines.extend([
        "",
        "## Interpretation rules",
        "",
        "- A generated GDS does not by itself establish signoff.",
        "- DRC and LVS results are reported independently from antenna and timing.",
        "- A missing metric is not interpreted as zero.",
        "- Antenna summary row counts are report entries, not a substitute for "
        "checking the complete antenna report and its rule context.",
        "- Setup and hold results must be reviewed at their reported corners.",
        "- No physical repair is considered successful until the new run's "
        "reports demonstrate the improvement.",
        "",
    ])

    md_path.write_text("\n".join(lines), encoding="utf-8")

    print("============================================================")
    print(" ASTRA-FT PHYSICAL DESIGN COMPARISON")
    print("============================================================")
    print(f"Baseline antenna entries : {baseline['antenna_count']}")
    print(f"Candidate antenna entries: {candidate['antenna_count']}")
    print()
    print("Baseline metrics present :", baseline["metrics_path_exists"])
    print("Candidate metrics present:", candidate["metrics_path_exists"])
    print()
    print("JSON report:", json_path)
    print("Markdown report:", md_path)
    print()
    print("========== CANDIDATE ARTIFACTS ==========")

    for name, item in candidate["artifacts"].items():
        status = "PRESENT" if item["exists"] else "MISSING"
        size = item["size_bytes"]
        print(f"{status:8} {name} {size if size is not None else ''}")

    print()
    print("[PASS] Comparison files generated.")


if __name__ == "__main__":
    main()
