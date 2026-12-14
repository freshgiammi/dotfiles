#!/usr/bin/env python3
"""Collect the user's own prompts and feedback memories for distill-agents-md.

Global scope by default; --project <path> narrows to one repo (its worktrees
and checkouts included, matched by git remote or root). Writes into --out:
chunk<N>.txt (prompts, oldest first), feedback.txt (feedback memories in
scope), projects.txt (repo and owner names the file must not carry). Prints a
JSON summary with the scope's paths: target, link, backup, findings, baseline.

--since auto reads the `distilled-through` marker from the scope's findings.
"""
import argparse, datetime, glob, json, os, re, sys

HOME = os.path.expanduser("~")
CLAUDE = os.path.join(HOME, ".claude")
DISTILL = os.path.join(HOME, ".agents", "distill")
MARKER = re.compile(r"distilled-through:\s*(\S+)")
ALIASES = re.compile(r"aliases:\s*([^>]*?)\s*-->")
_ident = {}


def git_root(path):
    d = path
    while d and d not in ("/", HOME):
        if os.path.exists(os.path.join(d, ".git")):
            return d
        d = os.path.dirname(d)
    return None


def remotes(root):
    git = os.path.join(root, ".git")
    if os.path.isfile(git):  # worktree: the main repo's config holds the remotes
        m = re.search(r"gitdir:\s*(.+)", open(git).read())
        git = m.group(1).strip().split("/worktrees/")[0] if m else git
    try:
        cfg = open(os.path.join(git, "config")).read()
    except OSError:
        return set()
    out = set()
    for url in re.findall(r"url\s*=\s*(\S+)", cfg):
        m = re.search(r"[:/]([\w.-]+)/([\w.-]+?)(?:\.git)?$", url)
        if m:
            out.add(m.groups())
    return out


def ident(path):
    """(root, {(owner, repo)}, base name) for a path, or None when off disk or not a repo."""
    if path not in _ident:
        root = git_root(path) if path and os.path.isdir(path) else None
        _ident[path] = (root, remotes(root), re.sub(r"-\d+$", "", os.path.basename(root))) if root else None
    return _ident[path]


def same_repo(path, target, aliases=()):
    i = ident(path)
    if i:
        return i[0] == target[0] or bool(i[1] & target[1]) or i[2] in aliases
    # off disk (deleted worktree, renamed repo): fall back to the folder name, minus a numeric suffix
    base = re.sub(r"-\d+$", "", os.path.basename((path or "").rstrip("/")))
    return base == target[2] or base in aliases


def text_of(content):
    if isinstance(content, list):
        return "\n".join(x.get("text", "") for x in content if isinstance(x, dict) and x.get("type") == "text")
    return content if isinstance(content, str) else ""


def keep(c):
    return (
        len(c) >= 8
        and not c.startswith(("<", "/", "Caveat", "[Request interrupted"))
        and "This session is being continued" not in c
    )


def scope_paths(target):
    if not target:
        return {
            "scope": "global",
            "target": os.path.join(HOME, ".agents", "AGENTS.md"),
            "link": os.path.join(CLAUDE, "CLAUDE.md"),
            "slug": "global",
        }
    root, rem, base = target
    return {
        "scope": "project",
        "target": os.path.join(root, "AGENTS.md"),
        "link": os.path.join(root, "CLAUDE.md"),
        "slug": "-".join(sorted(rem)[0]) if rem else base,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--project", help="a path inside the repo to distill; omit for the global file")
    ap.add_argument("--since", default="auto", help="ISO timestamp, 'auto' (findings marker) or 'all'")
    ap.add_argument("--alias", action="append", default=[], help="a former name of the repo (renamed or re-created); repeatable, remembered in findings")
    ap.add_argument("--chunk-bytes", type=int, default=275_000)
    a = ap.parse_args()

    target = None
    if a.project:
        target = ident(os.path.abspath(os.path.expanduser(a.project)))
        if not target:
            sys.exit(f"not inside a git repo: {a.project}")
    p = scope_paths(target)
    p["findings"] = os.path.join(DISTILL, p["slug"] + ".md")
    p["backup"] = os.path.join(DISTILL, p["slug"] + ".AGENTS.md.bak")
    # what the draft builds on: AGENTS.md, plus CLAUDE.md when it is a separate real file
    p["baseline"] = [f for f in (p["target"], p["link"]) if os.path.isfile(f) and not os.path.islink(f)]
    if os.path.islink(p["link"]) and os.path.realpath(p["link"]) != os.path.realpath(p["target"]):
        p["baseline"].append(os.path.realpath(p["link"]))

    try:
        head = open(p["findings"]).read(2000)
    except OSError:
        head = ""
    m = ALIASES.search(head)
    aliases = sorted(set(a.alias) | set(m.group(1).split() if m else ()))
    p["aliases"] = aliases
    since = a.since
    if since == "auto":
        m = MARKER.search(head)
        since = m.group(1) if m else None
    elif since == "all":
        since = None

    os.makedirs(a.out, exist_ok=True)
    seen, rows, cwds, mem_dirs = set(), [], set(), set()

    def add(ts, proj_dir, c, cwd):
        c = c.strip()
        if cwd:
            cwds.add(cwd)
        if target and not same_repo(cwd, target, aliases):
            return
        if proj_dir:
            mem_dirs.add(proj_dir)
        if not keep(c) or (since and ts and ts[:16] <= since[:16]):
            return
        key = c[:300]
        if key in seen:
            return
        seen.add(key)
        rows.append((ts, os.path.basename(cwd or ""), c if len(c) <= 2500 else c[:2500] + " …[cut]"))

    for f in glob.glob(os.path.join(CLAUDE, "projects", "*", "*.jsonl")):
        proj_dir = os.path.dirname(f)
        for line in open(f, errors="ignore"):
            try:
                d = json.loads(line)
            except ValueError:
                continue
            if d.get("type") != "user" or d.get("isMeta") or d.get("isSidechain"):
                continue
            add(d.get("timestamp", ""), proj_dir, text_of(d.get("message", {}).get("content")), d.get("cwd"))

    hist = os.path.join(CLAUDE, "history.jsonl")
    if os.path.exists(hist):
        for line in open(hist, errors="ignore"):
            try:
                d = json.loads(line)
            except ValueError:
                continue
            ts = datetime.datetime.fromtimestamp(d["timestamp"] / 1000, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M")
            add(ts, None, d.get("display", ""), d.get("project"))

    rows.sort()
    chunks, cur = [], ""
    for ts, proj, c in rows:
        cur += f"### {ts[:16]} | {proj}\n{c}\n\n"
        if len(cur) >= a.chunk_bytes:
            chunks.append(cur)
            cur = ""
    if cur:
        chunks.append(cur)
    for i, c in enumerate(chunks, 1):
        open(os.path.join(a.out, f"chunk{i}.txt"), "w").write(c)

    # global scope reads every project's feedback; project scope only the memory of its own sessions
    with open(os.path.join(a.out, "feedback.txt"), "w") as fh:
        for f in sorted(glob.glob(os.path.join(CLAUDE, "projects", "*", "memory", "feedback*.md"))):
            if target and os.path.dirname(os.path.dirname(f)) not in mem_dirs:
                continue
            body = open(f, errors="ignore").read()
            parts = body.split("---", 2)
            fh.write(f"=== {f.split('/projects/')[1]}\n{parts[2] if len(parts) == 3 else body}\n")

    # names the file must not carry: every repo and owner seen, minus the project's own
    names = set()
    for cwd in cwds:
        i = ident(cwd)
        if i and not (target and (i[0] == target[0] or i[1] & target[1] or i[2] in aliases)):
            names.add(i[2])
            for owner, repo in i[1]:
                names.update((owner, repo))
    if target:
        names -= {target[2], *aliases, *(x for pair in target[1] for x in pair)}
    else:  # former names of repos no longer on disk, as recorded by earlier project runs
        for f in glob.glob(os.path.join(DISTILL, "*.md")):
            m = ALIASES.search(open(f).read(2000))
            names.update(m.group(1).split() if m else ())
    names = sorted(n for n in names if len(n) > 2 and not n.isdigit())
    open(os.path.join(a.out, "projects.txt"), "w").write("\n".join(names) + "\n")

    print(json.dumps({
        **{k: v for k, v in p.items() if k != "slug"},
        "since": since, "prompts": len(rows), "chunks": len(chunks),
        "first": rows[0][0][:16] if rows else None, "last": rows[-1][0][:16] if rows else None,
        "out": a.out,
    }, indent=1))


if __name__ == "__main__":
    sys.exit(main())
