# summon_shot: what this cell measures, and what it cost to make it honest

The question: for each way a card can be summoned, is the card drawn in its destination zone on the
field from the frame the summon starts, with the zone not hidden while the card is there?

The pass rule is two numbers, the same for every case: no frame where the zone has no ink, and no frame
where the zone is hidden while the card is there. Nothing is exempt. A case that needs an exemption is
a case that has not been fixed.

## Run it

    cd <game root>
    xvfb-run -a -s "-screen 0 1280x800x24" <godot 4.7> --path . res://tests/summon_shot/summon_shot.tscn \
        -- --data=<data dir> --out=<png dir> [--only=CASE] [--viewer=1] [--game=yugi|kaiba|joey]

`--viewer=1` drives the real replay_viewer node. Without it the rig mounts the field visual, a resting
card layer copied from replay_viewer.gd:1096-1102 and the presentation, which is a reimplementation and
will disagree with the real screen. Every verdict in this directory was taken with `--viewer=1`.

Each case prints one CELL line: pass, count of blank frames and their list, blank frames split into
before-landing and after-table-sync, hidden-while-present frames, and the first frame with zone ink.
A SHOTUNIQ line follows it: how many objects on the board carry that card, and how many distinct table
states the destination zone took over the last thirty frames. One and one, or the end of the effect is
re-placing or re-animating something.

## The lesson, three times over

A rig that reimplements a draw rule will always be missing the branch it did not think of. The cure
found here, every time, was to drive the real node instead of copying it.

1. Presentation only, no field visual: every blank frame was a flat frame. "The board is empty" was the
   capture, not the game.
2. Field visual mounted, resting card layer missing: cards that were drawn by the viewer's resting rule
   read as absent. Same class, one layer down.
3. Resting layer mounted: it skips cards in the "moving" state, which the real viewer draws on its own
   path, so a covered frame read as a hole and produced a "one frame gap" that does not exist. That note
   was written into game code and reverted when the real viewer showed no gap.
4. The token case measured zone 2 while the token lands in zone 0, so a green row was watching an empty
   zone that happened to have ink in it. A cell can pass for a reason unrelated to its claim.

## Recorded decisions

- Deck to field summons turn the card over on the way. At the real viewer there are no blank frames
  during that turn, so there is nothing to exempt; the squeeze frames are part of the flight.
- Deferred objects (engine special summon 0x71, tokens) are placed by the engine at the end of their
  effect. The presentation now places them at the start of the effect and leaves the zone visible, so
  the card is drawn from frame 0. If the engine places the card again at the end, it places the same
  card in the same zone, which SHOTUNIQ checks.
- joey: the engine special summon and the token cases do not build there. The duel starts, but the
  destination zone stays empty and no events are produced. Not a visibility verdict; joey coverage.
