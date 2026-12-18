#!/usr/bin/env python3
"""census_gate.py - the two lists a build has to answer before it produces an artifact.

WHY TWO. "Every branch accounted for" is not "every requested fix shipped". A fix can be asked for,
worked, handed over as a patch, and then die in a message - no branch ever carries it. So the gate is a
BRANCH census and a PATCH inventory, and a build that cannot answer both does not go out.

THE THREE STATES, and nothing else counts:
  LANDED   the content is on main. For a branch this is CHECKED (rev-list main..sha is 0), not trusted.
  DROPPED  deliberately not landed, with the reason in the record.
  OPEN     still to come, with an OWNER and a verdict. An OPEN row with no owner is a block.
A head or a patch that is in none of those states is a block. So is a LANDED claim the check contradicts.

THE RECORD IS IN THE TREE (census_branches.tsv, census_patches.tsv, beside this file) because a census
that lives in a message is the thing this gate exists to replace. The patch list is written WHEN THE
PATCH IS HANDED OVER - it is not reconstructed later, because a patch's post-image stops matching once a
later commit touches the same file, so a reconstruction would report OPEN for work that landed.

USAGE
  python3 game/tests/duel_harness/census_gate.py            # both lists, exit 1 on any block
  python3 game/tests/duel_harness/census_gate.py --offline  # branches from the local remote-tracking refs
  python3 game/tests/duel_harness/census_gate.py --quiet    # only the summary lines and the blocks

WHAT IT PRINTS IS WHAT GOES IN THE BUILD MESSAGE. A gate that runs but does not say what it saw is the
same as a census nobody reads.
"""
import argparse
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
VERDICTS = ("LANDED", "DROPPED", "OPEN")


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo)] + list(args), capture_output=True, text=True)


def read_rows(path, columns):
    """A TSV with a '#' header, blank lines and comments ignored. Column names are checked, not assumed."""
    if not path.is_file():
        return None, []
    rows = []
    header = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        if line.startswith("#"):
            if header is None and "\t" in line:
                header = [c.strip() for c in line.lstrip("# ").split("\t")]
            continue
        cells = line.split("\t")
        if header is None:
            raise SystemExit("%s: no header row" % path)
        row = {header[i]: (cells[i].strip() if i < len(cells) else "") for i in range(len(header))}
        rows.append(row)
    missing = [c for c in columns if header is None or c not in header]
    if missing:
        raise SystemExit("%s: header is missing %s (read %s)" % (path, missing, header))
    return header, rows


def remote_heads(repo, offline):
    if offline:
        out = git(repo, "for-each-ref", "--format=%(objectname) %(refname:short)", "refs/remotes/origin").stdout
        heads = []
        for line in out.splitlines():
            sha, _, name = line.partition(" ")
            name = name.replace("origin/", "", 1)
            if name and name != "HEAD":
                heads.append((name, sha))
        return heads
    out = git(repo, "ls-remote", "--heads", "origin").stdout
    heads = []
    for line in out.splitlines():
        sha, _, ref = line.partition("\t")
        heads.append((ref.replace("refs/heads/", ""), sha))
    return heads


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="", help="repository root; found with git when omitted")
    ap.add_argument("--offline", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()
    if args.repo:
        repo = pathlib.Path(args.repo)
    else:
        probe = subprocess.run(["git", "-C", str(HERE), "rev-parse", "--show-toplevel"],
                               capture_output=True, text=True)
        if probe.returncode != 0:
            raise SystemExit("cannot find the repository from %s - pass --repo" % HERE)
        repo = pathlib.Path(probe.stdout.strip())

    blocks = []
    notes = []

    main_sha = git(repo, "rev-parse", "HEAD").stdout.strip()
    if not main_sha:
        raise SystemExit("not a git tree: %s" % repo)

    # ---------------- branches
    _, rows = read_rows(HERE / "census_branches.tsv", ("head", "verdict", "owner", "evidence"))
    known = {r["head"]: r for r in rows}
    heads = remote_heads(repo, args.offline)
    names = sorted(n for n, _ in heads if n != "main")
    print("BRANCH CENSUS  main=%s  heads=%d  recorded=%d" % (main_sha[:8], len(names), len(known)))
    tally = {v: 0 for v in VERDICTS}
    for name in names:
        sha = dict(heads)[name]
        row = known.get(name)
        if row is None:
            blocks.append("BRANCH %s (%s) is in NONE of the three states - no row in census_branches.tsv" % (name, sha[:8]))
            print("  BLOCK  %-34s %s  not recorded" % (name, sha[:8]))
            continue
        verdict = row["verdict"].upper()
        if verdict not in VERDICTS:
            blocks.append("BRANCH %s has verdict %r, which is not one of %s" % (name, row["verdict"], "/".join(VERDICTS)))
            print("  BLOCK  %-34s %s  verdict %r" % (name, sha[:8], row["verdict"]))
            continue
        tally[verdict] += 1
        if verdict == "LANDED":
            # TWO PROOFS, and the second is not a fourth state: a branch is LANDED when main contains its
            # commits (ancestry), or when every commit has an upstream equivalent by patch id (git cherry),
            # which is how a branch that landed under a different SHA reads. A LANDED claim neither proof
            # supports is a block - that is the point of checking rather than trusting.
            ahead = git(repo, "rev-list", "--count", "%s..%s" % (main_sha, sha)).stdout.strip()
            if ahead != "0":
                cherry = git(repo, "cherry", main_sha, sha)
                if cherry.returncode != 0:
                    blocks.append("BRANCH %s is recorded LANDED, carries %s commit(s) not on main, and git cherry cannot compare it (%s)" % (name, ahead, cherry.stderr.strip()[:60]))
                    print("  BLOCK  %-34s %s  recorded LANDED, ahead=%s, cherry failed" % (name, sha[:8], ahead))
                    continue
                unlanded = [l for l in cherry.stdout.splitlines() if l.startswith("+")]
                if unlanded:
                    blocks.append("BRANCH %s is recorded LANDED but %d of its %s commit(s) have no equivalent on main" % (name, len(unlanded), ahead))
                    print("  BLOCK  %-34s %s  recorded LANDED, %d commit(s) with no equivalent on main" % (name, sha[:8], len(unlanded)))
                    continue
                if not args.quiet:
                    print("  LANDED %-34s %s  every commit has an upstream equivalent (git cherry, %s ahead by SHA)" % (name, sha[:8], ahead))
                tally[verdict] += 1
                continue
        if verdict == "OPEN" and not row["owner"].strip():
            blocks.append("BRANCH %s is OPEN with no owner" % name)
            print("  BLOCK  %-34s %s  OPEN, no owner" % (name, sha[:8]))
            continue
        if verdict == "DROPPED" and not row["evidence"].strip():
            blocks.append("BRANCH %s is DROPPED with no reason" % name)
            print("  BLOCK  %-34s %s  DROPPED, no reason" % (name, sha[:8]))
            continue
        if not args.quiet:
            extra = row["owner"] or row["evidence"]
            print("  %-6s %-34s %s  %s" % (verdict, name, sha[:8], extra[:110]))
    for name in sorted(set(known) - set(names)):
        notes.append("recorded head %s is no longer on the remote (%s)" % (name, known[name]["verdict"]))
        if not args.quiet:
            print("  STALE  %-34s recorded %s, head gone" % (name, known[name]["verdict"]))
    print("  BRANCHES LANDED=%d DROPPED=%d OPEN=%d" % (tally["LANDED"], tally["DROPPED"], tally["OPEN"]))

    # ---------------- patches
    _, prows = read_rows(HERE / "census_patches.tsv", ("patch", "md5", "handed", "verdict", "landing", "owner", "evidence"))
    ptally = {v: 0 for v in VERDICTS}
    print("PATCH INVENTORY  recorded=%d" % len(prows))
    for row in prows:
        verdict = row["verdict"].upper()
        name = row["patch"]
        if verdict not in VERDICTS:
            blocks.append("PATCH %s has verdict %r" % (name, row["verdict"]))
            print("  BLOCK  %-44s verdict %r" % (name, row["verdict"]))
            continue
        ptally[verdict] += 1
        if verdict == "LANDED":
            for commit in [c.strip() for c in row["landing"].replace(",", " ").split() if c.strip()]:
                anc = git(repo, "merge-base", "--is-ancestor", commit, main_sha).returncode == 0
                if not anc:
                    blocks.append("PATCH %s is recorded LANDED at %s, which is not an ancestor of HEAD" % (name, commit))
                    print("  BLOCK  %-44s recorded LANDED at %s, not on main" % (name, commit))
                    break
        elif verdict == "OPEN":
            if not row["owner"].strip():
                blocks.append("PATCH %s is OPEN with no owner" % name)
                print("  BLOCK  %-44s OPEN, no owner" % name)
        elif not row["evidence"].strip():
            blocks.append("PATCH %s is DROPPED with no reason" % name)
            print("  BLOCK  %-44s DROPPED, no reason" % name)
        if not args.quiet and verdict in VERDICTS:
            extra = row["owner"] or row["landing"] or row["evidence"]
            print("  %-6s %-44s %s" % (verdict, name, extra[:110]))
    print("  PATCHES LANDED=%d DROPPED=%d OPEN=%d" % (ptally["LANDED"], ptally["DROPPED"], ptally["OPEN"]))

    for n in notes:
        print("  NOTE   %s" % n)
    if blocks:
        print()
        print("CENSUS GATE: BLOCKED - %d item(s) in none of the three states, or a claim the check contradicts" % len(blocks))
        for b in blocks:
            print("  - %s" % b)
        return 1
    print()
    print("CENSUS GATE: PASS - every head and every handed-over patch is LANDED, DROPPED with a reason, or OPEN with an owner")
    return 0


if __name__ == "__main__":
    sys.exit(main())
