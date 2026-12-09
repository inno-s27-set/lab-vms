#!/usr/bin/env python3
"""Sample explicit host process trees and record RSS, PSS and host memory.

Run on the host, outside a private PID namespace. This measures a session; it
is not a pass/fail check and its totals are not an 8 GB usability result.
"""

import csv
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import signal
import sys
import time

INTERVAL_SECONDS = 2
SPEC = re.compile(r"^([a-z][a-z0-9_]*)=([1-9]\d*)$")
PARENT = re.compile(r"^PPid:\s+(\d+)", re.MULTILINE)
RSS = re.compile(r"^VmRSS:\s+(\d+) kB$", re.MULTILINE)
PSS = re.compile(r"^Pss:\s+(\d+) kB$", re.MULTILINE)
NOTE = (
    "Totals deduplicate process IDs. RSS counts shared pages repeatedly; "
    "PSS apportions them. Empty PSS means incomplete access. Host memory "
    "includes unrelated workloads. This is not an 8 GB usability result."
)


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as stream:
            return stream.read()
    except OSError:
        return None


def kb(text, pattern):
    match = pattern.search(text) if text else None
    return int(match.group(1)) if match else None


def snapshot():
    table = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        status = read(f"/proc/{entry}/status")
        parent = PARENT.search(status) if status else None
        rss = kb(status, RSS)
        if parent and rss is not None:
            table[int(entry)] = (int(parent.group(1)), rss)
    children = {}
    for pid, (parent, _) in table.items():
        children.setdefault(parent, []).append(pid)
    return table, children


class Sampler:
    def __init__(self, output, groups):
        self.groups = groups
        self.started = time.monotonic()
        self.samples = 0
        self.finished = False
        self.peak_rss = 0
        self.peak_pss = 0
        self.min_available = None
        self.peaks = {group["name"]: {"rssKb": 0, "pssKb": None} for group in groups}
        self.writer = output.open("w", newline="", encoding="utf-8")
        self.csv = csv.writer(self.writer, lineterminator="\n")
        self.csv.writerow(self.header())

    def header(self):
        columns = ["timestamp", "elapsed_seconds"]
        for group in self.groups:
            name = group["name"]
            columns += [f"{name}_processes", f"{name}_rss_kb", f"{name}_pss_kb"]
        return columns + [
            "unique_processes",
            "total_rss_kb",
            "total_pss_kb",
            "pss_readable_processes",
            "host_mem_total_kb",
            "host_mem_available_kb",
        ]

    @staticmethod
    def totals(pids, table, pss):
        rss = proportional = readable = 0
        for pid in pids:
            rss += table[pid][1]
            if pid not in pss:
                pss[pid] = kb(read(f"/proc/{pid}/smaps_rollup"), PSS)
            if pss[pid] is not None:
                proportional += pss[pid]
                readable += 1
        total_pss = proportional if pids and readable == len(pids) else None
        return rss, total_pss, readable

    def sample(self):
        table, children = snapshot()
        pss = {}
        unique = set()
        values = []
        for group in self.groups:
            pids = set()
            pending = [group["pid"]]
            while pending:
                pid = pending.pop()
                if pid not in table or pid in pids:
                    continue
                pids.add(pid)
                unique.add(pid)
                pending.extend(children.get(pid, ()))
            rss, total_pss, _ = self.totals(pids, table, pss)
            peak = self.peaks[group["name"]]
            peak["rssKb"] = max(peak["rssKb"], rss)
            if total_pss is not None:
                peak["pssKb"] = max(peak["pssKb"] or 0, total_pss)
            values += [len(pids), rss, total_pss]
        total_rss, total_pss, readable = self.totals(unique, table, pss)
        memory = read("/proc/meminfo")
        available = kb(memory, re.compile(r"^MemAvailable:\s+(\d+) kB$", re.MULTILINE))
        capacity = kb(memory, re.compile(r"^MemTotal:\s+(\d+) kB$", re.MULTILINE))
        if available is not None:
            self.min_available = (
                available
                if self.min_available is None
                else min(self.min_available, available)
            )
        self.peak_rss = max(self.peak_rss, total_rss)
        if total_pss is not None:
            self.peak_pss = max(self.peak_pss, total_pss)
        elapsed = time.monotonic() - self.started
        timestamp = (
            datetime.now(timezone.utc)
            .isoformat(timespec="milliseconds")
            .replace("+00:00", "Z")
        )
        # Flush every sample: a stopped test must not lose its whole measurement.
        self.csv.writerow(
            [
                timestamp,
                f"{elapsed:.3f}",
                *values,
                len(unique),
                total_rss,
                total_pss if total_pss is not None else "",
                readable,
                capacity,
                available if available is not None else "",
            ]
        )
        self.writer.flush()
        self.samples += 1
        return elapsed

    def finish(self):
        if self.finished:
            return
        self.finished = True
        elapsed = self.sample()
        self.writer.close()
        print(
            json.dumps(
                {
                    "samples": self.samples,
                    "seconds": elapsed,
                    "groups": self.groups,
                    "peaks": self.peaks,
                    "totalPeakRssKb": self.peak_rss,
                    "totalPeakPssKb": self.peak_pss or None,
                    "hostMinAvailableKb": self.min_available,
                    "note": NOTE,
                },
                indent=2,
            )
        )


def main(argv):
    if len(argv) < 3:
        print(
            "Usage: memory_sample.py OUT.csv SECONDS launcher=PID editor=PID browser=PID",
            file=sys.stderr,
        )
        return 2
    output = argv[0]
    try:
        duration = float(argv[1])
    except ValueError:
        duration = float("nan")
    groups = []
    try:
        if not duration > 0:
            raise ValueError("SECONDS must be positive")
        for spec in argv[2:]:
            match = SPEC.fullmatch(spec)
            if not match:
                raise ValueError(f"Expected name=PID, got {spec}")
            groups.append({"name": match.group(1), "pid": int(match.group(2))})
        if len({group["name"] for group in groups}) != len(groups):
            raise ValueError("Duplicate group name")
    except ValueError as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 2

    sampler = Sampler(Path(output), groups)
    stopped = {"requested": False}

    def stop(_signum, _frame):
        stopped["requested"] = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    sampler.sample()
    while not stopped["requested"]:
        time.sleep(INTERVAL_SECONDS)
        if sampler.sample() >= duration:
            break
    sampler.finish()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
