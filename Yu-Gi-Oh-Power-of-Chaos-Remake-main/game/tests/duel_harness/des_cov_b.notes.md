# Designation coverage: cells that are blocked, and why

Recorded so the reason survives the session. Each entry names the instrument gap, not a card verdict.
Nothing here is a green or a red about a card.

## 2900 Dark Cat with White Tail - surplus board
Blocked: needs the picker port to mean anything.
A board with three opponent monsters and two of mine only proves a designation if the cell asserts WHICH
monster was taken, and that is a row choice on a custom dialog. The list-row driver fix has not landed,
so a row-choice cell can pass while the engine picked row 0. Rebuild this cell when the port lands; do
not drop it.

## 2820, 2529 (and 2826, 2805, 2933, 3098) - list route
Blocked: the picker opens as the literal "Choose the target" declare list, not as a board mask, so the
harness cannot click a row and the scalar answer presses Auto-select. 2529 reaches it through
card_action action 3 at loc st on a set trap, which the row key must cover too.

## 2523 Brain Controller - pay_lp answer path
Blocked: none of card_action actions 2 through 6 pays LP (measured on f3c7dad: p0.lp stayed 8000 on all
five, no dialog opened on any). The harness's pay_lp act kind pays LP and idles, with no target or answer
path, so the follow-up target pick and Level declaration cannot be delivered. This is a driver edit.
