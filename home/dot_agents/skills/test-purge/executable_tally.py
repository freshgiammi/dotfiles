#!/usr/bin/env python3
"""Sum up runs.sh folders: wall time, tests, and every test that failed in any run. tally.py <dir>...

Reads vitest and jest JSON reports. Without one, wall times and exit codes still count.
"""
import collections, json, os, statistics, sys

for d in sys.argv[1:]:
    runs = [l.split("\t") for l in open(os.path.join(d, "times.tsv")).read().splitlines()]
    fails, tests, files = collections.Counter(), "?", "?"
    for i, _, _ in runs:
        path = os.path.join(d, f"r{i}.json")
        if not os.path.exists(path):
            continue
        report = json.load(open(path))
        tests, files = report["numTotalTests"], len(report["testResults"])
        for f in report["testResults"]:
            bad = [a["fullName"] for a in f["assertionResults"] if a["status"] == "failed"]
            # A file that fails to load reports no test of its own.
            for name in bad or (["(the file itself)"] if f["status"] == "failed" else []):
                fails[f"{f['name']} > {name}"] += 1
    walls = [float(w) for _, _, w in runs]
    red = sum(code != "0" for _, code, _ in runs)
    print(f"{d}: {len(runs)} runs, {red} failed, wall median {statistics.median(walls):.1f}s ({min(walls):.1f} to {max(walls):.1f}), {tests} tests, {files} files")
    for name, n in fails.most_common():
        print(f"  {n} of {len(runs)}  {name}")
