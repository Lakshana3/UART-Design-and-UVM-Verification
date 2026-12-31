#!/usr/bin/env python3
"""Report Verilator RTL coverage points; do not count testbench/UVM records."""
import argparse
import csv
import re
from pathlib import Path
from collections import Counter

TYPES = ("line", "branch", "toggle")
HEADER = "# SystemC::Coverage-3"
RECORD = re.compile(r"^C '(.*)' ([0-9]+)$")


def read_records(path, root, allowed):
    """Read Coverage-3 metadata and nonnegative counters from simulator output."""
    records = {}
    other = Counter()
    lines = path.read_text(encoding="utf-8").split("\n")
    if not lines or lines[0].strip() != HEADER:
        raise ValueError(f"{path}: missing/unsupported coverage header")
    for line in lines[1:]:
        if not line.strip() or line.startswith("#"):
            continue
        match = RECORD.fullmatch(line.rstrip("\r"))
        if not match:
            raise ValueError(f"{path}: invalid coverage record: {line[:100]!r}")
        name, hits = match.groups()
        fields = dict(field.split("\x02", 1) for field in name.split("\x01") if "\x02" in field)
        filename = fields.get("f", fields.get("filename"))
        if not filename:
            continue
        source = Path(filename)
        source = (root / source).resolve() if not source.is_absolute() else source.resolve()
        if source not in allowed:
            continue
        kind = fields.get("t", fields.get("type", ""))
        if kind not in TYPES:
            other[kind] += 1
            continue
        if name in records:
            raise ValueError(f"{path}: duplicate RTL point {name!r}")
        records[name] = (source.relative_to(root).as_posix(), kind, int(hits), fields)
    if not records or any(not any(r[1] == kind for r in records.values()) for kind in TYPES):
        raise ValueError(f"{path}: missing expected RTL line, branch or toggle points")
    for file in allowed:
        filename = file.relative_to(root).as_posix()
        if not any(r[0] == filename for r in records.values()):
            raise ValueError(f"{path}: no coverage points for {filename}")
    return records, other


def totals(records, kind, filename=None):
    counts = [r[2] for r in records.values()
              if r[1] == kind and (filename is None or r[0] == filename)]
    return sum(n > 0 for n in counts), len(counts)


def formatted(pair):
    hit, total = pair
    return f"{hit}/{total} ({100*hit/total:.2f}%)" if total else "N/A (0 points)"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--rtl", nargs="+", required=True, type=Path)
    p.add_argument("--merged", required=True, type=Path)
    p.add_argument("--out", required=True, type=Path)
    p.add_argument("seeds", nargs="+", type=Path)
    args = p.parse_args()
    root = Path.cwd().resolve()
    allowed = {path.resolve() for path in args.rtl}
    if any(not path.is_file() or not path.is_relative_to(root / "rtl") for path in allowed):
        raise ValueError("Inputs must be existing design source files under rtl/")
    merged, other = read_records(args.merged, root, allowed)
    seeds = {file.name: read_records(file, root, allowed)[0] for file in args.seeds}
    if len(seeds) != len(args.seeds):
        raise ValueError("Seed database names must be unique")
    # Fail closed if the simulator changes instrumentation or merge loses points.
    for label, points in seeds.items():
        if points.keys() != merged.keys():
            raise ValueError(f"{label}: RTL point identities differ from merged database")
    for key, item in merged.items():
        if item[2] != sum(points[key][2] for points in seeds.values()):
            raise ValueError("Merged count does not match sum of seed counts")
    args.out.mkdir(parents=True, exist_ok=True)
    files = sorted(path.relative_to(root).as_posix() for path in allowed)
    table = [
        "# RTL code coverage",
        "",
        "Verilator instrumented line/basic-block, branch outcome and directional toggle points.",
        "Hit threshold: at least one event. All recorded RTL points remain in denominators.",
        "",
        "| Database | Line/basic block | Branch | Toggle |",
        "|---|---:|---:|---:|",
    ]
    for label, records in [*seeds.items(), ("Merged", merged)]:
        table.append("| " + " | ".join([label, *(formatted(totals(records, k)) for k in TYPES)]) + " |")
    table += ["", "| RTL source (merged) | Line/basic block | Branch | Toggle |",
              "|---|---:|---:|---:|"]
    for file in files:
        table.append("| " + " | ".join([file, *(formatted(totals(merged, k, file)) for k in TYPES)]) + " |")
    if other:
        table += ["", "Other RTL point types (not included in these three metrics): " + str(dict(other))]
    table += ["", "## Unhit points (merged)", "",
              "| File | Line | Column | Type | Comment | Hierarchy |",
              "|---|---:|---:|---|---|---|"]
    def sort_key(item):
        _, (file, kind, _, f) = item
        return file, int(f.get("l", "0")), int(f.get("n", "0")), kind, f.get("o", "")
    def cell(s):
        return str(s).replace("|", r"\|").replace("\n", " ")
    missing = 0
    with (args.out / "points.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["file", "line", "column", "type", "comment", "hierarchy", *seeds, "merged"])
        for name, (file, kind, hits, f) in sorted(merged.items(), key=sort_key):
            row = [file, f.get("l", "0"), f.get("n", "0"), kind, f.get("o", ""), f.get("h", "")]
            writer.writerow([*row, *(s[name][2] for s in seeds.values()), hits])
            if hits == 0:
                missing += 1
                table.append("| " + " | ".join(map(cell, row)) + " |")
    if not missing:
        table.append("| None | | | | | |")
    table += ["", "No inferred statement/condition/MC/DC or code-coverage waiver is claimed.",
              "Counts include reset/startup activity; parameters are those instantiated by the testbench."]
    # Retain just instrumented RTL records so native Verilator annotations exclude TB/library coverage.
    (args.out / "rtl-merged.dat").write_text(
        HEADER + "\n" + "".join(f"C '{name}' {item[2]}\n" for name, item in merged.items()),
        encoding="utf-8",
    )
    report = "\n".join(table) + "\n"
    (args.out / "summary.md").write_text(report, encoding="utf-8")
    print(report, end="")


if __name__ == "__main__":
    main()
