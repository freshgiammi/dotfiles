#!/usr/bin/env python3
"""Mechanical checks for a global CLAUDE.md draft. Exit 1 on any failure.

Usage: check.py <draft> [--projects projects.txt] [--baseline <installed file>] [--root <repo root>]
"""
import argparse, os, re, sys

ap = argparse.ArgumentParser()
ap.add_argument("draft")
ap.add_argument("--projects")
ap.add_argument("--baseline", help="the installed file, for the growth check")
ap.add_argument("--root", help="directory relative pointers resolve from (the repo root for a project file)")
a = ap.parse_args()

text = open(a.draft).read()
lines = text.splitlines()
fails, notes = [], []

dashes = [i + 1 for i, l in enumerate(lines) if "—" in l]
if dashes:
    fails.append(f"em dashes on lines {dashes}")

if a.projects and os.path.exists(a.projects):
    for name in filter(None, open(a.projects).read().split()):
        hits = [i + 1 for i, l in enumerate(lines) if re.search(rf"(?<![\w/.-]){re.escape(name)}(?![\w-])", l, re.I)]
        if hits:
            fails.append(f"project name '{name}' on lines {hits}")

for ref in re.findall(r"[@`]?(~/[\w./-]+\.md)", text):
    if not os.path.exists(os.path.expanduser(ref)):
        fails.append(f"pointer does not resolve: {ref}")
if a.root:
    links = re.findall(r"\]\(((?![~/]|https?:)[^)#\s]+\.md)", text)
    paths = re.findall(r"`((?![~/])[\w.-]+/[\w./-]+\.md)`", text)
    for ref in sorted(set(links + paths)):
        if not os.path.exists(os.path.join(a.root, ref)):
            fails.append(f"pointer does not resolve from {a.root}: {ref}")

prose = [l for l in lines if l.strip() and not l.lstrip().startswith(("#", "|", "-", "*", "```")) and not re.match(r"\s*\d+\.", l)]
bullets = [l for l in lines if re.match(r"\s*[-*] ", l)]
notes.append(f"{len(prose)} prose lines, {len(bullets)} bullet lines")
if bullets and len(bullets) > len(prose) / 2:
    fails.append("bullet-heavy: lay sections out as paragraphs; bullets only for genuine lists")

size = len(text.encode())
if a.baseline and os.path.exists(a.baseline) and os.path.realpath(a.baseline) != os.path.realpath(a.draft):
    base = len(open(a.baseline).read().encode())
    notes.append(f"{size} bytes vs baseline {base} ({(size - base) * 100 // max(base, 1):+d}%)")
    if size > base * 1.25:
        fails.append("grew more than 25% over the installed file: prune before adding")
else:
    notes.append(f"{size} bytes")

for n in notes:
    print("note:", n)
for f in fails:
    print("FAIL:", f)
print("ok" if not fails else f"{len(fails)} failure(s)")
sys.exit(1 if fails else 0)
