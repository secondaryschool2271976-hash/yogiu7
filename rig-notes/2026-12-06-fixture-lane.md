# Fixture-measurement lane, 2026-12-06 (notes only, no corpus edits)

Base: 48eab53 + record_only_review_154_full-b80c4320.patch (md5 e7497b0b...). Lane tree HEAD b43dd45 (local, not pushed; patches carried as message attachments).

Table read (a read, not a memory): 29 GREEN / 2 RED / 8 held / 3 closed (42 = 19+1+22).
Held rows: 59 (driver gap, stays held), 109, 117, 118, 124, 126, 127, 132.

Closed cells: 2882 GREEN; god1, god1s GREEN; bth answer-yes RED (77 stays on field); jam tribute-via-tokens HELD (driver gap, dialog answer changes nothing).
Rows 34, 35, 38, 39, 46, 47, 8, 9, 88, 107 GREEN; row 7 RED; 36 INSTRUMENT; 37 CANDIDATE INSTRUMENT; 102 TABLE DEFECT.

Battle probes (temp copies, read at JB f29, turn_hi 2, ui_target true, frames 40, claims flipped to declared owner):
ojama_plain_joey [1],[2],[4],[5] and ojama_plain_joey_dlg [0],[1]: all GREEN, 4 asserts each, none vacuous. _dlg identical to plain.
The four ojama_joey_battle repairs are a judged-file repair and change no review-table count.
Frame cap: 40 frames measure the same board as 200 (about 40s vs about 2 min).

Patch md5s: notes4 73efe72e..., atk fe1d85b5..., flip 0fb02679..., 107 apply 981b10bb..., notes5 be6ad8bee287f2d9a7f10ea323cc8e81.
