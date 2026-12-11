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
- `detach_no_move`: a 0x78 detach, the model moved, and no move event ever arrives. Was 89/720 frames
  stuck with the gate still set; now 0, because the detach handler asks the queue whether a move names
  the object and clears the zone when none does. Asserted at 0.
- `detach_then_late_move`: the same with the move queued alongside the detach, which is the product's
  order (`change_control` calls f570790 at custom_duel_ops.gd:4429 and presents the move at :4431 in the
  same call). Was 10 stuck frames, and that 10 was the gate delaying a repair, not the flight; the arm
  used to queue its move at frame 10, a sequence the product cannot make. Now 0, asserted.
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

## Two ways this cell was wrong while every number looked right

Both were invisible from the output, and both would have survived every green run forever.

1. A DEAD ASSERTION BLOCK. The two detach arms printed their CELL line and returned, and the block
   holding their assertions sat below that return. guards read 6 for five arms, and detach_no_move
   could report any stuck count at all - 0, 89, 720 - and the cell still exited 0. Found by forcing
   `_stuck_here()` to return false: stuck went to 0 and the cell stayed green. The assertions now run
   before the return, and the same mutation exits 1.
2. AN EVENT ORDER THE PRODUCT CANNOT PRODUCE. `detach_then_late_move` queued its move ten frames after
   the detach, which made the gate look necessary. The product queues both in one call, so at the
   moment the detach is handled the move is already in the queue - which is exactly the fact the fix
   relies on. The arm was measuring the fixture, not the product.

## The rule this cell earned

A cell can be wrong in the fixture and right in the output. Reading the printed numbers cannot catch
it, and a green run is not evidence that the arm measures anything. For any arm that models an op, the
arm's event order has to be read off the op's own call order - the lines that write the mails and
present the events - not reconstructed from what the presentation seems to need. The same applies to
the board: a fixture that starts from a state the product cannot reach (see the harness's R-SENT
refusal) is the board-shaped version of this defect.
