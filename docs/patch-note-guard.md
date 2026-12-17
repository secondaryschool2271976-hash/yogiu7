# The patch note line: what the guard is, what it is not, and the path we did not take

Written 2026-12-17 08:20, while patch 14 was staged and held for one Arabic line. Kept in the tree
rather than in a message, because the next person to feel blocked by this guard will otherwise
re-derive the same three questions and may answer them the convenient way.

## The guard

`tools/patch/make_patch.py` refuses to build a patch without a note:
- `--notes` is argparse-required (`make_patch.py:163`).
- `validate_notes()` (`:93`) rejects empty, a second line, more than 200 characters, a hex literal
  such as `0xaa`, a commit sha, a file path or source file name, an identifier with underscores,
  and a note that is pure ASCII.
- `.github/workflows/patch-release.yml` passes `--notes "$NOTES"` (`:167`) and recomputes
  `sha256(notes)` for its own verification (`:181-184`), so an empty input fails the run rather
  than producing something unsigned or invented.

WHY IT EXISTS, in the tool's own words: on 2026-12-14 a rendered dialog showed
"وضع البطاقة في منطقة 0xaa" inside Arabic prose, because a commit subject had been pasted into
`--notes`. A player reads that screen. The guard is a forcing function: a patch cannot say nothing,
and it cannot say jargon.

## What the guard is NOT: the format does not require the line

Established 2026-12-17 by reading the validator and the client, not the schema alone:
- `notes` is an ordinary key in a plain-JSON manifest (`make_patch.py:257`). The signature covers
  `sha256(notes)` as one of seven lines (`:118-131`), so an EMPTY string is signable and verifiable
  like any other. No schema rule requires it to be non-empty.
- The client reads it defensively twice: `str(PatchFetch.manifest.get("notes", ""))` at
  `game/autoload/patch_boot.gd:223` (the dialog) and `:339` (the signature check). A manifest with
  no `notes` key at all does not crash either path.
- `game/scenes/launcher/update_dialog.gd:128-132` `present()` does `_notes.text = notes` and then
  `_notes.visible = notes != ""`. An empty note HIDES the label - no blank gap, no placeholder. The
  player sees the headline, the byte counter, the bar, and the two status sentences that belong to
  the dialog itself.

## Carrying the previous patch's line forward is a lie and is not part of this path

The dialog shows the manifest's line while THAT patch mounts. A carried-forward line would describe
patch 13's content on the screen that says patch 14 just installed - a sentence about different
work, in the owner's voice, next to the wrong update. It is technically possible (the signature
would cover that string) and it is not an option.

## The path we prepared and did NOT apply

If the owner decides that mounting a patch silently is better than waiting, this is the whole
change. It is written here so it is one command and no re-derivation, and it is UNRUN.

1. `tools/patch/make_patch.py`: make `--notes` optional and let `validate_notes` pass on empty,
   keeping every other rejection for any note that IS supplied.

       -    ap.add_argument("--notes", required=True,
       +    ap.add_argument("--notes", default="",
        ...)
        def validate_notes(notes):
            text = (notes or "").strip()
       +    if text == "":
       +        return None

2. `.github/workflows/patch-release.yml`: nothing to change. `NOTES: ${{ inputs.notes }}` already
   passes an empty string through, and the hash it recomputes for verification would be
   `sha256("")`, which the client computes the same way.

WHAT IT GIVES UP: the forcing function. Today the tool cannot produce a patch that says nothing;
after the change, a lane can. WHAT IT KEEPS: the jargon guard, which still applies whenever a note
is supplied.

WHY IT WAS NOT TAKEN ON 2026-12-17: the only reason on the table was that waiting was inconvenient
that morning, and weakening the one guard that makes every patch say something, to save two hours,
is the mistake the guard exists to prevent. The owner's condition for revisiting it: if the note is
still unwritten that afternoon AND a player-facing fix is stuck behind it, revisit with the cost
stated plainly.
