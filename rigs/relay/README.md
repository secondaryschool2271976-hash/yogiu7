# rigs/relay - the two-process online duel rig

This is the stand-in relay that makes the online path reproducible in a sandbox: it speaks the
client's host / join / ready / ping / peer_left subset on port 8111, so a real two-process online
duel can be run end to end without the live server. `relay.js` is the portable copy (`require("ws")`,
runs from any directory); `relay-as-run.js` is the exact byte-for-byte file that served every run on
the night it was written, kept because a rig with no record of what actually ran gets rebuilt by
guesswork the first time it misbehaves. `RIG-STANDUP.md` is how to stand it up and how it was proven,
`DATA-PACK.md` and `extract.gd` are where the data pack comes from and how it is unpacked. Not
committed here and not needed: the extracted data folder (rebuild it with `extract.gd`) and
`node_modules` (one dependency, `ws`).
