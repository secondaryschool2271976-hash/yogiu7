# 3293 Neo Space Connector: measurement matrix and cells

Card text (as printed): "You can Special Summon 1 Neo-Spacian monster or Elemental HERO Neos from your hand or Deck in Defense Position."

The effect asks TWO questions in order, and the player can go back:

1. `Choose` - the pile: `Hand` or `Deck`.
2. the cards of the chosen pile.
3. `Summon <name>? Yes = confirm, No = change pile`. No re-asks question 1, fresh, with nothing cached.

A card is summoned only on the confirm. Closing a card window summons nothing.

## Cells

| file | engine | mode | what it proves |
| --- | --- | --- | --- |
| nsc3293.json cell A | yugi / kaiba | offline | pile Hand, second hand card, confirm -> 3242 in Defense, 3241 stays |
| nsc3293.json cell B | yugi / kaiba | offline | pile Deck (native list window), deck row, confirm -> 3244 |
| nsc3293.json cell C | yugi / kaiba | offline | BACK STEP: hand card seen, confirm answered No, pile re-asked, deck card taken -> 3244, hand card untouched |
| nsc3293.json cell D | yugi / kaiba | offline | card window declined -> nothing summoned, both hand cards stay |
| nsc3293_net.json A-D | yugi / kaiba | online | the same four, answered through the peer request hook with net_picks |
| nsc3293_joey.json A, B, D | joey | offline | hand branch, Deck branch, and the decline, on the joey engine |

## Matrix

| engine | offline | online |
| --- | --- | --- |
| yugi | green, 4 cells | green, 4 net cells |
| kaiba | green, 4 cells | green, 4 net cells |
| joey | green, 3 cells (hand, Deck, decline) | parked by the owner |

## Evidence per green

Every green carries a control run (`--control`, caught equals asserted), a red-before run against the handler without the fix (cells die on the same instrument), and a swap file with the candidates reversed and the expects untouched (the cells go red naming the wrong card). A green that survives its swap is vacuous and does not count.

## Engine facts these cells had to learn

- The pile question is a declare dialog (declare_picks). The Core Deck contents are the engine list window (list_picks). Different window classes, different queues.
- On the joey engine there is no Core list window: every window there is a declare dialog.
- On joey, an empty declared hand makes the deal take the FIRST deck_top card into the hand, so a cell declares only the cards that must sit in the Deck.
- On joey a one-candidate card window is a plain confirm dialog, not a declare list: answers carries it, declare_picks cannot.
- On the network path the pile answer is an index into the engine's pile order, not a declared candidate index, and it is not restricted to the card's filter. The handler re-checks the returned index against its own predicate before summoning.
