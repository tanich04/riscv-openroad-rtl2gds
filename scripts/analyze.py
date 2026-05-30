#!/usr/bin/env python3
"""Parse OpenROAD reports and print a compact QoR summary table."""

from __future__ import annotations

import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / "reports"


def read(name: str) -> str:
    path = REPORTS / name
    return path.read_text(errors="ignore") if path.exists() else ""


def first_float(patterns: list[str], text: str, default: str = "N/A") -> str:
    for pattern in patterns:
        match = re.search(pattern, text, flags=re.IGNORECASE | re.MULTILINE)
        if match:
            return match.group(1)
    return default


def parse_power(text: str) -> tuple[str, str]:
    # OpenROAD report_power commonly prints an Internal/Switching/Leakage/Total table.
    total_line = re.search(
        r"^\s*Total\s+Power\s+([-+0-9.eE]+)\s+([-+0-9.eE]+)\s+([-+0-9.eE]+)\s+([-+0-9.eE]+)",
        text,
        flags=re.IGNORECASE | re.MULTILINE,
    )
    if total_line:
        internal = float(total_line.group(1))
        switching = float(total_line.group(2))
        leakage = float(total_line.group(3))
        return f"{leakage:.6g}", f"{internal + switching:.6g}"

    leakage = first_float([r"leakage\s+power\D+([-+0-9.eE]+)"], text)
    dynamic = first_float([r"(?:dynamic|switching)\s+power\D+([-+0-9.eE]+)"], text)
    return leakage, dynamic


def parse_ir(text: str) -> str:
    explicit = first_float([r"worst_ir_drop_percent\s*:\s*([-+0-9.eE]+)"], text)
    if explicit != "N/A":
        return explicit

    # PDNSim reports vary by version; support voltage-drop and percentage forms.
    pct = first_float([r"(?:worst|max).*?(?:ir|voltage).*?drop.*?([-+0-9.eE]+)\s*%"], text)
    if pct != "N/A":
        return pct

    volts = first_float([r"(?:worst|max).*?(?:ir|voltage).*?drop.*?([-+0-9.eE]+)\s*V"], text)
    if volts != "N/A":
        return f"{100.0 * float(volts) / 1.8:.3f}"
    return "N/A"


def main() -> None:
    wns = first_float(
        [r"worst\s+slack\s+([-+0-9.eE]+)", r"wns\s+([-+0-9.eE]+)"],
        read("post_route_wns.rpt"),
    )
    tns = first_float(
        [r"tns\s+([-+0-9.eE]+)", r"total\s+negative\s+slack\s+([-+0-9.eE]+)"],
        read("post_route_tns.rpt"),
    )
    area = first_float(
        [r"Design\s+area\s+([-+0-9.eE]+)", r"area\s+of\s+design:\s+([-+0-9.eE]+)"],
        read("post_route_area.rpt"),
    )
    leakage, dynamic = parse_power(read("post_route_power.rpt"))
    ir_drop = parse_ir(read("ir_drop.rpt"))

    rows = [
        ("Worst Slack (WNS)", wns, "ns"),
        ("Total Negative Slack (TNS)", tns, "ns"),
        ("Total Cell Area", area, "um^2"),
        ("Leakage Power", leakage, "W"),
        ("Dynamic Power", dynamic, "W"),
        ("Worst IR Drop", ir_drop, "%"),
    ]

    print("| Metric | Value | Unit |")
    print("|---|---:|---|")
    for metric, value, unit in rows:
        print(f"| {metric} | {value} | {unit} |")


if __name__ == "__main__":
    main()
