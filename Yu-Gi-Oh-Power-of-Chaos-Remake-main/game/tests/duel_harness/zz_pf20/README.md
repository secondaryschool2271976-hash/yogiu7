# zz_pf20: the PF20/PF21 probe

`deck_false_read_no_declaration.json` asserts `p0.deck.has:2615 == false` with no declaration that puts 2615 anywhere. PF20 refuses it
(the engine cannot put the card there, so the expect can only fail and its red names no cause) and PF21 refuses it again (every claim in
the cell is a negative on a card the cell never places). Both are correct and both are why the cell cannot live in the walked corpus.

Run it on purpose:

    Godot ... --preflight=res://tests/duel_harness/zz_pf20

The proof that the SAME false read is writable when the card IS declared lives in deck_proof_cells.json's third cell, which uses
deck_extra and walks green. The pair is the point: the read is not the fault, the missing declaration is.
