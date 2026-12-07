# Card cells (run by hand, need the full data folder)
Cells for Exodia 2574, 3137, 3176 and the fusion list. They drive tests/duel_harness/ui_kitab and tests/ui_driver.
Each cell is red on the .80 source and green on .83/.84. A cell only counts with a negative control (a real mutation shown by git diff).
- Exodia 2574 (Joey/Yugi/Kaiba): kit.sh <tree> <tag> --card=2574 --field_p=21:0:0,21:1:0,21:2:0,21:3:0,21:4:0  with GAME=joey|yugi|kaiba
- 3137 effect destruction (Dark Hole 335, a Level 7/8 Dragon you control, 3137 in GY): kit.sh with the Dark Hole hand and --grave_p=3137 (Joey, Yugi). The side is the whole question: 3137 protects a Dragon *you* control, and the first construction of this cell put Red-Eyes on the opponent's side, which produced a board that read as missing protection when the card was doing exactly what it says. Battle destruction not covered.
- 3176 Joey: run.sh f3176c_joey.json <tag> <tree>  (expects dialog 'Choose a card')
- Fusion list, 2 candidates, Joey: run.sh fp2_joey.json <tag> <tree> (expects zone 0 == 216)
Data folder: /tmp/fp/full (full datapack, 800x600).
