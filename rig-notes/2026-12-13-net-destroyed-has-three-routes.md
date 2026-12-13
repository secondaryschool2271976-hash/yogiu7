# net_destroyed has three routes, and only one of them reaches the destroy hook

Written 13 Dec 2026, after a cell measured nothing for the third time in one day because it entered by the wrong door.

THE ACT IS `net_destroyed` (duel_harness.gd:6982). It poses as the local machine of an online duel while
`act.p` is the REMOTE owner, and it runs a destroy for the owner's card. Inside the hook it branches on
`act.hook` (duel_harness.gd:7013-7027):

    hook == "gy"          -> the graveyard route, not a destroy
    hook == "destroyed"   -> CustomCardEffects.on_destroyed(eng, p, card, by_battle, opp_effect)   [line 7023]
    neither key           -> CustomEffectsMonsters1.on_destroyed(...) [7025] and
                             CustomEffectsMonsters2.on_destroyed(...) [7027]

THE TRAP: omitting `hook` does not fail, refuse, or warn. It silently calls the DISPATCHER ONE LEVEL DOWN, the
per-family monster module, which never reaches `CustomCardEffects.on_destroyed` - so anything registered in the
full hook (the burn hooks in CustomEffectsTraps.on_monster_sent_to_gy, the net re-run guard, the asks) never runs,
and the cell measures a board that did not do what the fixture thought it was doing.

THE CELL THAT PROVES IT: tests/duel_harness/net_remote_2870_burn_once.json. Without `hook: "destroyed"` its
2769 Fatal Abacus sits face up and never charges - p1.lp reads 8000, not 7500 - and the cell's own claim and
control both measure nothing. With the key, the same board reads P0 8000 / P1 7500 with requests=1, cell ok and
control control-ok, exit 0. Nothing else about the fixture changed. The face-up flag was never the problem; the
route was.

RULE FOR THE NEXT FIXTURE: an act that offers more than one entry point must either require the discriminating key
or refuse the cell by name when it is absent. A default that quietly lands one level below the hook a cell meant to
exercise is the same shape as a silent pick - it answers a different question than the one asked, and it looks
like a green.
