# patches/ - unpushed product work, kept as files so it does not depend on a worktree

A freeze on builds does not freeze the record. While builds are held, product commits cannot go to a
building ref, so they sit in individual worktrees - and this repo has already lost work that way
twice: a commit that existed in no ref on any branch had to be re-cut from scratch, and a patch that
sat in a filesystem for seven hours was never routed at all.

So every piece of unpushed product work lands here as a named patch file, with its md5, so that
nothing depends on a worktree surviving.

## What belongs here

Product code that is committed but cannot be pushed because a push would build: anything under
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/**` outside `game/tests/**`, plus asset and pack data.
Nothing else. Harness, tests and docs are outside the build filter and go to the branch as normal.

## Format

    <nnnn>-<slug>-<short-sha>.patch

`nnnn` is the next free number, `<short-sha>` is the commit the patch reproduces. Each file is
`git format-patch -1 <sha> --stdout`, so it applies with `git am` and keeps its author and message.

Every entry is listed in `INDEX.md` with: the md5 of the file as committed, the commit it
reproduces, the tree it was cut from, what it is waiting on, and its state. An entry whose state
changes gets its row updated in the same commit that changes it - a patch directory that lists a
patch as held after it landed is the same class of thing as a green that tests nothing.

## Applying one

    md5sum -c <(echo "<md5>  patches/<file>.patch")
    git am --3way patches/<file>.patch

Check the md5 first: an exported patch that does not match its row is a patch whose content nobody
has verified, and the row is the only thing that says what it is.

## What this is not

Not a second branch. Do not create a ref for held work without asking - a branch name that happens to
match a workflow trigger builds, and the point of this directory is that it cannot.
