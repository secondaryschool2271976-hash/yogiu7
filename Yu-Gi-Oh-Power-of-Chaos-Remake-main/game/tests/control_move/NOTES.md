# control_move: a detached zone object against engine memory, per frame

Reported (telegram 52891283 + video 52891284): the theft card destroys a monster and, when it returns
to the opponent, it comes back face-down with its image detached and stuck on the reporter's field.

The cell writes the model the way CustomDuelOps.change_control writes it and drives the product's
DuelPresentation with the words change_control and the Joey adapter emit for the move. Every frame it
compares both zones against memory: a zone still drawing a card the model moved off it, the face flag,
and whether table.detached (the 0x78 gate) still holds the zone.

## Run it

    godot --headless --path game res://tests/control_move/control_move.tscn

Exit 0 means every arm held; exit 1 means at least one did not, and the FAIL lines name them. The CELL
lines stay as the evidence; the exit code is the verdict.

## The arms, and what each one is for

- `steal_return` and `steal_return_detached`: the ordinary steal and return. 0 stuck, gate cleared.
- `detach_no_move`: a 0x78 detach, the model moved, and no move event ever arrives. 720/720 frames
  stuck with the gate still set - asserted as it is, because it is the measured defect and a change in
  that number is a change in the row.
- `detach_then_late_move`: the same with the move arriving at frame 10. Stuck 10 frames, then clean.
- `detach_key_other_side`: the detach names the DESTINATION player's zone (as the adapter builds it at
  :1130) while the object is in the other player's zone. NEGATIVE, and the arm exists to keep it that
  way: 0 stuck, and no stale key on either side, because place() erases the destination zone's entry
  and the move's destination is the same zone the detach named. The player mismatch in the two key
  expressions does not bite for that reason.

## What it does not cover

- A real duel: no engine data on this box, so the events are the words the code emits, not a mailbox.
- The peer's mail arriving late or not at all. On the online path the relocation mail is the other
  client's, so a missing move there is a different question with a different instrument.
- Pixels: this cell reads table cells, not the screen. drawn_faces is the one that reads the screen.
