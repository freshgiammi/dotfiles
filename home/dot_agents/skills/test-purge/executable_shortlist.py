#!/usr/bin/env python3
"""Rank tests worth a model's reading, without a model. Leads, never verdicts.

shortlist.py <repo> <test dir>... --out DIR [--report run.json] [--good good.txt] [--share 0.2] [--packs N]

Writes DIR/ranked.tsv (every test) and DIR/pack-1.md .. pack-N.md: the best candidates up to that share of all test lines, bodies
included, each beside the test it most resembles, so a reader opens few other files.
--report  a vitest or jest JSON report, for the milliseconds of each test
--good    lines of "path > title" for tests that caught real mistakes: never listed
"""
import argparse, collections, json, math, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.realpath(__file__))
INVENTORY = os.path.join(HERE, "..", "write-better-tests", "inventory.sh")
TEST_FILE = re.compile(r"(\.(test|spec)\.[a-z]+|_test\.(go|py)|(^|/)test_[^/]*\.py|/tests/.*\.rs)$")
WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]{2,}")


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, errors="replace").stdout


def tests_of(repo, dirs):
    files = [f for f in git(repo, "ls-files", "--", *dirs).splitlines() if TEST_FILE.search(f)]
    out = []
    for i in range(0, len(files), 200):
        run = subprocess.run(["bash", INVENTORY, "tests", *files[i:i + 200]], cwd=repo, capture_output=True, text=True, errors="replace")
        if run.returncode:
            sys.exit(run.stderr)
        for row in run.stdout.splitlines():
            where, asserts, flags, title = row.split("\t", 3)
            path, line = where.rsplit(":", 1)
            out.append(dict(file=path, line=int(line), asserts=int(asserts), flags=set(flags.split(",")) - {"-"}, title=title))
    by_file = collections.defaultdict(list)
    for t in out:
        by_file[t["file"]].append(t)
    for path, ts in by_file.items():
        lines = open(os.path.join(repo, path), errors="replace").read().split("\n")
        for t, after in zip(ts, ts[1:] + [None]):
            body = lines[t["line"] - 1:(after["line"] - 1 if after else len(lines))]
            while body and not body[-1].strip():
                body.pop()
            t["body"] = body
    return out


def born_with_fix(repo, tests):
    """The commit that wrote each test's first line; a fix commit means the test guards a bug that happened."""
    by_file = collections.defaultdict(dict)
    for t in tests:
        by_file[t["file"]][t["line"]] = t

    def blame(path):
        subject, line, want = "", 0, by_file[path]
        for row in git(repo, "blame", "--line-porcelain", "--", path).split("\n"):
            head = re.match(r"^[0-9a-f]{40} \d+ (\d+)", row)
            if head:
                line = int(head[1])
            elif row.startswith("summary "):
                subject = row[8:]
            elif row.startswith("\t") and line in want:
                want[line]["fix"] = bool(re.match(r"(fix|revert|hotfix)\b|.*\b(bug|regression)\b", subject, re.I))

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(blame, by_file))


def twins(tests):
    """Each test's nearest other test by shared rare words, 0 to 1."""
    bags = [collections.Counter(WORD.findall(" ".join(t["body"]))) for t in tests]
    df = collections.Counter(w for b in bags for w in b)
    n = len(tests)
    vectors, index = [], collections.defaultdict(list)
    for i, b in enumerate(bags):
        v = {w: (1 + math.log(c)) * math.log(n / df[w]) for w, c in b.items() if 1 < df[w] < max(10, n * 0.05)}
        size = math.sqrt(sum(x * x for x in v.values())) or 1
        v = {w: x / size for w, x in v.items()}
        vectors.append(v)
        for w, x in v.items():
            index[w].append((i, x))
    for i, v in enumerate(vectors):
        near = collections.Counter()
        for w, x in v.items():
            for j, y in index[w]:
                if j != i:
                    near[j] += x * y
        j, s = near.most_common(1)[0] if near else (None, 0)
        tests[i]["twin"], tests[i]["like"] = j, s


def main():
    p = argparse.ArgumentParser()
    p.add_argument("repo"); p.add_argument("dirs", nargs="+"); p.add_argument("--out", required=True)
    p.add_argument("--report"); p.add_argument("--good"); p.add_argument("--share", type=float, default=0.2)
    p.add_argument("--packs", type=int, default=3)
    a = p.parse_args()
    repo = os.path.realpath(a.repo)
    tests = tests_of(repo, a.dirs)
    if not tests:
        sys.exit("no tests found")
    born_with_fix(repo, tests)
    twins(tests)
    ms, known = {}, {t["file"] for t in tests}
    if a.report:
        for f in json.load(open(a.report))["testResults"]:
            # The report may come from another checkout of the same repo, so the path is matched by its tail.
            parts = f["name"].split("/")
            path = next((q for q in ("/".join(parts[i:]) for i in range(len(parts))) if q in known), None)
            for r in f["assertionResults"]:
                ms[path, r["title"]] = ms.get((path, r["title"]), 0) + (r.get("duration") or 0)
    good = set(open(a.good).read().split("\n")) if a.good else set()
    for t in tests:
        t["ms"] = ms.get((t["file"], t["title"]), 0)
        t["good"] = f'{t["file"]} > {t["title"]}' in good
        score(t)
    os.makedirs(a.out, exist_ok=True)
    ranked = sorted(tests, key=lambda t: -t["score"])
    with open(os.path.join(a.out, "ranked.tsv"), "w") as out:
        out.write("score\tlines\tms\tfix\tgood\tlike\tflags\ttest\ttwin\n")
        for t in ranked:
            twin = tests[t["twin"]] if t["twin"] is not None else None
            out.write(f'{t["score"]:.2f}\t{len(t["body"])}\t{t["ms"]:.0f}\t{int(t.get("fix", 0))}\t{int(t["good"])}\t{t["like"]:.2f}\t{",".join(sorted(t["flags"])) or "-"}\t{t["file"]}:{t["line"]} > {t["title"]}\t{twin["file"] + ":" + str(twin["line"]) if twin else ""}\n')
    chosen, used, budget = [], 0, a.share * sum(len(t["body"]) for t in tests)
    for t in ranked:
        if t["good"] or used + len(t["body"]) > budget:
            continue
        chosen.append(t); used += len(t["body"])
    packs(a, tests, chosen)
    size = sum(os.path.getsize(os.path.join(a.out, f"pack-{k}.md")) for k in range(1, a.packs + 1))
    print(f"{len(tests)} tests, {sum(len(t['body']) for t in tests)} lines; shortlist {len(chosen)} tests, {used} lines")
    print(f"{a.packs} packs in {a.out}, about {size // 3500}k tokens to read once")


def score(t):
    s = 2 * t["like"]
    s += 0.6 * ("SEQ" in t["flags"]) + 0.5 * ("COUNT" in t["flags"]) + 0.4 * ("SNAP" in t["flags"]) + 0.3 * ("THIN" in t["flags"])
    s += min(1.0, math.log10(1 + t["ms"] / 100))
    s -= 0.5 * bool(t.get("fix"))
    t["score"] = s


def packs(a, tests, chosen):
    files = collections.defaultdict(list)
    for t in chosen:
        files[t["file"]].append(t)
    buckets = [[] for _ in range(a.packs)]
    # Neighbouring folders stay together: a duplicate is usually next door.
    order, total, filled = sorted(files), sum(len(t["body"]) for t in chosen), 0
    for path in order:
        k = min(a.packs - 1, filled * a.packs // max(1, total))
        buckets[k].append(path)
        filled += sum(len(t["body"]) for t in files[path])
    for k, paths in enumerate(buckets, 1):
        with open(os.path.join(a.out, f"pack-{k}.md"), "w") as out:
            for path in paths:
                out.write(f"\n## {path}\n")
                for t in sorted(files[path], key=lambda t: t["line"]):
                    twin = tests[t["twin"]] if t["twin"] is not None and t["like"] > 0.35 else None
                    near = f' | like {t["like"]:.2f}: {twin["file"]}:{twin["line"]} > {twin["title"]}' if twin else ""
                    out.write(f'\n### {t["line"]} {t["title"]}\n{t["ms"]:.0f} ms | {",".join(sorted(t["flags"])) or "-"}{" | born with a fix" if t.get("fix") else ""}{near}\n')
                    out.write("\n".join(t["body"]) + "\n")


if __name__ == "__main__":
    main()
