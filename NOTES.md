## 0. العمليات الشغالة دلوقتي — اقرأ ده الأول (2026-12-12 مساءً)

**قاعدة القراءة:** كل بند ليه لافتة — **MEASURED GREEN / MEASURED RED / UNMEASURED / CODE-READ** — واللي مقاس على بيلد بيتكتب جنبه أنهي بيلد. مفيش «اتصلح» لأن الكود موجود.

**RULE (ledger):** a line saying "shipped in <build>" is true only until the next build can take it back out. When a build reverts something already struck as shipped, the strike is removed in place - not corrected by a newer line further down - because the next reader scans for what shipped and stops at the first hit. Second time this file has gone stale in the direction of "it works".

### 1.10.4 — ما اتنشر (2026-12-14) / WHAT SHIPPED IN 1.10.4

**Artifact:** `PowerOfChaos-v1.10.4.apk`, version `v1.10.4-ʂĦαdow-android`, version_code **97276887**,
127,945,858 bytes, sha256 `b7939c6894682b65169c297664e1daa10df4ab64a127ce19501b2c3577306da7`.
Verified from the artifact: the published `.sha256` asset and `ANDROID_RELEASE.json` carry the same
digest, and the workflow's own version gate printed `assets/build_version.txt='1.10.4-...' build_info.json version='v1.10.4-...'`.

**SHIPPED in 1.10.4** — each line replaces the open entry it supersedes:
- **detach gate** `7033269b` — the field_detach branch clears the zone only when the card standing there IS the card the detach names. Red-to-green on one cell with both controls; the fourth arm (a claimed detach) was never measured. SUPERSEDED BY P1+P2 when that lands; the cell outlives both.
- **staples stack** `78cd8414` — v3 + yubel_v9 + staples_v9 + credit_key_map + shape_hints + appender rows + art v3, and inside it **Called by the Grave** now banishes: green on BOTH arms with a control that fires.
- **Crossout 3974 fixture re-cut** `960903d5` — the plain cell is the negative arm; the file exits 0.
- **deck editor bag** `ac82f190` — the thumbnails fill their cell (50x72, 7 rows, pitch 76) and a finger on the bar drags it (pointer kind "bag" → "trunkbar", 0/12 → 12/12 finger moves, bar 0 → 11 of 25, mouse control unchanged 11 → 12). Measured from rendered pixels before/after and from the pointer's own branch.
- **hub decline → penalty ladder** `995d8d50` — the decline pressed inside the hub reaches the counter and the warning; GREEN with the fix, RED failures=4 with the line deleted.

**NOT IN 1.10.4: the Windows exe.** Three walls, all in the Windows build path and none of them in the five: the public-file policy audit (fixed by classification, `a3a9ada1`), `build_windows.py` cross-checking the APK's version core against `project.godot`'s `config/version` (fixed, `3d48cc46`), and then the export failing to resolve `preload`s of `duel_emotes/thumbnails.png` and `cursor_wave` on a tree where the snapshot ships the PNG and not its `.import` descriptor. **OPEN, unmeasured, not retried.**

**UNMEASURED ON A DEVICE:** the deck editor size and drag, and the decline warning. Both are harness-proven only; 1.10.4 is the first build in which either exists on a phone.

### 1.10.5 — ما اتنشر (2026-12-15) / WHAT SHIPPED IN 1.10.5

**Artifact:** `PowerOfChaos-v1.10.5.apk` (also published as `PowerOfChaos-Android.apk`), **153,552,007 bytes**, version `v1.10.5-ʂĦαdow-android`, version_code **97305409**, sha256 `8e90cea22aadbd48a761b5857151449b5e71a8502c121497e10556bc3e6bff5e`, signing cert `5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60` (the pinned key). Built by run `49455375529` from main `e707b162`, published 03:32Z to `latest-build`.

**WHAT IS IN IT, checked by opening the APK rather than by reading the commit list:** 2005 card faces as loose files at `assets/cards/faces/*.webpbin` - `res://assets/cards/faces/` in the app, the exact directory the loader builds its path from - 24,929,056 bytes of image data plus `stems.txt`; the FLIP-on-card-effect fix (`9048af59`), which is visible in the artifact as `custom_duel_ops.gdc` growing 738,476 → 739,936 B; and the penalty warning from 1.10.4 unchanged (`online_hub.gdc` is byte-identical between the two releases, sha `e5ec194f…`).

**THE SIZE IS THE SIZE: 153,552,007 bytes, 25.6 MB over 1.10.4.** `arabic_cards.zip` is still inside at 25,145,611 B beside the loose faces. The loader prefers the loose face, so the zip is dead weight and not the path in use - but it is in there and it is why the install is bigger.

- **FLIP effects now fire on a CARD-EFFECT flip** `9048af59` — "FLIP effects do not fire when a monster is flipped by a card effect". `CustomDuelOps.change_position` wrote the face-up bit and then called the engine's flip machinery, which registers a flip effect only while the card is STILL face-down, so the bit one line above made both of its branches false: a card-effect flip turned the monster face-up and raised no FLIP event at all, across all 45 call sites. The fix uses the sixth parameter `flip_effects` the function already had, and the three call sites whose print forbids activating Flip Effects pass `false` (1048 Stern Mystic, 1337 Bombardment Beetle, 2955 Amazoness Archers). Proven BOTH WAYS offline on the landing tree with `tests/duel_harness/taiyou_flip.json` under xvfb-run: RED before (claim cell RED, the second card refused because with no FLIP event its prompt never opens, failed=2), GREEN after (5 cells, failed=0, guards=0, asserted=18, exit 0). A headless run refuses that file outright - two of its cells declare a player answer - so a headless "nothing ran" is not a red. **SHIPPED IN 1.10.5** (`PowerOfChaos-v1.10.5.apk`, version_code 97305409) - struck as owed, and the compiled script in the artifact carries it: `assets/duel/core/custom_duel_ops.gdc` is 738,476 B in 1.10.4 and 739,936 B in 1.10.5. It is still measured on the yugi engine offline only: no online arm and no PC arm has run this behaviour, and no phone has. Named gap: on Joey a BASE-PACK flip monster flipped by a card effect is still silent, because the patch deliberately does not register the native chain link there. Two caveats on the green, stated so the number is not read cleaner than it is: the Des Koala cell is measured on the aftermath of its act rather than on the act (`pump_at_end=1`, the answer consumed by the end-of-cell pump), and the run reports `ambiguous_zero=1`, an id reader answering 0 where 0 is also a card id. The comment path inside the code was corrected in `06ebdd23` (it had cited the cell by its scratch name `zz_taiyou_flip.json`). The Windows exe path was repaired the same night - see the entry below for what that does and does not prove.

**WHAT THIS BUILD DOES NOT DO, in the same paragraph so it cannot be read as a footnote:** it does not make updates small on a real install. The 232,660-byte batch is two exports of one commit, not a patch taken from a real install, and no install carrying the faces existed before this one. It does not prove a patched duel finishes, and it does not prove the faces decode on a phone - the gate ran on a desktop tree with the real data, failed=0, and the APK proves the bytes are in the right place, not that a phone reads them.

### 1.10.6 — BUILT, SUPERSEDED BEFORE DELIVERY (2026-12-15)

**Artifact:** `PowerOfChaos-v1.10.6.apk` (also published as `PowerOfChaos-Android.apk`), **129,979,596 bytes**, version `v1.10.6-ʂĦαdow-android`, version_code **97311564**, sha256 `84b3b54d08eec58d25a776a092f083e93d87e2917431b0dabffc2ea722417ea5` (matches the published `.sha256` asset), signing cert `5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60` (the pinned key). Built by run `49469040294` from main `5b237797` (release commit, counter 72).

**BUILT AND ON THE ROLLING RELEASE, NOT IN THE FEED.** Every automated build is published to the `latest-build` release by the workflow itself, so the APK is downloadable; what tells the app there is a newer version is the update feed, and it still declares 1.9.10 / 97255282. Nothing in this block has reached a player: a later reader must not read "built" as "in his hands". **SUPERSEDED: 1.10.7 was cut from `757305a0`, after this build, and 1.10.7 is the one that was delivered - so 1.10.6 never reached him and every fact in this block is historical.**

**THE SIZE: 129,979,596 bytes, 23,572,411 B (22.5 MB) SMALLER than 1.10.5**, while carrying 26 redrawn card faces. Two changes in opposite directions: the Android preset stopped pulling `assets/cards/*.zip` (`92da74d6`), so the 25,145,611 B `arabic_cards.zip` that sat beside the loose faces in 1.10.5 is **no longer in the APK at all** - checked by opening the artifact, zero `.zip` under `assets/cards`, 2005 loose faces plus `stems.txt` still there - and the redrawn faces are bigger than the placeholder scans they replaced.

- **26 faces redrawn, and the Seal field background** `86e5e58a` - a bundle, 26 of 2005 faces changed and 1979 byte-identical, plus the `Seal` field-art field. Real art is not scan-sized: those 26 faces went 298,016 -> 1,791,708 B, mean 11,462 -> 68,912 B per card.
- **card rewards** `de35e739`, **repaint-holes** `9e03b04e`, **the overlay space guard** `fcbe17b3`, **preresolve ctx** `75142a6a` - the four render/duel fixes of the night, each landed with both arms before this cut.
- **the FLIP fix** `9048af59` - already in 1.10.5; carried forward unchanged.

**WHAT THIS BUILD DOES NOT PROVE, in the same paragraph:** the faces decode on a phone (the APK proves the bytes are in the right place, not that a phone reads them), a patched duel finishes, or that the installer hand-off works on a device. All three are still unmeasured.

**NOT IN IT, because they landed after the cut:** the blank-zone fix `38b1722a` and the penalty ladder `44d41a7`+`318196a`. The 1.10.6 APK was exported from `5b237797`, which is their parent, not their child.

### 1.10.7 — DELIVERED, INSTALL UNCONFIRMED (2026-12-15)

**Artifact:** `PowerOfChaos-v1.10.7.apk` (also published as `PowerOfChaos-Android.apk`, same bytes), **129,979,596 bytes**, version `v1.10.7-ʂĦαdow-android`, version_code **97318572**, sha256 `2313f18220b9920622487d8d5b5bb73dd46ae624e24c5a45e6f026be8fa31a7e`, signing cert `5e1946af…` (the pinned key). Built by run `49485364040` from main `757305a0` (counter 73), `card_faces=1`. The update feed still declares 1.9.10 / 97255282.

**DELIVERED, INSTALL UNCONFIRMED.** The link was sent to him at 09:14 and he was told to install it and check for version code **97318572**. Nothing he has sent back confirms the install, so a later reader must not assume this build is on his phone. Everything that was on main at `757305a0` is in this build's tree, and whether that build is in his hands is open. The APK update feed itself was NOT touched and still declares 1.9.10 / 97255282.

**THE SIZE DID NOT MOVE AND THE BYTES DID.** 1.10.7 is 129,979,596 B, the same count as 1.10.6 to the byte, with a different sha256, a higher version_code and the new strings inside - a container-padding coincidence, not a republished 1.10.6. Checked because an identical size is exactly what a stale artifact would look like.

**WHAT IS IN IT, opened rather than assumed:** 2005 loose faces at `assets/assets/cards/faces/`, zero `.zip` under `assets/assets/cards`, `stems.txt` present; the corrected notification text is in the APK's own `messages.json` (line 7 ends "أو انت مش في قسم الأونلاين." and the background clause is absent in both languages, so `56e74fed` is in the build); and `setup_failed` with all three of its sentences is inside `assets/autoload/online_service.gdc`. It also carries everything from 1.10.6 and the widened gate `f797f81d` - the gate itself cannot be string-checked inside the compiled script because local names are stripped, so its evidence is the run's sha, `757305a0`, with `f797f81d` as an ancestor.

**NOT IN IT:** `a3565d61`, the patch-release workflow header correction, which landed after the cut and changes no behaviour. And no patch has been applied to it: this build reports version_code 97318572, and a patch applied on top keeps that number and moves only the version name.

### 1.10.8 — BUILT TWICE, SHIPPED NEITHER TIME (2026-12-15)

**Two artifacts, no delivery.** Run `49526163893` from main `b7683e4a` (counter 74) published at 11:11Z:
`PowerOfChaos-v1.10.8.apk`, 102,882,503 bytes, version_code **97332984**, 1100 files inside and **ZERO card
faces**. `card_faces` was left at the workflow input's old default of `"0"`, and the Android preset drops
`arabic_cards.zip` either way, so only `CARD_FACES=1` runs the splitter that writes the 2005 loose
`assets/cards/faces/*.webpbin`. 1.10.7 carries them; this build carried none. On a phone that is a game with no
card art, and nothing failed: the workflow was green and it published. Caught by listing the APK's own asset
directory before handing it over, and the faceless asset was DELETED from `latest-build` the same hour.

**The re-dispatch at 13:13 (`49527019606`) built correctly and could not publish**: the publish step refuses to
overwrite a version-named asset - *"refusing to overwrite the version-named asset PowerOfChaos-v1.10.8.apk ...
bump build_counter.txt and build a new name"* - which is the right rule, and it means a second attempt needs the
next counter. So 1.10.8 reached nobody and the number was retired unused.

- **the workflow default is the defect** `0a5e7e44` — `card_faces` default `"0"` → `"1"`, with the description
  saying what `0` does. A one-line CI change, outside the freeze, landed on its own with the near miss in its body.

### 1.10.9 — PUBLISHED, VERIFIED FROM THE APK (2026-12-15)

**Artifact:** `PowerOfChaos-v1.10.9.apk` (also published as `PowerOfChaos-Android.apk`, same bytes),
**130,947,253 bytes**, version `v1.10.9-ʂĦαdow-android`, version_code **97333512**, sha256
`2efb6ba082c7ccaccb7ec7586486c5914944faa61a68288403262339b2f1bf9e`, signing cert `5e1946af…` (the pinned key).
Built by run `49527684795` from main `c2cc17f7` (release commit, counter 75), `card_faces=1`, published 11:20Z to
`latest-build`. The update feed still declares 1.9.10 / 97255282, so nothing here has been announced to a player.

**READ OUT OF THE ARTIFACT, not off the log:** `versionCode 97333512` and `versionName 1.10.9` parsed from the
APK's own `AndroidManifest.xml`; the sha256 matches the published `.sha256`, the release's digest and a fresh
download; **2016** files at `assets/assets/cards/faces/*.webpbin` against 1.10.7's 2005; 3115 files in the APK
against 3106; **0 files removed and 11 added** against 1.10.7, compared name by name inside both artifacts.

**IN IT:** the launcher's three edition cards are not dealt until the launch question is answered (`baeb830c`); the
twelve continuous traps stop answering the incoming effect-damage window (`806f82f3`); the net arm (`8702a58f`);
2608 Millennium Ankh shuffles itself into the Deck (`51955320`); a destruction redirected to the banish pile
announces the destruction (`9e43512b`); a hand-material fusion send names its route (`bfb2fca6`); the launcher
hit-test and touch-branch fixes (`8416766e`, `48373f41`); the decline-penalty ladder (`f797f81d`) and the penalty
notification text (`56e74fed`), which landed the same morning and were already in the tree; the 463-name rename and
its cross-references (`5ebbff19`, `6c7a69e6`, `8f1abaff`, `e04e488c`); and eleven card faces 1.10.7 did not carry.

**NOT IN IT, because they landed after the cut:** the stolen-monster redraw request (`9f807eac`) and Final Geas
3978 with Gandora-X clause 2 (`dfc547dc`). Not in it and never was: the twelve wrong card names (bundle held), the
reports panel (a relay deploy), and the rest of the queue.

**WHAT THIS BUILD DOES NOT PROVE, in the same paragraph so it cannot be read as a footnote:** nothing has run on a
phone - not the launcher card gate, not the traps, not the faces. The APK proves the bytes are in the right place,
not that a device reads them. And the version number is not the dispatch count: counter 74 was built twice and
shipped neither time, so 1.10.9 is the first counter of the day that reached the release intact.

### AFTER THE 1.10.9 CUT — LANDED ON MAIN, IN NO BUILD (2026-12-15, afternoon)

**1.10.9 IS c2cc17f7 AND IT STOPS THERE.** Everything below landed on main AFTER that commit was cut, so
none of it is in the APK he holds. Nothing in this section has been built, published, or measured on a
phone. The feed still declares 1.9.10 / 97255282 and the 1.10.7-to-1.10.9 patch is built and unpublished.

**PLAYER-VISIBLE WHEN IT DOES SHIP (two commits, both measured in the harness only):**
- **the stolen-monster redraw** `9f807eac` — change_control's core arm now calls sync_visuals, the same call
  the joey arm beside it always made. Six added lines, no card moves and no rule changes. Witness
  `zz_cc_sync_probe.json` A (face-up) and B (SET control): GREEN with the change, BOTH RED on
  "expected p0.events.table_sync == 1.0, got 0" with it reverted. The pixel arm `1ff7b6b2` extends
  board_vs_state_cell: without the request the drawn board keeps the card on the side it left
  (stale_frames=6 of 6), with it the board draws the new side and the drawn face follows the face bit.
  This is the 3 Dec report ("the image detaches and stays on my field") at the drawn level.
- **Final Geas 3978 and Gandora-X clause 2** `dfc547dc` — two cards implemented with their own cells,
  2/2 GREEN each. Stated limit in the commit: with the code reverted the cells REFUSE rather than go RED,
  because without the implementation the Trap never resolves, so the green proves the resolution and not
  that the cells would catch a wrong implementation.

**INSTRUMENT AND FIXTURE WORK — NOT FEATURES, listed so nobody reads them as shipped:**
- `0a5e7e44` the Android workflow's card_faces default is 1 (a "0" dispatch builds an APK with no card faces).
- `f89b6a8c` the ritual census prints the key the monster lookup hands f56ac20.
- `65144151` two joey Ojama fixtures that measure something for the first time (5/5 GREEN under --game=joey).
- `8252c154` the R-AB branch honours expect_refused, so "the engine does not offer this" is measurable.
- `c21f362f` the ritual gate from the other side: the same five spells offered with the monster in hand.
- `07a6ed05` four more Ritual Spells offered and actually summoned (4/4 GREEN, three assertions each).
- `c102428d` pN.pick_callbacks counts the callbacks a pick actually invoked.
- `912c1387` the reader refuses on a game without PICK_CB_VERSION instead of reading 0.
- `e76da9e0` a static declaration the run never consults is a REFUSAL (R-KEY) rather than a quiet RECORD,
  which RE-SCORES cells by design; the five ritual gate cells are its first known instance.

**THE RITUAL PICTURE THESE ESTABLISH, because it is the one that changed a row's mechanism:** with the
named monster absent the engine refuses the Ritual Spell's activation (mask 0x10); with it present the
Spell is offered (mask 0x18) and five of the six resolve into a real Ritual Summon. The offer gate is
engine behaviour, not a missing handler, and the monster-to-row lookup returns -1 for all 23 ritual
monsters because the table is keyed by SPELL effect - so 363's working measurement came through the
native spell path and never touched that lookup.

### patch 2 — THE FIRST REAL PATCH, PUBLISHED (2026-12-15)

**Artifact:** `patch-2.pck`, **3,437,968 bytes**, sha256 `093f10b1d21fe2001f95224f487139de6518dd16c27ad2b83e8e5e1271f1e731`, base_apk_version **97318572** (1.10.7), patch_version 2, 14 chunks. Manifest at `update-feed/patch_manifest.json`, feed commit `b421af6f` 07:27:15Z. Notes are the owner's own line. **The APK update feed is untouched and still declares 1.9.10 / 97255282** - this is the patch manifest, not the app feed.

**THE FIRST REAL PATCH ON THE UPDATE PATH.** It is live on the feed and the client's own fetch reads that manifest, so the pipeline is no longer unproven *as a pipeline*. The half still unproven is the MOUNT over the APK's loose assets (below); the answer is his 3208 check, and until he answers, "published" is not "working on his phone".

**What it carries:** the eleven arab-duelists faces (`ad_*.webpbin`, 79,144-93,698 B each) and `extra_cards.json`, in which five HERO rows (3208, 3218, 3219, 3238, 3248) go from pack 0 / image null to pack 7 / a face. 27 files in the manifest, **no .gd and no .gdc** - the first real patch is script-free on purpose, so a failure on a phone has one explanation.

**TWO FAILURES ON THE WAY, both recorded because both will happen again:**
- The first dry run (49486916492) died on `make_patch.py`'s own guard: *"--notes is not publishable: pure ASCII: the player reads Arabic"*. A placeholder note is refused at signing time. The guard working, not a defect.
- The second (49487221220) died in the diff: *"target is missing files the base ships, and a mounted pack cannot delete a file"* - 2005 `assets/cards/faces/*.webpbin`. The Android build splits the faces out of `arabic_cards.zip` when `CARD_FACES=1`; `tools/patch/build_export.sh` did not, so the base had loose faces and the target had the zip. Fixed in `b7e76606` by running the same splitter in the export, and the split is deterministic: against the 1.10.7 APK's own faces, **2005 byte-identical and 11 new**, so the patch carries eleven faces and not two thousand "changed" ones.

**THE UNPROVEN THING, and it is the whole point of this patch:** on a phone the base is the APK's own loose assets, and nobody has proven that a patch pack mounted with `replace_files=true` overrides loose assets inside an APK. Desktop proved it against a .pck base. If it mounts and nothing changes, that is the finding, not a test failure - and the watchdog cannot catch it: it counts boots that never reach a known screen, and a no-op patch still reaches the launcher, confirms and clears the counter. A mount that cannot be observed from inside the game is a success signal that cannot fail.

**Not byte-reproducible, and that is fine:** the dry run and the published run are both 3,437,968 B with different sha256 (40afa03c vs 093f10b1) because `.godot/exported/*.scn` bookkeeping differs per build. The client checks the manifest's hash, not a version string.

### Held: built or verified, not on main, not in any build (2026-12-15 10:00)

- **relay card index** `af5cba9b`, patch md5 `40b4c1581c38f71934393cc117b2e2b2`, 448 of 1453 rows take the wording printed on the card face. **HELD for the reports deploy window**: a `relay-server/` commit on main auto-deploys and restarts the live relay, so it rides the reports deploy - one restart instead of two. Verified clean on main before holding: same row count, same order, same passcodes and English titles, every changed row differing only at index 1.
- **staples lazy accessor** `f700544`, patch md5 `3f662e0abdfaeaa13e3b1044c6f04a12`. Takes `BOOTDUELREACH` from FAIL new=1 to **OK reachable=95 baseline=95** with the baseline untouched, by removing the `class_name` that made fourteen call sites static edges at boot and routing all of them through one lazy accessor. **HELD until the owner confirms patch 2**, then it lands and the gate and the staples cells are re-run on the landing tree.
- **the reports system**, six commits on branch `reports` at `f570d37` - built and measured, **NOT live**. He was told it exists, so it must not read as shipped.
- **R-AB, the harness hand-activation mask as a gate** `e17d8a8`, patch md5 `1c35fcb4b92e85ff1c2ee4eab7fda8e7`. Test tooling, **not a ledger item and not shipped to him**. It is also blocked: it does not apply on main because the lane's harness revision carries `expect_pre_atk` in `KNOWN_KEYS` and main's does not (main's harness: 22,849 lines, md5 `789c19c61f4909c2c8f888a38c412796`). The lane is re-cutting it against main's harness.

### Arabic card names — the 463-card rename lands (2026-12-15)

**Not in 1.10.7** - these landed after the cut (`757305a0`), so the 449 names arrive with the next build or a patch, not with the build he installed.

On main as `5ebbff19` (463 names), `8f1abaff` (14 back to what their own face prints), `6c7a69e6` (167 cross-references), `e04e488c` (28 code strings). **`640e81d5`, the relay index, is NOT landed**: `relay-server/card_index.json` on main auto-deploys and restarts the live relay, and it rides the reports deploy instead - one restart, not two.

**Verified by full structural diff against main before pushing, not by eye:** 449 cards take a new Arabic name (441 in `translations/arabic-cards.json`, 8 in `assets/cards/extra_cards.json`), and `english_name` 0 changed, `password` 0, `image` 0, `pack` 0. `55256016` keeps «الغضب المرتد» - the site prints «حكم أنوبيس» but the face this game ships prints the old wording, so that one is a face swap and not a rename - and `93600443` is unchanged. The 14 corrections from `8f1abaff` are byte-identical to main's old names. `tests/card_text_3627_3647.gd` moved its 3647 literal to «المتحدي البطولي - سيف الدرع», and the cell runs GREEN with its controls: `asserted=14 controls=12 caught=12 holes=0 fails=0`.

**Deliberately left alone, recorded rather than fixed:** five cross-reference occurrences (two are the common noun «شرارات» inside effect text, three sit inside another card's quoted name), two were ambiguous because card 199 still bears «التننين الصغير», and two of the four Exodia limbs were retitled while two were not - so one effect text now names that set in two different wordings. That came from the crawl.

### 2026-12-15 — the blank zone fix, the penalty ladder and setup_failed: SHIPPED IN 1.10.7

- **a `destroy_effect` no longer hides a zone another card already fills** `38b1722a` - the overlay cleared the zone its card left without asking whether a different card now stands there. Measured on the landing tree, one arm per run: the claimed case went **22 -> 0**, and the control arm that never reproduced it stayed **0 -> 0** (stated plainly: the control is not evidence the fix works, it is evidence the arm did not break something else). The gate `python3 -m unittest tools.tests.test_ygojson_and_extra_effects` is 11 tests OK. The cost on the draw path was measured rather than argued, because the guard sits on it: `hides()` **1.225 -> 1.229 us** per call, `_occupied` **1.194 us**, worst case **26 us per frame** on a 26-slot busy board.
- **the ladder counts a prompt that runs out** `44d41a7` + `318196a` - `ChallengePenalty.counts_as_decline` now accepts `REASON_EXPIRED` beside `REASON_EXPLICIT` as "his own", and still requires `focused`, `not in_match`, `in_online_lobby` and `toast_shown` - **the `in_online_lobby` term is superseded by `online_on` two bullets down (`f797f81d`)**, so read the gate from that bullet, not this one. The pocket case that made him reject the timeout on 2026-12-14 stays excluded by the focus test, not by the reason: a backgrounded app answers `focused=false`. `INVITE_TOAST_SECONDS` **10 -> 30**, so the popup he answers is the popup that counts. The first message in the bell is `m-penalty-1`, pinned, `kind: "rules"`, Arabic as he wrote it with English beside it.
- **PROVENANCE OF THE GREEN, stated so it is not read cleaner than it is:** the six cells (`challenge_expired_counts_cell`, `challenge_toast_thirty_cell`, `challenge_decline_gate_cell`, `challenge_remote_backend_cell`, `challenge_decline_button_cell`, `challenge_penalty_ladder_cell`) were run by the penalty lane on an imported tree at `38b1722a` plus these changes, red before and green after. The ship lane read the diff and traced the timeout path (countdown pauses while a modal holds the screen, `shown` captured before the toast hides, `app_focused` set from the real focus/pause notifications) but **did not re-run a cell**, so the red-then-green numbers are the lane's.
- **the gate widened and the text corrected, on his word** `f797f81d` + `56e74fed` - a decline now counts anywhere in the game while play-online is on: `counts_as_decline` takes `online_on` (the `play_online_this_session` toggle) in place of `in_online_lobby()`, so a challenge declined in the deck editor, in the main menu or over an offline duel is the same decline as one declined in the hub. The pocket case is still excluded, and now by `focused` alone - the code says why in the same comment: nothing outside the settings doors writes the online toggle, so backgrounding the game does not switch it off, and the focus flag is the only thing separating a player looking at a challenge from a phone in a pocket. With the gate no longer reading the screen, the notification's line 7 dropped its background clause in both languages; the other seven lines of the Arabic body and of the English are byte for byte what they were, and only the `updated` stamp moved. New cell `challenge_penalty_scope_cell` with `challenge_decline_gate_cell` and `challenge_decline_button_cell` updated beside it - the lane's runs, not re-run here. `in_online_lobby()` now has no production caller, and **it stays - do not delete it**: the scope cell reads it to prove its stub screen really is outside the online section, and a dead function a test reads is not dead code. Deleting it would cost two cell edits to buy nothing (owner of this lane, 2026-12-15).
- **a setup failure gets its own sentence** - `Online.lan_failure_text()` gained `setup_failed` in the three languages, and `Game.lan_exit_notice()` now takes the sync failure it used to fold into `peer_left`: a handoff that dies in the deck/seed sync says the duel failed to set up instead of blaming the opponent or the server. The three things that had to stay true, kept: a silent handoff with nothing broken on our side is still `peer_left`, his own cancel still says nothing, and an unknown code still falls back to a sentence rather than going quiet. Cell `lan_setup_failed_text_cell` - 13 assertions GREEN, and RED `failures=4` with the three `setup_failed` lines deleted; the four that go red are exactly the setup assertions, and the silence, cancel, real-reason and unknown-code controls stay green in both arms.
- **ALL FOUR ARE IN 1.10.7.** That build was cut from `757305a0`, which carries every one of them. It was delivered at 09:14 and the install is unconfirmed. 1.10.6, cut from `5b237797` before all four, never reached him.

### الباقي من الليلة — مش في أي بيلد (2026-12-14)

- **PC arm has a verdict at last** — `pc-arm-probe` (the shipped pack boots with a display and a frame is captured, driver ladder default → opengl3 → opengl3_angle, <8 distinct colours rejected as flat) and `pc-arm-cells` (`bd779af6`), which runs the same cell scenes on Windows from the same `res://` paths. First run: 4 cells, all `RESULT GREEN failures=0`, 12.6-13.4 s each, `PCARM cells=4 failed=0 total_seconds=51.9`; whole job ~99 s warm. **LIMIT IN THE SAME BREATH:** of tonight's five, exactly ONE class is covered (the challenge decline warning). The detach gate refuses headless and needs a data pack; Called by the Grave, Crossout and the deck editor bag have NO cell at all.
- **Windows, what is proven on which tree** — three facts kept apart, because two reports tonight drifted a run id away from its tree: (1) EXPORT + BOOT + FRAME + EXE are proven on `6598a875`, which is AFTER `02f26307` (the removal) - `git merge-base --is-ancestor 02f26307 6598a875` says yes - in run `49380039593` = workflow run #435, and the release manifest ties the published `PowerOfChaos-Runner.exe` (109,380,608 B, sha256 `44f42bfb…9480`) to that sha rather than to a timestamp. (2) The four challenge cells are green on Windows TWICE: on `bd779af6` (run `49376026640`, workflow run 1, PRE-removal) and again on `6598a875` (run `49380036726`, workflow run 7, fired by the render-path commit itself, `PCARM cells=4 failed=0 total_seconds=40.5`). (3) `49376675491` = run #434 on `3d48cc46` is the PRE-removal failure and proves nothing either way. Neither the exe nor the cells are in 1.10.4, and the exe is not cleared for install.
- **boot_duel_reach ratchet** `28ae203b` — red on main since `78cd8414`, and it is an ADDITION (new=1, reachable 96, baseline 95), not a dead route: `custom_effects_staples.gd` is reached through `custom_card_effects.gd:20`. It is 14 references across 3 files, so the one line the gate names is 1 of 14; the fix is one lazy accessor at all fourteen sites, proven by the gate passing with the baseline UNCHANGED and the staples cells green. The red stays, with that reason written in the file.
- **DEV_ONLY classification** `a3a9ada1` — eight files were blocking every Windows build from main. All eight were already outside `prepare_public.allowed()`, so the labels removed nothing from any build. Audit after: `663 fuentes y recursos propios permitidos; 2461 archivos privados`.
- **six internal files moved** `02f26307` — to the private repo `yogiu7-internal`, blobs hash-checked identical. **This stops new exposure and does NOT erase the old:** the files remain readable in the public repo's history, in five release tags and on several branches.
- **`project.godot` version** `3d48cc46` — the Windows build cross-checks the APK's version core against `project.godot`'s `config/version`, so a stale field there refuses the exe while the Android workflow never reads it (it writes `build_version.txt` itself).

### قاعدتين اتعلمناهم النهاردة — RULES, not entries

1. **A green that exits 0 without printing its RESULT line is not a measurement.** `harness-delta.yml` records run `49270657875` as GREEN while measuring nothing for a whole run: `--data=` plus the repo root instead of a data pack, every side burned its 600 s ceiling, no cell lines printed, both tsvs zero bytes, step still exited 0. A cell with no `RESULT GREEN|RED failures=N` line counts as a FAILURE.
2. **A concurrency group cancels an in-progress non-tag run when the next one starts.** Two dispatches in quick succession means one of them silently dies; check the run list, not just the dispatch reply.


### Challenge lane (2026-12-14) — the decline ladder and the ban

**INVARIANT (CODE-READ — do not "fix" this):** `ChallengePenalty.RemoteBackend.verdict(now)` is `banned = cachedBanUntil > now`. It is a comparison against a cached timestamp, which is why a ban ends by the clock with no message and no round trip, and why the decline count only matters at the next counted decline, when the relay answers authoritatively. Turning that timestamp into a boolean would leave a player who stays connected through the expiry refusing challenges until something re-sent the state - silently, with nothing in a log to show it. If a later lane wants a boolean there, it is wrong.

- Patches 0001-0006 are with ship and none of them is pushed from this lane: 0001 pause marker, 0002 toast over a running duel, 0003 decline ladder + count gate, 0004 online row in the hub's settings tab, 0005 relay columns/endpoint/refusal, 0006 client RemoteBackend. Order matters: 0002-0006 need 0001, and 0006 goes last.
- `ChallengePenalty.ENFORCEMENT` stays `"local"` until 0005 is deployed in the same window. A client on `"relay"` talking to a relay that does not answer `challenge_decline` stops banning anyone, silently. Until the flip, the ladder's texts say "from the server" and that sentence is aspirational - the ban is a file on the device, and a reinstall lifts it.
- **UNMEASURED on a device:** accepting a challenge on top of a running offline duel, the return to the paused duel afterwards, and that a decline made mid-offline-duel does NOT move the counter. Cells prove the input layer and the gate; nothing here has been on a phone.
- **UNMEASURED on Postgres:** 0005's three `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` and `setChallengeState`. Every relay test runs the JSON store.
- A refusal while a ban is running shows the same step text the player wrote. A different line for it is a new string from him, not a code change.

**THE INSTRUMENT LESSON (2026-12-14 21:24, from a defect he hit on his phone):** the decline ladder was
built, landed, in a build, and every cell was green, and no decline a player could make ever counted.
`_on_decline_invite()` in the hub sent the decline and stopped, so the hub panel's Decline never reached
the ladder, while the gate cell's control arm called `note_challenge_decline(EXPLICIT, true)` and handed
the gate `shown=true` itself. Every arm proved the GATE; none drove the button. **A cell that calls the
seam is not a cell that proves the feature**: calling a handler directly always looks like integration.
`tests/launcher/challenge_decline_button_cell.gd` now drives the real `_on_decline_invite()` with the hub
open and the panel state the hub creates, and it is proven both ways in the harness: GREEN with the fix,
RESULT RED failures=4 with the one line removed (counter stays 0, no text).

**UNMEASURED on a device, and that is the whole of what the green arm means:** the cell proves the
harness, not his phone. The fix is not proven until he declines from the hub again and sees the warning.
If he still sees nothing, the next thing to print is whether the hub was the open screen at that moment,
because the gate still requires `in_online_lobby()` and no cell can prove that for his device.

**OPEN DESIGN QUESTION, his to decide: one prompt or two.** When a challenge arrives while the online
hub is open, the hub hides the global toast and shows its own invite panel; everywhere else the toast is
the prompt. Two prompts means two code paths, which is how the decline above was lost. The single-prompt
route is the hub not hiding the toast, or the toast not existing. A UI decision, not a repair.


### 1. إصلاحات اللعب ضد الكمبيوتر (أولوية صاحب الشغل)

**اللي اتصلح واتشحن في 1.5.2:** `26f4f1c4` — ثابت السؤال الاختياري اتشال. `f53e180` بقى يمشي على نفس ليستة المرشحين، يحتفظ باللي المسار الأصلي هيستدعيه فعلاً، ويرد 0 لما مفيش. خلية `oc_1520_cpu_revive` أحمر قبل وأخضر بعد. **MEASURED GREEN.**

**اللي لسه مفتوح، بالأرقام:**
- **سلسلة التأثير بتفضل معلقة.** `_f_resolve_remove` بيرجع من أول سطر لأن `0xa15fdc` فاضي وقت ما المحرك بيبص، فالريسولفر بيلف على نفس اللينك: **774 لفة، ATK 222400، لينك 9** في فيديو 21:39. ده غالباً نفس سبب الوميض اللي صوّره. **UNMEASURED — مفيش كود مكتوب.** الخطوة اللي بعدها: طبع `0xa15fdc` قبل النداء مباشرة.
- **معظم سبله ما بتتلعبش أصلاً.** مسار التفعيل `f580940` بيقرأ جدولين من ذاكرة المحرك: 55 id على `0x59e448` و37 على `0x59e4b8`، زائد حوالي 15 شرطي. من 410 Spell في البول، 91 مسمّى و**319 مستحيل يتفعّلوا من إيد الكمبيوتر** مهما كان نصهم. **CODE-READ.** دي تغطية مش تقييم، وواقفة ورا عطل الريسولفر.
- **قرار المين فيز مش شايف الكروت المخصصة.** بيمشي على جداول ids ثابتة 300..1427، ومفيش ولا واحد من الـ332 سحر/فخ مخصصين موجودين فيها، فسبيل في إيد الكمبيوتر عمره ما بيتلعب. الخلية أثبتت إن الكمبيوتر لعب دوره وساب السبيل في إيده. **إصلاح اتعمل واتقاس واترفض** لأنه خلّى الكمبيوتر يلعب أوحش. **MEASURED RED للسلوك، والإصلاح مرفوض بقرار.**
- **الكمبيوتر مابيتاجرش.** لما ملعبه أضعف بيسكت في الباتل فيز خالص. **قرار صاحب الشغل:** يهجم ويجازف ولا يفضل حريص.
- **الباتل نفسه مش المشكلة.** بيقيّم التارجتس، بيرفض هجمة خسرانة، وبيختار الوضع. خلية `cpu_battle_p1_decides` خمس أذرع **MEASURED GREEN**، والذراع الأحمر بيكسر الحكم مش التنفيذ.
- **معلّق ومحتاج رن:** سكورر الـhand-set (البروب بيقطع سقف الدقيقتين، فاتحبس بدل ما ينزل بأرقام غير مقاسة)، وسكورر الـtrap-scan (اتقاس على 4.4.1 ومحتاج إعادة على 4.7.2).

**الصعوبة** من قرارات أحسن مش من ميزة مخفية — كلامه 10:12، وهو الأساس اللي كل بند فوق بيقيس عليه.

### 2. الأداء — الرسالة العربية بتوقف اللعبة (اتصلح، في 1.5.3)

زرار نعم/لا العربي بينادي `Assets.dialog_texts()` من جوه `_draw` (`duel_dialog_window.gd:776` → `:782`)، والنداء ده بيقرأ ويحوّل جدول الـ4,315 سطر من جديد كل مرة، وبيعمل الترجمة العربية على كل الـ4,315 مدخل — مرة لكل زرار في كل فريم.

**MEASURED، نفس البورد، نفس الرن، p50 usec:** بورد بدون نافذة 16,788 · نافذة + رسالة إنجليزية 20,160 · نافذة + عربية **قبل** 514,741 · **بعد** الكاش 19,469. يعني 24 ضعف. النداء الواحد 247,131 usec بالعربي مقابل 2,094 بالإنجليزي.

**الإصلاح:** كاش لـ`dialog_texts()` مفتاحه اللغة وdata_dir، ملف واحد `game/autoload/assets.gd` +18/−2. **اتقاس واتشحن في 1.5.3.**

**التقل العام:** مالوش انحدار مقاس على بورد ثابت — 16.8 إلى 19.4 ms p50 على أربع شجرات بدون اتجاه بالتاريخ. لكن نفس النداء غير المكاش موجود في `duel_dialog_window.gd:644`، `replay_viewer.gd:544/:558/:890`، `normal_duel.gd:1113`، `card_db.gd:820`، فأي سطح بيوصلهم كل فريم كان بيدفع 241 مللي في العربية. **UNMEASURED** على المسار الأونلاين وعلى البوردات اللي فيها أنيميشن كتير.

### 3. الكارت اللي بيفضل في الملعب والخروج عند وضع كارت

مسارات التدمير اتقاست على شجرتين (البيلد اللي معاه وماين) مرتين: على الـpresentation مباشرة، وعلى `normal_duel` الحقيقي مع الباك الكامل 307 ميجا. **MEASURED GREEN** — مدخل الزون وجدول الكارت متطابقين، مفيش شبح، مفيش abort، rc=0، وكذلك الحالات الثلاث مقلوبة.

**الفرضية الشغالة:** `replay_viewer.gd:1034-1051` مابيعديش `_duel.frame()` طول ما الـpresentation مشغولة، والفريم كان بياخد نص ثانية بسبب البند 2 — يعني المحرك مش بيتقدم كفاية عشان الكارت ينزل من الشاشة. **مش تسريب، تجويع.** الاختبار: نفس البروبات على 1.5.3.

**الخروج:** مش quit مبرمج — `get_tree().quit()` في اللعبة كلها موجود بس في تأكيدات الخروج. يعني crash أو قتل من أندرويد. في سابقة موثقة في الهارنس: `corrupted size vs. prev_size in fastbins`, rc=134. **UNMEASURED.**
**من 1.5.4:** الماركر شغال، فأول بلاغ خروج هيبقى معاه آخر سطر بداية من غير خروج ولوج جنبه — يعني البند ده بقى يتشخص من الجهاز نفسه بدل التخمين.

### 4. عائلة الـFLIP

`1512 Summoner of Illusions` عيب كارت حقيقي: التضحية بتتدفع والـFusion Monster مابيوصلش — أربع أذرع محكومة، كلها حمرا على `p1.field.any:2000`، على المسارين. **MEASURED RED.**
`2882 Cobra Jar` بيطلّع توكن حشرة ونصه بيقول زواحف — **MEASURED RED** مع كنترول، والإصلاح قرار بول (صف توكن جديد في `extra_cards.json`) عند صاحب الشغل.
`2820 Gravekeeper's Spy` **مش عيب** — الكارت شغال، والخلية القديمة كانت بتقيس الـaftermath.
مسار flip الكمبيوتر **مش قابل للقياس على التيب ده**: `ai_battle` مابيعلنش هجوم، ونفس السلوك مع بلوك الـpick من `p20_native_battle`.
`FLIP_EFFECT_IDS` ونسخته المكررة `FLIP_IDS` اتشالوا من الشجرة (`430c1d1a`)، والفحص بقى `CardDB.is_flip_monster` عبر `_card_is_flip_monster` — يعني مفيش ليستة بإيد تdrift تاني.

### 5. البيلدات

`1.5.2` اتشحن 15:09، المصدر `eabdb7a6` (ماين `37b7d29e` مدموج على خط البيلد)، الختم مقروء من جوه الـAPK، sha256 `7ca83e19…`.
`1.5.3` اتشحن 15:16، المصدر `cb4de514` (ماين `1d47b384` مدموج على خط البيلد، العداد 19)، الختم مقروء من جوه الـAPK `1.5.3-ʂĦαdow-android`، version_code `97081323`، 115,911,266 بايت، sha256 `a3dee202…`.

`1.5.4` اتشحن 15:57، المصدر `2024a93f` (ماين `f46aef44` مدموج، كوميت الإصدار `f02a6813`، العداد 20)، الختم مقروء من جوه الـAPK `1.5.4-ʂĦαdow-android`، version_code `97083741`، 116,235,485 بايت، sha256 `d2412764…`. اللي فيه:
- **أول سحب للكروت مابقاش يدفع تمن الصور.** كروت اللعبتين وديدان الدمج الاتنين بيتفكّوا وقت الإنترو، فالسحب الأول مابيستناش فك كارت بارد في الفريم اللي قدامه.
- **العربي بقى من اللعبة مش من الموبايل.** الخط مدفون جواها (Noto Naskh Arabic، عادي وعريض، مع نص الرخصة جنبه) وبيتحط بعد الخط الياباني في سلسلة الاحتياط، فأي حاجة كانت بتترسم مابقاش شكلها اتغير.
- **الخروج بقى بيسيب أثر.** ماركر جلسة في فولدر التخزين (سطر بداية، سطر خروج نظيف، والوقفة والرجوع)، وتسجيل ملفات أندرويد شغال ومحدود، فالجلسة اللي بتموت بتبان: آخر سطر بداية ومفيش خروج، واللوج جنبه.

**أي بلاغ منه على 1.5.4 يبقى عيب حي مش أثر بيلد قديم.**

`1.5.5` اتشحن 17:43، المصدر `b9e9d86c` (ماين `fd96244e` مدموج، كوميت الإصدار `b9e9d86c`، العداد 21)، الختم مقروء من جوه الـAPK `1.5.5-ʂĦαdow-android`، version_code `97090123`، 116,239,746 بايت، sha256 `bb319e6a…`. سبعة إصلاحات لعب، كل واحد بالكوميت بتاعه:
- **`f2cf62a5`** Non-Spellcasting Area مابقاش يتوقف تحت Skill Drain وقت تدمير Spell أصلي.
- **`de9d71af`** Rod of the Mind's Eye مابقاش تقليل ضرره يتلغي تحت Drain.
- **`a791c309`** Baou مابقاش يتسكّت جنب Ultimate Obedient Fiend.
- **`897c44aa`** Clock Tower 3797 مابقاش يدفع ضرر مش عليه تحت Drain.
- **`8a762663`** Seal of Orichalcos رجعت تحمي أضعف هجوم تحت Drain.
- **`b33ad569`** الطقوس المدفوعة بقت متسجلة للرجوع من الجراف.
- **`fd96244e`** نافذة الحوار بترسم محتواها من أول تيك بدل ثامن تيك.
**أي بلاغ منه على 1.5.5 يبقى عيب حي مش أثر بيلد قديم.**

**`1.5.6` اتشحن 18:14، المصدر `c6bd463d` (ماين `9343719c` مدموج، كوميت الإصدار `c6bd463d`، العداد 22)، الختم مقروء من جوه الـAPK `1.5.6-ʂĦαdow-android`، version_code `97091990`، 116,243,842 بايت، sha256 `e732f312…`. إصلاحين، كل واحد بالكوميت بتاعه:
- **`9343719c`** شاشة الماز بقت ترسم لما يحصل تغيير بس: كانت بتعيد رسم الشاشة كلها 50 مرة في 50 فريم وهي واقفة، وبقت 0 في 50؛ والكتابة والسكرول لسه بيرسموا. والدليل إن الرسومات دي كانت بلا فايدة: 130 رسمة في 5.5 ثانية من غير ولا بكسل واحد اتغير.
- **`a8b61cf9`** بحث محرر الماز: بيفلتر من الفيو اللي قبله بدل ما يمشي الشجرة كلها — 8 مللي للكي برسالة بقى 0.3–0.9، والـbackspace بيرجع للشجرة واتقاس إن مفيش كروت ضاعت. **أول حرف لسه 42 مللي وده سؤال مفتوح، مش متصلح هنا.**
**أي بلاغ منه على 1.5.6 يبقى عيب حي مش أثر بيلد قديم.**

**`1.5.7` اتشحن 18:58، المصدر `106304d3` (ماين `9f7db3a5` مدموج، كوميت الإصدار `106304d3`، العداد 23)، الختم مقروء من جوه الـAPK `1.5.7-ʂĦαdow-android`، version_code `97094522`، 116,244,011 بايت، sha256 `6963cb22…`، md5 `74b6613f…`، على GoFile `gofile.io/d/LpSlW5CK`. إصلاحين في قرارات الـCPU:
- **`12acd820`** نافذة الفخ عند الـCPU بقت بتسكور كل فخ قانوني وتشغّل الأحسن بدل أول واحد في ترتيب الزون: على لوحة فيها Mirror Force في zone 6 وDraining Shield في zone 5 والاتنين قانونيين، بقى ياخد Mirror Force — 6400 ضد 1600 والمهاجم بيموت. الـarm الأحمر: رجّع السكان لأول قانوني والخلية بقت حمرا على `p0.grave.has:81`.
- **`9f7db3a5`** الـrevive الاختياري بقى يرفض لما مفيش special summon ممكن ينزل أصلًا (`special_locked`) بدل ما يوافق ويضيّع الوحش المجاني: بـRa في الجراف و81 قانوني جنبه، بقى يرفض. خلية oc1520T (اللوحة مقفولة على الـspecial summon) هي اللي بتفصل الحارس؛ شيل السطرين بيخليها حمرا وR وS لسه خضر.
**مش في 1.5.7 وبيستنى البيلد اللي بعده:** إصلاح تحرير الـface-hold (`c760cb7f`)، بوابة Toon World (`820d7c98`)، رد الـCPU على نفي الاستدعاء (`54daa537`)، واختبار حدود شاشة اللانشر (`b0bc7296`/`3ef80845`).

**`1.5.8` اتشحن 20:03، المصدر `2e67b0f5` (ماين `02cc9a8c` مدموج، كوميت الإصدار `2e67b0f5`، العداد 24)، الختم مقروء من جوه الـAPK `1.5.8-ʂĦαdow-android`، version_code `97098186`، 116,244,011 بايت، sha256 `9c3b56af…`، md5 `e0ca9507…`، على GoFile `gofile.io/d/fILh7l7I`. خمسة إصلاحات، كل واحد بالكوميت بتاعه:
- **`02cc9a8c`** البورد مابقاش يفك ويعيد بناء سبرايتات كل زون في كل فريم وهو ساكن: إعادة بناء الجدول الكامل 32 في الثانية بقت 3.7، وفك/إعادة إنشاء سبرايتات الزون حوالي 600 في الثانية بقوا حوالي 82، وشغل الـCPU للبورد 18.6 ms/s بقى حوالي 2 ms/s. والدليل على إن الشكل ماتغيرش: مقارنة بيكسل بـAE بين الرسم الكامل والخفيف على بورد ساكن = صفر بيكسل.
- **`820d7c98`** بوابة Toon World: وحوش الـToon بقت محتاجة Toon World مكشوفة عشان تتنادى Normal أو تتحط Set أو تتسحب من البايل — تلات مسارات كانت مفتوحة كلها وكلها اتقفلت واتقاست.
- **`54daa537`** رد الـCPU على نفي الاستدعاء بقى قرار قيمة (atk >= التكلفة) بدل سكوت: 1300 و1000 اتقبلوا، 800 اترفض، والافتراضي رفض زي ما كان.
- **`c760cb7f`** تحرير الـface-hold: 400 إمساك و47 ميجا VRAM كانوا بيعيشوا بعد `invalidate_card_face_cache()`؛ بقوا إمساك واحد والذاكرة رجعت للخط الأساسي (9.62 مقابل 9.40).
- **`b0bc7296`/`3ef80845`** اختبار حدود شاشة اللانشر: بيثبت إن السؤال مخفي أو مفكوك في نفس لحظة رجوع الـhandler، وإن تسجيل الدخول مش مفتوح تحته.
**أي بلاغ منه على 1.5.8 يبقى عيب حي مش أثر بيلد قديم.**

**على ماين ومش في أي بيلد لحد دلوقتي (2026-12-12 20:48):**
- **`1b56e56a`** إصلاح اختبار تخطيط الإعدادات (توقعات قديمة تلاتة) + تصحيح كومنت الـhint في `launcher_controls.gd` (22 مش 19). **اختبار وكومنت بس، مفيش تخطيط اتغير.**
- **`3817a8d6`** خلية leg_kh المنتهية: `hermos_copy_cid` بقت 0 بدل 3136 مع سببها في الملاحظة، واسم الخلية اتغير عشان يقول الحقيقة. **خلية بس.**
الاتنين راكبين البيلد اللي بعده.

**مش في أي بيلد لحد دلوقتي (2026-12-12 مساءً):**
- **`364f82f8`** PF20 v3 في الهارنس، مع المشي: +2 أحداث، +1 زوج، +1 خلية، ومفيش حاجة خرجت من الطقم.
- **`428d39a1`** تصحيح فيكستشرات Fusion Gate، وسابت الأحمرين اللي قبل التصحيح على `UNKNOWN ACT KEY` من غير ما تلمسهم.
- **`67fe32e9`** INSTRUMENT_GAPS سبع بنود.
- **حذف فرع** `b135/drain-gates` عند `7c73b05b`، والـarchive ref اتساب، والهيدز بقت 102. Pandemonium arm 7 **UNGRADED** لأن كنترول الـno-Drain مش شايف الإضافة، فالحذف ده مش إجابة على السؤال ده.

**تصحيحات على أرقام اتقالت قبل كده، متسجلة كتصحيح مش كإضافة:**
- الهارنس بعد PF20 هو **19,784 سطر**، مش 19,789.
- رقم **9.2 usec** لتكلفة نداء فلتر الكروت **اتسحب** من اللاين اللي قاسه؛ الأرقام end-to-end هي حوالي 20 usec للكارت على استعلام بحرف واحد وحوالي 4.5 على حرفين.

### 6. البوابة اللي مش بتشتغل

الـstatic suite عمرها ما كان ليها workflow — كانت خطوة جوه `build-android.yml`، والبيلدين بقوا dispatch-only فمفيش حاجة بتشغلها على push. `data-gates.yml` بتشتغل على push بس بتغطي حاجات تانية. **الحل:** `static-suite.yml` — push على main فقط + dispatch، `contents: read`، مفيش artifacts ولا كتابة. **MEASURED GREEN** — رنّت مرتين على push: `#1` id `48977576953` على `37b7d29e`، و`#2` id `48978554748` على `1d47b384`، الاتنين success.

### 7. الفروع

221 من 342 اتشالوا بعد إثبات، و120 لسه شايلين كوميتات ماين مابيوصلهم. `fix/flip-allowlist-carddb-2026-12-12` اتشال النهاردة بعد ما اتكتبت الكوميتات اللي بتستبدله. الأربعة اللي مفيش لهم merge base (apk-parts-111/112/113 وupdate-feed) ممنوعين.

### 8. طلب الـpeer

اللي على الاتصال التاني طلب مرتين سورس `duel_harness.gd`. **مبعتوش.** القرار عند صاحب الشغل: diff محدود لدوال الـact اللي هو سماها، مش الملف كله.

## 0. حالة الفرع — تسليم بارد

**آخر تحديث:** 2026-12-09 مساءً. آخر كوميت كود/دمج على `release/next` = `1051294c`، وفوقه كوميتات NOTES (التيب الحقيقي هو `git log -1` على الفرع). **الهارنس الكانوني: `3ea89229c7191a36c5c2b79b4a2b7d50`**.

**الدفعة دي كانت بتحاول تعمل إيه:** تخلّص خلايا Valkyrie، وبعدها تشتغل كمُجمِّع: كل فرع lane يخلّص يدفع شغله، واللي خلاياه خضرا وبدون تعارض يتدمج في `release/next`، وبعد كده بوابة أوسع وشحنة 1.3.10 جاهزة للتاج.

**اللي اتوجد واتصلّح الليلة، وكل سطر واقف على أنهي pin:**
- **2769 Fatal Abacus و2860 Coffin Seller** — الـ500 والـ300 بيتدفعوا لما الوحش يتبعت من الملعب للمقبرة بدل ما يتدمّر. **مقاس أخضر على `5451e4a6`**: ab2769 AB1 asserted+2، lane_hi_sendgy 3/3، coffin_seller send_gy + كنترول التدمير. الكنترول التالت اتقطع مرة على سقف الـ100 ثانية (كان أخضر على `4e9a0224`) ولسه محتاج رن. على الـpin الحالي اتأكد **AB1 بس** (11.68). (11.61)
- **نافذة الـdesignate** — العطل كان أداة مش كارت: النافذة بتتحل بـ**accept** مش بالضغط، وبعدها الـfeed اتقفل تاني على «أي نافذة مفتوحة» وده كان هيجاوب `msg 235` وهو discard، فبقى الشرط **حركة `ui_target_selection_mask`**. الـpin اتنقل `5451e4a6` → **`3ea89229`**، وكل حكم designate على `5451e4a6` أو أقدم بقى **PROVISIONAL**. (11.47-11.51، 11.58-11.60، 11.65، 11.68)
- **2985 The Spell Absorbing Life** — الكود اتطبّق من باتش traps-2 (`3d45a5b4`): العدد هو الوحوش اللي الكارت قلبها، مش الوحوش على البورد. **FIXED/PROVISIONAL، غير مقيس على الـpin الحالي.** (11.53-11.55)
- **ملكية الأعلام المستمرة** (`9e4eb1f6`): حماية Fallen Paradise 2576 وMound 2619 كانت بتفضل بعد ما الكارت يمشي، و**2592 Horus LV6** كان بيفضل `spell_immune` بعد ما Skill Drain يحل. **قراءة كود بس (CODE-READ)، مفيش خلية، غير مقيس.** (11.70)
- **درِفت النسخة**: `project.godot` و`export_presets.cfg` كانوا 1.3.9 والعدّاد 6 (يعني 1.3.10). اتصلّحوا بسطرين بـ`version_scheme.py --write`، و`--check` rc=0 و`--selftest` rc=0. (11.69)

**اللي لسه مفتوح ومين صاحبه:**
- **`eq0`** (إيه اللي بيعدّه) — سؤال عند فرع الـinstrument، ماردّش عليه (خلص ليلته). من غيره **1550 Dragonic Attack** مرشّح عيب ومفيش حكم. (11.56-11.57)
- **انقسام الـaccept**: بيثبت لزونات الوحوش (1213، 1181) ومابيثبتش لزونات السحر/الفخ (1539 `msg 166`، 1158 `msg 144`). الاتنين **UNMEASURED**. (11.62)
- **966 The Flute of Summoning Dragon = FAILS** بأدلة `lord_probe` (البوابة مفتوحة والليستة فيها التنينين، ومفيش استدعاء). صاحبه فرع spells-1. (11.63)
- **1070/1071/1077** فجوة أداة واحدة: مفيش driver ليد الخصم. **1258** مفيش handler (من الأربعة الفاضيين 1250/1251/1257/1258). **1024/1040** واقفين على حدود fixture. (11.63-11.64)
- **traps-2** مابيقدرش يدفع (ساندبوكسه بلا credentials)؛ سجله في باتشات، وسلسلة الـ18 كوميت مش مُعاد تشغيلها. (11.55)
- **~85 ملف خلية** من `lane*`/`*_cells` لسه ماترنش خالص — شغل بعد الشحنة، مسجل في 11.38.
- **قرار التاج** عند صاحب الشغل، مش عندنا. (11.67)

**الفروع والـpin الكانوني:**
- `release/next` فرع التجميع، و`notes/coin-call-hero-audit` نقطة البداية. **`main` و`master` و`build-135` ممنوعين**، ومفيش force push.
- **الهارنس الكانوني `3ea89229c7191a36c5c2b79b4a2b7d50`** — أي حكم على md5 أقدم منه **PROVISIONAL** ومايدخلش الـchangelog. سلسلة الـmd5 الليلة في 11.42-11.44 و11.58.
- تفاصيل كل فرع في ملفه: `docs/lane-spells-1-2026-12-09.md`، `docs/lane-spells-3-2026-12-09.md`، `docs/lane-traps-1-2026-12-09.md`، `docs/lane-flip-2-2026-12-09.md`، `docs/lane-fieldzone-2026-12-09.md`، `docs/lane-deadcards-2026-12-09.md`، `docs/lane-coin2877-2026-12-09.md`، `docs/lane-net-audit-2026-12-09.md`، `docs/lane-valkyrie-2026-12-09.md`، `docs/lane-hero2534-2026-12-09.md`، `docs/lane-hero3545-2026-12-09.md`، `docs/lane-choose-deck-gy-hand-2026-12-09.md`، `docs/lane-choose-sacrifice-field-2026-12-09.md`، وفي `Yu-Gi-Oh-Power-of-Chaos-Remake-main/docs/`: `lane-harness-instrument-2026-12-09.md` (قسم 15: الكروت الفاضية وبوابات الـaccept)، `lane-spells-2-2026-12-09.md`، `lane-traps-2-2026-12-09.md`، `lane-flip-1-2026-12-09.md`، `lane-heroes12-2026-12-09.md`، `lane-hero-cells-13-24-2026-12-09.md`.
- الـcensus: `docs/coverage-census-2026-12-09.md`.

**قواعد ثابتة:**
1. مفيش «اتصلّح» لأن الكود موجود. كل صف ليه لافتة: **MEASURED GREEN / MEASURED RED / UNMEASURED / CODE-READ / PROVISIONAL**، و`asserted=0` مش دليل.
2. **خلية خضرا + كنترول بيفشل زي ما هو متوقع** — مش كنترول مختلف بس، ومش كنترول بيأكد حاجة الكارت ماكانش المفروض يعملها.
3. اللي اتصلّح بالكود وماتقاسش **مايدخلش الـchangelog**، واللي اتقاس على فرع lane بس بيتكتب جنبه كده.
4. كل حكم بيتكتب جنبه **md5 الهارنس** اللي انتجه.
5. ممنوع: `main`، `master`، `build-135`، force push، تاج، نشر، لمس الفيد — من غير كلمة صاحب الشغل.

**الحالة دلوقتي:** شحنة **1.3.10** متوقفة على قرار التاج من صاحب الشغل. **مفيش تاج، مفيش نشر، مفيش دمج على main.** (11.67)
وفي **مراجعة رؤية للـspectate والـbench** شغالة دلوقتي؛ **حالة النشر بتاعتها غير مؤكدة لحد ما تبلّغ**، فمايتكتبش عنها إنها على السيرفر.

---

## ميديا فاير — الطريقة اللي بتشتغل (مقاسة 2026-12-09)

**قاعدة ثابتة:** رابط التحديث في اللعبة لازم صفحة ميديا فاير. ممنوع جت هاب.
الحساب: `secondaryschool2271976@gmail.com`.
**سقف 26214400 بايت ده سقف أداتنا، مش سقف ميديا فاير.** ميديا فاير بتاخد 112 ميجا في نداء واحد.

**الطريقة (بعد ما تسحب `session_token` من المتصفح مرة واحدة):**
1. `POST https://www.mediafire.com/api/1.5/user/get_action_token.php` — `type=upload&lifespan=1440&response_format=json&session_token=<session>` → `action_token`.
2. `POST .../upload/check.php` — `uploads=[{filename,folder_key:"myfiles",size,hash(sha256),resumable:"yes",preemptive:"yes"}]` → `upload_url` وعدد الوحدات.
3. `POST https://www.mediafireuserupload.com/api/upload/simple.php?response_format=json&session_token=…&folder_key=myfiles&action_on_duplicate=resolve` — `Content-Type: application/octet-stream` + `X-Filename`/`X-Filesize`/`X-Filehash`/`X-Filetype`، والبايتس في الـbody. **112 ميجا في 8.2 ثانية، نداء واحد، مفيش تقطيع.**
4. `POST .../upload/poll_upload.php?key=…` → الـquickkey النهائي.

**المشاكل اللي ضيّعت ساعتين، وكل واحدة فيهم شكلت زي حاجة تانية:**
- **`jq -r` بيزوّد newline، فالتوكن بقى 145 حرف بدل 144.** ميديا فاير بترد "expired or invalid"، والرد ده بيقرا كإن التوكن غلط. **`tr -d '\r\n '` قبل أي استخدام.**
- **`app.mediafire.com` هو الـSPA، مش الـAPI.** بيرجع صفحة HTML أو 405. الـAPI على `www.mediafire.com/api/1.5/` بس.
- **`fetch` من صفحة app لـwww بيفشل CORS.** الحل: الـnavigation بيرجّع JSON عادي.
- **التوكن في الـbody مش في الكوكيز.** و`session_token` مخزّن httpOnly، فمش بيتقرا من الصفحة.
- **الـ`upload_key`/`unit_size`/`bitmap` في الـbundle هي المسار القديم.** اللي بيشتغل هو `action_token`.
- **بعد الرفع التوكن بيموت** — `error 105`. استخدمه مرة واحدة.

**الشحنة اللي اترفعت بالطريقة دي:** `PowerOfChaos-Android(11).apk`، quickkey `u0w855okj499wqz`، 112,582,240 بايت، sha256 `57651ae70e8c172ddc2ed580ed1af596cdbab4fa66c60ffe5a575dfc87e263b8` — نُزّل من الصفحة العامة وطابق الـAPK بالحرف.

---

هذا الملف مرجع تراكمي. يُراجع دوريًا. أي رقم لم يُقس، أو قياس لم يُكرر، أو استنتاج من قراءة كود فقط، مكتوب بجانبه أنه غير مؤكد.

**قاعدة الملف:** دفتر مفتوح، مش أرشيف. كل بند يدخل بيلد يخرج من الملف، ويُترك مكانه سطر واحد: «شُحن في بيلد كذا». الملف مقسوم على خطوط الشغل. **قسم أداة الاختبار دايم ومبيتقفلش.**

---

## 1. واجهة الأونلاين

**مفتوح:**
- ريل المتفرج: `node --test` بيرجع 4/4 فشل بسبب `ws`/`pg` مش مسطّبين. **غير مؤكد — البيئة، مش الكود.**
- أي «أخضر» على الريل لازم يكون من مجموعة اختبار شغالة، مش من `audit` بيقول الملفات مسموحة.

**قرارات:**
- 2026-12-09: الريل مايدخلش على دليل الـaudit لوحده. لازم `npm install` والمجموعة تشتغل. (قرار هندسي عندنا، مش من كلام اللاعب)

## 2. يوبيل

**مفتوح:**
- مفيش قياس اتعمل على يوبيل الليلة. أي كلام عنه هنا **غير مؤكد**.

## 3. أبطال العناصر (HERO)

**اتشحن:** إصلاح Mask Change (كارت 3697) — بقى يجيب كل Masked HERO بالاسم بدل اتنين مكتوبين بالإيد، فـDian وGoka بقوا يطلعوا. **شُحن في بيلد 471** (`64661add`).

**اتركّب، لسه مش في بيلد:** `hero-pile-dispatch` (3 كوميتات من bundle `ef3e50a2…`، tip `7bccd667`، base `85c1f04a`) اتراكبوا على `600f5ec1` **بدون أي تعارض** → `bbf5f4da`، `43b3b840`، `f89a5b53`. الإصلاح: `special_summon_from_pile` مبتبعتش `on_summon_or_flip`، وكل مستدعي بيبعتها بنفسه؛ 15 كارت متأثرين. بوابة `526810b3` خضراء (PROPGATE failures=0، BOOT script_errors=0 parse_errors=0). **غير مؤكد:** مفيش ماتش اتقاس فيه سلوك الكروت دي بعد الدمج؛ الأخضر هنا بوابة، مش إثبات إن الاستدعاء بقى بيوصل مرة واحدة في اللعب.

**حقائق إنجن:**
- `special_summon_from_pile` مبتبعتش `on_summon_or_flip`. (كود)

## 4. فالكيري

**مفتوح:**
- 14 صف على `internal_ids 3901-3914` / `indexes 1925-1938`. النسخة الأولى كانت فيها صف بيفروست على `32236916` وهو **Rainbow Bridge Bifrost** (سحر نورد) مش بيفروست؛ التصحيح `99000003`.
- الأرت مش موجود، فالصفوف بتشاور على ملفات مش موجودة. **الصفوف من غير كود تأثير = كروت ورق**، ومتحسبش «الكروت شغالة».
- مستني الباكست الكامل (أرت + كود + خلايا).

**حقائق إنجن:**
- الرقم المطبوع على الكارت يغلب أي رقم من عندنا. «Valkyrie Zwei» هي **Zweite** `30411385`. (قياس)
- بيفروست عمره ما اتنشر كورق فمالوش نص رسمي. (قياس)

## 5. أداة الاختبار والهارنس (قسم دايم)

**حالة الأداة عندنا (مقروءة من الفرع 2026-12-09 14:05، تيب `bf01a250`):** `duel_harness.gd` md5 `b67b7ba8dcdebf1487c219612af6c7ab` (15,191 سطر)، والـREADME 1,967 سطر md5 `14a45f29`، و879 ملف تحت `tests/duel_harness/`. **والبيلد `1.3.7` نفسه اتقطع على `f1460590` (15,183)** لأن تهمة الـkeyorder نزلت بعده — فأي أخضر لازم يسمّي البين اللي اتقاس عليه، وبين مختلف = رن مختلف. (قياس)

**شُحن في 1.3.7 (رن `48296670724`، head `39d6b742`):** كود الهارنس اللي الجرينز بتستند عليه — exit-4 للـUNMEASURED، و`expect_list_closed` كادعاء حقيقي، وحارس `FIELD ENTRY LOST` مع حلّ الاسم بالـid، وريبورتر البرومبت اللي المحرك جاوبه. **القسم ده دايم ومبيتقفلش.** (النسخة القديمة `b64b2e23` 14,274 كانت superset من نسخة لينة الأنيميشن `2a7b9d03` 13,399 بفرق سطرين في `KNOWN_KEYS` وفلتر `expect*`.)

**اتشحن:** `summon_shot.gd` نسخة `0091a2797877bdf9531d19eab3463a99` (772 سطر) — فهرس الكارت بيتنادى باسمه والحالة الرمادية بتعلن نفسها. **شُحن في بيلد بعد 471** (كوميت `d4bf86b7` على `build-135`).

**مفتوح:**
- هارنس `c9a0e3d` (evidence kind، ratchet، `menu_offered`، إصلاح `closed`، مفتاحين في `KNOWN_KEYS`، تلات fixtures): **كونفلكت** على `duel_harness.gd`. محتاج re-cut.
- `0002` (rig الأنيميشن): كونفلكت على `summon_shot.gd`. عندنا `d97205c8`، والـpatch على `0091a279`. re-cut.
- `menu_offered` **من غير خلية**، ومغطى بـ`/tmp/sj_run3.log` بس، **وممنوع يتحسب مغطى**.

**أخطاء اتعلمناها:**
- **عدّ السطور المضافة بيجاوب «هل المحتوى موجود»، مش «هل فيه حاجة ناقصة».** المقارنة لازم في الاتجاهين. (حصلت مع `duel_harness.gd` وطلعت نسختنا superset.)
- **rc=0 مش دليل نجاح.** مشروع مش بيتكومپايل بيبوّت rc=0. العدّادات (`script_errors`, `parse_errors`) هي الحكم.
- **البوابة بتقيس المنتج، مش الأداة.** تغيير أداة بيحرّك أرقام البوابة.
- **`git apply --check` على شجرة نضيفة هو الاختبار الوحيد.** `patch -p0` بيخفي رؤوس `diff -u`.
- **كونترول مشتق لازم يشتق من القيمة الصح وفي اتجاه الكسر، ويتحقق إن التبديل تعديل واحد قابل للعكس.**
- **باتش متطبق خلاص بيرفض بنفس رسالة «patch does not apply»** — لازم تتفرق عن الرفض الحقيقي بمقارنة المحتوى.
- **الـ`NO DELTA` هو كاشف الكنترول الفاضي، ومسك كنترول اتكوم والجرينز كلها كانت بتخبّيه.** كنترول كل مفاتيحه بتتحقق **قبل** الفعل مش كنترول. الحالة: كنترول ناقصه `p0.lp 7400` (الـ600 ضرر اللي الكنترول بياخدها لأن الإجابة بـ«لأ» بتسيب الهجوم واقف) قرا GREEN أسابيع وUNMEASURED أول ما اتراجع، لأن من غير المفتاح ده كل مفتاح معلن كان بيتحقق قبل الفعل. (قياس، 2026-12-09)
- **تعليق بيقول «الشجرة مافيهاش ليستة» هو ادعاء، وبياخد نفس معاملة الأخضر.** ذراع 3262 برّر فجوته بإن الشجرة مافيهاش ليستة Neo-Spacian، و`NEOSPACIAN_IDS` موجود في `extra_card_effects.gd:182` (الرقم اللي كان بيتقال 169، والمقروء من الشجرة 182)، ومستخدم في `custom_effects_spells.gd:3413` وفي `:223`/`:225` من نفس الملف، و**12 صف في `CONTACT_FUSION_RECIPES` (`custom_effects_monsters_2.gd:183`) بيستخدموا المدى 3240-3246 كماتيريال**. حد إنچن مكتوب في تعليق مش قياس. (قياس، 2026-12-09)

**حقائق ريج (مقاسة 2026-12-09):**
- **`enter_phase` قبل الهجوم بيقتل الإعلان.** العمليتين بتكتبوا نفس كلمة الأكشن؛ الفرق في إزاي الفاز اتوصل. خلية بتكتب بايت الفاز الأول معناها إن معالج المين فاز مابيسألش «to Battle Phase؟»، والـbattle sub-state machine مابيتسلّحش، والإعلان بيطبع `ret=2 sb=2 a114c0=0` ومفيش حاجة بتتقدم. **نفس الـop من غير خطوة `enter_phase` بيحل.**
- **`next_turn` بيسيب كارت S/T المحطوط بالفيكستشر مقلوب (face down).** محطوط مكشوف في السِت أب بيقرا `up=true`؛ بعد `next_turn` بيقرا `up=false`. فأي بوابة محتاجة S/T مكشوفة مابتنفعش على خلية اتقدمت بـ`next_turn`، وخطوة `p16` بتسيبه مكشوف.
- **الاختيار (pick) بيسكن على المستوى اللي عائلة الخلية بتستخدمه.** `list_picks` على المستوى الأعلى في عائلة hero19/3687، وجوه `act.steps[1].list_picks` على خطوة الـpump في عائلة hero97. **«اتقصّت ولسه حمرا» مع نفس الـPUMP GAP هي بصمة إنك عدلت المستوى التاني**، والخطوة اللي بعدها بتبقى تدوير في الكارت، وهي غلط.

**قاعدة شحن (من اللاعب، 2026-12-09 01:43، رسالة `bd7577d9-e6b6-528e-a16d-b75b9594382c`):** أي دفعة تعدّي البوابة تتنشر على طول؛ مفيش كوميتات تتكوم على الفرع من غير بيلد.

**حقائق عن الريبو والبوابة:**
- **فخ التاج/الفرع:** `refs/tags/build-135` = `f43852a9` (قديم)، و`refs/heads/build-135` هو خط الشحن. `git fetch origin build-135` بيجيب التاج. الصح `git fetch origin refs/heads/build-135`. المرجع الثابت للعربي `refs/heads/ar-tip` = `64661add`.
- أرقام البيلد = أرقام الـruns. 464 = `e499006a`، 471 = `64661add`، و**`1.3.7` = رن `48296670724` على `39d6b742`** (اتنشر 2026-12-09 14:00، الأصل 114,107,199 بايت).
- البوابة: REDEYES 0/16، PREFLIGHT rejected=0، BOOT 0/0، CELLS 3/3، RITUALCELLS 3/3، PROPGATE rows=867.

## 6. قرارات اللاعب (كل بند برقم رسالته)

كل بند هنا لازم يكون معاه رقم الرسالة اللي جابته. اللي مفيش له رسالة بينزل تحت «غير مؤكد».

- **2026-12-09 01:21 — بيلد ينزل حالًا:** «اهم حاجة اللي يتم نزلو بيلد علطول». (رسالة `d96a4149-28df-536e-ada2-1e3ddaf7d3dc`)
- **2026-12-08 22:40 — `custom` تبقى `ʂĦαdow` في نص الإصدار** (`\u0282\u0126\u03b1dow`). (رسالة `418900d6-c1e3-548c-a957-e87128ceec2a`، وتأكيدها 2026-12-09 01:32 رسالة `e66822d1-a901-5ee7-8c71-e346ad124947`) — **اتنفّذ:** `1.3.5-ʂĦαdow-android`، الكوميت `f3c61bfd`.
- **2026-12-09 01:31 — اسم ملف الـAPK `PowerOfChaos-v1.3.5.apk`**، من غير رقم بناء، حروف عادية بدون زخرفة. (رسالة `6ccbae5f-92f4-548d-a101-7fc94438b9ec`) — **لسه مش منفّذ:** الاسم الحالي `PowerOfChaos-Android.apk` في 5 مواضع كود + الـworkflow.
- **2026-12-09 01:31 — الاسم في ركن اللعبة يبقى رقم الإصدار مش رقم البيلد.** (رسالة `47427f43-2255-58f0-9010-bf46837fbe32`)
- **2026-12-09 01:40 — سجل الملاحظات دوريًا على فرع الرفرنس:** «سجل كل الملاحظات على فرع الرفرنس بشكل دوري». (رسالة `4d4aced5-70be-5dcc-95d1-efd4fe00c6d6`)
- **2026-12-09 01:42 — مفيش تراكم:** «متراكمش أي حاجة اللي يتم ضيفه في البيلد» — أي بند اتنفذ واتشحن يخرج من الملف ويتساب مكانه سطر واحد. (رسالة `435ac30a-c1be-5d5f-a17a-a979e35fb623`)
- **2026-12-09 01:42 — أقسام الملف على خطوط الشغل:** «اقصد اللي يتم في الشغل اللي احنا شغالين فيه: واجهة الأونلاين، يوبيل، أبطال العناصر، فالكيري»، وقسم أداة الاختبار والهارنس دايم مبيتقفلش. (رسالة `1eb69561-2bd1-5c8c-a896-4ea4280c9af3`)
- **2026-12-09 01:43 — أي دفعة تعدّي البوابة تتنشر على طول، ومفيش كوميتات تتكوم على الفرع من غير بيلد.** (رسالة `bd7577d9-e6b6-528e-a16d-b75b9594382c`)

**غير مؤكد — مصدره مش متأكد (والبحث اتعمل، مش «مالقيتش»):**
- **مرآة ميديافاير مع كل بيلد:** البحث اتعمل على `phone_messages` بكل الخدمات وعلى محادثة الوالد بكلمات `ميديافاير` و`mediafire` — **مفيش ولا صف `author='user'`**؛ اللي طلع كله تقارير الأجنت نفسه. فالقرار ده مش من كلام اللاعب في السجل المتاح. (الوضع: مسدودة تقنيًا — رفع المتصفح بيرفض أي ملف > `26214400` بايت والـAPK 112,586,336.)
- **المقارنة والتحديث جوه اللعبة على `version_code` الرقمي مش على النص:** نفس البحث (`version_code`) — مفيش صف لاعب. مصدره مش متأكد كقرار لاعب. (الحقيقة التقنية نفسها مقاسة من الكود.)

## 7. مؤكد ومش مؤكد

**مؤكد (مقاس):** كل بند مكتوب جانبه (قياس). **شُحن في 1.3.7 (رن `48296670724`، head `39d6b742`):** الرقم بقى من مصدر واحد — `game/tools/build_counter.txt` (قيمته 3) اللي `version_scheme.py` بيقراه ويكتب `project.godot` و`export_presets.cfg`، و`build_apk.py` قارئ مش كاتب؛ `--check` rc=0 و`--selftest` OK. **القرايات التلاتة من جوه الـAPK النازل:** `build_version.txt` = `1.3.7-ʂĦαdow-android`، و`build_info.json` = `v1.3.7-ʂĦαdow-android`، والمانيفست `versionName 1.3.7` و`0.48` مش موجود فيه؛ `versionCode` = `96817496`. النص العربي المعروض من `arabic-cards.json` مفتاح `description` (28 من 28 في الدامب). 2874: الإنجن بيقارن هجوم المهاجم بدفاعه، ودفاع 2874 = 2000. 3069: المعروض هو الصح.

**قاعدة شغل عندنا (مش قرار لاعب — مفيش لها رسالة في السجل):** `config/name="Yu-Gi-Oh!"` و`config/version="0.1.0-Abdo.135"` في `game/project.godot` سطر 13 و14، ومحدش طلب تغييرهم. البحث على `config/name`/`package/name` في `phone_messages` ومحادثة الوالد رجع صفر صف لاعب.

**حقائق إنجن:** نص الإصدار اللي فيه حروف غير ASCII (`ʂĦαdow`) **بيكسر بيلد ويندوز**: `tools/build_android.py:81` بيطبع الاسم بـ`print`، و`cp1252` بيرمي `UnicodeEncodeError` (run 472، `2026-12-08T23:44:41Z`). الانهيار في سطر طباعة تشخيصي، والبابليش بيتشال معاه. (قياس من لوج الـrun)

**غير مؤكد:** كل بند يوبيل. `ARSENAL_SUMMONER_EXCLUDED` في `custom_duel_ops.gd:99` (قراءة كود، مش قياس). أي رقم فالكيري قبل دخول الأرت والكود. أي إصلاح لسه ما اتقاسش على أداة الشحن `b64b2e23`.

## 8. قواعد التنفيذ

- **قبل أي إجابة عن طريقة شغل (بناء، رفع، استضافة، لينكات) — افتح NOTES الأول. ممنوع نجاوب من الذاكرة.** الملف هو المصدر، والذاكرة بتغلط. لو البند مش موجود في NOTES، ده سبب تضيفه مش سبب تجاوب من دماغك.
- **أي حاجة نتعلمها عن طريقة شغل تتكتب في NOTES في نفس اليوم، مش في الشات.** الشات بيتنسي، الملف لأ.

**حقيقة طريقة الرفع واللينك — منقولة حرفيًا من `docs/ship-notes.md` سطور 56-60:**
> `game/autoload/update_feed.gd:15` (`DEFAULT_FEED_URL`) is where the app **fetches the feed JSON from**, not the download link. The download address is the `url` field inside that JSON, and `open_download()` hands it to `OS.shell_open`, so the player's browser loads it. A MediaFire `/file/<quickkey>/<filename>/file` page works as that target; the download href inside the page does not (new host and signature per load), so never bake a download host into the feed.

**تصحيح لبند المرآة:** الجملة «رفع المتصفح بيرفض > `26214400` بايت» هي حد **أداتنا** (`cloud_browser upload-file`)، مش حد ميديافاير. الحساب مسجل دخول، وصفحة الرفع بتاعت ميديافاير بتاخد ملفات كبيرة. (قياس: رسالة الأداة الحرفية + `docs/ship-notes.md`)

### قواعد اتولدت من الليلة (2026-12-09)

- **قبل ما تقول باتش بيتعارض، اعكس.** `git apply --check` فشل → جرّب `git apply --check --reverse`؛ نجح؟ المحتوى في الشجرة أصلاً والباتش landed. العكسي فشل كمان؟ بص على الـhunk بـ`git diff <base> -- <file>`. والحسم دايمًا عدد أسطر، مش انطباع.
- **مفيش مرجع في الشجرة مش معناه مش بيتنفذ.** الـdispatch بالجدول وبالـopcode مش بيبان في grep.
- **الخلية اللي بتتقال كدليل لازم تكون موجودة على الفرع اللي بتتقال عليه.** `skyscraper_2645_damage_calc.json` مش موجود في أي فرع. البديل `sky2645_battle_atk_undo.json` (md5 `dbef8ea3e2204fb952769b3f1caa2d0e`، 4 خلايا، 4/4 GREEN على `c940839e`) — بيتعاد، فأنضف من الدليل الأصلي.
- **عدّ المراجع صفر = فرضية، مش finding.**
- **بيئة الهارنس:** worktree جديد من غير `.godot` cache → Godot بيفشل في الـautoloads ويلف في `platform_input.gd:155` لحد timeout. الحل `godot --headless --path . --import` مرة واحدة (21 ثانية). وأي خلية محتاجة prompt لازم `xvfb-run -a`.
- **التوكنات والـsecrets:** أي توكن بيتقرا من أداة لازم يتنضّف من الـwhitespace قبل الاستخدام، ويستخدم مرة واحدة، ويتحرق بعدها.

## 9. الرفع والاستضافة (ميديا فاير)

- **الرفع على ميديا فاير بيتم من المتصفح (cloud browser) والحساب مسجل دخول بالفعل** (`secondaryschool2271976@gmail.com`، مساحة 2.03/10 جيجا، وفيه ملفات APK مرفوعة قبل كده بحجم 105.99 ميجا). مفيش API ومفيش مفاتيح dev portal ومفيش حاجة تطلبها من اللاعب.
- **حد أداتنا:** `cloud_browser upload-file` بيقرا الملف كله ويترفض لو أكبر من `26214400` بايت. ده **حد الأداة**، مش حد ميديافاير. (قياس: رسالة الأداة الحرفية على APK بحجم 112,586,336.)
- السرعة المقاسة قبل كده: 67 ميجا خدوا 8 دقايق. **الرفع البطيء مش فشل.**
- اللعبة **بتفتح اللينك في متصفح الموبايل** (`update_feed.gd:140` → `OS.shell_open`)، مش بتنزل الملف بنفسها. **صفحة ميديا فاير كفاية، مش لازم لينك مباشر.**
- **خريطة الرفع من الـbundle** (`https://app.mediafire.com/assets/index-Dg0z64Rj.js`، 1,034,911 بايت، مقروء بـcurl+grep): الـbase `${origin}/api/upload` وبيديله fallback `https://ul.mediafireuserupload.com/api/upload`، والمسارات `/simple.php` و`/resumable.php`. الرفع الكبير = resumable، وبياخد `upload_key` + `number_of_units` + `unit_size` + `bitmap` من كائن `resumable_upload` اللي بيرجع من `upload_checks`. ومسارات قديمة موجودة كمان: `/api/1.5/upload/check.php`, `/instant.php`, `/poll_upload.php`, `/add_web_upload.php`, `/get_web_uploads.php`.
- **سقف `26214400` بايت على أي أداة بترفع ملف من الـworkspace** — مقاس على `cloud_browser upload-file` **و** `google-drive upload` بنفس الرسالة. فدرايف كمصدر CORS مقفول لنفس السبب.
- **`app.mediafire.com/upload` فيها صفر `input[type=file]`**؛ والمودال في `myfiles` بيعمل 3 inputs مخفية **من غير `ref` في شجرة الـaccessibility**، و`upload-file` محتاجة `ref`. (قياس، خمس محاولات.)
- `publish_update_feed.py` بيقبل أي host، **بس بيحمّل الرابط ويحسب sha256 ويقارنه بالـrelease**. صفحة HTML هتفشل التحقق. فمع ميديا فاير: `--skip-apk` + التحقق يدوي بعد التنزيل من ميديا فاير.

## 10. المفتوح دلوقتي

- **خلفية ملعب أوريكالكوس (3915) — شُحن في 1.3.7 (رن `48296670724`، head `39d6b742`):** الكوميت `a7d83988`، و`fie_custom_3915.jpg` (90,648 بايت) موجود في الشجرة على التيب.
- **HERO Drawhand (3709) — شُحن في 1.3.7 (رن `48296670724`، head `39d6b742`):** `015a16d9` على الفرع (الصف + الأرت + الهاندلر + `hero97_drawhand.json`). **2 من 3 كلوز بس** — الكلوز التالت (banish عند الخروج) **مش موجود عن قصد**، محتاج تعديل في مسار الإزالة في الإنچن، وله تودو منفصل. **متوصفهوش كإنه كامل.**
- **`3256` Masked HERO Furnace:** مسار الإزالة ده هو اللي بيخليه يشتغل غلط في البيلد اللي اللاعب شايله. مش مستعجل، بس بند مفتوح.
- **125 كارت نصهم بيقول عندهم تأثير ومفيش كود** (91 effect، 15 ritual، 7 fusion، 12 مكررة). القايمة في `dead-cards-0c33c416.md`.
- **اسم ملف الـAPK:** الـworkflow بقى بياخده من `version_scheme.py --apk-name` (كوميت `1091ea51`)، وبينشر **الاتنين** — الاسم المرقّم والاسم الثابت `PowerOfChaos-Android.apk`، عشان أي لينك قديم ميتحولش 404. `--apk-name` على العدّاد الحالي بيرجّع `PowerOfChaos-v1.3.7.apk` (مقاس). **بيسري من البيلد الجاي** — البيلد `1.3.7` اللي على الصفحة النهاردة بالاسم الثابت بس.
- **`0002` rig** و`ar_spelling_117`/`ar_spelling_edge_spaces`/`ar_number_order` القديمة و`hero-3687a` و`c9a0e3d`: مستنيين re-cut.

- **~~(queued 2026-12-16, product work) Kana render as notdef boxes in every text panel - the font subset, not the panels.~~ SHIPPED IN PATCH 17 (feed 17a6c87d, served manifest verified 10:48): the queued entry is struck in place, not superseded further down. What a player sees: the kanji that drew as boxes now render.** The player's report (boxes with correct spacing and line width) is a missing-glyph report. Measured before today: the shipped face carries **410 codepoints** against **1346 used by the pack's own text files**. Read today by grep over every `.gd` and `.tscn` in `game/`: every player-facing multi-line body-text site calls `add_theme_font_override` with `Assets.ui_font` - `duel_chat_panel.gd:326`, `replay_viewer.gd:535`, `reward_modals.gd:774/1385/1396`, `card_list.gd:566`, `deck_editor.gd:752`, `deck_warning_dialog.gd:30`, `joey_native_quick_messages.gd:46`, `tutorial_overlay.gd:51`, `duel_dialog_window.gd:716` - 10 sites, **0 unwired**, and no `RichTextLabel` is declared in any `.tscn`. So the panels are wired and the theme default never draws body text: the boxes are the subset. The fix is a wider Droid Sans Fallback subset, measured at about **+0.11 MB** as a drop-in on the same path, held since 2026-12-12. **Order: the generator patch first** - the generator that the code and the notices promise does not exist in the tree, so the current file cannot be reproduced from the repo.
**شُحن في 1.3.7 (رن `48296670724`، head `39d6b742`) ومش محتاج بند مفتوح هنا:** شاشة الليڤلز وإصلاح هيدرها، شريط آخر المبارزة، قاعدة تدمير عيلة التون، شرط 3 لـDreadmaster 3916، زوج 3138، ومصدر الرقم الواحد.

**اتشحن:** الإصدار `1.3.7-ʂĦαdow-android`، `version_code` **96817496**، في **رن `48296670724`** (head `39d6b742`)، والأصل `PowerOfChaos-Android.apk` بـ114,107,199 بايت وsha256 `8fa97c891ebb7f901842bac6b9a99dc2dcac89aed0d8e14a799ef376832ae751` — **الرقمين من الملف اللي اتنزّل واتحسب، مش من لوج الرن**. (اللي قبله: `1.3.5-ʂĦαdow-android` / `96773904` في بيلد 476 على `172bc257`.)

---

## 11. جلسة 2026-12-09 مساءً — تحقيق الكوين والـHERO (قراءة كود + سجل، مفيش قياس)

**القاعدة اللي اشتغلنا عليها:** كل بند هنا **غير مقيس** إلا لو مكتوب (قياس). مفيش بيلد ومفيش بوابة اشتغلت في الجلسة دي.

### 11.1 كارت العملة (الشيطان الكوميدي 2774) — العطل مش في الكارت، في المساعد المشترك

- **الحقيقة (قراءة كود):** `CustomDuelOps.coin_toss_then` (`custom_duel_ops.gd:1790`) بيرمي العملة **فورًا** (`r = custom_rand(duel) & 1`) وينادي `on_result` على طول. **مفيش أي سؤال للاعب يختار فيه الوجه.** البرومبت الوحيد اللي بيفتحه هو إعادة الرمي بتاعة Second Coin Toss (2726)، وبس لما العملة تطلع كتابة و2726 مكشوفة.
- **النتيجة:** كل كارت بيستخدم `coin_toss_then` أو `coin_toss` بيحل من غير ما اللاعب يختار. الشيطان الكوميدي واحد منهم بس، والعطل مش في كوده.
- **المواضع اللي بتستخدم المساعد (قراءة كود):** `custom_effects_traps.gd:883` (2774 Fiend Comedian)، `custom_effects_monsters_2.gd:1626` (تلات رميات)، `:3936` (2877 Kryuel)، `custom_effects_spells.gd` (3610 Dark Sanctuary). أي كارت تاني بيستخدم `coin_toss` المباشر (`:1769`) عنده نفس المشكلة.
- **اللي المحرك بيعمله (قراءة كود):** عنده نافذة عملة من نوع 7 (`duel_port_b.gd:283`: "7 moneda (432400: cara 0 / cruz 1)")، والوجه المختار بيتقرا من `0xa16178` (`duel_port_m.gd:670`)، والـCPU بيختار 0 (`duel_port_m.gd:644`).
- **الإصلاح المقترح (لسه ما اتكتبش كود):** `coin_toss_then` لازم تسأل الأول: نختار الوجه، وبعدين نقارن. **تحذير:** تغيير معنى القيمة اللي بتروح لـ`on_result` من «العملة» لـ«صح/غلط» بيكسر الكروت اللي بتفرّع على الوجه نفسه (Kryuel وغيره). فالخطة: نسأل الوجه، نمرر العملة زي ما هي لـ`on_result`، ونحفظ الوجه اللي اللاعب اختاره في الـstate عشان الكروت اللي نصها «لو خمنت صح» (زي 2774) تقرا منه. **مستنى بوابة قبل أي شحن.**
- **مفتوح:** مفيش خلية واحدة بتثبت إن البرومبت بيتفتح. أي إصلاح محتاج خلية `xvfb-run` بتقيس إن النافذة ظهرت وإن الجواب اتطبّق.

### 11.2 ناطحات السحاب (2645) وابطال العناصر — مشتبه واحد، محتاج bisect

- **الحقيقة (قراءة كود):** بونص 2645 موجود وبيتحقق في `custom_card_effects.gd:1034`: `dc_atk_id in CustomDuelOps.ELEMENTAL_HERO_IDS and has_faceup_id(duel, atk_p & 1, 2645) and dc_d > dc_a`. القايمة `ELEMENTAL_HERO_IDS` موجودة (`custom_duel_ops.gd:38`, 78 معرّف).
- **المشتبه الأول:** سلسلة «Summon trigger» اللي دخلت قبل 1.3.7 على طول: `12b4cdb0`/`ae907933` (dispatch في `special_summon_from_pile`)، `e3137f40` (dispatch واحد لكل حدث استدعاء)، والدمج `f6d2cfb0`. النوتس نفسها (القسم 3) بتقول إن الدمج ده **ما اتقاسش في ماتش**. لو مستدعي واحد نسي يبعت `on_summon_or_flip`، تأثيراته كلها بتختفي وده شكل «بعض الـHERO شغال وبعضه لأ».
- **الخطوة اللي بعدها (محددة):** `git log -S "on_summon_or_flip" 64661add..39d6b742` وجرد كل مستدعي `special_summon_from_pile` ومقارنته بالـ15 كارت اللي الدفعة قالت إنها اتصلحت. وبعدين bisect على 2645 بين 471 (`64661add`) و1.3.7 (`39d6b742`).
- **اللي اتعمل فعلًا:** مفيش تعديل كود. البند مفتوح بالنقاط اللي فوق.

### 11.3 اللي اتوقفنا عنده

- الجلسة وقفت على التحقيق، مش على إصلاح. مفيش كوميت كود على الفرع ده غير سطر النوتس ده.
- الترتيب المقترح لللي جاي: (1) خلية بتقيس نافذة العملة، (2) إصلاح `coin_toss_then` مع البوابة، (3) جرد `on_summon_or_flip`، (4) bisect 2645.

### 11.4 نتيجة الـbisect (2026-12-09، لسه قراءة كود)

- **بونص 2645 نفسه ما اتغيّرش خالص بين بيلد 471 (`64661add`) و1.3.7 (`39d6b742`).** `custom_card_effects.gd` سطر 1034 (`dc_atk_id in ELEMENTAL_HERO_IDS and has_faceup_id(duel, atk_p & 1, 2645) and dc_d > dc_a`) هو نفسه بالحرف في النسختين، و`on_damage_calc` مش موجود في أي hunk من الـ12 hunk اللي اتغيروا في الملف ده في المدى ده. يعني **الـ+1000 مش هو اللي اتكسر**.
- الكوميت الوحيد اللي لمس شرط 2645 على كل الفروع هو `6ec874fd` («الزيادة وقت حساب الضرر بس»)، وده قديم.
- **المشتبه الحقيقي اتغيّر:** قراءة منطقة المجال برقم 10 لوحدها. `PROJECT_RECORD` القسم 3 بيقول البند ده **مفتوح على الشجرة دي**، وإصلاحه (`2626ac9`, `eff7f59`) **مش على build-135** (اتأكدنا: `git merge-base --is-ancestor` بيرجع NO). الموضع اللي كان بيقرا 10 لوحده في مسار Skyscraper هو `custom_effects_spells.gd:3414` (`_sky_scorch`، كارت 3236).
- **تصحيح (2026-12-09، لِين المجال، مقاس):** جملة «وإصلاحه (`2626ac9`, `eff7f59`) مش على build-135» غلط في حق `2626ac9`. التلات هنكس بتوعه موجودين في `39d6b742` (1.3.7): `custom_duel_ops.gd:471` (`_has_wedju_temple` → `for z in range(5, 11)`)، و`custom_effects_spells.gd:618` (`can_activate` 2680 → `loc == LOC_FIELD_ST or loc == LOC_FIELD_SPELL`)، و`custom_effects_spells.gd:1691` (`resolve` 2680 بنفس الشرط). الـ`merge-base --is-ancestor` بيرجع NO للكوميت لأنه على `harness/spell-targets`، لكن **محتواه متطبّق**. اللي لسه مش متطبّق من `eff7f59` هو: اختيار 2649 لكل تضحية (`_soul_crossing_step` مش موجود)، واختيار وحش الألفية في 2680 (`_find_millennium_monster_in_deck` لسه مكانه)، وخلية `spell_pick_cost.json` مش موجودة على أي فرع. التفاصيل والقياسات في `docs/lane-fieldzone-2026-12-09.md`.
- **اللي اتعمل:** `2593eb67` بيحوّل القراءة دي لـ`has_faceup_id(duel, p, 2645)` (نفس اللي `on_damage_calc` بيستخدمه، بيمسح 0-10). **غير مقيس.** ده بيصلّح موقع تاني، **مش دليل** على إن بونص Skyscraper الأساسي اترجع.

### 11.5 جرد الـHERO (Elemental HERO)

- `ELEMENTAL_HERO_IDS` فيه **77** معرّف. منهم **27** عليهم خلية هارنس، و**50 مفيش عليهم أي خلية** (القايمة كاملة في تقرير الجلسة). يعني «بعضهم شغال وبعضهم لأ» عندنا منه 50 كارت **مش مقيس** أصلاً، مش 50 كارت مكسور.
- الطريقة الصحيحة للجرد (لسه ما اتعملتش): كل معرّف في `ELEMENTAL_HERO_IDS` يتقارن بـ`handles(cid)` في `custom_effects_monsters_1/2` و`extra_card_effects`، وبعدين خلية لكل واحد. عدّ النصوص في الملفات بيعدّ «هل الاسم موجود»، مش «هل التأثير بيتنفذ» (الدرس مسجل في القسم 5).

### 11.6 حاجات في الطابور (ما اتعملتش في الجلسة دي)

- **كارت العملة:** التصميم مكتوب فوق في 11.1، ومحتاج خلية `xvfb-run` تثبت إن البرومبت بيفتح. مفيش هارنس اشتغل هنا (مفيش Godot ولا data pack في البيئة دي).
- **كروت اللاعب الجديد:** ~900 كارت مفتوحين من أول تشغيل. محتاج مراجعة `SaveData`/`card_count` ومنطق فك القفل. **ما اتراجعتش لسه.**
- **شغل الأونلاين:** ملاحظات الأونلاين (القسم 1) فيها بندين مفتوحين معروفين: ريل المتفرج (`node --test` 4/4 فشل بسبب `ws`/`pg` مش مسطّبين — غير مؤكد، البيئة) وقاعدة إن أي «أخضر» على الريل لازم يكون من مجموعة شغالة. مراجعة الأونلاين الكاملة **ما اتعملتش**.

### 11.7 جرد الـHERO — النتيجة (2026-12-09، ثابت، مش مقيس)

الملف الكامل: `game/../docs/elemental-hero-audit-2026-12-09.md` (77 صف). الملخص:

| القياس | العدد |
|---|---|
| معرّفات في `ELEMENTAL_HERO_IDS` | 77 |
| عندها هاندلر (match case أو IDS أو وصفة دمج) | 72 |
| عندها هاندلر + خلية هارنس | 27 |
| عندها هاندلر ومفيش خلية | 45 |
| مفيش هاندلر خالص | 5 |
| مفيش هاندلر ونصها فيه تأثير | **1** (2561 Neos، وتأثيره مسار Contact Fusion مش تأثير مُفعَّل) |

**الاستنتاج:** «بعض الـHERO شغال وبعضه لأ» **مش** سببه كروت من غير كود. 72 من 77 عندها كود. اللي ناقص **قياس**: 45 كارت عندها هاندلر ومحدش شغّله في خلية. وده بيدعم المشتبه الأول في 11.2 (سلسلة الـsummon trigger اللي دخلت قبل 1.3.7 وما اتقاسش) أكتر من أي حاجة تانية.

**تحذير مكتوب في الملف نفسه:** الجرد ده بيقول «فيه هاندلر»، مش «التأثير بيتنفذ». عدّ المذكورات مش قياس (درس القسم 5).

### 11.8 كروت اللاعب الجديد (~900 كارت) — **متصلحة، والاتأكد من الشجرة**

- **الأصل:** `d281ad0d` (2026-12-05): «3 نسخ من كل كارت إضافي قابل للعب للاعبين الجدد، ومرة واحدة للاعبين القدامى» (فلاج `extra_cards_granted`). ده اللي كان بيخلي أي حد جديد يلاقي ~900 كارت.
- **الإصلاح:** `203ab191` («un-grant the extra cards the retired one-time grant handed out»). **موجود في 1.3.7**: كود `_revert_extra_cards`/`EXTRA_GRANTED_KEY` موجود في `save_data.gd` عند `39d6b742` (4 مطابقات) و**غايب عند بيلد 471** (`64661add`: 0). يعني البيلد اللي اللاعب شايله قبل كده كان فيه العطل، واللي بعده لأ.
- **السلوك الحالي:** `_new_game()` (`save_data.gd:688`) بيبدأ بـ`collection` فاضية، وبيدي بس ماز البداية بتاع أول لعبة تفتح (`ensure_game`, سطر 807). مفيش أي منح تلقائي للكروت الإضافية.
- **القدامى:** `_revert_extra_cards` (سطر 173) بيشيل 3 نسخ بالظبط لكل كارت إضافي، ويسيب على الأقل اللي المازات بتستخدمه. **حد معروف ومقصود:** اللاعب اللي كان معاه 1-2 نسخة قبل المنح بيبقى عنده 3 بالظبط، فبيروحوا هما كمان، لأن الـsave مابيسجلش إيه اللي كان قبل المنح؛ الحماية الوحيدة هي نسخة الـbackup قبل التشغيل. الفلاج `EXTRA_REVERTED_KEY` بيخليها مرة واحدة لكل save.
- **كروت الوقت/الكود:** مش متأثرة — دي بتتكتب بنفس `collection` فوق الـ3، والطرح بيسيبها.
- **العدد الافتراضي الأصلي:** **ما اتقريش.** ملفات `starter_deck.json` مش في الريبو، جوا الـdata pack (`Assets.read_json("%s/file/starter_deck.json")`). لازم تتقري من الباكست أو من لعبة أصلية نظيفة، مش من الريبو.
- **مفتوح:** لو اللاعب لسه شايف 900 كارت على 1.3.7، المشكلة مش في الـsave seeding؛ تبقى في شاشة عرض الكروت (إنها بتعرض كل الكروت كمتاحة). دي محتاجة فحص `card_list`/`deck_editor` مش `save_data`.

### 11.9 شغل الأونلاين — حالة الفروع (مراجعة سطحية، مفيش كود)

- **فروع الأونلاين كلها مدموجة في build-135:** `net-engine` (683b8d6b)، `net-fast` (2903137a)، `net-prompts` (eab81f0b)، `online-speed-fixes` (3f5aa432)، `fix-online-duel-timer` (386934a6). اتأكد بـ`git merge-base --is-ancestor` = YES للخمسة.
- **اللي لسه مش على خط الشحن:** `tests/online-regression` (6f6db694، 2026-12-01، rig اختبار عميلين + fixture Kunai 650) و`lane/anticheat-design` (01ee25b8، 2026-12-05، تصميم anti-cheat موقوف). الاتنين NO.
- **المفتوح في القسم 1 من الملف:** ريل المتفرج (`node --test` 4/4 فشل بسبب `ws`/`pg` مش مسطّبين — غير مؤكد، البيئة)، وقاعدة إن أي «أخضر» على الريل لازم يكون من مجموعة شغالة مش من audit.
- **اللي لسه ما اتعملش:** مفيش مقارنة بين فروع الأونلاين والملاحظات بند بند، ومفيش تشغيل لأي اختبار أونلاين (البيئة دي مفيش فيها node ولا قاعدة بيانات).

### 11.10 الهارنس بيشتغل في بيئتنا — الوصفة الكاملة (مقاس 2026-12-09)

**اتشغل فعلًا.** أول رن أخضر: `probe_bth4_one.json` على `build-135` تيب `d1d791c4` → `CELL ... GREEN`, `asserted+3`, `TIMING CLEAN`, `EXIT code=0`. الهارنس هنا `md5=3f29005bb0963558b7c32c1699f9b813` / **15,614 سطر** (مختلف عن `b67b7ba8`/15,191 اللي في القسم 5، فكل رقم تحت بيخص النسخة دي وبيسمّيها).

**اللي محتاجه وبالفعل اتحصل عليه:**
1. **Godot 4.7.2** (`Godot_v4.7.2-stable_linux.x86_64`، 78 ميجا) من `github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip` (ونفس الملف على `github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`؛ الاتنين بيردوا 200 في 2026-12-12، والمسار من غير اسم الملف هو اللي بيرد 404). 77,860,424 بايت، sha256 `cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4`. بيرد `--version` بـ`4.7.2.stable.official.ed1daf0bf`.
2. **باك البيانات** من لينك الـREADME: `mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck` (307,552,788 بايت). مش محتاج تسطيب: صفحة ميديافاير فيها `download####.mediafire.com/...` وبتتنزّل بـcurl.
3. **فك الباك**: صيغة Godot pack v4 — هيدر 128 بايت (`GDPC`, `version=4`, `4.7.2`, `pack_flags=2`, `file_base=128`, `u64` عند 32 = 306,914,016 = طول البيانات)، **وجدول الملفات في آخر الباك** عند `306914016` نفسه (الـu64 اللي عند header+32 هو الإزاحة المطلقة، مش 128+القيمة؛ والأسماء ملفوفة بـNUL): `u32 count=8336`، وبعدها لكل ملف `u32 path_len` + الاسم + `u64 offset` (نسبةً للـ`file_base`) + `u64 size` + 16 بايت md5 + `u32 flags`. اتقصّ بالـPython لـ`/tmp/data` (8336 ملف، 306,787,695 بايت) في نص ثانية. **الباك ده هو الصح**: `card_id.bin` md5 = `00129527721aa4f71e1d8e5e519029f9` (نفس اللي جدول الـREADME بيقول إنه بيشغّل الـfixtures، مش `928a0ad3` بتاع `/downloads/pocdata` اللي بيوقع كل خلية على `BOARD NOT LOADED`)، و`common/duel/yugi_image.bin` md5 = `e7c4a51257d1382cf6342e4c1aae3e8d` (نفس اللي في rig-notes).
4. **xvfb** موجود (`xvfb-run`)، والـ`.godot` بيتعمل بـ`godot --headless --path game --import` في **22 ثانية**.

**الرن (نفس سطر الـbench):**
```
xvfb-run -a <godot> --rendering-driver opengl3 --audio-driver Dummy --path <repo>/game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```
**حواجز اتأكدت بالتجربة:** الجدول 8336 ملف بس فيه كل التلات ألعاب (yugi/joey/kaiba) — `--game=yugi` كفاية؛ `--audio-driver Dummy` بيشيل ضجيج الصوت؛ خلية واحدة ~9.5 ثانية، فالبوابة الكاملة مش هتخلص في 120 ثانية (ده سقف الأمر الواحد عندنا) — لازم ملف-ملف.

**قاعدة إعلان النافذة (مقاس، مهمة لأي حد بيكتب خلية نافذة):** نافذة `declare` (زي اختيار وجه العملة) **مش بتتحسب إن الـfixture جاوبها** إلا لو الخلية معلنة **`answers` و`list_picks` مع بعض**. بـ`list_picks` لوحدها الهارنس بيقول `!! AUTO-ANSWERED PROMPT ... the ENGINE answered it` (والصح إنه هو اللي جاوب: `LIVE_CHOICE declare picker: row 1 -> value 1`). وبالـ`answers` لوحدها بيقرا القيمة **رقم صف** (سطر 13262: `drow = int(ans.pop_front())`)، برضه بيقول AUTO-ANSWERED. بالاتنين: `ANSWERS ... declared=1 consumed=1 credited_dlg=1` وبيسكت، بس بيفضل يطبع `!! UNUSED DECLARATION ... 1 of 1 declared answers were never used` — سطر عدّ بس (مش بيحرّك الحكم) ومتناقض مع سطر ANSWERS اللي فوقه؛ يتذكر في الخلية نفسها.

### 11.11 إصلاح العملة — **مقاس أخضر** (أول إصلاح في الشغل ده بيتقاس)

**الكود (`custom_duel_ops.gd`):** دالة جديدة `coin_toss_call_then(duel, p, on_result)` بتسأل الوجه الأول بـ`ask_pick` (اختيار من اتنين: Heads/Tails، توكن 1/0)، بتحفظ الاختيار في `state["last_coin_call"]`، وبعدين بتنادي `coin_toss_then` زي ما هي — فإعادة الرمي بتاعة 2726 لسه شغالة والوجه اللي بيوصل لـ`on_result` ما اتغيرش (Kryuel وDark Sanctuary ماتكسروش). ومساعد `coin_call_right(duel)` بيقارن `last_coin_call` بـ`last_coin`؛ لو مفيش اختيار مسجّل بيرجع «صح على الصورة» اللي هو السلوك القديم، فمفيش كارت بيتغير سلوكه من غير ما يعلن إنه بيسأل.
**الكارت 2774 (الشيطان الكوميدي، `custom_effects_traps.gd:883`):** بقى يفرّع على **صح/غلط** بدل الوجه الخام، وبيستدعي `coin_toss_call_then`.

**الخلية `tests/duel_harness/coin_call_2774.json`** (3 خلايا، بذرة 5 = كتابة، ومفيش 2726 على البورد):
- `tails` (صف 1): النداء صح → `p1.banish.has:2907 true` و`p1.grave.count 0` → **GREEN**.
- `heads` (صف 0): نفس البورد ونفس البذرة، النداء غلط → الكارت المسمّى 81 بينزل الجير من الديك → **GREEN**.
- كنترول `expect_fail` بيدّعي نتيجة الكود القديم (الكتابة بتملّ) → **RED زي ما لازم**.

**الدليل (نفس الخلية، نفس الباك، الفرق الكود بس):**

| شجرة | اللوج | الحكم |
| --- | --- | --- |
| `build-135` بدون الإصلاح | `!! expected p1.banish.has:2907 == true, got false` / `p1.grave.count == 0.0, got 3`، ومفيش أي `LIVE_CHOICE`، و`list_picks ... never used (no list window opened for them)` | `EXIT code=1`، خلية 1 **RED** |
| `build-135` + الإصلاح | `LIVE_CHOICE declare picker: row 1 -> value 1 (options ["Heads", "Tails"])` | `EXIT code=0`، **3 GREEN**، كنترول OK |

يعني: النافذة بتفتح فعلًا بخيارين، والصف اللي اللاعب بيختاره هو اللي بيحدد النتيجة، والخلية بتبقى حمرا لما الكود يرجع لطريقة «الوجه الخام». **الحالة: MEASURED GREEN** على Godot 4.7.2 + باك `00129527` + هارنس `3f29005b`/15,614 + شجرة `d1d791c4`+الإصلاح، `display=X11`، `headless_prompt_cells=0`، `auto_answered=0`.

**لسه مفتوح:** (1) 2877 Kryuel و3610 Dark Sanctuary نصّهم كمان «ارمِ وسمِّها» ولسه بيستخدموا `coin_toss_then` من غير سؤال — التحويل سطر واحد لكل واحد بس مفيش خلية، فمتعمّدش. (2) 3225 (تلات رميات) نصّه مش «سمِّها» فسايب زي ما هو. (3) فرع المِلّ في 2774 بيستخدم عدد كروت جير الخصم كعدد كروت يتطحن من ديك اللاعب — النص بيقول 3؛ ده عطل تاني، ما اتلمسش. (4) الخلية بتشتغل على المحرك Core بس (مفيش Joey).

### 11.12 قياس 2645 ناطحات السحاب وكروت الأبطال — **مقاس بالهارنس**

**سطر الرن:** Godot 4.7.2 + `xvfb-run -a` + `--rendering-driver opengl3 --audio-driver Dummy` + `--data=/tmp/data` (`card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`) + `--game=yugi` + هارنس `3f29005b`/15,614 سطر. اتشغّل على `build-135` (`d1d791c4`) وعلى شجرتنا (اللي فيها إصلاح العملة + إصلاح 3236)، **والنتيجة واحدة على الاتنين**.

**1) 2645 ناطحات السحاب — البونص شغال (3 خلايا، `EXIT code=0`):** خلية جديدة `skyscraper_2645_bonus.json`.
- 2555 (بطل، 1000 هجوم) بيهجم على 81 (2400) و2645 مكشوفة في زون 10 → `DC before ... 2555@1000` و`DC after ... 2555@2000`: **الـ+1000 بيظهر جوه نافذة حساب الضرر بالظبط**، والقيمة الدائمة مابتتغيرش.
- نفس الهجوم **من غير** 2645: `1000` قبل وبعد، والخلية اللي بتدّعي 2000 راحت **RED** (`CONTROL OK`) → البونص مصدره الحقل مش حاجة تانية.
- مهاجم **مش بطل** (81 عند 2400) ضد مدافع أقوى (2000 عند 3000) و2645 مكشوفة → فضل 2400، مفيش بونص. الخلية معلنة `allow_static_expect` لأن ادعاها «مفيش تغيير»؛ معناها في الزوج مع الخلية الأولى.
- **غلطة اتعلمتها هنا:** أول نسخة من الخلية التالتة كتبت «81 = 1700» و«2556 = 1600» من دماغي، والرن طبع `81@2400` و`2556@800` — التوقع كان غلط والكود سليم. **الهجوم يتقرا من سطر `before:` في اللوج، مايتفترضش من رقم الكارت.**

**2) كروت الأبطال — 14 خلية خضرا، 1 UNMEASURED، صفر أحمر:**
- `hero3212_search.json`: 3212 Spirit of Neos بيفتح البحث الاختياري ويجيب Feather Shot 3282 (بتسمّي Avian) → **GREEN**؛ الكنترول بـ3185 Heroic Envoy (مابتسمّيش بطل) مابيضيفش → **GREEN**. `EXIT 0`.
- `hero3262_brave_neos.json`: 3262 Brave Neos 2500→2600 لما بطل يوصل الجير → **GREEN**؛ الكنترول بغير بطل مابيزودش → **GREEN**. `EXIT 0`.
- `hero19_a.json` (8 خلايا): **7 GREEN + 1 UNMEASURED، صفر أحمر**. الكونتاكت فيوجن الستة — 3210 Glow، 3222 Aqua، 3223 Dark، 3224 Grand، 3225 Chaos، 3228 Marine — كلها بتستدعي من الإكسترا ديك من الميدان وترجّع المواد للديك → **GREEN** لكل واحدة. 3204 The Shining (2600+600) **UNMEASURED**: كل مفاتيحه كانت صح قبل الفعل (NO DELTA، ادعاء ساكن) — مش عطل ومش أخضر؛ كنتروله (البونص على ناحية الخصم) راح أحمر زي ما لازم.
- يبقى من 11.7: **45 كارت بطل عندهم handler بدون خلية**. أي جملة «الأبطال شغالين» لازم تتقال بالعدد ده جنبها؛ اللي اتقاس هنا 9 كروت بس.

**اللي لسه مفتوح:** (1) خلية نافذة للبونص مع 2726/Second Coin Toss في نفس البورد. (2) 2877/3610 لسه من غير سؤال عملة. (3) 45 كارت بطل من غير خلية.

### 11.13 إجراء النشر الحقيقي (مقروء من الريبو، 2026-12-09) — واللي بيمنعه هنا

**الإجراء (مش تخمين، من الملفات):**
1. **البناء** في `.github/workflows/build-android.yml` على `windows-latest`، بيتشغّل على push لـ`main`/`master` أو تاج `v*` أو `workflow_dispatch`. بينادي `tools/build_android.py` بـGodot 4.7.2 من كاش الـrunner، وبـ`--keystore --custom-key` على keystore الـdebug **اللي جواه في الـworkflow نفسه** (storepass `android`، alias `androiddebugkey`، شهادة `5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60`)، و`version/code = max(1000+run_number, unix-1700000000)`.
2. **النشر**: GitHub Release تاج `latest-build` (أو التاج لو `v*`)، بأربع أصول: `PowerOfChaos-Android.apk` (الاسم الثابت)، والاسم المرقّم من `version_scheme.py --apk-name` (**دلوقتي `PowerOfChaos-v1.3.9.apk`**، والعدّاد `build_counter.txt` = `51.3.9`)، و`.sha256`، و`ANDROID_RELEASE.json`.
3. **الفيد**: `tools/publish_update_feed.py --notes-file ... --token-file ...` بيقرا `ANDROID_RELEASE.json` من الريل، بيكتب `version`/`version_code`/`url` في `android_update.json` **على فرع `update-feed`**، وبعدها بيتحقق: (1) الـraw URL بيرجّع نفس الـJSON، (2) `version_code` في الفيد = اللي في الريل = اللي في `assets/build_info.json` جوه الـAPK، (3) الـ`url` بيرجّع APK الـsha256 بتاعه هو بتاع الريل، (4) اختياري حالة `--installed-code`. أي فشل بيخرج non-zero. التطبيق بيقرا `https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/android_update.json`.

**اللي بيمنع التنفيذ من هنا (مقاس):**
- **مفيش قدرة دفع أو رفع أصول.** حساب GitHub المتصل هو `secondaryschool2271976-hash` (مالك الريبو)، بس الأدوات المتاحة منه 12 أكشن كلها قراءة/إيشوز/PR — **مفيش push فرع ولا رفع أصل على ريل**. يعني الـworkflow مابيتشغّلش من هنا، و`publish_update_feed.py` محتاج توكن بـ`contents:write` (هو بيدفع فرع `update-feed`).
- **مفيش بناء محلي.** مفيش Android SDK ولا Godot export templates على الجهاز، و`build_android.py` مكتوب لـWindows (`keytool.exe`، `JAVA_HOME_*_X64`)، والجهاز نواة واحدة. بناء APK هنا مش واقعي.
- **تعارض سياسة:** إجراء النشر نفسه بيحتاج push على `main`/`master` أو تاج `v*` — وده عكس قاعدة «مفيش push على main ولا build-135». لازم قرار من صاحب الشغل قبل أي دفع.

**الجاهز واللي ممكن يتعمل بمجرد ما الطريق يتحدد:** عدّاد النسخة `51.3.9` → `v1.3.9`، وبوابة الهارنس بتشتغل هنا (الخلايا المقاسة فوق)، وملف الـnotes للفيد تحريري بيتكتب، و`publish_update_feed.py --dry-run --skip-apk` بيتنفّذ للتحقق قبل الكتابة.

### 11.14 النشر ١.٣.٩ — اتبنى واتنشر، والفيد اتكتب (2026-12-09)

- **الفرع:** `notes/coin-call-hero-audit` مرفوع (tip `cd955421`) — مفيش دفع على `main`/`master`/`build-135`.
- **البوابة:** `Card pool gates` على الفرع = **success** (رن `48380823181`).
- **البناء:** `workflow_dispatch` مرفوض (`403 Resource not accessible by personal access token` — التوكن فيه `contents:write` ومفيهوش `workflow`)، فالبناء اتشغّل بالتاج `v1.3.9` على `cd955421` → **Build Android APK رن `48381008378` = success**، و`Launcher Windows` `48381008553`.
- **الإصدار:** `v1.3.9` (prerelease) بـ4 أصول. النسخة `v1.3.9-ʂĦαdow-android`، `version_code` **96842961**، الحزمة `com.powerofchaos.arabic.edition`، الشهادة `5e1946af…ee60` (نفس المثبتة في الـworkflow).
- **التحقق بالتنزيل:** نزّلت `PowerOfChaos-Android.apk` (114,123,583 بايت) وحسبت **sha256 `c757f581f0810f0226d7cae0b2849769f8b664b10e1d2d25c0be09875a382427`** — مطابق لأصل `.sha256` المنشور ولحقل `sha256` في `ANDROID_RELEASE.json`.
- **الفيد:** `publish_update_feed.py --release-tag v1.3.9 --notes-file … --token-file …` كتب `android_update.json` على فرع `update-feed` (كوميت `8a20a822a89e817f3f1403b7f16c799f4d8fd5f7`، sha الملف `df3f9ac7…`)، والمحتوى المكتوب **صح**: `version 1.3.9-ʂĦαdow-android`، `version_code 96842961`، `url` على أصل الإصدار، ونص النوتس اللي المستخدم وافق عليه.
- **التحقق الذاتي للسكربت فشل في لحظته، والسبب كاش الـCDN مش الكتابة:** `raw.githubusercontent.com/…/update-feed/android_update.json` كان بيرجّع النسخة القديمة (`1.3.5` / `96802028` / لينك `gofile.io`) بعد الكتابة، والهيدر بيقول `cache-control: max-age=300` و`expires 19:44:01 GMT`. يعني الكتابة على الفرع صحيحة ومؤكدة بالـAPI، والـraw بيتأخر لحد 5 دقايق. **لازم يتأكد بعد انتهاء الـTTL وقبل ما نعتبره منشور.**
- **ملاحظة على الفيد القديم:** اللي كان منشور قبلنا كان `1.3.5` ولينكه على **gofile.io** مش على GitHub — يعني الفيد كان متأخر نُسختين عن آخر إصدار (1.3.7). ده اتغير دلوقتي.

### 11.15 فالكيري (3901-3914) — المراجعة: القسم 4 في الملف قديم

**اللي في الشجرة فعلًا (قراءة + رن):** 14 صف موجودين في `assets/cards/extra_cards.json` (3901-3914، وكل صف بيشاور على أرت `ad_<password>.webp`).
- **6 معرّفات ليها كود تأثير حقيقي:** 3902 Bifrost (`custom_effects_spells.gd:522` شرط التنشيط و`:836` البونص)، 3906 Brunhilde (`custom_effects_monsters_2.gd:23` + `monsters_1.gd:2927` حصانة السبيل + trigger الدفاع)، 3907 Zweite (`monsters_2.gd:2105` summon trigger + استرجاع السحر المستمر)، 3908 Erda (`custom_duel_ops.gd:2399` + `duel_port_f.gd:1714`)، 3914 Wotan (`custom_effects_traps.gd:111` و`:410`). الباقي (3901، 3903، 3904، 3905، 3909-3913) **مفيش لهم أي كود** = ورق.
- **فيه خلايا أصلًا** (20 خلية في 5 ملفات): `brunhilde_cells.json` 6، `zweite_cells.json` 8، `bifrost_cells.json` 3، `wotan_cells.json` 2، `erda_disc_cell.json` 1.
- **اللي اتقاس منهم النهاردة (xvfb، باك `00129527`، هارنس `3f29005b`، شجرة `cd955421`):**
  - Brunhilde: **BH-B GREEN** (الحصانة من سحر الخصم: Dark Hole مابتشيلهاش والوحش اللي جنبها بيتشال)، **BH-B-CONTROL GREEN**، **BH-C GREEN** (trigger الدفاع: دفع 1000 DEF ونجا من الهجوم). BH-A وBH-A-CONTROL **UNMEASURED** (ادعاء ATK ساكن). الخلية السادسة **ماتشغلتش** (الأمر خلص وقته عند 105 ثانية — مهلة مش حكم).
  - Wotan: **WJ-A GREEN** (بيدل كارت الديك العلوي مع سحر في الإيد ويخلط)، WJ-A-CONTROL **UNMEASURED** (ساكن).
  - Erda: **ED-DISC GREEN** (8 تأكيدات: الكروت اللي بتتبعت للجير مابتتشالش من اللعب).
- **الأرت: ناقص فعلًا.** مفيش أي `ad_*.webp` في `assets/` خالص، فالـ14 صف بيشاوروا على ملفات مش موجودة. (ده يفسر «مستني الباكست».)
- **الحكم على القسم 4:** جملة «الصفوف من غير كود تأثير = كروت ورق» **غلط على 6 من 14**. الصح: 6 عندهم كود وخلايا (منهم 4 خلايا خضرا مقاسة النهاردة)، 8 ورق، والأرت ناقص للـ14.
- **اللي لسه:** تشغيل `zweite_cells.json` (8) و`bifrost_cells.json` (3) والخلية السادسة من Brunhilde؛ وتصحيح نص القسم 4 في الملف.

### 11.16 فالكيري: الخلايا خلصت — 17 خضرا، 3 UNMEASURED، صفر أحمر (ومرة تانية العطل كان في الخلية)

**الحصيلة (xvfb، باك `00129527`، هارنس `3f29005b`، شجرة `cd955421`+تعديل الخلايا):**
- `zweite_cells.json` **8/8 GREEN**: الاستدعاء الخاص بيفجّر وحش الخصم المكشوف (ZW-A) وكنتروله بـ«لأ» بيسيبه، معركة بتقتلها وبترجّع السحر المستمر من الجير (ZW-B) وكنترول «لأ»، وhopt الكلوزين مستقلين (ZW-C1..C4).
- `brunhilde_cells.json` **4 GREEN + 2 UNMEASURED**: الحصانة من سحر الخصم (BH-B + كنترول)، trigger الدفاع (BH-C + كنترول). BH-A وBH-A-CONTROL ادعاء ATK ساكن → UNMEASURED مش عطل.
- `bifrost_cells.json` **3/3 GREEN** بعد تصحيح خليتين (تحت).
- `wotan_cells.json` **1 GREEN + 1 UNMEASURED** (الكنترول ادعاء ساكن). `erda_disc_cell.json` **1 GREEN**.

**التصحيح المهم — الخلية كانت غلط والكود سليم:** BF-A وBF-A-ONE كانوا متوقعين 3300 و2300 (‏1800 + 500×عدد المنفيين)، والرن طبع 3800 و2800. سطر `before:` في نفس اللوج بيقول `field={ 0: "3906@2300" }` — يعني الهدف Brunhilde **قبل** التنشيط كان 2300 أصلاً لأن عندها +500 مستمر لكل وحش عند الخصم (و81 كان على ملعب p1). فالزيادة 500 لكل منفي شغالة بالظبط، والحساب اللي في الخلية نسي بند الكارت التاني. اتصلحت الخليتين (3800 و2800) بنص بيقول السبب، وBF-A-CONTROL بقى 2300 مع `allow_static_expect` (ادعاه «التنشيط مابيزودش هنا»). الزوج لسه بيثبت إن البونص 500 لكل كارت مش رقم ثابت، لأن الفرق بين الخليتين 500 بالظبط.
- **الدرس (بيتكرر):** أي خلية ATK لازم تبدأ من قيمة `before:` في اللوج، مش من الرقم المطبوع على الكارت. حصلت تاني في 2645 (11.12) وهنا.

**حالة فالكيري النهائية:** 6 من 14 عندهم كود وخلايا، 8 ورق، والأرت (`ad_*.webp`) ناقص للـ14. مفيش أي كود اتعدل في فالكيري النهاردة — التعديل الوحيد كان في خلايا الـfixtures.

### 11.17 التكامل: فروع الـlanes في `release/next`، والهارنس اتغير، وأول باس انحدار (2026-12-09)

**الفرع:** `release/next` من `notes/coin-call-hero-audit`، tip **`3d0fd3f2`**. مفيش دفع على `main`/`master`/`build-135`، ومفيش تاج ولا فيد.

**اللي اتدمج (12 فرع + cherry-pick):** hero-audit-25-34، heroes12، hero-cells-13-24 (فيه إصلاح غرفة الرانكد: `not_your_room`)، spells-1، spells-2 (2646)، spells-3 (3275)، traps-first-half، coin2877-3610-2774 (2877)، deadcards (1350/1518/373)، hero-audit-35-45 (3211/3221)، fieldzone-audit، net-audit، coverage-census، وفالكيري (الأرت + الخلايا). **متوقف:** 2594 و2779 بس (خلية صاحب الفرع نفسه بتقول غير مقاسة)، واتاخد hunk الـ2516 لوحده بعد ما اتقاس أخضر على الشجرة المدموجة.

**تصادم فالكيري:** `bifrost_cells.json` بس. النسختين فيهم نفس الأرقام المصححة (3800/2800/2300 مع `allow_static_expect`) والفرق في الصياغة، فاتاخدت نسختنا (11.16).

**الأرت:** الكوميت مش بيضيف ملفات — نفس 1962 مدخل، عشر وشوش اتبدلوا في نفس المكان وmd5 بتاعهم اتغير كله. اتأكد بالعين على 3901 و3906 (وشوش عربية بنص عربي). **لسه ناقص أرت لأربعة:** 3902 Bifrost، 3912، 3913، 3914 — كانوا ناقصين قبل الكوميت برضه.

**الهارنس اتغير — وده مهم لكل رقم في الملف ده:** بعد دمج `lane/harness-instrument-2026-12-09` الهارنس بيطبع md5 **`b1c3375c9cd671a9e8bd6299025eff78`** (وقبلها في نفس الليلة `a80dfc29` ثم `6ad4048f`)، وكل الأرقام في ملف الـlanes (ومنها 11.16) اتقاست على **`3f29005bb0963558b7c32c1699f9b813`**. نفس الباك (`card_id.bin` = `00129527721aa4f71e1d8e5e519029f9`)، أداة مختلفة. أي مقارنة بين رقم قديم ورقم جديد لازم تنسب كل واحد لأداته.

**فخّ في الـinstrument:** `pick_i` مقروء في `duel_harness.gd:9394` جوه قاموس الخطوة (`stp`)، و`pick_loc` **كان مقروء في هارنس `3f29005b` عند السطر 9458 وضاع في هارنس الـinstrument** (اللي بيقرا `pick_i` عند 9394 وبس). يعني ده انحدار في قدرة الأداة مش مجرد مفتاح غلط. أربعتاشر ملف خلايا بيعلنوا الاتنين مع بعض: god_phoenix_unaffected، lane3_3275_setroute، probe_horus_lv6_removal، s1_eq_a، s1_eq_c، s1_probe_eq، st_650_apply، st_650_death، st_650_main، st_650_pair، st_650_probe، st_650_run، st_657_metal، st_bp_control. أي خلية فيهم بتعتمد على `pick_loc` بتطلع دلوقتي `UNKNOWN STEP KEY` ومابتتحسبش.

**أول باس انحدار على `release/next`** (رن مدموج: أكتر من ملف في تشغيل محرك واحد، ~10 خلايا كحد أقصى للرن):
- `brunhilde_cells.json`: 5/5 GREEN، exit 0.
- `bifrost_cells.json` + `wotan_cells.json`: 5/5 GREEN، exit 0.
- `zweite_cells.json` + `erda_disc_cell.json`: 9/9 GREEN، exit 0.
- `lane_choose_field_2516.json`: 3/3 GREEN، exit 0 (الاختيار بيغيّر اللوحة فعلاً).
- `lane3_3275_bubble_blaster.json` + `lane3_3275_setroute.json`: 3 GREEN و**1 RED**. الأحمر خلية مش كارت: `lane3_3275_setroute.json` عنده `pick_loc` (مفتاح مفيش كود بيقراه) فطلع `UNDECLARED GUARD`. نفس الرن طبع `ST_EQ eq0=1 link0=500 atk0=1600 base0=800` — يعني الـ+800 اشتغل على الشجرة المدموجة.
- `coin_call_2877_kryuel.json` + `coin_toss_3610_dark_sanctuary.json` + `lane_fz_2645_real.json`: 9/9 GREEN، exit 0.

**ملاحظة تشغيل:** أي worktree جديد لازم يتنسخ له `game/.godot` من شجرة مستوردة، وإلا كل الأسماء العامة (`CustomDuelOps`, `Duel`, …) تفشل في التحليل والـautoload يقع في لوب `_screen_host` على Nil — ده اللي ضيّع أول محاولتين، ومش عيب في الشجرة.

**١.٣.١٠:** `build_counter.txt` لسه 5 (= 1.3.9). عشان 1.3.10 لازم يبقى 6، والبناء نفسه محتاج تاج `v*` أو `workflow_dispatch` (403 من غير `workflow` scope) — القرار عند المستخدم.

**تصحيح 2026-12-09 (من فرع الـflip + spells-1):** إزاحة جدول ملفات الباك هي الـ`u64` عند `header+32` = **306914016** كإزاحة مطلقة، مش `128+306914016`، وأسماء الملفات ملفوفة بـNUL. وتصحيح تاني: `pick_loc` **مش مفتاح ميت** — هارنس `3f29005b` بيقراه عند السطر 9458، وهارنس الـinstrument اللي اتدمج بيقرا `pick_i` بس، فهو **انحدار في قدرة الأداة** مش خلية غلط. لحد ما يتصلح: أي `UNKNOWN STEP KEY` على `pick_loc` **مش حكم على الكارت**، والـ32 خلية إيكويب بتاعة spells-1 متأثرة. الدمج التاني للـinstrument متوقف لحد الفيكس.

**باس الانحدار، دفعة 3 و4 (على `release/next`، هارنس `b1c3375c`):**
- `deadlane_1350_megacyber` + `deadlane_1518_rock_spirit` + `deadlane_373_gate_guardian`: 6/6 GREEN، exit 0، وكل كارت معاه كنترول الرفض بتاعه.
- `hero_lane3545_atk.json`: 4/4 GREEN (3216 من 2800 لـ3100 مع كنترول غير الهيرو، 3220 من 3100 لـ3400 مع كنترول سحر).
- `hero_lane3545_atk_3211.json` + `group_c_2646_skyscraper2.json`: 3 GREEN و**1 RED**. الأخضر: 3211 بينزل 3800→3400 لما كارت يتشال وكنتروله 3000 ثابت، و2646 بتنشط وترجّع الهيرو المقتول بالمعركة. **الأحمر خلية قديمة مش كارت:** خلية "ALREADY-WORKING C-2646" بتلعب 2646 **من الإيد** وبتتوقع `can_activate == false` لما مفيش مارك قتل بالمعركة، والكود بقصد (`custom_effects_spells.gd:488`) بيستثني الإيد من الشرط (`loc != LOC_HAND`) عشان الكارت يبقى قابل للعب دايمًا من الإيد — فالخلية بتقيس سلوك ما قبل الإصلاح، والرن طبع `can_activate: true` و`resolved: true`.

**انحدار الـinstrument اتقفل (2026-12-09):** بعد دمج `lane/harness-instrument-2026-12-09` عند `0f58aea7` (tip `release/next` = `2890694d`)، الهارنس بقى بيطبع md5 **`fc1bac949bb4447761e96353aec24538`**، و`pick_loc` رجع مع `pick_i` واتضاف لـ`KNOWN_KEYS`. الفحص اللي عملوه: صفر مفتاح كان مقروء في `cd955421` وضاع هنا، وأربعة اتضافوا — يعني خلية مكتوبة على أي من الشجرتين بتشتغل على الهارنس المدموج.
- `lane3_3275_setroute.json`: **GREEN** للخلية وكنترولها، صفر سطور `UNKNOWN STEP KEY` (كانت الأحمر الأول في الباس).
- `s1_eq_a.json` (عينة من خلايا spells-1): 301/302/303 كلهم GREEN.
- الرن اتقطع بسقف الـ110 ثانية بعد 5 خلايا مقاسة، مش فشل — الـ`exit=124` بتاعي مش حكم.

### 11.18 اختبار الدخان على الشجرة المدموجة (2026-12-09) — وحدوده

**اللي بيتثبت بالنص ده:** المشروع على `release/next` بيقوم تحت Godot 4.7.2 (xvfb، opengl3/llvmpipe، صوت Dummy)، exit 0، وبيوصل لشاشة PoC بعنوان اللعبة بـ`--start=yugi`، ويدخل مباراة حقيقية من مسار اللعبة نفسه `--scenario`، وبيستدعي وحش بضغطات ماوس حقيقية. **صفر أخطاء سكربت، صفر موارد ناقصة، تحذير V-Sync واحد**، وأربع أخطاء `launcher_controls.gd:184 get_viewport_rect` مرة واحدة عند أول تمريرة تخطيط (مش تسريب — أول تخطيط بيحسب الأركان من مستطيل صفر الحجم).

**اللي مابيتثبتش:** الرد على البرومبت. المهاجم بيتسلّح، لكن ضغطة الهدف ولوحات الفيز مابيتحلوش بالمدخلات الصناعية على X، فمسار العميل الحقيقي بيدعم «يقوم، يوصل للعنوان، يدخل مباراة، يستدعي» ومش بيدعم «يرد على البرومبت». **المشتبه فيه المدخلات الصناعية مش البناء**، لأن اللاعب بيلعب البناء ده وبيبلّغ عن أخطاء كروت مش أخطاء مدخلات.

**مصدر البيانات:** PCK من MediaFire، 307,552,788 بايت، Godot pack v4، 8,336 ملف، متحقق بالـmd5، و`card_id.bin` = `00129527721aa4f71e1d8e5e519029f9`.

**خطوتين للي يكمل بعد كده (شغل بعد الإصدار، مش 1.3.10):** (1) اقلب `input_devices/pointing/emulate_touch_from_mouse` في الـworktree وأعد اختبار ضغطة الهدف؛ (2) لو مفيش تغيير، اطبع `_duel.ui_target_selection_mask` و`_hover_input()` بعد تسليح المهاجم.

### 11.19 دمج فرعين جداد وتعارض 3078 (2026-12-09)

- **`lane/choose-deck-gy-hand`** (`0a05c11a`, و`08885698`): 3159 Stratos و3158 Ocean بقوا بيسألوا اللاعب بدل ما يقيّموا الكومة (خلية مزدوجة + كنترول أحمر على الشجرة غير المصححة)، و3078 Pandemonium بيسأل اللاعب يختار أركفيند أقل مستوى. اتدمج نضيف (`1889292f`).
- **`lane-spells-3`** (`a0fba12a`, `b0311cd9`): 3254 Ojama Country أخضر بكنتروله، وtrigger الـ3078 متأكد ومسجل، وخلايا الـno-handler. **تعارض** في `duel_harness.gd` والـdoc: اتاخد الهارنس بتاعنا (هو الـsuperset المعتمد بعد `0f58aea7`) والـdoc بتاعهم. الكوميت `e940e9d8` بيقول ده.
- **3078 بقى نصفين شغالين مع بعض:** الـtrigger في `custom_effects_monsters_2.gd:3767-3778` (فرع الـspells) والاختيار بيعدي على `choose_pile_then` (فرع الـpick) — يعني الـtrigger بيولّع والبحث بيسأل اللاعب، وده اللي يتكتب في الchangelog.

**قاعدة للـlanes (من واقع تعثّر حقيقي):** الـlane بيقيس على هارنس فرعه، والفرع مقطوع من `cd955421`، فأي قدرة اتضافت للـinstrument المدموج (طابور الـdesignate، رجوع `pick_loc`، الـanswers المحسوبة) **مش موجودة عنده** لحد ما ياخد الملف. الطريقة النضيفة: `git checkout release/next -- game/tests/duel_harness/duel_harness.gd` في كوميت لوحده ومسمّى، فالـlane ياخد الأداة المشتركة من غير كود كروت أي lane تاني. الهارنس اللي المفروض ينتهي عليه: **`fc1bac949bb4447761e96353aec24538`** أو أحدث. ومعنى كده إن **باس الانحدار ده هو المكان الوحيد اللي فيه «مقاس على الأداة المدموجة» مضمون**.

### 11.20 حقائق الهارنس اللي كل واحدة كلفت رن، وحدود الأداة على Core (2026-12-09)

**حقائق الهارنس (من فروع hero-cells و flip-2، كل واحدة اتكلفت رن):**
1. `pN.field.count` **مش موجود**؛ استخدم `pN.field.<zone>`.
2. `deck_only` بيحوّل الـfixture لديك معلن بس، وساب الديكين صفر كروت فالهجوم ماوصلش لـBattle Phase.
3. `clear_hand` بتاخد رقم اللاعب (`true` بتفضّي اللاعب 1).
4. `expect` على كارت **غير معلن** في الـfixture بيترفض (PF20)، فكنترول «الكارت مجاش» لازم يعلن الكارت في مكان ما برضه.
5. 3230 Yubel مابيتدمرش بالمعركة، فمش صالح كضحية معركة؛ الصالح 2506 Amulet Dragon في وضع الدفاع.
6. رنّين ورا بعض بيهنجوا عند بانر OpenGL لحد ما Xvfb وأقفال X تتنضف.
7. **`native_flip` مابيوصلش لأذرع الـflip المخصصة** — بيحرّك `f54d420`، فكارت تأثيره في الطبقة المخصصة بس بيعمل «لا شيء» بهدوء بينما صف المحرك شغال. الـflip summon الحقيقي محتاج `native_flip_summon` من مسار الـui. **أي أحمر من خلية `native_flip` هو حكم على المسار مش على الكارت.**
8. `auto_dlg:true` أو مفتاح `jdlg` على `native_flip*` بيكلّف الخلية guard حتى لو الكارت مابيسألش، فـexpect الصح بيطلع RED بـ`guards+1`. شيل `auto_dlg` وسيب الـpump بتاع الـact.
9. `choose_zone_then` مابيفتحش قائمة لو فيه مرشح واحد، فأي `list_picks` معلن هناك يطلع `UNUSED DECLARATION` (guard).

**قاعدة الكنترول (المرآة بتاعة PF20):** قيمة الكنترول لازم تكون قيمة **الكارت وحده** يقدر ينتجها. أول كنترول لـGaia في فرع الديد كاردز ادّعى 2300 وطلع `CONTROL BROKEN` لأن 2300 هو ATK بتاع Gaia نفسه — الكنترول كان بيأكد الحقيقة بالغلط.

**الوصفة المرجعية لخلية معركة حقيقية:** فرع `lane-hero-audit-25-34`، ملف `docs/lane-hero2534-2026-12-09.md`، قسم «Recipe: a real battle cell (copy this, it is measured)»؛ وجدول الـc-byte وتحذير الـbattleend وملاحظات PF20/`allow_static_expect` في نفس الملف تحت «Instrument notes worth carrying to the next lane»: خطوات `st_native`، `next_turn` مرتين، الهجوم بـ`dlg_ans 1`، والادعاء على الـ`next_turn` اللي بعد الهجوم، وجدول الـc-byte.

**حدود الأداة على Core (كروت مش قابلة للقياس لسبب في الأداة مش في الكارت):**
- **3407 The True Sun God** البند (1): متبوّب على `ctx.has("chain_entry")` في `custom_effects_horus.gd:146`، ومفيش مسار Core بينشّط سحر مستمر من الإيد عبر تشين المحرك.
- **2744** «Cannot be Special Summoned from the GY»: متبوّب في `can_activate` عند `custom_effects_monsters_1.gd:197`، والقارئ الوحيد المتاح لـ`can_special_summon` جوه `joey_sweep` على محرك Joey، والباك مافيهوش Monster Reborn ولا Call of the Haunted.

**إصلاح لاعب حقيقي (مش إصلاح خلية):** **2611 Millennium Scorpion** كان بياخد **500 ATK** لكل وحش بيتدمر بالمعركة بدل **300**، لأن الكود مشي على طبعة قديمة. اتقاس في معركة حقيقية: 2000 → 2500 قبل الإصلاح، 2300 بعده، مع كنترول بيفشل على الشجرتين (`54d2c73b`).

**مرشّح عيب، code-read بس لحد ما يبقى له خلية:** `state["sof_done"]` بيتنضف بس في `duel_port_n.gd:1006` و`custom_duel_ops.gd:3420`، فمسار flip بالمعركة (`duel_port_m:1594/1763`) وflip بالتأثير (`duel_port_g:473/491`) مابينضفوهوش — احتمال إن تاني flip لنفس الكارت في نفس الزون يتلغى بهدوء. فرع flip-2 بيبني خلية الـflip مرتين. لو ثبت يدخل الـchangelog، ولو لأ يفضل ملاحظة مش إصلاح.

### 11.22 مشاكل معروفة (known issues) وسؤال مفتوح (2026-12-09)

**1512 — مقاس ومش متصلح، ويدخل قسم «مشاكل معروفة» في نوتس الإصدار:** 1512 بياخد التضحية ومابينتجش حاجة. أربع لوحات منفصلة (flip summon باختيار واحد، flip summon باختيارين، `direct_flip_body`، و`direct_flip_body` مع اختيار) كلها بتسيب الفيوجن بايل شايل الوحش، والتضحية ووحش الفيوجن الاتنين على الملعب. ده كارت اللاعب هيلاقيه، فمكانه «مشاكل معروفة» مش السكوت عنه.

**962 7 Completed — اتقفل: مش عيب، ده اكتشاف في الأداة:** اختيار ATK/DEF شكله بيتجاوب أوتوماتيك (`SCRIPTED_WINDOWS n=2`، والإجابة 0 والإجابة 1 بيدّوا نفس اللوحة). لو ده المحرك بيجاوب بدل اللاعب يبقى عيب حقيقي (اللاعب مش قادر يختار DEF)؛ ولو ده مسارنا بيجاوب بدل الخلية يبقى عيب في الأداة. فرع spells-1 تتبّعها لـ`duel_harness.gd:9593`: بيحط `auto_answer = 0` كل ما الخطوة ماتعلنش `answers` ولا `list_picks`، فالخلية اللي معلنة `dlg_ans` بس كان البورت بيجاوب النافذة بدالها. لما اتعلم `answers: [0]` بقى `scripted_windows=0` وفيه نافذتين حقيقيتين (msg 101 designate، msg 127 اختيار ATK/DEF) — يعني اللاعب **بيتسأل فعلاً**. **ده اكتشاف في الأداة مش مشكلة في اللعبة.** والأهم: أي خلية معلنة `dlg_ans` من غير `answers` ممكن تكون خضرا لأن البورت جاوب سؤال الكارت. فرع الـinstrument مطلوب منه سطر guard صريح كل ما `auto_answer` بيتحط ضمنيًا، والتدقيق في الكوربس يبقى بعد الإصدار — **مش الليلة ومش بتغيير الافتراضي**.

### 11.23 قاعدة الدور الصح: auto_turn مش next_turn (2026-12-09)

**`auto_turn` (tp/turns/frames) هو اللي بيعمل انتقال طور حقيقي:** اتقاس بيمشي End → Draw للاعب التاني → Standby → Main 1، و`turn` و`turn_p` بيتحركوا، وبيطبع سطر `AT fN state= turn= turn_p= phase=` عند كل تغيير (`probe_phase_transition.json`). **`next_turn` بيكتب عدّاد الدور وبس** — وده السبب إن بند آخر الدور أو الـstandby مالوش حاجة يتعلّق بيها. **`end_phase_tick`** بيولّع هوك الـEnd Phase مرة واحدة ومابيحركش الطور خالص.

**القاعدة:** اقفل الدور بـ`auto_turn` لما الكارت بيستنى طور؛ واستخدم `end_phase_tick` بس لما الهوك نفسه هو الموضوع. الكلام ده **بيلغي** أي سطر في NOTES بيقول إن `next_turn` بيكمّل دور.

**درس كنترول أحدّ من اللي فات (فرع hero-25-34):** كنترول 2874 استخدم مهاجم 1800 ATK على Giant Axe Mummy وطلع RED لأن هوك نهاية المعركة بتاع المومي نفسه دمّره — الـDEF أعلى من 1800. **الكنترول لازم يبقى بعيد عن افتراض الخلية، مش مجرد مختلف عنه**؛ كنترول بيشارك الخلية افتراضها بيخبّي الحاجة اللي اتعمل عشان يمسكها.

### 11.24 طابور الدمج ومشاكل معروفة إضافية (2026-12-09)

**تحذير دمج:** فرع deadcards هيحط تعديل **برّه ملفاته**: **2731 The Frontier Wiseman** عنده نصف الحماية بس — مفيش حاجة في الشجرة بتلغي سحر وتدمّره — فنصف «وإذا فعلت، دمّر ذلك الكارت» لازم يمشي على مسار تنشيط السحر المشترك (`custom_effects_spells.gd`)، وده ملف تلات فروع سحر بتعدّل فيه الليلة. لما يتدمج: **إعادة تشغيل خلايا فروع السحر جزء من باس الانحدار**، لأن الذراع دي بتأثر على أي تنشيط سحر، والأخضر هناك هو الدليل الوحيد إنها ماضيّعتش حاجة.

**مشكلة معروفة (فجوة محتوى مش عيب كود):** **2543 Dark Magician Girl the Magician's Apprentice** — بند «add 1 Shining Sarcophagus from your Deck to your hand» مابيعملش حاجة، لأن الفرع المخصص بيعلّم الـonce-per-turn بس، **والكارت اللي بيتجاب مش موجود في اللعبة أصلاً** (الوحيد في `extra_cards.json` هو 3400 King's Sarcophagus). يعني محتاج قرار في قائمة الكروت، وده قرار صاحب اللعبة مش بتاعنا. الصياغة للاعب: **البحث مابيعملش حاجة لأن الكارت اللي بيدوّر عليه مش موجود في اللعبة.**

**معلّق لحد تأكيد فرع flip-1 (مايتكتبش بعد):** **762 Parasite Paracide** — مفيش handler مخصص ولا صف محرك، فممكن يكون مابيعملش حاجة خالص لما يتلعب. ادعاء قوي وبيتسوّى دلوقتي.

**شكل كوربس الـflip (للتغطية):** من 17 أخضر في فرع flip-1، **5 بس على flip summon حقيقي**، والـ12 الباقيين نتايج مسار `native_flip`؛ والـdoc بيسجل المسار لكل صف. ده الشكل الأمين للكوربس ولازم يتقال كده.

### 11.25 إصلاح تاني للاعب: 2731 The Frontier Wiseman (2026-12-09)

**الكوميت `87780bfa` على فرع deadcards (اتدمج في `release/next` عند `1cdae8d8`):** دالة جديدة في `custom_effects_spells.gd` + نداء واحد في أول كول باك اختيار الإيكويب، متبوّب على نفس شرط نصف الحماية (2731 مكشوف على جانب الهدف، والهدف محارب مكشوف) مع حارس Skill Drain عشان Wiseman ملغى مايقدرش يلغي.

**الدليل:** أحمر على الشجرة غير المصححة (السحر فضل على الملعب)، وأخضر بعد الإصلاح مع ATK زي ما هو **والسحر في المقبرة**، وكنترول «من غير Wiseman» لسه بيعمل إيكويب لـ2800، و`--control` مسك 2 من 2.

**سطر الـchangelog:** «The Frontier Wiseman كان بينفي سحر المعدات من غير ما يدمّرها — دلوقتي بيدمّرها.»

**حد الإصلاح (من doc الفرع نفسه، يتفضل في NOTES وميتكتبش في الـchangelog أكبر من كده):** الذراع بتغطي فرع الإيكويب في `resolve()`، وهو المسار اللي كل سحر إيكويب في السويتش بيمشي عليه؛ سحر بيستهدف محارب **برّه الفرع ده مش مغطّى**.

**واجب على الدمج:** ده تعديل على مسار مشترك (`custom_effects_spells.gd`)، فإعادة تشغيل خلايا فروع السحر جزء من باس الانحدار، والأخضر هناك هو الدليل الوحيد إن الذراع ماضيّعتش حاجة.

### 11.26 ميزة مش مبنية، وقواعد قياس، وثقة الكوربس (2026-12-09)

**مشكلة معروفة — ميزة عمرها ما اتبنت (مش سلوك غلط):** **2849 A Man with Wdjat** مابيعملش أي حاجة. الكود الوحيد بتاعه كومنت و`pass` (`monsters_2:4313`)، ومفيش أي primitive لـ«بُص على كارت» في المحرك — البحث عن reveal / look_at / peek / reveal_card في `duel/core` مابيرجّعش حاجة، و`custom_duel_ops` مفيهاش reveal. يعني «خُد كارت مقلوب من بتوع الخصم وبُص عليه» مش متعمل، لا على الاستدعاء العادي ولا على الـStandby. **لللاعب:** الكارت بيتستدعى ومفيش حاجة بتتكشف — يعني ميزة ناقصة، مش ميزة مكسورة.

**حقائق أداة:** `engine_standby` كـact لخلية «تمريرة Standby واحدة» بتقرا **UNMEASURED بـNO DELTA** لأن الإعداد نفسه عمل تمريرة جوه سطر الـbefore، وبتاخد 103 ثانية وتوقّع الملف تايم أوت — **`standby_tick` هو الـact السريع للموضوع ده**. و`expect_baseline_atk` **مابيقراش وحش الخصم**: بيقرا وحش اللاعب صاحب الدور في الزون المعطى، فأي خلية بتدّعي ATK الجانب التاني لازم تستخدم `pN.atk.Z`.

**قاعدة قياس (كانت هتوفر تلات أرقام غلط الليلة):** ادعاء عدد الكروت في الإيد يبقى موثوق **بس** لما يتشاف مع الديك في نفس سطر اللوحة، لأن الديك هو مصدر السحب والفيلر مايقدرش يزوّره. فرع spells-3 قلب حكمه على 2918 مرتين (إيد 7، بعدين 8) قبل ما يشوف `deck=37 → 35` — اللي هو السحبتين وبس. **الكارت شغال، والأحمر في الـcensus كان عيب خلية من أوله لآخره.**

**يعني: الاتنين FAILS في الـcensus طلعوا عيوب خلايا مش كروت.** تقسيمة WORKS/FAILS في الـcensus نقطة بداية مش حكم، وسطر «FAILS 2» لازم يبقى جنبه ملاحظة إن الاتنين اتقاسوا أخضر بعد ما الخلايا اتصلحت.

**ثقة الأخضر في الكوربس:** فرع الـinstrument دقّق كل مسارات وضع الـfixture، والرفض فيها **بصوت عالي مش صامت**: `field` مابيوصلش → `BOARD NOT LOADED` + guard + إلغاء الخلية؛ و`pretm` وترجمة مواقع Joey نفس الحاجة؛ والمسار الصامت الوحيد — `preequip` بيربط مفتاح مش مطابق لأي زون، اللي خلّى Battle-Scarred 3077 أخضر لسبب غلط — اتلقى واتقفل. **يعني الخلايا الممنوعة بوضع مرفوض «مش قابلة للقياس» مش «أخضر بالغلط»**، وده السطر اللي يتكتب جنب الـcensus.

**سطر واحد للعدّ:** ملفات `lane_t1_attack.json` و`lane_t1_batch2.json` **مش قابلة للاقتباس** لحد ما تتعاد بوصفة المعركة — الـ6 الأحمر فيهم (1323، 348، 1244) **نتايج مسار مش أحكام كروت**، وماحدش يحسبهم FAILS. (الفرع نفسه مسجل 1323 و348 شغالين من مسارات تانية.)

**تحقق 2731 على الشجرة المدموجة:** `deadlane_2731_frontier_wiseman.json` → 2 خلايا، 2 GREEN، 0 RED، exit 0: Wiseman بيلغي Gravity Axe المستهدفة Gaia المحارب ويدمّرها، والكنترول من غيره الإيكويب بيشتغل وبيرفع الـATK.

### 11.27 الدفعة التانية من الـlanes (16 فرع) و2779 بقى مقاس (2026-12-09)

**`release/next` tip `0ac57f3d`.** اتدمجت التيبات الجديدة لـ16 فرع. **اتدمج نضيف:** harness-instrument (`9af708f5`)، spells-3، choose-deck-gy-hand، coin2877، fieldzone-audit، hero-audit-25-34، hero-audit-35-45، hero-cells-13-24، heroes12، traps-first-half، flip-1، flip-2.
**تعارضات اتحلت (4):** choose-field (الـdoc بس → اتاخد بتاعهم)، spells-2 وspells-1 (كل واحد فيهم كان شايل نسخة من `duel_harness.gd` → **اتاخد بتاعنا**، الهارنس المعتمد)، valkyrie (`bifrost_cells.json` → **اتاخد بتاعنا 11.16**، والـdoc بتاعهم).
**الهارنس بعد دمج الـinstrument الجديد بيطبع md5 `fd54452fbe8448d902cdbce45740f1a7`.**

**2779 Spirit's Invitation — كان متوقف وبقى مقاس:** `lane_choose_field_2779.json` → 3 خلايا GREEN، 0 RED، exit 0: بند آخر الدور بيرجّع الوحش اللي **اللاعب** بيختاره (Blue-Eyes، وبعدين Red-Eyes)، وكنترول «اختيار Red-Eyes على لوحة Blue-Eyes» بيفشل. **بقى مؤهل لسطر الـchangelog.**

**وصفة خلية بتستهدف ملعب الخصم (من فرع spells-1، أربع فروع محتاجينها):** محتاجة `answers: [0]` **و**designate pick بـ`pick_p 1` و`pick_loc 0`. الإجابة لوحدها مش كفاية — نص الـpick بتاع جانب الخصم هو اللي كان ناقص، وبيه 349 و347 و319 و1043 كلهم خضروا.

**تحذيرها (الأهم):** لما المحرك يجاوب النافذة بدل الإجابة المعلنة (`UNUSED DECLARATION` في اللوج)، لازم تكون الخلية سايبة **هدف قانوني واحد بالظبط** على الملعب، فاختيار المحرك واختيار اللاعب مايقدروش يختلفوا. ده الاستخدام الأمين لنافذة مجاوبة من المحرك، وهو قاعدة أحسن من «استنى مفتاح الإجابة».

### 11.28 حقائق أداة، مشاكل معروفة، ومرشّح عيب محرك (2026-12-09)

**حقائق أداة (spells-2):** `deck_top` لازم يكون `[[p0],[p1]]` مش id عريان. و`discard_pick` بيتقري على **مستوى الـact** وبـ**id الكارت** (مطابقة بـ`raw_id` مش خانة الإيد، و`0` معناها غير معلن) — على مستوى الخطوة مابيتقريش خالص وبيرجع 0 بهدوء.

**وصفة استهداف ملعب الخصم بقت مقاسة مش مرشّحة:** وراها أربع كروت (1157، 1211، 1212، 2673).

**مشكلة معروفة:** **3256 Masked HERO Furnace** — البند (1) مقاس أخضر (يكشف Mask Change من الديك ويرمي واحد)، **بس الكومنت بتاع نفس الفرع بيقول إن قفل الاستدعاء (HERO فقط من الإكسترا) والبند (2) مش متعملين**. يعني اللاعب بياخد البحث ومابياخدش القيود. الصياغة للاعب كده بالظبط.

**تصحيح (2026-12-09):** الحد ده **اتشال** — `pN.level.Z` موجود في الهارنس (`duel_harness.gd:11708`)، فبند **2533 Cyber Dragon Drei** («خلّي كل Cyber Dragons مستوى 5») **قابل للقياس**، ومحتاج خلية بس.

**مرشّح عيب محرك — أولوية عالية، غير مؤكد (فرع flip-2):** بند flip بيستدعي من الديك بيحط **نسخة من الكارت المصدر** على الملعب (نفس الـid والـATK) بينما الهدف المقصود لسه في الديك وكارت تاني هو اللي خرج. اتعاد على **2820 Gravekeeper's Spy** (الهدف 2826 لسه في الديك، و2820@1200 على الملعب) وعلى **1307 Bubonic Vermin**. **مش مؤكد بعد:** 1212 Dark Magic Curtain بيعمل استدعاء من الديك صح على نفس الشجرة، فالمسار العام شغال والمشتبه فيه مسار الـflip. الفرع بيشغّل خلية قائمة (list-capture) عشان يقول إذا كانت النافذة عرضت الصف الصح. **متحفظ كمرشّح بالمنطق ده، ومش مشكلة معروفة لحد ما تيجي.**

**أحمر في الباس (محتاج triage، مش حكم بعد):** `lane_hi_sendgy_2769.json` — الكنترول اللي بيبعت الوحش للمقبرة بمسار `send_gy` ويتوقع إن الـ+500 يتحسب (نفس عائلة الحدث) طلع **RED**، بينما 9 خلايا تانية في نفس الرن خضرا. إما الكارت مابيتعاملش مع `send_gy` (فجوة) أو المسار مختلف — يتقال كمرشّح لحد التتبع.

### 11.29 حكم على أحمر 2769: **فجوة حقيقية في الكارت** مش خلية غلط (2026-12-09)

**نص الكارت:** Fatal Abacus 2769 = «each time a monster is sent from the field to the Graveyard, its controller takes 500 damage» — النص بيقول **sent** مش destroyed، فالكنترول اللي بيتوقع الـ500 على مسار `send_gy` **كان صح في premise**.

**السبب في الكود:** `CustomDuelOps.send_zone_to_gy` (`custom_duel_ops.gd:2344-2346`) مكتوب في كومنته صريح: «This path skips the on_sent_to_gy dispatch that destruction reaches» — وبيـdispatch لـ`CustomEffectsMonsters1.on_sent_to_gy` بس (عشان Ra / Immortal Phoenix 2504)، **ومابيناديش `CustomEffectsTraps.on_monster_sent_to_gy`** اللي فيه 2769 Fatal Abacus و2860 Coffin Seller. يعني الوحش اللي بيتبعت من الملعب للمقبرة بالمسار ده **مابياخدش الـ500 ومابيديش الـ300**، واللاعب هيشوف ده.

**الحكم:** فجوة حقيقية في الكارت (player-visible)، تتكتب في قائمة المرشحين للـchangelog بعد ما تتصلح، **مش** خلية غلط. الإصلاح مش اتعمل — الباس بيسجّل ومابيصلحش.

**درس الكنترول (التالت الليلة، صيغة مستقلة):** الكنترول **مايصحش يدّعي حاجة الكارت عمره ما كان المفروض يعملها**. قبل ما تحكم على كنترول أحمر، اقرا نص الكارت: لو النص بيقول الحدث اللي الكنترول بيدّعيه، فالأحمر حكم على الكارت؛ ولو النص بيقول حاجة تانية، الكنترول هو اللي غلط ولازم يتكتب من جديد كـ«مايصحش يحصل».

**مرشّح متحفظ (غير مؤكد، مع سجل الفحص):** **3025 Cyber Raider** — بند «destroy 1 Equip Card» عند الاستدعاء مابيحلش حاجة: مفيش تدمير ومفيش سؤال، على مسارات normal/special/tribute/«summoned»، والسحر على أي جانب، مكشوف ومقلوب، والـlink بتاع الـfixture متأكد. الـhandler بيشتغل، لكن الـlookup بيقرا `equip_links`. **تصحيح (2026-12-09):** الحد ده **اتشال** — `diag_equip` بيطبع `equip_links` أصلًا، فـ3025 **خلية مش حالة محجوبة**؛ اللي مطلوب بس إن الخلية تكتب الـlink بنفس الهيكل اللي الـhandler بيقراه.


### 11.30 إصلاح «الوحش اللي بيتبعت للمقبرة» — **مقاس أخضر** (2026-12-09)

**الإصلاح (`custom_duel_ops.gd`، commit `1b21419a`):** جوه `send_zone_to_gy`، جنب نداء `CustomEffectsMonsters1.on_sent_to_gy` بتاع Ra، بقى فيه نداء `CustomEffectsTraps.on_monster_sent_to_gy(duel, p, cid, true)` بحاجز `was_monster` **بيتقرا قبل النقل** (سطر واحد فوق، من `is_monster(duel, idx)`). الحاجز ضروري: من غير كده أي سحر/فخ بيطلع من زونته بالمسار ده كان هيدفع 500 غلط.

**الدليل (شجرة الـrelease بعد الدمج، هارنس `4e9a0224`):**
- `ab2769 AB1` (تدمير تأثيري مع Abacus) **GREEN asserted+2**.
- `lane_hi_sendgy_2769`: مسار `destroy` **GREEN asserted+3**، مسار `send_gy` **GREEN asserted+3**، والكنترول بدون 2769 **GREEN asserted+3**. قبل الإصلاح نفس خلية `send_gy` كانت **حمرا** — ده الفرق اللي بيقيس الإصلاح.
- `AB2` فضل **UNMEASURED** (بيأكد بورد ثابت، `asserted` بيعد على قيمة موجودة قبل الفعل) — مش علاقة بالإصلاح.

**2860 Coffin Seller — خلية جديدة `coffin_seller_2860.json` (commit `8b600610`)، 3 خلايا كلها GREEN asserted+3:** وحش p1 بيتبعت بـ`send_gy` و2860 عند p0 → `p1.lp 7700`؛ نفس الوحش بيتدمّر → 7700 (نفس عيلة الحدث)؛ بدون 2860 → 8000 (فالـ300 بتاعة الكارت). فالكارتين اللي الإصلاح بيسمّيهم بقى لهم دليل.

### 11.31 نوافذ designate: الأداة كانت ليستة قصيرة — **كل حكم «النافذة مافتتحتش» قبل `7c11c27b` غير موثّق**

`DESIGNATE_MSGS` كان 8 أرقام (`[101,121,123,125,126,139,148,166]`) والباك فيه حوالي 60 نافذة (95..168). **فرع الـinstrument صلّحها في `7c11c27b`** لتطابق النص المحمّل («Designate ...» أو «Select 1 ... for destruction»)، واتأكد على خلاياه 1422. الدمج في `4f4d4e31` (هارنس `4e9a0224` = هارنس فرع الـinstrument حرفيًا).

**قاعدة قراءة:** أي حكم من الليلة شكله «النافذة مافتتحتش» **لازم يتعاد** على الهارنس ده قبل ما يتقال. 1550 و1213 هما الحالتين المسمّيتين، وخلايا 1448/1157 من عيلة spells-2 نفس الحكاية.

**تصحيح تاني (نفس العائلة):** لحد `f9d89cdd` الـdesignate feed بيطبع `raw_id=65535` لكل سلوت، لأنه بيعمل mask للعنوان `&0xfff` بدل ما يقرا السلوت. فأي حكم شكله «الضغطة وقعت على سلوت فاضي / 65535» **أثر طباعة مش قياس** — حكم صف الـS/T بتاع spells-1 هو المتأثر، واتعاد اختباره.

**قاعدة المحرك المفيدة (اتستخرجت من نفس الفرع):** نافذة msg-101 مابتاخدش غير كارت **مكشوف** في زون السحر/الفخ — الـmask `0xe000e0` شايل بِتات الـface-up بس، وفرع `z==5` بيطلب بِت الـface-down للكارت المقلوب. يعني فخ مستور **مستحيل** يتاخد بالنافذة دي، وده سلوك محرك مش نقص أداة.

### 11.32 2777 Twin-Headed Wolf: **مشكلة معروفة مؤكدة**، مش متصلحة

الوحش **مابيلغيش تأثيرات الـFlip**. مع وحش شيطان تاني على البورد وThe Immortal of Thunder مقلوب بيتهاجم: الـflip بيدّي +3000 وبعدين -5000 (`p1.lp 6000`)، وبنفس القراءة **بدون** الشيطان التاني (`6000` برضه) — يعني الإلغاء غايب خالص. الخلية `deadlane_2777_twin_headed_wolf.json` جاية مع دمج deadcards، والكنترول بتاعها هو الحالة بدون الشيطان التاني.

**ليه مش الليلة:** الإلغاء لازم يوقف **flip أصلي**، وفرع الإلغاء الموجود (`on_destroyed` بتاع Ha Des / Ultimate Obedient Fiend / Baou) بيوقف **handlers مخصّصة** بس وبيشتغل **بعد** ما الـflip يحل، وتوزيع الـflip في `duel_port_m`. يعني تغيير من تلات أجزاء في المحرك المنقول، مش arm إضافي. **شغل بعد الإصدار.**

### 11.33 2700 Asura Priest: **انحراف منخفض الخطورة**، مش كارت مكسور

الكارت متطبّق بس **بسقف ثابت 5 هجمات** (`custom_effects_monsters_1.gd:3184`, `:3203`)، والنص المطبوع بيقول «may attack each monster the opponent controls once each». بـ6 وحوش أو أكتر على الجنب التاني، آخر هجمة مابتتعملش. الحالة الطرفية دي **اتسجّلت ومش متصلحة**.

**ومهم جنبها:** 2700 **متطبّق غير كده**، وسبب إنه كان بدون خلية هو **مفتاح استعلام ناقص** (`pN.maxatk.Z`) مش مشكلة كارت — والفرق ده اتكرر خمس مرات الليلة، وهو الطريقة الأمينة في تقديم المراجعة. بعد ما المفتاح دخل: `lane_hi_maxatk_2700` **GREEN asserted+1** (بيقرا 5 قدام وحشين)، وكنتروله (40 Celtic Guardian على نفس البورد) **GREEN** بيقرا 1 — فالـ5 بتاعة الكارت. الـGREEN دي **مش** إثبات للقاعدة المطبوعة، والانحراف فوق لسه قايم.

### 11.34 مشكلة معروفة: استدعاء من الديك بالـpile position بيستدعي الكارت المستدعي نفسه

**بالعَرَض مش بالسبب:** «Gravekeeper's Spy وBubonic Vermin، وأي كارت بيستدعي استدعاء خاص من الديك بمكان الـpile، بيحطّوا نسخة من الكارت المستدعي على الملعب والكارت المقصود بيفضل في الديك».

**ضيّقة مش عامة:** البحث لليد **متقاس صح** على نفس المسار (3059، 3069)، والاستدعاء بـcard id (1212) **صح**. المشتبه فيه بس: `special_summon_from_pile` (`custom_duel_ops.gd:3322`، ثنائية `_core_take_pile_entry` + `f5422b0`) — **سبب مش حكم**. فرع flip-2 رفض يصلّحها صح (تغيير في primitives مشتركة، ومقدرش يوثّق الخلية الرابعة الليلة)، فهي **شغل بعد الإصدار** مع write-up كامل في doc الفرع. لو دخلت الـchangelog يوم، الصياغة: «Gravekeeper's Spy وBubonic Vermin بيستدعوا نفسهم بدل اللي بيدوّروا عليه».

### 11.35 إعادة تشغيل الخلايا اللي بتعتمد على designate تحت الهارنس الجديد (`4e9a0224`)

| الخلية | الحكم | النافذة بتفتح؟ |
|---|---|---|
| `sp2_b19` 1160 Premature Burial | GREEN asserted+2 | — |
| `sp2_b19` 1550 (+500 ATK) | **RED** | **آه** — `CHOICE dialog msg=101`، بس الإجابة بتتستهلك في pump آخر الخلية (`WINDOW ANSWERED AT CELL END`)، والكارت راح المقبرة والـATK فضل 1400 |
| `sp2_b20` 1550 (وحش واحد = مرشّح واحد) | **RED** | آه — نفس msg 101، والـ`answers`/`list_picks`/`declare_picks` كلهم **UNUSED** والهندسة جاوبت |
| `sp2_b21` 1550 (إجابتين لنافذتين) | **RED** | آه — نفس الشكل |
| `sp2_b22` 1550 (designate queue) | **RED** | آه — msg 101، نفس الشكل |
| `sp2_b22` 1213 Mystic Box (designate queue) | **RED** | **آه** — `msg=148` (كان في الليستة القديمة كمان)، بس `AUTO-ANSWERED`: الإجابة المعلنة ماتستهلكتش، والمحرك جاوب؛ والنتيجة `p1.grave.has:81 false` |
| `sp2_b22` 1213 Mystic Box (الوحش بيتغيّر جنب) | **RED** | آه — msg 148، نفس `AUTO-ANSWERED`، والنتيجة `p0.field.0 == 7` مش 0 |
| `sp2_b22` 1159 / 1221 | GREEN asserted+2 / +1 | — |
| `sp2_b22` 1319 / 1451 / 1549 / 1902 | **RED** | محتاجة نفس التصنيف قبل أي حكم كارت |

**الخلاصة اللي تهم:** النافذة **بتفتح** في 1550 و1213 (مش «مافتتحتش»)، والأحمر سببه إن **الإجابة المعلنة مش بتتستهلك في وقت الفعل** (بتتستهلك في pump آخر الخلية أو المحرك بيجاوب) — يعني شكل خلية/اعتماد أداة، مش حكم كارت. مفيش حد فيهم يتكتب finding كارت قبل ما يتعاد كتابته بشكل خلية صح.

**خلايا sp2_b22 الباقية (1319/1451/1549/1902) أحمر ومش مصنّفة** — الرن اتقطع على سقف الـ105 ثانية، والملف كله محتاج جولة واحدة كاملة تحت الهارنس الجديد.


### 11.36 سحب 3025 من المرشحين — **الكارت مش بايظ، كارت الپروب هو اللي كان بايظ**

3025 Cyber Raider **مش عيب كارت**. فرع الـhero حطّ تلات طباعات مؤقتة جوه الـarm، شغّلها مرة: الـarm **قرا الـlink**، ووصل لفرع التدمير، واختار الزون الصح. الكارت نجا لأن `custom_duel_ops.gd:2932` بيخلّي **2729 Fusion Sword Murasame Blade** غير قابل للتدمير بتأثيرات الكروت. بإعادة القياس على **Cestus of Dagla** (Equip Spell عادي) البند بيدمّرها، وكنترول نضيف. فالـ«حمرا المعلنة» كانت على كارت حماية.

**درس الكنترول الرابع (الأحرج، لأنه أنتج أحمر معلن):** **كارت پروب عنده حماية خاصة بيه بيخلّي arm شغّال يبان مكسور.** الحل: اختار كارت پروب **خامل** (inert) ماعندوش حماية ولا استبدال ولا مناعة.

### 11.37 مرشّح للـchangelog: 2965 Chaos Command Magician — **مقاس أخضر بكنترول**

الإلغاء بقى بيطلب إن هدف الـchain entry يكون **الماجيكان نفسه** (`custom_effects_monsters_2.gd:1220`)، فبقى **مابيلغيش** تأثير وحش موجّه لوحش تاني. **أخضر** على حالة الهدف الصح، والـbit بيفضل 0 لما نفس الـlink بيستهدف وحش تاني. دخل قايمة الـchangelog.

### 11.38 ملخص الإصدار الليلي — اللي هيتقرا منه (2026-12-09، 11 مساءً)

**الشجرة:** `release/next` tip **`bf508d76`** (وبعده الكوميت ده)، الهارنس **`4e9a02243aed234a0fed2c1bd05b4d6c`** = هارنس فرع `lane/harness-instrument` حرفيًا. `build_counter = 6`، و`version_code` بيتحسب في الـCI كـ`max(1000+RUN_NUMBER, unix-1700000000)`. **مافيش tag، مافيش دمج لـmain، مافيش نشر، الـfeed ماتلمسش** — التاج عند صاحب القرار.

**اللي اتصلح الليلة ومقاس على شجرة الـrelease (داخل الـchangelog):**
1. **2769 Fatal Abacus و2860 Coffin Seller** — الوحش اللي بيتبعت من الملعب للمقبرة (مش بيتدمّر) ماكانش بياخد الـ500 ولا بيدّي الـ300. `custom_duel_ops.send_zone_to_gy` بقى بينادي `CustomEffectsTraps.on_monster_sent_to_gy` بحاجز `was_monster` مقروء قبل النقل. **مقاس:** `ab2769 AB1` GREEN، `lane_hi_sendgy_2769` 3/3 GREEN (destroy + send_gy + كنترول بدون الكارت)، `coffin_seller_2860` 3/3 GREEN. قبل الإصلاح مسار `send_gy` كان أحمر — ده الفرق اللي بيقيس.
2. **2965 Chaos Command Magician** — الإلغاء بقى مشروط إن الهدف هو الماجيكان نفسه. GREEN على حالة الهدف + bit=0 على الهدف الغلط.
3. (من قبل، في الشجرة) 2919 Formation Union، 2773 Burst Breath، 2731 — زي ما هي في قايمة الـchangelog.

**انحرافات ومشاكل معروفة — مسجّلة، مش متصلحة، ومش هتتكتب كإصلاح:**
- **2777 Twin-Headed Wolf** — مابيلغيش تأثيرات الـFlip. **مؤكدة** بخلية وكنترول: `deadlane_2777` RED (الإلغاء غايب، `p1.lp 6000` في الحالتين)، والكنترول (بدون شيطان تاني) GREEN بيورّي إن الـflip بيشتغل فعلًا. السبب: الإلغاء لازم يوقف flip **أصلي**، وفرع `on_destroyed` بيوقف handlers مخصّصة بس وبعد الحل، والتوزيع في `duel_port_m` → تلات أجزاء في المحرك المنقول. **بعد الإصدار.**
- **استدعاء الديك بالـpile position** — بيستدعي الكارت المستدعي نفسه بدل اللي بيدوّر عليه. بالعَرَض: «Gravekeeper's Spy وBubonic Vermin، وأي كارت بيستدعي استدعاء خاص من الديك بمكان الـpile، بيحطّ نسخة من الكارت المستدعي على الملعب والمقصود بيفضل في الديك». **ضيّقة:** البحث لليد متقاس صح (3059، 3069)، والاستدعاء بالـid (1212) صح. المشتبه فيه `special_summon_from_pile` (`custom_duel_ops.gd:3322`). **بعد الإصدار.**
- **2700 Asura Priest** — **انحراف** مش كارت مكسور: متطبّق بس بسقف ثابت 5 هجمات بدل «each monster once». الكارت متطبّق غير كده، وكان بدون خلية بسبب مفتاح استعلام ناقص مش مشكلة كارت. `lane_hi_maxatk_2700` GREEN (5) + كنترول GREEN (1).
- **3025 Cyber Raider** — **مسحوب** من المرشحين: مش عيب كارت (11.36).
- معروف من قبل: 1512، 2543، 2849، 3256، 762.

**تغطية الباس:** 35 من 120 ملف `*_cells.json`/`lane*.json` عندهم دليل رن في اللوجات أو NOTES (ده عدّ من اللوجات والملاحظات، مش عدّاد الهارنس). **85 ملف لسه ماتشغلتش** — **شغل بعد الإصدار**، مش هيغيّر شجرة الـrelease.

**الأحمرات اللي مالهاش علاقة بالكروت:** خلايا designate في `sp2_b19/b20/b21/b22` (1550 و1213): النافذة **بتفتح** (msg 101 / msg 148)، والإجابة المعلنة بتتستهلك في pump آخر الخلية أو المحرك بيجاوب → **شكل خلية**، مش حكم كارت. و`sp2_b22` فيه 1319/1451/1549/1902 أحمر غير مصنّف (الرن اتقطع على سقف الوقت). والـ6 أحمرات المعزولة بتاعة المسار في `lane_t1_attack`/`lane_t1_batch2` زي ما هي.

**دروس الكنترول الأربعة الليلة:** (1) الكنترول مايأكدش حاجة الكارت عمره ما كان المفروض يعملها؛ (2) الكنترول لازم يبقى بعيد عن فرضية الخلية مش مختلف عنها بس؛ (3) الكنترول مايأكدش قيمة الكارت نفسه بيطلعها من إحصائياته؛ (4) كارت پروب عنده حماية بيخلّي arm شغّال يبان مكسور.


### 11.39 دمج lane-hero-audit-25-34 (مرتين، نفس الليلة) — كله أخضر على شجرة الـrelease

**الدمج الأول `37235539`** (tip 40a2e456، 3 كوميتات): فيه **إصلاح كود** — بوابة 2965 Chaos Command Magician بقت تطلب إن هدف الـchain entry يكون **الكارت نفسه** (`monsters_2:1220`: `target_p == (p&1) and target_z == z` فوق علمَي «تأثير وحش بهدف واحد»)، زائد خلايا bucket2 F/G/H/I وتصحيح 3025. **الدمج التاني `93308add`** (tip 4ffe38a2): bucket2 J وقياس 2841.

**الهارنس في الدمجين OURS** (canonical، `4e9a0224`) — مافيش تعارض أصلًا، واتأكدت بعد كل دمج.

**القياس على الشجرة بعد الدمج (`/tmp/run_2965.log`, `/tmp/run_2841.log`):**
- `lane_bucket2_i` 2965: «تأثير وحش بيستهدف الكارت ده → ملغي» **GREEN asserted+1**؛ الكنترول «نفس التأثير على وحش تاني → مش ملغي» **GREEN asserted+1**.
- `lane_bucket2_h` 2939 Pitch-Dark Dragon: +400/+400 مع الـequip **GREEN asserted+2**، كنترول بدون الـlink بيقرا 1800/1500 **GREEN asserted+2**؛ والـpiercing مع الـequip **GREEN asserted+3**، وكنترول بدون equip مافيش ضرر **GREEN asserted+3**.
- `lane_bucket2_j` 2841: flip-down في الـMain Phase **GREEN asserted+1**؛ كنترول (وحش بدون البند) بيفضل مكشوف **GREEN asserted+2**.

**مشكلة معروفة جديدة — نفس طبقة 2849:** **2841 Wandering Mummy** بند **الترتيب** مابيعملش حاجة. الكود عند `monsters_2:1695` حرفيًا `pass` مع كومنت، ومفيش أي عملية «ترتيب زونات» في المحرك — البحث عن rearrang / reorder_zones / swap_zones / shuffle_zones في `duel/` مابيرجّعش حاجة. **لللاعب:** بيقلب الكارت ومافيش حاجة بتترتّب. **والكارت نصّه شغّال:** نصف الـflip-down **متقاس أخضر** مع كنترول رفض، فالليستة تقول كده.


### 11.40 1550 و1213: **مطلوب إعادة كتابة خلايا** — مش حكم كارت ومش حكم أداة

تحت الهارنس **`b27460d6`** (فرع الـinstrument، 19ad00d6: pump الـanswer_tail_frames + الضغطة بتتغذّى لحد ما النافذة تقفل) الخلايا دي لسه حمرا، **ونفس الشكل قبل الإصلاح وبعده**:

| الخلية | الشكل اللي بيتكرر |
|---|---|
| `sp2_b19` 1550 (+500 ATK) | النافذة **msg 101** بتفتح، بس `WINDOW ANSWERED AT CELL END`: الإجابة بتتستهلك في pump آخر الخلية مش في الفعل؛ النتيجة `p0.atk.0` 1400 بدل 1900، والكارت راح المقبرة |
| `sp2_b20` 1550 (وحش واحد) | `PUMP GAP`: النافذة فتحت **من غير إجابة معلنة**، والهندسة جاوبت 0؛ و`answers`/`list_picks`/`declare_picks` كلهم UNUSED |
| `sp2_b21` 1550 (إجابتين لنافذتين) | نفس `PUMP GAP` + AUTO-ANSWERED، و2 إجابات معلنة ماتستهلكوش |
| `sp2_b22` 1213 Mystic Box | **msg 148** بتفتح، و`AUTO-ANSWERED`: الإجابة المعلنة ماتستهلكتش والمحرك جاوب؛ `p1.grave.has:81 false` |
| `sp2_b6` 1213 Mystic Box | نفس الشكل: `p0.field.0 == 7` مش 0 |

**الحكم:** **إعادة كتابة خلية مطلوبة** — الإجابة المعلنة لازم تتكتب بالصيغة اللي الحوار (`msg 101` / `msg 148`) بيستهلكها فعلًا، والفعل لازم يستنى النافذة تقفل قبل القياس. **مش حكم كارت**، و**مش حكم على إصلاح الأداة**: خلايا الفرع نفسه (`1422` 4/4 و`direct_attack 396` 3/3) أخضر.

**مين بيكتبها:** **فرع spells-2** (اتسلّمت له). مش بتكتب هنا.

**أخضر في نفس الملفات وثابت:** `1160` Premature Burial، `1159` Shallow Grave، `1221` Card Destruction، `2571` Enemy Controller.

**أحمر غير مصنّف في `sp2_b6` (محتاج جولة كاملة تحت الهارنس ده):** 1319 Dimensionhole، 1451 Offerings to the Doomed، 1549 Miracle Dig، 1902 Scapegoat، 1230 Nightmare's Steelcage.


### 11.41 حقيقة أداة: `hand_activate` على Normal Spell **بيقلبها مستورة** ومابيفتحش نافذة

`{"op":"hand_activate"}` على **Normal Spell** بيطبع `mask=0x10 set=true` وب**يستّر** الكارت في الزون بدل ما يفعّله — يعني مافيش نافذة بتفتح والخلية **مابتقيسش حاجة**، ولو الـexpect بتاعها حاجة تانية (حالة بورد، أو قيمة موجودة قبل الفعل) بتطلع **GREEN كذّاب**. الـGREEN الكذّاب أسوأ من الأحمر الكذّاب.

**الشكل الشغّال:** الكارت **متستّر أصلًا** في الزون + `{"op":"activate","z":<zone>}`، والضغطة بتتغذّى لكل الخطوة (19ad00d6).

**دليل 1004 Remove Trap:** فرع الـinstrument، tip **d64ce3b2**، خلية `lane_hi_remove_trap_1004.json`: `executed=1 judged_passed=1`، وبعد الضغطة `p1 z5` فاضي و**328 في المقبرة**. يعني **نافذة الفخ حقيقية**، وحكم «نافذة msg-107 مابتاخدش فخ مكشوف» **مسحوب**.

**1004 Remove Trap = MEASURED WORKS** — على خلية فرع الـinstrument، وكنترول فرع spells-1 لما يضيفه.

**تدقيق على الخلايا اللي عدّت مني (50 خلية فيها `hand_activate` في اللوجات):** 46 منهم `mask=0x18` (فعّلوا فعلًا)، و**4 بس** بـ`mask=0x10` — كلهم **فخاخ** (1323 Gravity Bind ×2، 348 Spellbinding Circle، 328 Dragon Capture Jar) في `run_t1.log`، وكلهم **RED أو غير محسوم**، مش GREEN. **فمافيش GREEN كذّاب في اللي قاس عندي.** الـ144 ملف في الشجرة اللي بيستعملوا `hand_activate` محتاجين جولة كاملة بالشكل الجديد — **معلّقة** (الرنات موقوفة، وبعدها مجموعة designate بس).

**لقطة الحالة بعد كل ده:** `release/next` tip = الكوميت ده، الهارنس **`b27460d6`** (فرع الـinstrument حرفيًا).


### 11.42 سجل الـpins: كل حكم في NOTES لازم يبقى جنبه md5 الهارنس، وأي حكم على pin أقدم = **PROVISIONAL**

**الـpin الحالي:** `b27460d6` (فرع الـinstrument حرفيًا، 19ad00d6). اللي قبله الليلة: `4e9a0224`، `ffdbf3bf`، `fd54452f`، وقبلهم سلسلة 3f29005b → a80dfc29 → 6ad4048f → b1c3375c → fc1bac94. **تغييرات الـpump بتلمس مسارات الخلايا**، فأي حكم على pin أقدم **PROVISIONAL** — **الأخضر كمان مش بس الأحمر** — ومش بيتعامل ككارت مقفول، ومش بيدخل الـchangelog قبل إعادة الرن على الـpin الحالي.

**حالة الأحكام الليلة (كل واحد بـpin):**
- **على `b27460d6` (الحالي، مؤكد):** `sp2_b19` 1160 GREEN / 1550 RED، `sp2_b20` و`sp2_b21` 1550 RED، `sp2_b6` 1159 GREEN، 1221 GREEN، 2571 GREEN، وRED: 1319، 1451، 1549، 1902، 1213، 1230.
- **على `4e9a0224` → PROVISIONAL:** `coffin_seller_2860` 3/3 GREEN، `lane_hi_maxatk_2700` + كنتروله GREEN، `lane_bucket2_i` 2965 GREEN ×2، `lane_bucket2_h` 2939 GREEN ×4، `lane_bucket2_j` 2841 GREEN ×2، `ab2769 AB1` GREEN، `lane_hi_sendgy_2769` 3/3 GREEN. **دول بيتعادوا على `b27460d6` في الويك الجاي** (2860 و2769 أهمهم، لأنهم أساس سطر الـchangelog).
- **على `ffdbf3bf` و`fd54452f` → PROVISIONAL:** كل الباس اللي قبلهم (برونهيلد، بيفروست/ووتان، تسفايته/إردا، 2516، 3275، العملة 2877/3610/2645، deadlane 1350/1518/373، hero_lane3545_atk، 3211/2646، fz 2680، sp2_field، pick_3078/3159/3158، lane3_3254، lane2_r4/r5، 2919، 2731، 2779، lane_hi_direct_attack_396 + counter_2752 + mirrorforce_1056). **كلهم PROVISIONAL لحد إعادة الرن** — ومكتوب كده هنا بدل ما يتقالوا كأحكام نهائية.
- **استثناء:** الأحكام اللي مصدرها خلية الفرع نفسه ومقاسة على pin الفرع (`1422` 4/4، `direct_attack 396` 3/3، `lane_hi_remove_trap_1004`) تتحسب على pin الفرع وتتسمى كده.

**تضييق تدقيق الـfalse-green:** `mask=0x10 set=true` **مش** علامة عطل على الفخاخ — فخ بيتفعّل من الـS/T zone بـ`act.loc st` وctx بيطبع نفس الشكل وبيحل فعلًا (traps-1 وtraps-2 أكدوا ده بالـafter-state). العلامة المكسورة **بس** على **Normal Spell** في `hand_activate`: بتيستّر ومابتفتحش نافذة. فالتدقيق محصور في خلايا الـNormal Spell بس.

**2832 Ordeal of a Traveler:** متصلح ومقاس — الدليل `lane2_r16.json`، والتناقض في doc فرع traps-2 (كان موصوف «غير مقاس/ميت» في تلات مواضع وجدوله بيقول WORKS) اتصحح في `eb8aec85`.


### 11.43 **`b27460d6` مش الـpin الكانوني** — ناقصه الـdesignate feed اللي بيمشي لحد ما النافذة تقفل

فرع spells-1 خد **نفس شكل** فرع الـinstrument على `b27460d6` وطلع: النافذة بتفتح، والضغطة بتروح للكارت الصح (`id=328`, `flags 0x02`)، وبعدين **`fed 30 frame(s) ... window never showed as an open dialog record`** و**`PROMPT LEFT OPEN`** والفخ بيفضل على البورد. الفرع الأخضر بتاعه (`lane_hi_remove_trap_1004`) اشتغل على **`d64ce3b2`** اللي أحدث.

**يعني:** نقص الـfeed في **نفس المسار** اللي نوافذ الفخ والسحر بتستخدمه. فأي أخضر على `b27460d6` ممكن يكون خلية ماجاوبتش أصلًا.

**القاعدة لحد ما فرع الـinstrument يبعت الكوميت اللي شايل الـwhole-step feed وmd5 بتاعه:** **كل حكم PROVISIONAL**، و**مافيش حاجة مقاسة على `b27460d6` تدخل الـchangelog** — 2769/2860 كمان، رغم إنهم مقاسين على `4e9a0224` و`ffdbf3bf` (أقدم، فبرضه PROVISIONAL).

**حقيقة أداة جديدة (لأي حد بيكتب خلية):** الهارنس بقى **يرفض** الخلية إلا لو `act.card` معلن **في الـhand** — `PF16: the card is not declared in hand` — حتى لو الخطوة بتفعّل الكارت من زون. فالخلية لازم **تعلن الكارت في الـhand وكمان تحطه مستور في الزون**، مش واحدة من الاتنين.


### 11.44 تصحيح 11.43 — **الـpin كان سليم، والغلط كان في سطر طباعة** (والـpin الكانوني بقى `d7ecdff7`)

**11.43 غلط ولازم يتشال زي ما هو مكتوب.** الحقيقة اللي فرع الـinstrument أكدها:
- الـ**whole-step feed نزل في `19ad00d6` نفسه**، وهارنسه **`b27460d6`** — **بايت-بايت نفس `d64ce3b2`** اللي اتقاس عليه 1004 أخضر. **ماكانش ناقص حاجة في الـpin.**
- سطر **«fed 30 frame(s)»** كان **باج في طباعة دليل الأداة**: كان بيطبع الافتراضي المضبوط بدل عدد الفريمات اللي اتغذّت فعلًا، فخطوة 200 فريم كانت بتطبع 30. **اتصلح في `493a61eb`**.
- **الـpin الكانوني الجديد: `d7ecdff75a8894b5f5c1d4e9bbea2358`**، **16095 سطر**. الفرق الوحيد عن `b27460d6`: الطباعة دي + إحالة مفتاح `designate_frames` القديم للتقاعد (خلية لسه شايلاه بقت **مرفوضة** كـ`UNKNOWN STEP KEY`).

**اللي بيتغير في القواعد:**
- **أخضر على `b27460d6` = نفس الأخضر** ويطلع من PROVISIONAL، بشرط إن الـmd5 يفضل مكتوب جنبه. **سطر «مافيش حاجة على `b27460d6` تدخل الـchangelog» مسحوب.**
- **قاعدة PROVISIONAL لسه شغالة لكل حكم على `4e9a0224` وأقدم** — والأخضر زي الأحمر.
- **2769 و2860 لسه محتاجين إعادة رن**، لسببهم الأصلي (مقاسين على `4e9a0224`/`ffdbf3bf` الأقدم)، مش لسبب الـfeed.

**اللي لسه مفتوح فعلًا:** ليه خلية spells-1 بتخلص بـ`PROMPT LEFT OPEN` والضغطة بتروح للكارت الصح (`id=328`, `flags 0x02`). **ده مش عدد الفريمات.** الـstep JSON واللوج اتبعتوا لفرع الـinstrument للمقارنة، و**1004 يفضل UNMEASURED** — لا WORKS ولا FAILS — لحد ما تتحل.


### 11.45 سحب أحمرات sp2_b6 + **نقص واحد في الأداة** مش أربع أحكام كروت

**أحمرات مسحوبة (كانت خلايا مابتقيسش حاجة، مش عيوب كروت):** `sp2_b6` 1319 و1451 و1549 و1902 — التسع خلايا في b6 مبنية على `hand_activate`. الحالة بعد التصحيح:
- **1319 Dimensionhole** و**1451 Offerings to the Doomed**: اتعادوا **أخضر** على شكل «مستور + activate» في `sp2_b16`/`sp2_b17`.
- **1549 Miracle Dig**: **أخضر** في `sp2_b46` — بيرجّع 3 من 5 والمقبرة 4 لأن **السحر نفسه بيروح المقبرة**، فتوقع b6 (grave 3) كان **غلط من عندنا**.
- **1902 Scapegoat**: **أخضر** في `sp2_b46` — توكنز الخرفان على الهارنس ده **1922** مش 1921 اللي b6 كان متوقعها. **غلط من عندنا كمان.**
الاتنين مسجّلين كأخطاء في الخلية، مش عيوب كارت.

**النقص الحقيقي (شاهدين مستقلين، كروت وملفات مختلفة):** نافذة الـdesignate **بتفتح وتقفل في نفس الفريم** من ناحية الأداة، وبعدها تفضل نافذة **جديدة مفتوحة محدش بيجاوبها** — الضغط على الملعب، والـanswers المعلنة، والـpicks المعلنة، و**answer tail 400 فريم** كلهم مابيوصلوهاش. الحالات: **1004** (msg 129)، **1550** (msg 101)، **1213** (msg 148)، و**1421** وراهم. يعني **نقص أداة واحد، مش أربع أحكام كروت**.

**القرار:** الأربعة **UNMEASURED** لحد ما فرع الـinstrument يقفل النقص. مافيش حكم كارت منهم، ومافيش سطر changelog.

**عن الـpin:** `493a61eb` **مدموج ومدفوع فعلًا** على `release/next` من ناحيتي (`081adb96`)، وtip دلوقتي `f54ae3c9` بهارنس **`d7ecdff7`**. اللي بيسحب لازم يجيب `lane/harness-instrument-2026-12-09` (أو `release/next`)، مش الـsha لوحده.


### 11.46 صفوف traps-2 الجديدة — **كلها PROVISIONAL** (الفرع على `3f29005b`)

**12 صف** من `lane/traps-2-2026-12-09` tip **1e75118b**، الباتش محفوظ عند main في `/downloads/lane2_r21_r27-6e11d0d1.patch`. كل صف **أخضر بكنترول رجع أحمر فعلًا** — ده المعيار.

**WORKS:** 2715 Disappear، 2734 Bad Reaction to Simochi (الـ500 كسب بتبقى 500 ضرر: 7500 مقابل كنترول 8500)، 2787 Blast with Chain، 2792 Dark Coffin، 2798 Trap of Board Eraser، 2869 Non Aggression Area، 3007 Altar for Tribute، 3012 Really Eternal Rest، 3015 Ojama Trio، 3024 Interdimensional Matter Transporter.

**UNMEASURED بأسباب في الـfixture (مش أحكام كروت):** 2952 Physical Double محتاج دور الخصم والهارنس مابيحرّكش البايت ده لسه؛ 2985 The Spell Absorbing Life محتاج وحش مستور وإدخال `c=1` في الملعب بينزل مكشوف في وضع yugi؛ 2856 Pharaoh's Treasure نفس حد الوجه-المستور.

**حساب الفرع:** 41 WORKS، 68 UNMEASURED، **0 FAILS**، ومفيش صف NO HANDLER في 2631..3914.

**الـpin:** كل أرقام الفرع على **`3f29005b`** → **PROVISIONAL**، وداخلة طابور إعادة الرن على **`d7ecdff7`** مع أي حاجة تانية على pin قديم. **الـchangelog مايتّكيش عليها لحد ساعتها.**


### 11.47 **السبب الجذري لنوافذ designate: النافذة بتتحل بـACCEPT مش بالضغط** — الـpin بقى `a1f54102`

**السبب (مقاس على نفس البورد بتلات پروب):** خلية فرع الـinstrument الخضرا كانت شايلة `dlg_ans: 1` وخلايا اللينات الحمرا مش شايلاه.
- designate + `dlg_ans 1` → **أخضر**.
- designate لوحده → **أحمر**، والمؤشر واقف على الكارت الصح 320 فريم، و**PROMPT LEFT OPEN**.
- designate + `answers [0]` → **نفس الأحمر**، والـtail ماسك الإجابة 120 فريم من غير ما يستهلكها.

و**نفس النافذة** هي المفتوحة طول الوقت — **مش double open ومش race**: `_designate_window_open` فضلت بترجع true، وده كمان سبب إن سطر التايم-أوت كان بيقول «never showed as an open dialog record» بعد ما طبعت النافذة نفسها. الرسالة اتصلحت كمان. **وتقرير الفرع القديم إن «الضغطة بتاخد الفخ» مسحوب منه على السجل.**

**الإصلاح `b0549ad8`، الهارنس `a1f54102f233f6b4d15e5a8de7a6e937`:** الـfeed بقى **يبعت الـaccept نفسه** بعد ما المؤشر يفضل على الهدف فريمين. مفتاح جديد **`designate_accept`** على مستوى الـstep أو الـact، افتراضي **1**، و**-1** بيعطّله. مدموج في `4daa7b64` والهارنس هو ملف الفرع بالحرف.

**لأنه بيغيّر سلوك** (مش طباعة زي اللي قبله): **أي حكم بيعتمد على نافذة designate رجع PROVISIONAL** لحد إعادة الرن.

**1004 و1550 و1213 و1421 = نقص أداة واحد**، اتصلح في `b0549ad8`. **ومافيش رن واحد منهم على `a1f54102` لسه** — واللي عندي مش دليل على الإصلاح:

| الكارت | آخر رن عندي | على أي pin | `DESIGNATE accept ... sent` في اللوج؟ | `dlg_ans`/`designate_accept` في الخلية؟ | الحالة |
|---|---|---|---|---|---|
| 1550 | `sp2_b19`/`b20`/`b21` RED | **`b27460d6`** (قبل `b0549ad8`) | **لأ** | لأ | **PENDING** — مش دليل على الإصلاح |
| 1213 | `sp2_b22`/`sp2_b6` RED | **`b27460d6`** (قبل `b0549ad8`) | **لأ** | لأ | **PENDING** |
| 1004 | **مارنّتش** | — | — | — | **PENDING** |
| 1421 | **مارنّتش** | — | — | — | **PENDING** |

**يعني:** الجملة اللي كانت هنا («اتادوا رن وطلعوا زي ما هم») **غلط ومتسحوبة**. الرنات اللي عندي حصلت **قبل** الإصلاح ومن غير مفتاح الـaccept، فمابتحكمش على الإصلاح لا بنجاح ولا بفشل. **الأربعة UNMEASURED لحد ما فرع spells-1 (`s1_n_p.json`) وspells-2 (`1550`/`1213`) يبعتوا سطور `DESIGNATE` حرفيًا على `a1f54102`**، وساعتها يتحدّث الجدول ده من كلامهم مش من رناتي القديمة.

### 11.48 traps-2 r28-r29 (`5afe0274`، باتش `/downloads/lane2_r28_r29-270a19d3.patch`)

- **2745 Dragon's Rage WORKS** بكنترول أحمر، و**2796 D. Tribe WORKS** بكنترول أحمر. حساب الفرع: **43 WORKS / 66 UNMEASURED / 0 FAILS**.
- **2745 فرعه `return true` ومابيعملش حاجة** — الـpiercing بيتقرا في `custom_card_effects.gd:1721` من `has_faceup_id(duel, p, 2745)`. فكارت شكله فاضي في ملف الفخاخ وهو مش فاضي — يتذكر قبل أي حكم «مفيش handler».
- **2718 Last Turn → UNMEASURED** بنفس حد بايت الدور بتاع 2952.

**نواقص أداة متسجلة في الطابور:** 2780 و2797 و2799 كلهم `chain_negate` ومحتاجين نافذة chain الهارنس مابيحرّكهاش لسه (فرع traps-2 هيسميهم UNMEASURED بالسبب ده بدل التخمين). وقبلهم: مفتاح `turn_no` مابيحرّكش `0xa133f2 & 1`؛ إدخال ملعب بـ`c=1` بينزل مكشوف في وضع yugi؛ Equip Spell عادي (300) بيرفض كل زونات السحر/الفخ في fixtures الإيكويب تستعمل equip-via-trap زي 3077؛ بوابات الـstandby محتاجة `"phase": 1`؛ وتوكنز Ojama Trio هي **1924** مش 1920.


### 11.49 **1004 WORKS على `a1f54102`** + الپروب بتاعي على 1550/1213 (شاهد تاني)

**1004 Remove Trap = MEASURED WORKS** — خلية spells-1 زي ما هي، على `release/next` `ac4162d9` بهارنس **`a1f54102`**: **GREEN بـ2 assertions**، والسطور: `DESIGNATE accept 1 sent to the open window msg=129 with the cursor on p1 loc5 i0` ثم `DESIGNATE consumed -> p1 zone 0: the window closed after the click`. الحالة بعدها: `p0 field {0:"40@1400"} gy=[1004]`، `p1 field {0:"5@1300"} gy=[328]` — الفخ اتدمّر، الوحشان عايشين. والكنترول في نفس الملف (من غير خطوة الـdesignate) بيطلع **CONTROL OK** بفشل مقصود. **تحفّظ مسجّل مش مدفون:** الخلية لسه بتطبع `AUTO-ANSWERED PROMPT ... msg 129 literal ''` لأن الـaccept جاي من الـfeed مش من إجابة معلنة في الخلية؛ اللي عايز القراءة الصارمة يعلن الـaccept بنفسه.

**نفس الدفعة `281734c4`:** **968** Graceful Charity WORKS (المقبرة 3 صح: ترميتين + السحر نفسه؛ كنترول بيتوقع 2 بيفشل زي ما لازم)، **1067** Final Destiny WORKS، **1071** Delinquent Duo **WORKS على التكلفة بس** — الـ1000 LP مثبتة، ونص هجوم اليد ماجراش. حساب الفرع: **89/136 WORKS، 2 FAILS، 45 UNMEASURED** بأسباب مسمّاة.

**الپروب بتاعي `probe_designate_accept_1550_1213.json` على `a1f54102` (4 خلايا):**
- **1550**: سطر `DESIGNATE accept 1 sent to the open window msg=101 with the cursor on p0 loc0 i0` ظهر، والنافذة قفلت (`DESIGNATE consumed`), وبعد الفعل `ST_EQ eq0=0 link0=500 atk0=1400 base0=1400 gy_n=1` — يعني **الـequip link موجود (500) والـATK لسه 1400** والكارت في المقبرة. `!! expected p0.atk.0 == 1900.0, got 1400` → **RED**.
- **1213**: سطرين accept (`msg=148` على `p1 loc0 i0` card 81، و`msg=149` على `p0 loc0 i0` card 40)، والنافذتين قفلوا، وبعدها `81` لسه حي → **RED**.
- **كنترولا `-1`**: النافذة **بتفضل مفتوحة** (`UNMEASURED: the engine asked and nobody answered`)، وده بالضبط اللي بيثبت إن **الـaccept هو اللي بيحل النافذة**.
- **الحكم:** الـaccept بيشتغل ميكانيكيًا، والتأثير **مابيحصلش** — فده **إرسال لفرع الـinstrument** عن النافذتين دول **وقيمة الزرار اللي المشهد بيبعتها**، **مش حكم كارت** على 1550 ولا 1213.

### 11.50 traps-2 r30-r33 (`7a9bada2`، باتش `/downloads/lane2_r30_r33-e1979a28.patch`) + تصنيف الفجوة مرة واحدة

- **WORKS بكنترول أحمر:** **2852** Nightmare Wheel (بيرتبط بوحش الخصم، `p1.zflag.0.cannot_attack true`؛ كنترول بدون وحش خصم = غير قابل للتفعيل)، **2858** Trap Dustshoot (الوحش يطلع من يد الخصم وديكه يزيده)، **2917** Hidden Spellbook (سحريتين يطلعوا من المقبرة والديك +2).
- **2887** Rope of Life → **UNMEASURED**: بيتفرّع على `ev "destroyed"` بـ`owner_p` و`destroyed_id` والـctx اللي الخلية بتعلنه مابيوصلش للفرع ده.
- **تصنيف الفجوة مرة واحدة (مش كارت كارت):** **2887 + 2780 + 2797 + 2799 + 2932 + 2944 + 2971 = 7 كروت ورا فجوة واحدة** — synthesis للأحداث الهارنس مابيعملهاش (chain_negate و destroyed). تتقرا كده ومحدش يعيد يشتقها لكل كارت.
- **ميكانيكا خلايا بتحمّر كارت شغّال:** `c:1` بيستّر كارت سحر/فخ، و`c:0` على فخ ممكن يبعته المقبرة على طول في الـsetup تحت `FIELD ENTRY LOST AT SETUP`؛ وتفعيل بيفتح Yes/No محتاج `answers [1]` — **2852** رجع true والمحرك جاوب **No** افتراضيًا على `msg 196` فالكارت بان مكسور.
- **الـpin:** الفرع كله (مش دفعاته الأولى بس) على pin قديم → **داخل طابور إعادة الرن على `d7ecdff7` أو أحدث**. الحساب: **46 WORKS / 63 UNMEASURED / 0 FAILS**.


### 11.51 تصحيح: **1550 هو Dragonic Attack مش Premature Burial** — وقاعدة أسماء الكروت

**قاعدة جديدة للـledger:** اسم الكارت في أي صف **بييجي من سطر `cards: ["..."]` اللي الهارنس بيطبعه في نفس الرن اللي قاس الصف** — **مش** من افتراض عندنا ولا من id مجاور. **1160 هو Premature Burial؛ 1550 هو Dragonic Attack.** صفوف اتكتبت على اسم مفترض، وده لازم يتصلح في أي جدول فيه 1550.

**نتيجة الپروب بتاعي على 1550 تتفسر بكده:** Dragonic Attack بيدّي +500 لـ**وحش Warrior-Type** بس. الحالة اللي طلعت (`eq0=0 link0=500 atk0=1400 base0=1400`) هي **بالظبط** اللي المفروض تطلع على هدف **مش Warrior** — فالخلية كانت بتستهدف هدف غير مؤهل، ومفيش عيب كارت هنا.

**ومفيش «read path artifact»:** `ST_EQ atk0` **إعادة حساب حيّة**، و`eff_atk` بينادي `f546470(p,z,out)` عند `custom_duel_ops.gd:1136`، وخلية الفرع `1422` بتقرا `eq0=1 link0=500 atk0=1100 base0=800` في سطر واحد. فالـequip اللي بيكتب link من غير ما يحرّك الـATK إما **مسألة أهلية** أو **عيب حقيقي** — **عمره ما يكون cache**. و«كل خلايا equip-ATK غير موثّقة» **مسحوبة**.

**1213 منفصل ومفتوح** على سؤال التدمير المؤجّل (deferred destroy): **UNMEASURED**، و**مايتجمّعش مع 1550** في صف واحد — التفسيرين مختلفين.

**حقائق أداة اتصلحت في نفس الليلة:** الفخ المتحوّل لوجه-مستور هو **`c: 11`** (و`c: 1` = دفاع مكشوف بالتصميم، متأكد بـ`FIELD CHECK up=false`)؛ وبوابات الدور بتتحرك بـ**op `next_turn`** (`{"op":"next_turn","n":1}` بيقلب `0xa133f2 & 1` ويبعت أمر `0x01`) مش بمفتاح `turn_no`؛ وخلية designate **مايصحش** تعلن `dlg_ans` بعد ما الـfeed بقى يبعت الـaccept بنفسه، وإلا سطر الحكم بتاعها يطلع `AUTO-ANSWERED PROMPT`.


### 11.52 صفوف spells-1 على `a1f54102` + قواعد قراءة جديدة

**الصفوف (`a092b861`، كلها على `a1f54102`):** **1009** De-Spell **WORKS** (بيـdesignate 305 في الصف الخلفي، accept على **msg 107**، 305 في مقبرة P1 و1009 في مقبرة P0، مع كنترول بيصوّب على هدف قانوني تاني فبيفشل لأن **التأثير ماحصلش**)، **1023** Tribute to The Doomed WORKS، **1059** Share the Pain WORKS (محتاج designate على التضحية؛ `hand_activate` لوحده بيسيب التضحية غير مختارة فالتأثير كله مابيعملش حاجة)، **1070** Confiscation **UNMEASURED على التكلفة بس** (الـ1000 LP مدفوعة بالظبط، ونص «خُد كارت» مابيفتحش نافذة — نفس عيلة 1071، **ولا واحد فيهم FAILS**). حساب الفرع: **92/136 WORKS، 2 FAILS، 42 UNMEASURED** بأسباب مسمّاة.

**قاعدة قراءة (نفس عيلة zflag-bool مقابل pflag-1):** **`grave.has:ID` بيرجع `true` مش `1`** — توقع رقمي عليه بيعمل **أحمر كذّاب**، وده بالظبط اللي عمل 1009 أحمر أول مرة. و**`pP.atkpos.Z` بوليان** زي `zflag`، مش 1 زي `pflag`.

**نمط الكنترول المعياري (من 1009، والمطلوب في كل حاجة):** الكنترول **بيصوّب الـdesignate على هدف قانوني مختلف** وبيفشل **لأن التأثير ماحصلش** — مش لأنه ساب النافذة مفتوحة. الكنترول اللي بيشيل الـdesignate بس **بيثبت إن الخلية تقدر تفشل** وخلاص.

**إصلاح الـaccept بقى له شهود على تلات نوافذ: 129 و107 و148.**


### 11.53 إصلاح 2985 **وصل كـpatch** (الفرع مش مرفوع) — FIXED, PROVISIONAL

كوميتات traps-2 (`621087ba` الإصلاح، `559b0bb1` الخلايا، `3138808d` الـdoc) **مش موجودة في الريموت**: `origin/lane/traps-2-2026-12-09` لسه على **`f9ee57ad`**، و`git cat-file -e 621087ba` بيرجع Not a valid object. فالدمج مستحيل، والإصلاح دخل **من الباتش** اللي main بعته (`/downloads/lane2_r34_r36_plus_fix-8a2515f7.patch`) بـ`git apply --include='*custom_effects_traps.gd'` في كوميت **`3d45a5b4`** — **الكود بس**، وخلايا الفرع **بره الشجرة** لحد إعادة رنها.

**الإصلاح:** 2985 The Spell Absorbing Life كان بيعدّ `is_effect_monster` على كل زون مشغولة بدل **الوحوش اللي الكارت قلّبها**، فوحش عادي مقلوب كان بيشفي 0. بقى: كل زون فيه وحش **مقلوب** بيتقلّب وبيتعدّ، والباقي مابيتعدّش.

**الحالة: FIXED, PROVISIONAL** — الفرع قاسه **8000 أحمر قبل / 8400 أخضر بعد** مع كنترول «مفيش وحش مستور» غير قابل للتفعيل وأحمر في الحالتين، بس **على pin الفرع**. لسه محتاج إعادة قياس على `a1f54102` قبل أي سطر changelog.

### 11.54 صفوف spells-2 (على `a1f54102`)

- **1213 Mystic Box = WORKS** (اتشال من قايمة النقص): accept‑ين — `msg 148` على 81 عند p1 ثم `msg 149` على 40 عند p0 — و**81 اتدمّر في مقبرة p1** و40 على ملعب p1 بـ1400. الأحمرات القديمة كانت **الـaccept الغايب** وخلاص.
- **1550 Dragonic Attack = مرشّح عيب كارت** (مش خطأ توقع): مع هدف **Warrior** (40 Celtic Guardian مكشوف z0) الـaccept بيوصل والنافذة بتقفل، والكارت بيروح المقبرة **من غير link** والـATK ثابت 1400 — يعني حل الـequip بيوقف بعد اختيار الهدف. خلايا b43/b44 القديمة كانت بتصوّب على 34 Dark Magician (**Spellcaster**) وده كان غلطها، وخلايا b41 بتاعة answer-tail بقت **لاغية** لأن الـaccept بيقفل النافذة.
  - **تعارض مفتوح:** پروبي أنا (نفس الكارت 40، نفس الـpin) طبع `ST_EQ eq0=0 link0=500 atk0=1400 base0=1400 gy_n=1` — يعني **link موجود**. الفرع بيقول **مفيش link**. الاتنين على `a1f54102`، فالفارق في الخلية (شكل الـdesignate/الـsteps) مش في الأداة. **مفيش حكم كارت لحد ما يتفسر الفارق.**
- **2530** Contract with Exodia **GREEN** — الـhandler عايز الخمس قطع في المقبرة **و2573 Exodia Necross في اليد**، مش الخمسة في اليد زي نص الباك؛ 2573 بيتستدعى استدعاء خاص بـ1800.
- **2659** The True Name **GREEN** على مسار عدم التطابق (نافذة الإعلان أخذها المحرك)، **2599** Magical Mallet **GREEN** بخمس مطالبات لكل كارت أخذها المحرك.
- **1230** Nightmare's Steelcage **UNMEASURED** — مفيش act بيفعّل كارت **وبيشغّل أدوار حقيقية**؛ نفس فجوة **1548**، وعند فرع الـinstrument.
- **1258** placeholder بلا اسم وبلا نص، وتفعيله مابيغيّرش حاجة ولا بيطلع من اليد → **NO HANDLER placeholder**، ومحتاج تعليم slot الباك.


### 11.55 اعتبارات عن سلسلة patches بتاعة traps-2 (17 كوميت) وصفوفها الأخيرة

**ليه الإصلاح وصل كـpatch مش كوميت:** الساندبوكس بتاع فرع traps-2 **ماعندهوش credentials** للريموت — `git push` بيرد `could not read Username for 'https://github.com': No such device or address` — فكوميتاته **عمرها مادخلتش الريموت**، والنسخة الوحيدة عند main في الباتشات. **وكمان الـclone بتاعه مافيهوش `f9ee57ad` أصلًا**، فقاعدته **أقدم** من tip الريموت: **مايتعملوش merge لـref مش موجود عنده، ومايتفترضش إن tip الريموت هو الأب.**

**درس للطابور الصباحي (مهم لأي lane):** **أول حاجة أي فرع يعملها على أي branch هي push يثبت إنه قادر**، ويبعت patch كنسخة احتياطية. فرع بيشتغل ساعتين وبعدين يكتشف إنه مايقدرش يدفع = شغل كله على جهاز واحد.

**تطبيق السلسلة (`/downloads/lane2_all-1e8c83eb.patch`، 17 كوميت d866375e..563478c8):** جرّبت `git am -3` على branch مؤقت — **وقعت تعارضات من أول كوميت** (الـdoc: both-added) لأن قاعدة الفرع أقدم من الشجرة الحالية. **اتلغى الـam والـbranch المؤقت اتمسح**، و`release/next` رجع نضيف على `a3de7685`. **الكود (2985) هو اللي دخل بس** من الباتش الأول في `3d45a5b4`، وخلايا الفرع **بره الشجرة** لحد إعادة رنها زي القاعدة.

**صفوف جديدة من آخر كوميتاته (كلها PROVISIONAL على `3f29005b`):**
- **2952** Physical Double **WORKS** — بخطوة **`next_turn` كأول خطوة في act من نوع st_native** قبل خطوة التفعيل؛ اللوج بيوري `ST_NATIVE turn -> 1 turn_player=1`.
- **2718** Last Turn **WORKS** بنفس الشكل — بيسيب وحش واحد، بيمسح الملعبين ويفرّغ اليدين.
  - **تحفّظ مسجّل ومش منسي:** ادعاء `p0.grave.count == 1` كان **غلط** لأن اليدين راحوا المقبرة والعدّ طلع 8. فالصف **مقاس على الملعب والـLP بس**، وحكم الـEnd Phase **مش مشغّل**.
- **حساب الفرع عند HEAD المحلي:** **52 WORKS / 57 UNMEASURED / 0 FAILS** في 2631..3914، على **`3f29005b`** → **الفرع كله محتاج إعادة رن على الـpin الحالي**.


### 11.56 حسم 1550: **الرنّين اتفقوا** — link بيتكتب وeq0 بيفضل 0

شغّلت خلية spells-2 نفسها (`sp2_b51.json` cell 1، الكارت **متستّر c:11 في z5** والتفعيل في نفس الدور) على `a1f54102`، والنتيجة **نفس پروبي**:

| الرن | الشكل | السطور |
|---|---|---|
| خلية spells-2 (`sp2_b51` cell 1) | الكارت متستّر في z5، `activate` + `designate [{p:0,z:0}]` | `DESIGNATE accept 1 sent ... msg=101`، `DESIGNATE consumed -> p0 zone 0`، ثم **`ST_EQ eq0=0 link0=500 atk0=1400 base0=1400 gy_n=1`** → `expected 1900, got 1400` **RED** |
| پروبي (`probe_designate_accept_1550_1213`) | من اليد → `set` → `next_turn` → `activate` | نفس السطور بالحرف: **`eq0=0 link0=500 atk0=1400 base0=1400 gy_n=1`** |

**الحكم:** **مرشّح عيب كارت** على `a1f54102` بشاهدين مستقلين، والشكل الدقيق: **الـlink بيتكتب (500) وحالة الـequip مابتتسجلش (`eq0=0`) والـATK بيفضل 1400**، والكارت بيروح المقبرة. **مش** «الحل بيوقف بعد اختيار الهدف» ولا «مفيش link» — الاتنين اتقالوا واتصححوا بالرن. الصف مكتوب **بالحالة قبل/بعد** مش بحكم «شغال».

**سؤال مفتوح لفرع الـinstrument:** هل `eq0=0` مع `link0=500` عيب في **تسجيل حالة الـequip** في كود مشترك (وقتها بيلمس كل الإيكويبات) ولا خاص بـ1550؟ لحد الإجابة الصف **مرشّح** ومش في الـchangelog.

**نفس الرن أثبت كمان:** **1213 Mystic Box GREEN** في خلية spells-2 (تأكيد تاني)، **2530 GREEN** (2573 على الملعب 1800)، **2659 GREEN**. وخلية `sp2_b51` **اتشالت من الشجرة** بعد الرن (كانت نسخة مؤقتة) — خلايا الفرع تفضل بره لحد إعادة رنها.

### 11.57 traps-2 خلص الليلة — الحالة النهائية والطابور

- **مفيش حاجة غير كوميتة ولا شغل في الهوا**، وميزانية الرن خلصت. السجل: `lane2_all.patch` (**18 كوميت** d866375e..65087bdc) + باتش أخير `/downloads/lane2_r38-bbf6ec77.patch` فيه صف **3067** بس.
- **الحالة:** **52 WORKS / 57 UNMEASURED / 0 FAILS** في 2631..3914، **كلها على `3f29005b`**.
- **3067** Ray of Hope **UNMEASURED بسبب مسمّى مش حكم كارت**: نسختين من 34 في المقبرة بتخلّي `can_activate` false رغم إن عدّ المقبرة بيقرا 2، ونفس الحكاية مع نسختين من 81 — يعني **attribute 1 في `_count_gy_attr` مش اللي الكروت دي شايلاه في الباك**. مطلوب من فرع الـinstrument **قراءة `monster_attr` مقاسة بشاهد لكل attribute**.
- **ترتيب إعادة الرن بكره:** **traps-2 الأول** (52 أخضر، أكبر بلوك لسه ماتقاسش على الـpin الحالي)، بعده الباقي.
- **لو السلسلة عايزينها كسجل:** محتاجة حد عنده credentials يـpush الفرع، **مش إعادة حل 18 كوميت** تعارض بعد تعارض.


### 11.58 الـpin بقى `5451e4a6` — **الـaccept بقى بيتحرك على الحالة مش على ليستة ids**

**`4b699c53` (مدموج في `6c4b04e1`، هارنس `5451e4a61073d1db9cb9d790d82feff5`):** طول ما فيه pick معلّق، **أي حوار مفتوح هو النافذة** وبياخد الـaccept، ولو الـid بره الليستة المعروفة بيطبع سطر بيسمّي نفسه: `!! DESIGNATE window msg=235 is NOT in DESIGNATE_MSGS ... the feed answers it anyway, and this line is the one to add it from`.

**النمط اللي يتكتب ويتعمّم (وده أهم من الإصلاح نفسه):** **اتحرّك على الحالة، مش على قايمة الـids اللي صادفناها.** الإصلاح اللي بيشتغل على الحالات اللي شفناها بس هو إصلاح **بيسكت** على الحالة اللي ماشفناهاش (زي باج طباعة الـ30 فريم، وزي ليستة نوافذ 1421 `msg 235` اللي كانت بتخلّي المحرك يجاوب). وأي حد بره الليستة لازم **يصرخ بالـid** بدل ما يحمّر من غير سبب.

**لأنه بيغيّر سلوك تاني:** **كل حكم designate اتقاس على `a1f54102` رجع PROVISIONAL** لحد إعادة الرن على `5451e4a6`.

### 11.59 `monster_attr` مقاس — **الـattribute في الـfixture بيتقاس، مايتفترضش**

قياس بexpect متعمّد 99 عشان القيم تطبع: **34 Dark Magician → 2**، **81 → 2**، **40 Celtic Guardian → 5**، **5 Feral Imp → 2**. يعني **2 = dark** و**5 = earth** على الدليل ده، و**34 و81 مش attribute 1**.

**نتيجة على 3067 Ray of Hope:** البوابة كانت مقفولة لأن الـfixture كان بيحط **وحش dark** لكارت بيتطلب **attribute 1** → **3067 غلطة fixture مش حكم كارت**، والصف يتصلح بالكارت الصح مش يتسجل عيب.

**قاعدة:** **fixture الـattribute بيتقاس بشاهد، مايتفترضش** — وأي بوابة attribute محتاجة الجدول ده.

### 11.60 2887 Rope of Life — الفجوة **صغرت**

`act.ctx {"event":"destroyed","owner_p":0,"destroyed_id":40}` بيفعّل من كارت مستور، و`can_activate` بيقرا `ctx.get("event","free")`، والهارنس **بيعدّي act.ctx فعلًا** (`duel_harness.gd:5136 -> 10163`). يعني **نص الـctx من event synthesis هو مفتاح fixture مش كود**.

اللي لسه ناقص: **مفيش post-state يتقري** — `p0.hand` رجع **null**. فالصف بقى «**مفيش post-state مقروء لمسار الـctx**» مش «مفيش دعم ctx». و**نافذة الـchain هي البناء الحقيقي الوحيد الباقي** في عيلة الأحداث.

**فرع الـinstrument خلص الليلة على `4b699c53`** (doc لحد القسم 14). **`eq0` لسه بدون جواب و1550 مستني** — **مايتكتبش حكم على الكارت ده قبل ما يوصل**.


### 11.61 **2769 و2860 طلعوا من PROVISIONAL** — أخضر على `5451e4a6`

رنيت التلات ملفات على `release/next` tip `67b6e838` بهارنس **`5451e4a61073d1db9cb9d790d82feff5`**:
- `ab2769`: **AB1 GREEN asserted+2**، AB2 UNMEASURED (خلية قديمة)، AB3/AB4/AB5 RECORD.
- `lane_hi_sendgy_2769`: **3/3 GREEN asserted+3** (destroy route، send_gy route، والكنترول بدون 2769).
- `coffin_seller_2860`: **خلية send_gy GREEN asserted+3** و**كنترول التدمير GREEN asserted+3**. **الكنترول التالت (بدون 2860) اتقطع على سقف الـ100 ثانية** — مقاس على `4e9a0224` أخضر، ولسه محتاج رن على الـpin الحالي.

**يعني سطر الـchangelog بتاع 2769/2860 بقى على الـpin الكانوني**: Fatal Abacus وCoffin Seller بيدفعوا الـ500 والـ300 لما الوحش يتبعت من الملعب للمقبرة بدل ما يتدمّر.

### 11.62 spells-2 (`5787b24f`): 1181 WORKS + **الـaccept بيـcommit لزونات الوحوش مش لزونات السحر/الفخ**

- **1181 Riryoku WORKS**، و**قاعدة positional**: أول designate = الوحش اللي بيتنصّف، والتاني = اللي بياخد الزيادة (81 من 2400 لـ1200 و40 من 1400 لـ2600، والترتيب المعكوس في `sp2_b52` بيدي 700 و3100). أي كارت بهدفين محتاج القاعدة دي.
- **صف أداة واحد مش تلات كروت:** الـaccept **بيـcommit** لأهداف زونات الوحوش (1213، 1181 بيحصل فيهم التأثير)، و**مابيـcommitش** لأهداف زونات السحر/الفخ: **1539** Spiritualism (`msg 166`) و**1158** Nobleman of Extermination (`msg 144`) بيبعتوا الـaccept ويقفلوا على الكارت الصح و**مابيحصلش حاجة** (الكارت في زونته، عدد اليد زي ما هو، الـbanished فاضي). **flags مش السبب** (0x00 و0x02 نفس السلوك). و**1550** نفس العيلة من زاوية تالتة (الهدف وحش بس الكارت نفسه لازم يتعلّق → `link0=500 eq0=0` والـATK على الأساس).
- **قراءة الكود من فرع الـinstrument:** الـcommit هو `f564ef0(e,p,z)` مقفول بـvalidator الكارت `f54f910(m.u16(e),p,z)` وبـ`f579890` اللي بيقرا **`0xa114a8 & 0x201`** (بِتات الضغط لازم تكون لسه مضبوطة وقت الـaccept). يعني فشل الـS/T إما **validator الكارت** أو **race في بِتات الضغط** جوّه الـfeed. **الپروب المطلوب:** طباعة `0xa114a8` وeffect id و`(p,z)` وreturn بتاع `f54f910` لـ1539 `msg 166` مقابل 1213 `msg 148` في رن واحد.
- **1539 و1158 و1550 → UNMEASURED** بالشكل ده، مش أحكام كروت.

### 11.63 spells-1 (`6e41190c`): **966 FAILS** بأدلة + صفوف وحقائق أداة

- **966 The Flute of Summoning Dragon = FAILS.** مع 740 Lord of D. مكشوف وتنين Dragons في اليد: الكارت بيحل للمقبرة، مابيستدعيش، ومابيفتحش نافذة. و**`lord_probe` على نفس البورد بيوري إن المحرك قادر على النصين**: `LP gate f552bb0(p=0)=1`، `LP zone p=0 z=0 id=740 up=true efftype=18 targetable=1`، `LP f56ba50(966) n=2 count=2 list=[3, 2000]`. يعني **بوابة التفعيل مفتوحة، وليستة الاختيار فيها التنينين بالظبط، ومسار التأثير مابيستدعيش** — مش fixture ومش مشكلة إجابة، لأن **مفيش حاجة سألت**.
- **1072** Darkness Approaches WORKS (`discard_pick [2521,2522]` + designate p1 loc0 z0؛ الوحش بيفضل في z0 وبيتقلب مستور ويفضل في وضع الهجوم). **317** Elegant Egotist WORKS (النسخة التانية في z1 و317 للمقبرة).
- **1077** The Forceful Sentry بينضم لـ**1070 و1071** كـ**فجوة أداة واحدة بتلات كروت**: الكارت بيحل، يد الخصم بتفضل خمسة، الديك ما بيزيدش، «no list window opened» — ومفيش driver ليد الخصم ولا op بيفتح نافذة زي دي.
- **حقائق أداة كل واحدة كلفت خلية:** **`pN.field.count` مش موجود (PF22)** — `field` قارئ زونات، و`has`/`count` لـhand/grave/deck/banish/fusion/st/fspell/delayed بس؛ **والرفض بيتسلسل** فالـexpect التاني في نفس الخلية بيترفض PF20 والخلية كلها تضيع. و**pick نافذة الليستة مكانه جوّه الـstep**، أما `discard_pick` فعلى مستوى الـact (317 بـ`list_picks` على مستوى الـact طبع `list window #1 opened with no declared list_picks entry` والاختيار اتاكل في pump آخر الخلية). و**id 0 مرفوض** في حارس الـfixture، فـBlue-Eyes بيتكتب **2000**.
- حساب الفرع: **94/136 WORKS، 3 FAILS، 39 UNMEASURED**.

### 11.64 كروت الباك الفاضية: **أربعة مش واحد**

`cards.json` (1114 صف) فيه **4 صفوف** اسمهم ونصهم فاضيين: **1250، 1251، 1257، 1258**، زائد **1903** نصّه فاضي بس. والـ**1920-1923** أوصافهم فاضية وده **صح** (توكنز). الأربعة **باك أساسي بس**؛ `extra_cards.json` مافيهوش ولا واحد منهم.


### 11.65 دليل قاعدة «الحالة مش الـids» + **التحفّظ اللي لازم يفضل جنبه**

**الدليل:** spells-2 على `5451e4a6` رنّت نافذة **محدش شافها قبل كده** — **`msg 235`** — والـfeed الجديد **جاوبها وسمّاها بنفسه** بدل ما يحمّر من غير سبب. ده الدليل العملي على القاعدة.

**التحفّظ (وسطر الأداة نفسه بيقول حاجة غلط في الحالة دي):** `msg 235` نافذة **discard**، نصها `Discard from your hand.`، **بتفتح مرة واحدة بالظبط** على التفعيل ده، والتخلص بيحصل بـ`discard_pick`، **ومابيفتحش أي حاجة تانية**. يعني **235 ماينضمّش لـ`DESIGNATE_MSGS`**، والسطر لازم يقول **النافذة بتطلب إيه** قبل ما يوصي بالإضافة، **ومايستهلكش نافذة مش designation**. (اتطلب من فرع الـinstrument.)

### 11.66 تصحيح ذاتي من spells-2 — يتسجل كطريقة مش كتفصيلة

الفرع كان بيحمّل **1421** على «نافذة return مش موجودة في الشكل ده». **السبب الحقيقي تصميم الخلية**: الكارت بيرجّع وحش اتبعت للمقبرة **بمعركة في نفس الدور**، وخلاياه كانت بترمي كارت كـcost وتستنى **نفس** الكارت يرجع. فـ1421 محتاج **تفعيل + معركة حقيقية بتدمّر وحش**، والخلية بشكل معركة هي القطعة الجاية. الصف **UNMEASURED** بالسبب ده.

**حالة الفرع للـledger:** **65 WORKS**، **1550** مرشّح عيب وحيد مستني `eq0`، **10 UNMEASURED** بأسباب مسمّاة (1539، 1158، 1421، 1230، 1548، 2752 وأربعة غيرهم)، **58 NO CELL**، **1 NO HANDLER (1258)**، tip **`b0e712f6`**، وكله مدفوع. و**1539 و1158 مااتغيّروش على الهارنس بتاع فحص الحالة**، فانقسام «زون وحش مقابل زون سحر/فخ» **لسه سؤال الأداة المفتوح**.

### 11.67 محاولة بيلد 1.3.10 — التيب والعدّاد صح، والباب اللي بيتقفل هو التشغيل

**التيب اللي اتقرا:** `release/next` = **`423f4036`** (`423f403607073c003676b275f2f72d2ef09c28a5`، من `git ls-remote` + clone، 2026-12-09 23:26). مفيش إصدار `v1.3.10` على الريبو؛ آخر منشور **`v1.3.9`** (`2026-12-09T19:04:22Z`). (قياس)

**النسخة من العدّاد:** `game/tools/build_counter.txt` = **6** → `version_scheme.py --numeric` = **1.3.10**، و`--apk-name` = **`PowerOfChaos-v1.3.10.apk`**. (قياس)

**درِفت في نسخة الشجرة — الإصلاح سطرين، ومش مدفوع:** `version_scheme.py --check` **rc=1** و`--selftest` **rc=1**، والسبب نسختين لسه على 1.3.9:
- `game/project.godot`: `config/version="1.3.9-ʂĦαdow-android"` ≠ `"1.3.10-ʂĦαdow-android"`
- `game/export_presets.cfg`: `version/name="1.3.9"` ≠ `"1.3.10"`

`python3 game/tools/version_scheme.py --write` بيصلح الاتنين بالظبط (سطرين)، وبعدها `--check` **rc=0**. **مش عيب شحن:** الركن على الشاشة والفيد بيقروا `build_version.txt` و`build_info.json` اللي الـCI بيكتبهم من العدّاد (`core/build_info.gd`، `autoload/update_feed.gd`)، فالمشروع اللي هيتبني هيطبع 1.3.10 في الركن برضه. اللي بيتأثر: كوميت الإصدار ناقص، وأداة النسخة نفسها بتحمر على `--check` و`--selftest`، والـ`--check` كان rc=0 في 1.3.7.

**اللي منع البناء:** الإجراء (11.13) بيبني في `.github/workflows/build-android.yml` على `windows-latest`، وبيتشنطق بواحد من تلاتة بس: push على `main`/`master`، تاج `v*`، أو `workflow_dispatch`. التلاتة بره الحدود اللي اشتغلت عليها الجلسة دي: main والتاج ممنوعين بالنص، والـdispatch بيرد **403** لأن التوكن `contents:write` ومفيهوش `workflow` (مقاس في 11.14). وكمان **نفس الـjob بينشر GitHub Release في آخر خطوة** (`Publish Android APK to GitHub Release`)، فأي تشغيل = نشر إصدار، وده كمان بره الحدود.

**مفيش بناء محلي (اتأكد بقراءة السكربت مش بالافتراض):** مفيش Godot على الجهاز ولا `ANDROID_HOME`، و`tools/build_android.py` ويندوزي بالكامل: `java_home()` بيدوّر على `bin/keytool.exe` جوّه `JAVA_HOME_*_X64`، و`install_engine` بينزّل `Godot_v4.7.2-stable_win64(.exe/_console.exe)` وتيمبليتس الأندرويد من `godot-builds`، و`portable_editor` بيكتب مسارات `APPDATA`. الـJDK الوحيد الموجود هو لينكس، وده مش اللي السكربت بيطلبه.

**بوابات اتشغلت على التيب (اللي السكربت نفسه بينداها في الـCI):**
- `python3 tools/ship_check.py --root .` → **`SHIP CHECK OK: every statically referenced res:// file ships`** (rc=0).
- `PYTHONPATH=tools python3 -m unittest discover -s tools/tests -p test_android_toolchain.py` → **8 OK (4 skipped)**.
- `test_android_builder.py` → **6 errors، كلها `ModuleNotFoundError: soundfile`**: البيئة هنا ماعندهاش `pip install ./tools` (الـCI بيعملها في خطوة قبل البناء). **مش فشل في الشجرة** — الأداة نفسها مسطّبة في الـrunner.

**مفيش قدرة دفع من هنا:** `git push --dry-run` بيرد `could not read Username for 'https://github.com': No such device or address`. التوكن موجود في الـvault (بند `GitHub token - yogiu7 release (contents:write)`) لكن استخدامه من الساندبوكس محتاج موافقة المستخدم، ودفع كوميت NOTES لوحده بيكسر قاعدة «مفيش كوميت على الفرع من غير بيلد».

**القرار المطلوب من صاحب الشغل:** تاج **`v1.3.10`** على `release/next` (الأفضل بعد كوميت سطرين `version_scheme.py --write` عشان الشجرة الموسومة تكون `--check` rc=0)، أو `workflow_dispatch` بتوكن فيه `workflow` — والاتنين بينشروا إصدار، فالموافقة على النشر قراره.

**الأوامر اللي اشتغلت (نصها):**
```
git ls-remote https://github.com/secondaryschool2271976-hash/yogiu7 refs/heads/release/next ...
git clone --depth 1 --branch release/next https://github.com/secondaryschool2271976-hash/yogiu7 yogiu7
cat Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tools/build_counter.txt
python3 game/tools/version_scheme.py --numeric --counter 6
python3 game/tools/version_scheme.py --apk-name
python3 game/tools/version_scheme.py --check          # rc=1, drift
python3 game/tools/version_scheme.py --selftest       # rc=1, نفس الدرِفت
python3 game/tools/version_scheme.py --write          # سطرين، محلي في الكلون فقط
python3 game/tools/version_scheme.py --check          # rc=0 بعد --write
python3 tools/ship_check.py --root .                  # OK
PYTHONPATH=tools python3 -m unittest discover -s tools/tests -p test_android_toolchain.py
PYTHONPATH=tools python3 -m unittest discover -s tools/tests -p test_android_builder.py
git push --dry-run origin HEAD:refs/heads/probe-auth-check   # no credentials
curl -sS https://api.github.com/repos/secondaryschool2271976-hash/yogiu7/releases?per_page=10
```

**تحديث بعد ما اتكتب القسم ده:** التيب اتحرك بعد كده (الدمج والدرِفت في 11.68 و11.69)، فالإصلاح بقى **مدفوع** و`--check`/`--selftest` rc=0 على التيب الجديد. باقي القسم زي ما اتكتب، والأرقام اللي فيه مقاسة على `423f4036`.

### 11.68 دمج الليلة: الهارنس الكانوني بقى `3ea89229`، وكل حكم designate على `5451e4a6` بقى PROVISIONAL

- **الدمج `e801b774`** — فرع الـinstrument `c0246665` بالكامل: الهارنس **بالنص** (md5 `3ea89229c7191a36c5c2b79b4a2b7d50`)، دوكه (قسم 15: الكروت الفاضية 1250/1251/1257/1258 والتلات بوابات جوه `f564ef0`)، وخليته `probe_1004_accept_ab.json`. **التغيير:** الـfeed مابقاش يجاوب «أي نافذة مفتوحة»؛ بقى يشترط إن `ui_target_selection_mask` (اللي `f57a060` بيضبطه لما روتين اختيار يسأل) اتحرك من أول الـpick، وإلا يسيب النافذة ويطبع سطر بيقول **ماينضمّش الـid لـ`DESIGNATE_MSGS`**. ده اللي بيمنع `msg 235` (discard) إنه يتجاوب كأنه designation.
- **دوكس بس `df456151`** — `lane-spells-1 e42614f8` (فجوة يد الخصم كفجوة واحدة ورا 1070/1071/1077، وكل حكم designate على `a1f54102` بقى provisional ورا `5451e4a6`، و1024/1040 على حدود fixture)، و`lane/spells-2 dd801ac9` (سطر إقفال لكل Normal Spell غير مقاس بالمسار اللي محتاجه)، و`coverage-census ba06306a` (قسم 8: سطح الوصول سلم بس، وملاحظة الكروت العربية الفاضية). **خلايا الفروع وملف الهارنس بتاعهم فضلوا بره الشجرة** لحد ما يترنّوا على الـpin الحالي.
- **اختبار دخان على `3ea89229`** (tip `df456151`، اللوج `/tmp/run_pin3ea_a.log`): `probe_1004_accept_ab` — الخليتين **GREEN asserted+1**، والـclick لوحده ماقفلش النافذة («fed 200 frames … still open»)، و`ANSWERS consumed=2`؛ `ab2769` — **AB1 GREEN asserted+2**، AB2 UNMEASURED (خلية قديمة بتأكد البورد اللي عملته، مش تغيير)، AB3-AB5 RECORD. **TIMING CLEAN**، trailer `failed=0 guards=0 auto_answered=2`، **`EXIT code=4`** (معناه فيه UNMEASURED، مش فشل). يعني الـpin الجديد بيشتغل، والـaccept لسه بيمشي، والـguard الجديد ماقطعش الـdesignate.
- **اللي بقى PROVISIONAL:** كل حكم designate على `5451e4a6` أو أقدم. من 2769/2860: **AB1 اتأكد على `3ea89229`** في الرن ده، و**lane_hi_sendgy_2769 وcoffin_seller_2860 لسه محتاجين رن على الـpin الجديد** قبل ما يفضلوا في الـchangelog.

### 11.69 درِفت النسخة: سطرين، و`--check`/`--selftest` بقوا rc=0

- العدّاد `game/tools/build_counter.txt` = **6** → `version_scheme.py --numeric` = **1.3.10**، و`--apk-name` = `PowerOfChaos-v1.3.10.apk`. (مقاس)
- `python3 game/tools/version_scheme.py --write` عدّل **سطرين بس**: `game/project.godot` (`config/version` 1.3.9 → 1.3.10) و`game/export_presets.cfg` (`version/name` 1.3.9 → 1.3.10). مفيش أي حاجة تانية في الكوميت `1051294c`.
- بعدها `--check` **rc=0** و`--selftest` **rc=0** (15 حالة عدّاد كلها ok، آخرها counter=6 → 1.3.10، وSELFTEST OK).
- الدرِفت مش عيب شحن (الركن والفيد بيقروا `build_version.txt`/`build_info.json` من الـCI)؛ اللي بيتأثر كوميت الإصدار وأداة النسخة نفسها.

### 11.70 هورس LV4/LV6/LV8 — مين لمسهم الليلة

- **الأيديهات:** 2590 Horus the Black Flame Deity، **2591 LV4**، **2592 LV6**، **2593 LV8**. مجموعة «Horus» التانية في `custom_effects_horus.gd` هي 3400-3408 (King's Sarcophagus + إمستي/حابي/دواموتف/قبح سنوف) — **مش** الـLV.
- **مفيش فرع من فروع الليلة عمل خلية لهورس، ومفيش صف حكم على 2591/2592/2593 في أي ملف lane.** (قراءة دوكس + grep)
- **اللي اتلمس فعلًا:** كوميت **`9e4eb1f6`** (2026-12-09 15:53، **جوه `release/next`**) — ملكية الأعلام المستمرة: `spell_immune` بتاع **2592 LV6** كان بيفضل بعد ما Skill Drain يحل، لأن الـpass اللي منحه ماكانش بيسحبه. الإصلاح جه مع Fallen Paradise 2576 وMound 2619. **CODE-READ فقط**: دوكه بيقول «nothing here was run»، ومفيش خلية ليه («no line of its own»). يعني **مش مقيس، ومش في الـchangelog**.
- **2591 LV4** (التحكم مايتغيّرش) و**2593 LV8** (إلغاء تفعيل سحر مرة في الدور + الرفع LV6→LV8): **محدش لمسهم الليلة**، والـcensus عندهم «no lane verdict» / UNMEASURED.
- **عشان يتقاسوا:** خلية لكل واحدة بكنترول مش منيع: LV4 (Change of Heart 1027 مايغيّرش التحكم + الرفع LV4→LV6)، LV6 (سحر بيأثر على وحش عادي وبيتوقف عند 2592، **وSkill Drain يحل فيرجع يتأثر** — ده اللي الإصلاح غيّره)، LV8 (إلغاء تفعيل سحر + الرفع LV6→LV8). في الشجرة خلايا للجزء الأول (`probe_horus_lv6_removal.json`، `probe_horus_guard.json`، `probe_horus_immunity_*.json`) بس مكتوبة offline و**UNMEASURED** ومحدش رنّها.

### 11.71 المتفرج والدكة: إيه المتطبّق على السيرفر، وإيه اللي مش متنشر

**الإعدادين اللي موجودين فعلًا** (تاب الإعدادات في `online_hub.gd`): `allow_watch` («خلّي الناس تتفرج عليّا») و`allow_copy` («خلّي الناس تنسخ مجموعتي»). **مفيش تالت.** كلمة اللاعب «الدكة» = مجموعته، والمرجع هنا `allow_copy`.

**1) المتفرج (`allow_watch`) — متطبّق على السيرفر في الكود، بس مش لايف.**
- الكلاينت: `LauncherSettings.allow_watch` افتراضيه `true` (`launcher_settings.gd:32`)، وبيتبعت `allowWatch` مع `host`/`join` (`lan.gd:990`)، والكلاينت كمان بيمنع نفسه من الإرسال (`public_view_block_reason` → `watch_off`).
- السيرفر على `release/next`: `refreshWatchable` بيجمع **`hostAllowsWatch && guestAllowsWatch`** وافتراضيهم `true`؛ `watch` بيترفض لو `!room.watchable`؛ `watch_list` بيسرد الـ`watchable` بس؛ الإطار `0xfe10` بيتوزّع من الـhost على المتفرجين **ومش** على اللاعبين؛ المتفرج ممنوع يبعت binary؛ خروجه مابيلمسش الغرفة ولا الماتش. الاختبار `test/spectator_seat.test.js` **4/4**.
- **النشر: مش لايف (مقاس).** `render.yaml` مالوش `branch` و`autoDeploy: true`، والـdefault branch هو **`main`** (`1e424d7`)، و`main/relay-server/server.js` فيه **صفر** تكرار لـ`watchable`/`observers`. ونداء على السيرفر الحقيقي: `{"type":"watch_list"}` → `{"type":"error","code":"bad_request","message":"Unknown message type"}`. (نسخة `/health` بتقول `2.3.0` على main وrelease/next وbuild-135، فالرقم ده **مش** دليل على الفرع.)
- **الكلاينت ناقص كمان:** تاب المباشر لسه **stub** (صفوف ثابتة، وزر Watch متعمل بـ`disabled = true`)، ومفيش أي حاجة بتبعت `watch_list`، ومشهد `SpectateView` مش بيتفتح من أي مكان (بيتفتح بـ`--url`/`--code`).

**2) الدكة (`allow_copy`) — كانت في الكلاينت بس، ومش حتى بتوصل للسيرفر.**
- قبل الإصلاح: `_privacy_get`/`_privacy_set` بيقروا ويكتبوا `user://online_privacy.cfg` **على الجهاز**، ومفيش رسالة بتبعتها للسيرفر؛ السيرفر مكانش يعرف الحقل ولا بيرجّعه، والكلاينت بيقرا `p.get("allow_copy", false)` → **دايماً false** → زر «انسخ مجموعته» دايماً مقفول وبيقول «اللاعب ده قافل نسخ المجموعة» للكل؛ ومفيش endpoint للنسخ أصلًا (الزر مالوش handler).
- والأهم: `GET /api/players/<id>` كان بيرجّع **مجموعة أي لاعب** لأي حساب مسجّل (`publicPlayerSummary(target, true, status)`). يعني اللي قافل الإعداد كان **مقروء** من أي كلاينت خبيث بنداء واحد، على الريل المنشور وعلى `release/next` قبل الإصلاح.

**اللي اتغيّر (فرع `lane/spectate-bench-audit-2026-12-09-v2`، مبني على `release/next` = `7a657b8`؛ الكوميت الأول اتكتب على `423f4036` واتنقل بـcherry-pick والاختبارات اتعادت على `7a657b8`):**
- السيرفر: الإعداد بقى **على الحساب** — `ALTER TABLE players ADD COLUMN IF NOT EXISTS allow_copy BOOLEAN NOT NULL DEFAULT TRUE` و`allowCopy: true` في الـJSON store؛ مسار `PATCH /api/me/privacy {allowCopy}` (بياخد boolean بس، ومابيغيّرش حساب حد غير صاحب التوكن)؛ `publicPlayerSummary` بيرجّع `allowCopy`؛ و`collection` **مابيتحطش في الرد** لو `allowCopy === false` وصاحب الحساب مش هو. **الافتراضي `true` زي ما هو**، فمفيش حساب موجود بيفقد حاجة.
- الكلاينت: `_privacy_get` افتراضيه `true` للاتنين (كان `allow_copy` افتراضيه **false**)، والتبديل بيتبعت للسيرفر (`Online.set_allow_copy` → `PATCH`)، وشاشة الإعدادات بتاخد قيمة الحساب لما تفتح، وزر النسخ بيقرا `allowCopy`، والبروفايل بيقول «قافل» بدل جاليري أصفار.
- **القياس:** `node --test test/privacy_allow_copy.test.js` → **2/2 خضر**؛ الكنترول الأحمر: شيل شرط `allowCopy` من `publicPlayerSummary` → **1 fail**، رجّعه → **2/2**؛ والمجموعة كلها `npm test` → **32/32 خضر** على `7a657b8`.
- **مش مقاس:** تعديل الكلاينت (GDScript) **مش اترن** — مفيش Godot في الصندوق. مقروء ومراجَع، مش أخضر.

**سطر النشر المطلوب:** الاتنين **مش لايف**. اللي لازم ينشر: (1) `relay-server` من **`release/next`** (مش main) على خدمة Render `poc-online-relay` (`rootDir: relay-server`)، أو دمج `relay-server` لـ`main` عشان `autoDeploy` ياخده؛ (2) بيلد كلاينت جديد (1.3.10) فيه `allowWatch`/`allowCopy`، **والتاب المباشر مش stub** وبيتصل بـ`watch_list`/`watch` ويفتح `SpectateView`. لغاية ما الاتنين ينشروا: اللاعب اللي بيقفل الإعدادين **مفيش حاجة بتحميه**، وزر النسخ عند الخصم بيقول «قافل» للكل.

**الدكة الجانبية (side deck) — بند منفصل، مفيش ميزة أصلًا:** الـdeck packet بيبعت `main`+`fusion` بس (`lan_connect.gd:_deck_packet`)، والمستقبل بيرجّع `side` فاضي، ومحرر ديك الأونلاين بيصفّر زون الـ`side` (`deck_editor.gd:418-420`)، ومفيش أي شاشة بتوري side deck لاعب تاني. اللي بيخرج بالـ`side` فعلًا هو **كود مشاركة الديك** (`/api/deck-codes/publish` بيكتب main/fusion/side، والـGET مفتوح من غير تسجيل، والكود هو المفتاح) — وده فعل متعمد من صاحب الديك، مش مسار متفرج.

**مفتوح، ومش متصلح هنا:**
- **إعداد المتفرج بيتقرأ مرة واحدة وقت الـjoin.** `set_watchable` على السيرفر بيغيّر `hostAllowsWatch` بس (host-only)، ومفيش مسار للضيف يغيّر `guestAllowsWatch` بعد الـjoin، والكلاينت **مابيبعتش `set_watchable` خالص**. يعني لو حد قفل السويتش والماتش شغال، الغرفة تفضل `watchable` والمتفرج الجديد ياخد آخر snapshot. مش مسار متاح دلوقتي (التاب stub والسيرفر المنشور مالوش متفرجين)، بس لما التاب يتوصل لازم السويتش يتبعت، والاتنين (host وguest) يقدروا يقفلوا غرفتهم وهما بيلعبوا.
- **التاب المباشر stub** (`_live_matches_stub`): لازم يتوصل بـ`watch_list`/`watch` ويفتح `SpectateView` قبل ما الميزة تبقى قابلة للاستخدام أصلًا.

**pin:** `release/next` = `7a657b8`. كوميتات الفرع محلية (الصندوق مالوش credentials للـpush)، والباتش مرفوع مع التقرير.

### 11.72 دمج `relay-server` على `main` (`4c25221b`) — واللي طلع لايف مقروء كود بس

- **الدمج:** `main` من `1e424d73` لـ**`4c25221b`**، **ملفات `relay-server/` بس** (9 ملفات: `server.js`، `db.js`، `README.md`، `package.json`، `card_index.json`، و4 ملفات تست جديدة). **ملفات العميل فضلت بره main** لأن Render بيبني `rootDir: relay-server`. شجرة `relay-server` على main **مطابقة بالحرف** لـ`release/next` `62abb487` (`git diff` بينهم فاضي).
- **القياس قبل الدمج:** `npm test` في `relay-server` على `62abb487` = **32/32 pass** (بعد `npm install`؛ قبل كده السويت ماكانش بيقوم هنا لأن `pg`/`ws` مش مسطّبين — بيئة مش كود).
- **اللي طلع لايف ومتغطي بتست:** allowCopy (`test/privacy_allow_copy.test.js` 2/2 بكنترول أحمر)، token binding (`token_binding.test.js`)، spectate/bench relay (`spectator_seat.test.js` 4/4 + `live_pair.js` زوج عميلين)، collection sync والـunion (`collection_sync.test.js`)، اللوحتين والـleaderboard (`ranked_match.test.js`).
- **اللي طلع لايف مقروء كود بس (مفيش قياس):** `/api/me/sync` بيدمج الكوليكشن وديكات الحساب، **أكواد مشاركة الديك**، و**inMatch** اللي بيرفض `invite_duel`. أي حد يقرا الملف ده بعد كده مايحسبهمش مقاسين.
- **السكيما:** الحاجة الوحيدة = `ALTER TABLE players ADD COLUMN IF NOT EXISTS allow_copy BOOLEAN NOT NULL DEFAULT TRUE` (idempotent، والافتراضي TRUE يعني سلوك النهاردة) + `CREATE INDEX IF NOT EXISTS idx_deck_codes_created`. الكود بيعملهم عند الإقلاع، فأول نشر هو اللي بيطبقهم.
- **خط النشر:** **مفيش حاجة منهم لايف دلوقتي.** اللي لازم ينشر: `relay-server` من `main` (Render autoDeploy على `4c25221b`)، **وكمان بيلد عميل فيه المفتاحين** — مفتاح النسخ ومفتاح المشاهدة. مفتاح المشاهدة (`allowWatch`) **حالة في الذاكرة بس** (مفيش عمود)، فأي restart بيسقّطها، ولازم يتبعت مع الانضمام. وتبويب الـlive لسه stub.

### 11.73 باس المُجمِّع بعد التاج: دوكس بس، و**إصلاح 2773 مش في 1.3.10**

- التاج `v1.3.10` اتقص على `2b759fc8` **قبل** الباس ده، فأي حاجة هنا **مش في الشحنة**.
- **دوكس بس (مفيش كود):** `lane-spells-3 3f9521e9` (شكل الـdesignate عبر الجانبين لـ2897/2924 كمسار للتجربة، غير مقيس)، `lane/flip-2 d9bdf2dd` (جدول الـ31 كارت، وعيب deck-summon عند زوج take/put في `special_summon_from_pile`، ورفض 1521 كبند تسليم)، و`lane/hero-cells-13-24 155eb2e4` (باكيت 8: خلايا vanilla خضرا، و2586 محتاج إعادة رن).
- **لسه بره الشجرة:** خلايا الفروع (القاعدة: ماتدخلش لحد ما تترنّ على الـpin الحالي)، و**إصلاح `2773 Burst Breath`** (`68a05a3a`: البوابة والاختيار على Pyro بدل Dragon، مقيس الاتجاهين عند الفرع) — **مش في `release/next` ومش في 1.3.10**، ومحتاج رن على الـpin الحالي قبل الدمج. و`traps-2` لسه مايقدرش يدفع.
- `hero-cells` عدّل `NOTES.md` في فرعه (قسم 11.14 عندهم) — **ماخدناهوش**؛ الحقيقة مسجلة هنا بدل ما نخلط ترقيم الملف.

### 11.74 مفتوح للصباح (قرار 09:00) — مفيش حاجة اتعملت الليلة

1. **Launcher Windows فشل على التاج `v1.3.10` — وده مش انحدار 1.3.10.** الـjob `48411216042` (Build Windows Launcher) فشل في الخطوة 4 «Comprobar fuentes publicables»: فحص سياسة الملفات العامة بيرفض الريبو. **الملفات دي كانت على `release/next` قبل التاج**، فالـjob ده كان بيفشل على أي تاج. الملفات بالاسم:
   `docs/elemental-hero-audit-2026-12-09.md`، `docs/lane-flip-1-2026-12-09.md`، `docs/lane-harness-instrument-2026-12-09.md`، `docs/lane-hero-cells-13-24-2026-12-09.md`، `docs/lane-heroes12-2026-12-09.md`، `docs/lane-heroes12-hook-map-2026-12-09.md`، `docs/lane-heroes12-summon-sweep-2026-12-09.md`، `docs/lane-spells-2-2026-12-09.md`، `docs/lane-traps-2-2026-12-09.md`، `docs/rig-notes/2026-12-09-3687-dreadnought-master.md`، `docs/rig-notes/2026-12-09-continuous-flag-ownership.md`، `docs/rig-notes/harness-runs.md`، `docs/rig-notes/timer-rig.md`، `game/assets/cards/face_text_candidates.json`، `game/assets/cards/face_text_census.json`.
   **القرار لصاحب الشغل:** (أ) تشيل/تنقل الملفات دي من الفرع، وده معناه تاج جديد على شجرة نضيفة؛ (ب) توسّع قائمة السياسة لو الدوكس دي المفروض تبقى عامة. **مفيش حاجة اتعملت الليلة.**
   **مش بيوقف** بناء الأندرويد ولا نشر `v1.3.10`.
2. **2773 Burst Breath** (`68a05a3a` على فرع traps-2: البوابة والاختيار على Pyro بدل Dragon، مقيس الاتجاهين عند الفرع): **مايتدمجش في شجرة متشحنة الليلة**؛ محتاج رن على الـpin الكانوني الأول. في طابور 09:00.

> **ملاحظة ترقيم:** الفرع كتب القسم ده برقم 11.71، والرقم ده محجوز لقسم المتفرج/الدكة فوق، فاتسجل هنا **11.75** من غير ما يتغير أي محتوى.
> **ملاحظة pin:** كل الرن اللي تحت على الهارنس **`3ea89229`** و`release/next` = `7a657b81`. الـpin الكانوني دلوقتي **`a878c9c8`**، والرن اللي بعده في 11.76.
### 11.75أ هورس LV4/LV6/LV8 — مقاسين على `7a657b81`، وLV4 طلع فيه عيب حقيقي واتصلح

**الـpin:** `release/next` = **`7a657b81`**، الهارنس **`3ea89229c7191a36c5c2b79b4a2b7d50`** (16,127 سطر)، وباك البيانات من لينك الـREADME (`card_id.bin` md5 **`00129527721aa4f71e1d8e5e519029f9`**، `common/duel/yugi_image.bin` md5 **`e7c4a51257d1382cf6342e4c1aae3e8d`**). كل خلية تحت اتشغلت بوصفة 11.10 (`xvfb-run -a`, `--rendering-driver opengl3 --audio-driver Dummy`, `--game=yugi`, `--data=/tmp/data`).

**الملفات الجديدة:** `game/tests/duel_harness/probe_horus_lv4_lv8.json` (6 خلايا) و`probe_horus_lv6_skilldrain.json` (5 خلايا). كل خلية معاها كنترول.

**LV6 2592 — إصلاح `9e4eb1f6` بيثبت (مقاس):**
- **HORUS-LV6-SD-A** GREEN: Skill Drain 2644 بيتفعّل من اليد، وبعده Change of Heart 1027 → **التحكم بيتغيّر** (p0.field.0 = 2592) والسحر بيروح المقبرة. ده اللي الإصلاح غيّره.
- **SD-A CONTROL** GREEN: نفس الخطوتين بـRoyal Decree 1033 (بينفي الفخاخ مش تأثيرات الوحوش) → 2592 بيفضل مكانه والسحر بيترفض.
- **HORUS-LV6-SD-B** GREEN: علم `spell_immune` متبذّر على الزون (الحالة اللي العيب كان بيسيبها) + Skill Drain وشّه لفوق + `end_phase` (بينادي `on_phase_tick` اللي بينتهي بـ`on_continuous_enforce`) → الـpass بيسحب العلم والتحكم بيتغيّر.
- **الخلايا بتفرّق فعلًا:** على worktree من `7a657b81` بحلقة `CONT_PASS_OWNED` متشالة (سلوك ما قبل `9e4eb1f6`)، **SD-A وSD-B بقوا RED**. يعني الخلايا بتقيس الإصلاح، مش بتعدّي معاه وبدونه.
- **`probe_horus_lv6_removal.json`: 4/4 GREEN** (Dark Hole مايدمّرش 2592 + كنترول Gaia بيموت؛ Change of Heart ماياخدش 2592 + كنترول Gaia بيتاخد). **إصلاحين في الملف:** `_why` اتحوّل لـ`note` (الهارنس بيرفض أي مفتاح مش بيقراه، وكان ده بيعمل RED لكل الخلايا بحجة `UNDECLARED GUARD`)، و`p0.grave.has:1027` اتضاف لخلية الـCoH لأن مفتاحين المجال لوحدهم طلعوا UNMEASURED (القيمة كانت موجودة قبل الـact).
- **`probe_horus_guard.json`: 2/2 GREEN** (Bottomless Trap Hole لسه بيشيل 2592 — مصدر فخ مبيتمنعش بعلم السحر؛ وDark Hole بيسيب 2592).

**LV4 2591 — عيب حقيقي، اتصلح في نفس الدفعة:** النص «Control of this face-up card cannot switch». **مفيش أي كاتب لعلم `cannot_switch_control` لـ2591** (الكاتب الوحيد كان 3408 Heart of the Blue-Eyes, `custom_effects_horus.gd:743`)، والـChange of Heart الأصلي بيوصل من البوابة `f55b030` في `duel_port_i.gd` اللي كانت بتسأل `native_spell_immune` بس — مش `change_control`. **مقاس قبل الإصلاح: RED** (p0.field.0 = 2591، يعني السحر خد الوحش). الإصلاح تلات حاجات:
1. `custom_effects_monsters_1.gd` (الـpass المستمر): `if cid == 2591: zf["cannot_switch_control"] = true` جانب سطر 2592. **مش** في `CONT_PASS_OWNED` بالقصد، لأن المفتاح ليه كاتبين تانيين (3408 و`custom_effects_monsters_2.gd:4690`) فمسحه هنا ممكن ياخد منحة حد تاني.
2. `custom_duel_ops.gd`: هيلبر جديد **`control_switch_blocked(duel,p,z)`** بيقرا العلم **و**البطاقة اللي في الزون (نفس تقسيم `spell_immune_at` / `spell_immune_from_card`، لأن الـengine بيسوّي من غير ما يشغّل الـpass)، و`change_control` بقى بينادي الهيلبر ده بدل قراءة العلم لوحده.
3. `duel_port_i.gd` `f55b030`: البوابة الأصلية بقت بتسأل `control_switch_blocked` جانب فحص المناعة.
**بعد الإصلاح:** HORUS-LV4-A GREEN (2591 بيفضل مع صاحبه، والسحر بيروح المقبرة) والكنترول Gaia GREEN (التحكم بيتغيّر) — نفس الخلية RED على `7a657b81` بدون التلات سطور.

**الرفع (LV4→LV6، LV6→LV8) GREEN:** الخلية بتعمل destroy حقيقي `by_battle`، وبعدها `on_battle_end` بـ`def_destroyed` (اللي بيسلّح `evolve_ready_turn`, `custom_effects_monsters_1.gd:2438`)، وبعدها tick الـEnd Phase (`:2828-2836`) بـ`pump` بيرد سؤال «ممكن» جوه الـact. **الكنترول:** نفس المعركة بدون البطاقة التالية في اليد/الديك → الوحش بيفضل (يعني اللي وصل جه من الديك فعلًا).

**LV8 2593 — GREEN:** إلغاء تفعيل سحر بـchain link حقيقي (`act.chain_entry`) و`chainneg.0` بيتقلب 0→1، و`destroy_neg` true فالبطاقة بتتدمر. **الكنترول:** نفس اللينك متعرّف كتفعيل فخ (`is_spell: false`) → مش بيتلغي.
**اللي لسه مش مقيس على LV8:** شرط «لازم تتحكم فيه وشّه لفوق للتفعيل والحل» (مفيش خلية)، وسلوك Joey (`native_resolving_entry` بيرجع -1 هناك).
**`probe_horus_immunity_auras.json`:** اترنّت، و3/3 طلعوا **UNMEASURED-as-written** — كل خلية فيهم static بطبعها (الكنترول المفروض يقرا 2600/1200 قبل وبعد)، فمحتاجة `allow_static_expect` قبل ما تبقى حكم. `probe_horus_immunity_routes.json` لسه محتاج رن.

### 11.75 نشر 1.3.10: التاج، الـAPK، جو فايل، والفيد

**الطلب من صاحب الشغل (رسالة صوتية على تليجرام، 23:30):** انشره على جيت هاب، وارفعه على جو فايل، وحط لينك جو فايل في قائمة التحديثات جوه اللعبة عشان الناس تقدر تحدّث.

**التاج والبيلد**
- تاج annotated **`v1.3.10`** → كوميت **`2b759fc8`** على `release/next`. التاج فيه دمج الهارنس `a7edc2d6` (md5 `a878c9c8`، سياسة إعادة استخدام نفس النافذة بسقف عشرة) و`version_scheme --write` (`1051294c`، فـ`project.godot` و`export_presets.cfg` بقوا 1.3.10 من العدّاد 6).
- التشغيل: **Build Android APK run `48411215520`**، نجح، https://github.com/secondaryschool2271976-hash/yogiu7/actions/runs/48411215520
- الريليز: https://github.com/secondaryschool2271976-hash/yogiu7/releases/tag/v1.3.10 (prerelease زي كل تاج، منشور `2026-12-09T21:39:35Z`)
- `main` ماتلمسش، ومفيش force push.

**الـAPK والتحقق منه (مش بالاسم بس)**
- الأصلات على الريليز: `PowerOfChaos-Android.apk` 114,066,239 بايت، `PowerOfChaos-v1.3.10.apk` 114,066,239 بايت، `PowerOfChaos-Android.apk.sha256`، `ANDROID_RELEASE.json`.
- نزّلت `PowerOfChaos-v1.3.10.apk` وحسبته: **sha256 `9d63bf1447cc6fe2a86d690ae4eddef4941bda097e3a2fa26716b60f02aebf6c`**، وهو نفسه اللي في `.sha256` ونفسه اللي في `ANDROID_RELEASE.json`، والحجم مطابق للأصل.
- اللي **جوه** الـAPK (مش الاسم): `assets/build_info.json` = `{"version": "v1.3.10-ʂĦαdow-android", "android_version_code": 96852285, "android_package": "com.powerofchaos.arabic.edition", "android_signing_sha256": "5e1946af...ee60"}`، و`assets/build_version.txt` = `1.3.10-ʂĦαdow-android`. يعني ده بيلد 1.3.10 فعلاً، مش 1.3.9 متسمّي غلط.
- `version_code` **96852285** (1.3.9 كان 96842961، فالترقية هتظهر لكل اللي على 1.3.9 أو أقدم)، وشهادة التوقيع هي نفسها المثبّتة في الوركفلو، فالتحديث بتركّب فوق اللي عنده.

**جو فايل (لينك التحميل اللي في الفيد)**
- الصفحة: **https://gofile.io/d/wQakALB7** (اسم الملف على جو فايل `PowerOfChaos-v1.3.10.apk`، 114,066,239 بايت).
- جو فايل رجّع `md5 901b74637d7c5ae12b828654f2b588c3` وهو نفس md5 الملف اللي اتحقق منه فوق، يعني البايتات اللي عنده هي الـAPK ده.
- **الاحتفاظ (من FAQ بتاع جو فايل نفسه، مش تخمين):** الحسابات المجانية/الضيف بتحتفظ بالمحتوى **10 أيام من غير نشاط**، ويفضل أطول طول ما الناس بتنزّله، وبعد كده ممكن ينتقل لـcold storage اللي مش بيتحمّل غير باستيراد Premium. يعني لينك جو فايل **مش عنوان دائم**. النسخة الدائمة هي أصل الريليز على جيت هاب: https://github.com/secondaryschool2271976-hash/yogiu7/releases/download/v1.3.10/PowerOfChaos-v1.3.10.apk
- توكن حساب الضيف اللي رفع الملف متخزّن في الڤولت باسم «Gofile guest - PowerOfChaos 1.3.10 APK» (باسم مستخدم = كود الصفحة)، لأنه الطريقة الوحيدة لإدارة/حذف الملف بعدين.

**الفيد (`android_update.json` على `update-feed`)**
- الكوميت النهائي: **`c4f48d93`**. الفايل بقى: `version` = `1.3.10-ʂĦαdow-android`، `version_code` = `96852285`، `url` = `https://gofile.io/d/wQakALB7`، ونفس `_edit` زي ما هو، والشكل والحقول زي ما كانت بالحرف.
- الـ`notes` اللي اللاعب هيقراها: «١.٣.١٠: إصلاحات في الدويل: Fatal Abacus وCoffin Seller بقوا يدفعوا لما الوحش يتبعت من الملعب للجراف بدل ما يتدمر، وSpirit's Invitation وFormation Union بقى الاختيار بتاعهم بإيدك مش أوتوماتيك، وWedju Temple بقى يسألك تختار وحش Millennium.»
  - كل بند فيها **مقاس أخضر** (2769/2860 ab2769 AB1 + lane_hi_sendgy، 2779 و2919 pair green بكنترول أحمر، 2680 green بكنترول). **2985 The Spell Absorbing Life اتشال من النوتس** لأنه FIXED/PROVISIONAL مش مقيس على الـpin الحالي، وده نفس قاعدة 11.x رقم 3. وكذلك اتشال كل كارت طلع «مقاس أخضر» في الأصل يعني كان شغال (Asura Priest 2700، Twin-Headed Behemoth 2739) فمكانهوش إصلاحات.
- **الانحراف عن `tools/publish_update_feed.py`:** السكربت الرسمي بيعمل url من أصل الريليز وينزّل الـAPK من اللينك ده ويقارن sha256. الفيد هنا بيشاور على **صفحة جو فايل** (اللي صاحب الشغل طلبها)، وصفحة جو فايل بترجّع HTML فيه JS مش بايتات الـAPK، فالسكربت الرسمي هيفشل عند الفحص رقم 3 لأسباب مش حقيقية. اللي عملته بدله (سكربت في الصندوق، مش في الشجرة): نفس الشكل ونفس الفحوص، والتحقق من البايتات اتعمل على الملف المحلي اللي اترفع بالظبط (sha256 = الريليز، وحجمه = حجم اللي جو فايل استلمه، وmd5 مطابق) + إن صفحة جو فايل بترد 200. الفحص رقم 1 و2 (الـraw بيخدم الـJSON الجديد، والـversion_code مطابق للريليز ولـ`assets/build_info.json`) اتعملوا زي ما هما.
- **الكلاينت بيتعامل مع اللينك ده إزاي:** `game/autoload/update_feed.gd` بيستخدم `OS.shell_open(url)`، يعني بيفتح اللينك في المتصفح. عشان كده لينك **الصفحة** هو الصح؛ لينك `store-*.gofile.io/download/...` المباشر بيرجّع صفحة HTML كمان مش الملف، فمكانش هيبقى أفضل. الفيدين القديمين بتاع 1.3.5 كانوا على نفس الشكل (`https://gofile.io/d/...`).

**التحقق النهائي (المسار اللي اللاعب بيمشيه)**
- `https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/android_update.json` بيرجّع `version_code` 96852285 و`url` = لينك جو فايل (اتأكد بالـAPI، وبعد ما الـCDN خلّص الـ`max-age=300` اتأكد من الـraw نفسه).
- لينك جو فايل بيرد HTTP 200.
- لسه: **مفيش تأكيد إن حد نزّل وثبّت من جو فايل على موبايل حقيقي**؛ اللي اتأكد هو إن البايتات اللي جو فايل استلمها هي الـAPK المتحقق منه، وإن الصفحة شغالة.

**ملاحظة جانبية مش في إيدي:** الـjob `48411216042` (Launcher Windows على نفس التاج) فشل في خطوة «Comprobar fuentes publicables» — مسجّل في 11.74، ومش بيوقف الأندرويد ولا النشر.

### 11.76 هورس LV4/LV6/LV8 اتدمج بعد التاج (`e470cc85`) — والرن اللي عليه

> **ترقيم:** الفرع كتب قسم هورس **11.75**، وقسم نشر 1.3.10 في `3bc85894` خد نفس الرقم، فبقى في الملف اتنين 11.75. قسم هورس بقى **11.75أ** (العنوان بس اتغيّر، المحتوى زي ما هو) والقسم ده **11.76**.

- **الدمج:** الباتش نزل بـ`git am --3way` ككوميت **`e470cc85`** على `release/next`. 3 ملفات كود (`custom_effects_monsters_1.gd`، `custom_duel_ops.gd`، `duel_port_i.gd`)، خليتين جداد (`probe_horus_lv4_lv8.json`، `probe_horus_lv6_skilldrain.json`)، إصلاحات `probe_horus_lv6_removal.json`، وقسم NOTES.
- **التاج مااتلمسش:** `v1.3.10` واقف على `2b759fc8`، فده **بعد الشحنة** ومش في 1.3.10. ومش انحدار: 2591 LV4 «التحكم مايتغيّرش» **مكانش متطبّق في أي حاجة** أصلًا.
- **الهارنس على التيب:** `a878c9c8` (الباتش مالمسش الهارنس).
- **مقاس على `e470cc85`:** `probe_horus_lv4_lv8` **6/6 GREEN** (LV4-A والكنترول، LV4-B والكنترول، LV8-A والكنترول)؛ `probe_horus_lv6_skilldrain` **4 من 5 GREEN** (SD-A، SD-A CONTROL، SD-B، LV6-C)؛ `probe_horus_lv6_removal` **1 من 4 GREEN** (ذراع DH335). **الباقي اتقطع على سقف الـ80/95 ثانية بتاعي (exit 124) — مش أحمر.**
- **الـsmoke على نفس التيب:** `lane_hi_sendgy_2769` + `coffin_seller_2860` → **6/6 GREEN asserted+18، `EXIT code=0`، TIMING CLEAN**. (`probe_1004_accept_ab` + `ab2769` آخر رن ليهم على `2b759fc8` بنفس الهارنس `a878c9c8`، كلهم خضرا ما عدا AB2 اللي UNMEASURED بطبع الخلية.)
- **مستني رن:** خلية skilldrain الخامسة + تلات خلايا `probe_horus_lv6_removal` الباقيين، و`probe_horus_immunity_routes.json` (لسه ماترنّش)، و`probe_horus_immunity_auras.json` (3/3 UNMEASURED-as-written ومحتاجة `allow_static_expect`).

### 11.78 ليلة 2026-12-09/10 — كل اللي اتكشف واللي بيتعمل واللي لسه مفتوح (طلب صاحب الشغل بالصوت، 00:59)

# Night of 2026-12-09 into 2026-12-10 - what was found, what is being worked on

Written 01:00 EET at his request ("سجل كل الملاحظات والحاجات اللي اكتشفتها والحاجات اللي انت بتعملها والحاجات اللي انت شغال عليها في ملف النوتس").

Every line below is measured unless it says otherwise. Anything marked unmeasured is unmeasured.

## Shipped

- **1.4.1 is on the update feed.** Version `1.4.1-ʂĦαdow-android`, version_code `96855787`, tag `v1.4.1` = `fefcea0b`. Verified on the raw URL the device reads, and in game three ways: a 1.4.1 player sees 1.4.1 as current, a 1.3.10 player is offered it, and the withdrawn build installs over instead of refusing.
- What 1.4.1 carries: an open prompt with no clock now has a timer that ends it (`PROMPT_GRACE_SEC := 100.0`), plus the three earlier fixes.

## Found and measured tonight

- **The chain prompt cannot name the card at stake, and it is not a display bug.** The prompt is dlg-table entry 8: `@2%s@0 is activated. @3Chain@0 another card?` - one substitution, the activator's name, and no slot for the target. Measured through the game's own composer (`DuelDialogText.format`) against the real 4315-entry `dlg_eng.json` with the build in Arabic: `إعصار الفضاء الغامض يتم تفعيلها. Chain another card?`. There is also no presentation primitive that carries a target: `highlight_card` is the animation for command 0x1e, not a target marker. So the fix is the chain context handing the target to the prompt.
- **Arabic dialogs are NOT half translated - this was my error, recorded because it was told to him and withdrawn.**
  A lane measured the composer with `DuelDialogText.format(dialogs, data, false)`, marks stripped, and concluded that every mid-sentence coloured word falls through to English. The real duel does not call it that way: `normal_duel.gd:1066` (`_dialog_text`) calls it with `keep_marks` true, and only the window strips the marks afterwards for drawing. With marks kept the translator matches the marked phrase and the line comes out fully Arabic: `إعصار الفضاء الغامض يتم تفعيلها. سلسلة بطاقة أخرى؟`. There is no English fragment on the player's path and no table or ordering change is needed. Told him and corrected it in the same conversation.

- **The coin is never shown.** For the coin-toss cards the toss happens in code and no coin is ever displayed. Four cards affected, Fiend Comedian among them, and the fault is not in the card.
- **The three-tribute path consumes one pick per Tribute PLUS one.** State 96 is a pick state, not terminal: three picks park the summon forever, a fourth completes it. Consequence: `god_core_pick.json` and the three cells in `god_nonegate_a.json` were red because the cell stopped one pick short, not because the god cards are broken. Blast radius counted: 4 claim cells in 2 files, plus one record cell that asserts nothing.
- **A control cell was asserting a board that contradicts the card's own text.** The Axe Raider control in `god_core_pick.json` expected the set Bottomless Trap Hole never to resolve. The engine was right; the expects were the defect. Rebuilt to `p0.banish.has:77`, `p0.field.0 0`, `p1.grave.has:2521` - green.
- **The .ydc exemption let an imported deck skip the collection prune.** Deleted, with the flag cleared on revert. Commit `cc0b25e2` cut from `v1.4.1`, patch md5 `dff1671fa6b8770102a5c9be6d685a85`. Five-arm red/green pair: legitimate import unchanged 40->40, unowned deck 40->0 on patched vs 40 kept on v1.4.1, flag cleared, ordinary revert undisturbed, and f8ae51ba's top-up still holds.
- **The unlock revert package is ported to v1.4.1 and measured.** 37 assertions, 0 fails. He keeps every copy he owned before the unlock and every copy he earned on top of it; only the copies that appeared by themselves come off. Joey's full set is cleared in the same pass. Account-side revert marker built so a second device cannot push the grant back. Residual, measured: a build older than this one can still push its unlocked list and the relay accepts it - closing that would refuse a legitimately earned fourth copy, so it is left open and this build becomes the floor for online play.
- **Online input: nothing measured shows a press being lost.** The pointer dispatches identical events in solo, host and guest; `_input` sets the press online with a frame number; the step loop hands `bits=512` to the engine at `normal_duel.gd:604`. The modes diverge at `:551-553` - offline returns before the stepping loop with the flag held, online forces `steps = 1` and spends the flag in that frame. Open question, being measured: does that forced step advance the engine, or is the press spent on a step the engine did not ask for.
- **Horus.** Eight cards in the pool, all present. The four "of Horus" monsters (Imsety, Hapi, Duamutef, Qebehsenuef) are measured working. The four Black Flame cards (Boss, LV4, LV6, LV8) are present with handler arms that can be pointed at line by line, but not shown reached - present-but-unproven. Note: `custom_effects_horus.gd` handles 3400-3408, NOT the Black Flame cards, which live in `custom_effects_monsters_1.gd` and `custom_duel_ops.gd`.
- **Valkyrie.** 43 clause rows across 14 cards. 8 landed (3902, 3906 x3, 3907 x3, 3914 clause 1). 35 left, of which 3 need engine work and 8 have no code at all. The uncomfortable number: almost no clause in the set has been shown able to fail, because every control is a different board rather than the same cell with the clause deleted.
- **The mobile press is a canvas-scaled pointer, not a native touch.** Confirmed again while chasing the selection complaint.

## Being worked on right now

- **Nothing on Arabic translation.** The sweep was cancelled when the finding behind it was withdrawn. The only thing still worth having is whether any string is genuinely half translated through the real call (`keep_marks` true), which nobody has measured.
- **The target prompt** - hot-seat run that produces the chain prompt through the engine, then the captured text on 1.3.7 and 1.3.10. 1.3.5 cannot be checked out: there is no such tag.
- **The engine-boundary measurement** for online input - per-frame `executed` and `cursor_action` after a press, both modes, plus outgoing ops.
- **Skyscraper** - not yet measured on 1.3.7. The field-spell lane owns it.

## Still open from earlier, unchanged tonight

- Hand-trap activation online, waiting on his device test.
- Duel timer: the idle opponent wins on expiry.
- Deck import silently re-homing a card by its own kind.
- 57 duplicate card rows in the database.
- The 125 dead cards that print an effect with no handler.
- Six engine gaps that block whole classes of card.
- Cloud save sync reworked onto something every player can use.
- `set_allow_copy` wiping `Online.profile` when the relay answers without a player object - this one blocks any relay deploy.

## Harness

- Pin moved to `53cd715d` @15,703 (`88ccb8f1`, JSON gate) and then to `2c353399` @15,703 (`b335c004`, the `pump_entries=` rename).
- `pump_entries=` now says what it counts: it counts entries into the pick pump, not answers delivered. Delivery is credited in six places and shows in the `credited_*` fields.
- The three-tribute pick rule is going into the harness README beside the fusion `picks` note.

### 11.79 — 10 ديسمبر 2026، 01:15

**الـharness مش شايف الـpresentation، وده يغيّر معنى أي خلية خضراء**
- القياس: print على DuelPresentation.enqueue في مبارزة مشغّلة بالـharness، 4000 فريم، واللعب حصل فيها فعلاً (الكارت 335 و1079 اتلعبت واتحطوا في الـGY، وكارتين للاعب اتدمّروا) — صفر أحداث presentation من أي نوع. نفس الـprint على 1.3.7 في المشهد الحقيقي شاف 17 نوع مختلف. يعني الـharness بيشغّل المحرك من غير الـpresentation node.
- المعنى: أي خلية في الـharness تثبت اللي المحرك عمله، ومتقدرش تثبت حاجة عن اللي اللاعب شايفه. وده بالظبط نوع العيوب اللي بيتشكي منه.
- خلية منفصلة: todo-01M9EH83TPECQQ4FVNZC54JV0J. أول تحقق مفتوح: هل قياس Skyscraper كان harness ولا مشهد حقيقي.
- الأهم: صفرين اتسجلوا قبل كده — واحد عن أمر 0x1e وواحد عن التبريق — بقوا **void**، مش دليل، لأنهم اتقاسوا بأداة مش شايفة الطبقة اللي بيسألوا عنها.

**صندوق الحوار في المبارزة: 255 نص مش عربي كامل**
- الرقم 4056 اللي كان ماشي **مسحوب**: حوالي 3700 منهم placeholders مكتوب فيها reserved ومحدش بيشوفها.
- الرقم الحقيقي 540: 189 نص نص-نص (عربي وإنجليزي في نفس السطر) و351 من غير عربي خالص.
- التوزيع حسب مكان الـlookup: صندوق الحوار 255 (152 نص-نص، 103 من غير عربي)، الشيتوريل 102 (36 و66)، رسايل سريعة محتملة 23، و160 من غير lookup في الكود.
- الـ189: 152 في صندوق الحوار، 36 في الشيتوريل، 1 في الـ160.
- ملف لكل نص: dlg_surface_split.tsv، 540 صف، md5 1348894de79be52d5d7d4b7c44620a50.
- اتقال للاعب على 87588406 وسُئل يبدأ ولا لأ. مفتوح: todo-01M9EGNH1V8Z0NH24Y64DPZHAS.

**البطاقة اللي الخصم اختارها لازم تبرق**
- طلبه بصوته (87656284، 42 ثانية): لما الخصم يفعّل سحر ويختار بطاقة سحر عنده أو وحش عنده، مش بيبان اختار أنهي واحدة، والمفروض المختارة تبرق قبل ما يقرر يسلسل.
- معروف بالقياس: highlight_card بيتولد من مكان واحد بس، DuelPortA.f407190 لأمر 0x1e، وبيتوسّع في duel_presentation.gd:766. وسؤال التسلسل مش بيعدي على المسار ده أصلاً — حوار عبر answer_dialog() من مسار 0xa11620 في duel_port_b.gd:279.
- الـinstrument اتثبت: الـmask كان 0x1f وده غلط، الأمر في أقل 12 بت، و0x1e اتولّد يدوياً والـprint اشتغل مرة واحدة.
- لسه مفتوح: census في المشهد الحقيقي، بأنواع الـpresentation المختلفة بأعدادها، عشان نعرف إذا كان فيه حاجة أصلاً بتشتغل لحظة اختيار التارجت.

**باتشات الـharness، مقبولة ومش مدفوعة**
- god_core_pick (الكونترول اتصلح + البيك الرابع) 989064361844192dff4b37b07fa290c2، 98 سطر.
- dlg_answer كإجابة معلنة aac79586 -> b05ad1283e7d5c512cfec0a310ae2e1d، 64 سطر.
- god_nonegate_a البيك الرابع 3bc23661ea875023516f2a2df66e93a7، 78 سطر.
- شيل check_in_handler الميت 7e5b5ada33b99033acb334886dfa3cda، 65 سطر.
- كله متحقق بالـmd5 والسطور وسلسلة الـindex. Ra اتسجل UNMEASURED لأن المحرك بيسيب سؤال تاني مفتوح.
- PF31 مقبول: pre-flight يرفض act key مجهول بالاسم + الخلية + السطر.
- check_in_handler اتشال لأن الفحص اللي كان بيحرسه بقى unconditional في 6261-6264.

**msg -1**
- prompt بـmsg -1 معناها مفيش مدخل في جدول الحوار، يعني اللي اللاعب بيقراه هناك مش نص مترجم أصلاً. بيتقاس دلوقتي: إيه النص اللي بيوصل الشاشة، وهل ينفع يترجم بالطريقة الحالية. لو كل msg -1 إنجليزي، دي فئة كاملة مش عدد نصوص.

### 11.80 — 10 ديسمبر 2026، 01:36

**شيري-بيك متوافق عليه مش شيري-بيك واصل**
- اتطلب cherry-pick لكوميت ecc51bd6 ("engine: Union substitution on the battle destroy route") مع خليته zz_engine_gap_union_battle.json على release/1.4.1. الكوميت مش موجود في أي ref: بعد git fetch origin --prune، الأمر git cat-file -t ecc51bd6 بيرجع "Not a valid object name"، وgit ls-remote origin (454 ref) مفيهوش الشا ده ولا فرع للّين. والخليّة نفسها مش موجودة في أي ref: اللي في شجرة الـrelease أربع خوات بس (zz_engine_gap_battle_phase، zz_engine_gap_src_cid، zz_engine_gap_summon_source_native، zz_engine_gap_summon_source_read).
- السبب: الفرع اللي اتعمل عليه الشيري-بيك (مقطوع من 587066c5) موجود في sandbox اللين بس ومتدفعش. إنه مايدفعش على خط الـrelease صح، بس معناه إن الكوميت مكانش قابل للوصول من أي مكان تاني.
- الدرس: الشيري-بيك المعتمد مش شيري-بيك واصل لحد ما الكوميت يبقى reachable من ref حد تاني يقدر يعمله fetch. متحقق في sandbox ≠ متشحن، والاتنين اتخلطوا حوالي أربع دقايق.
- تحقق مستقل على النسخة المدفوعة: origin/build-135 (ba3f02e0) مش ancestor لـrelease/1.4.1، و82e73baf و9fbf3091 الاتنين ancestor — يعني الكوميت ده كان هيضيع فعلاً.
- الحالة: مفيش دفع للشيري-بيك، ولا build اتقطع. الطريق للفك: اللين يدفع lane/engine-union-2026-12-10 على ecc51bd6، أو الباتش يوصل مرفق بالـmd5 ويتحقق بنفس طريقة باتش اللمس (pre-image، post-image، apply --check، ملف واحد).

### 11.81 — 10 ديسمبر 2026، 01:41

**تالت مرة الليلة: باتش لشغل أصلاً على خط الـrelease**
- الحالات التلاتة: (1) parentage release/next — الفرع اللي المفروض الـbuilds تطلع منه كان ancestor لـfefcea0b، يعني build منه مايحتويش 1.4.1 أصلاً؛ (2) كوميت الاتحاد ecc51bd6 — stranded على build-135 ومش ancestor، يعني مكانش هيشحن؛ (3) باكدج الدمج b5a3cc15 — إعادة قص لشغل موجود على release/1.4.1 في e780b6db، بنفس البلوبات بالظبط: extra_card_effects.gd عند db854f84 والخليتين عند e0f92709 و8176cafc، ونفس الشكل 3 ملفات و382 سطر.
- التوقيع اللي بيكشف الحالة (3) من غير ما تشغّل أي حاجة: في نفس الـapply، "patch does not apply" على ملف موجود + "already exists in working directory" على ملف جديد. الاتنين مع بعض معناهم إن الباتش إعادة قص، مش تعارض.
- الفحص اللي كان هيمنعها: git ls-tree origin/release/1.4.1 -- <path> ومقارنة بلوب الملف بالـpre-image أو الـpost-image اللي الباتش نفسه بيقولهم. السطر الواحد ده بيوفر run كامل.
- السبب المشترك في التلاتة: لين شغال من build-135 أو من worktree قديم ومش سائل خط الـrelease فيه إيه أصلاً.
- الحالة الرابعة (0003 من لين البطاقات الميتة): الباتش اتقص على نسخة أقدم من نفس الملف، مش على فرع تاني. البلوب اللي الباتش بيسميه pre-image (0c81dc84) موجود فعلاً في الكلون، وبلوب الـtip هو 7fa371d99f3834cf3a6a1aa9b257a9c26676fc9f، وduel_harness.gd على release/1.4.1 متقدم 549 سطر و12 حذف عن build-135 (ba3f02e0). التوقيع هنا مختلف عن التلاتة: "patch does not apply" من غير أي "already exists"، ووجود البلوب في الكلون هو اللي بيخلي الحالة تشبه التعارض وهي أساس قديم.

### 11.82 — 10 ديسمبر 2026، 01:44

**برومبت تسجيل الدخول في اللانشر: سبب شكوى «بضغط مكان فاضي عشان أضغط أونلاين»**
- البوابة `not is_logged_in() and not startup_prompt_dismissed`، والتاني متغير in-memory، يعني التخطي بينسى مع كل تشغيل.
- متقاس end to end مع control arm على نفس اللانشر ونفس النقطة: online_pressed=0 والفلاج false، وonline_pressed=1 والفلاج true.
- البانل مقروء: «تسجيل الدخول · Yu-Gi-Oh! Online»، زرار Google، صف تسجيل دخول مباشر، و«تخطى (العب أوفلاين الآن)» تحت. على 720x1280 البانل من حوالي y=505 لـ810 وزرار أونلاين عند حوالي y=850، يعني البانل مش مغطي الزرار — الـbackdrop اللي بيغطي الشاشة كلها هو اللي بيغطيه.
- شكل الغلطة: تلات من أربع شكاوى في الليلة دي كانت touch bug والرابعة لأ، وأول تفسير للرابعة (صندوق لغة) اتقتل بالكود.

**جدول مسارات التدمير (أكتر حاجة قابلة لإعادة الاستخدام من الليلة)**
- banishes_on_leave عدّاد per-(player, card id) في custom state، بيتاكل مرة واحدة بأول removal بيقراه، ومتسلّح في مكانين بالظبط: custom_card_effects.gd:1952 لـ3709 وcustom_effects_monsters_2.gd:2095 لـ3256، وبيتقرا من duel_port_a.gd:574 جوه f4052b0 (0x79) ومن duel_prims.gd:493 جوه f544300 عن طريق banishes_on_leave_entry. أربع مسارات تدمير، وكلها متغطية.
- union_equipped فلاج زون بيتقرا في بلوك الـequip في destroy_zone وفي مدخل _m_battle_destroy عند duel_port_m.gd:1330، ومش بيتقرا في f54de00، يعني التدمير بفعلات أصلية مش بياخد substitution بينما القتال بياخده. ده المفتوح.

**التعليق اللي كان بيغطي على الحقيقة**
- كوميت متوافق عليه ضاف تعليق في duel_port_e.gd:69 بيقول إن Union substitution «لازم تكون هنا» وإن الدالة دي «الموقع الوحيد اللي كل مسارات التدمير بتوصله ... battle f54cf50 -> 0x7a -> هنا». الاتنين غلط: الحاجز مش موجود، والقتال مش بيوصل f54de00. تعليق بيوصف موقع مش موجود أسوأ من مفيش تعليق، لأنه اللي بعده هيثق فيه بدل ما يقرا الكود. نفس الجملة الغلط كانت أصلاً في duel_port_a.gd:570.

**3275 Bubble Blaster**
- مترابط بنفس طريقة Black Pendant، المتوقع 1600 المطبوع، اللي حصل 800، على نفس اللوحة اللي Black Pendant بيقرا فيها 1300 أخضر. ده قياس مش differential، وسؤال التنشيط لسه مفتوح، فمش «مكسور» — هو «الـ+800 المطبوع مش بيحصل على المسار المقاس».

**الأربعة بتوع Horus**
- كلهم مقاسين وشغالين مع counterfactuals: 2590 gate، 2591 evolve، 2592 مناعة سحر ضد Dark Hole بيدمّر وحش عادي في نفس الحل، 2593 negate على سلسلة مع Trap مرفوض ككنترول.
- متقاسين على harness 8db49fa9 عند 15,250 سطر، والخلايا على 3ba55261/b5a3cc15. الـharness على الـrelease هو a878c9c8 عند 16,151، فمستنيين re-run ومينفعش يتكتبوا شغالين في الـbuild.

**Fixtures**
- spellimm.json وخليتي HOR1/HOR2 مش بيطبّقوا Baou equip. ده تالت fixture مستعار الليلة يدّي verdict عن الـfixture بدل الكارت، يعني pattern مش سوء حظ: يا إما يتصلح يا إما يتكتب marker في أول الملف إنه مكسور.
- ملاحظة ترتيب: ترتيب الكوميتات في اللوج مش الترتيب المقصود. hint-gap (05e1c58e) وملاحظات 11.82 (48d1ac9d) تحت 4 و5 و6 (f4af76e1، 11388300، 324f5d7b) لأن الكيو وقف عند الباتشات الناقصة. المحتوى واحد لأن مجموعات الملفات منفصلة، بس اللي بيقرا اللوج بعد ستة أسابيع مايستنتجش تسلسل غلط.

### 11.83 — 10 ديسمبر 2026، 01:54

**تلات مصايد من الليلة، كلها بتضيّع ساعة وبتشبه عطل في الـharness**
- worktree جديد من نص الـrelease مفيش فيه `.godot/global_script_class_cache.cfg`: كل class_name بيفشل في الـparse («Identifier BuildInfo not declared»، «Could not find type Layout»)، والـharness مش بيطبع ولا خلية، والاتنين بيوصلوا الـ120 ثانية بلوج فاضي. نسخ الملف ده لوحده من worktree اشتغل قبل كده بيصلحه. ده التالت في نفس العيلة: worktree جديد، import cache، ودلوقتي class cache — لما run يطلع مفيش فيه أي حاجة خالص، اتأكد من التلاتة قبل ما تقول إن الـharness مكسور.
- mutation بيمسح الكارت اللي الـact بيسميه مابيختبرش الكارت، بيختبر الـfixture: تصفير hand slot 0 (0xa11fb8) عشان الكارت المسمى يختفي بيلغي الـstep قبل ما يشتغل، والخلية بتطلع NO_DECLARED_CLAIM بجاردين بدل ما تقيس أي حاجة. غيّر التكلفة، مش الكارت.
- لوحة preequipped بتثبت إن فعل الكارت بيتطبق، مش إن اللاعب يقدر يوصله. fixture بيكتب equip link مباشرة بيدي لوحة شكلها صح وخلية خضراء، والكارت ممكن يبقى مش قابل للتفعيل أصلاً — وده بالظبط اللي طلع عليه 3275.

### 11.84 — 10 ديسمبر 2026، 02:12

**الشحن:** مفيش بيلد جديد من 1.4.1. اللي دخل الفرع بس اتسجل بشعبه تحت.

**دخل فرع الإصدار النهاردة (مش بيلد):**
- إصلاح لوحة الأرقام تحت الكارت في الملعب — `7700dba5`. الكارت كان بيقرأ قيمة المحرك اللي مبتشيلش تبديل Ojama Country، فاللاعب كان شايف 1800/1500 واللعب بيتحسب على 1500/1800. دالة جديدة `country_swap_stats` في `custom_ojama.gd` ونداء واحد في `duel_card_stats.gd`، 24 سطر داخل و4 خارج. أحمر على الشجرة النضيفة، أخضر على نفس اللوحة، والكنترول (2686 لوحده من غير Field Spell) متطابق بكسل-ببكسل قبل وبعد.
- حزمة الهارنس `--goto` والأعلام — `b9c3ca21`، `1c86677e`، `bdcd09bd`. اتحققت من العنوان اللي الباتش متعلق بيه قبل التطبيق (`## The setup guard...` عند 2093)، و`net_client.gd` بقى `d0805540`. خلايا الاتحاد على التب الجديد: EXIT 0، اتنفذ 2 من 2، أخضر، TIMING CLEAN.
- Neo-Spacian خمسة — `fa6abb5e`، +675. الفيكستشرين أخضر. التاني بيرفض في الهيدلس ("declares 5 cell(s) that need a player answer and this run has no display") وبيشتغل تحت xvfb في 72.7 ثانية.
- قاعدة تثبيت الهانك — `6a0c7c81`، قسم في README. التب بقى `6a0c7c81`، README 2,354 سطر.

**اتصلح في الليل ده (مقيس):**
- سببين اتنين لباتشين ماتوا في ساعة واحدة: هانك مثبت على آخر الملف بيموت مع أي إضافة بعده. التثبيت الصح على عنوان موجود بالفعل، واللينة اللي ماسكة التب تقدر تعمله grep قبل التطبيق. القاعدة اتكتبت في README.
- 2578/2601 مش فحص نوع كارت. النص المطبوع في التلات لغات بيقول "while this card is a Continuous Spell" والهاندلر بيلف على المناطق 5-9 بس، فالبوابة غلط من الأصل والصح حذف مش شرط منطقة. التقسيم الصح بقى 9 حذف + 3 نقل فرع، مش 11 + 1. الجدول الجديد `6d7de66d` بيحل محل `e0d6e609`.
- خلية 3539 بقت موجودة وبتقيس الغياب نفسه: نفس الكارت مكشوف في منطقة وحش ومفيش Skill Drain، والمطلوب إن التأثير ميفيرش — ده اللي بيخلي الحذف حذف مش شرط منطقة.
- تلات حراس على مسار واحد: العدّاد بياخد `destroy_zone` والبوابة على `f54e250` اللي بيوصلها `native_destroy` بس. يعني العدّاد مش بيمر على البوابة خالص — السؤال الحقيقي بقى هل `destroy_zone` بيحترم المناعة أصلاً.
- حارس `reward_modals` أسنانه على صيغة واحدة من اتنين: لو رجّعت البحث المبطّن بس الاختبار بيفضل أخضر لأن مفاتيح الباك مش مبطّنة. الصيغة النضيفة هي اللي بتقيس.
- تله كمان في الهارنس: لامبدا متعددة السطور وبعدها وسيط تاني = "Expected closing )" والشجرة كلها مبتتحملش، وده بيبان زي شجرة بطيئة من غير FILE START. اتصلح في إعادة قطع Neo-Spacian.
- خطأ مني: قلت للينة إن سين متسجل في الـimport هما اللي بيمنعوه — العكس صح: السين غير المسجل هو اللي بيشتغل. اللي بيمنع السكربت إن أول `await` على WebSocket مش بيوصل.

**العدّ (تصحيح رقم مش رقم جديد):**
- HERO 35: 76 خلية مش 74. 54 أخضر، 6 أحمر، 16 غير مقيس. القديم 74/54/6/14 كان بيعد صفوف (114 صف لـ76 نص، 31 نص اتقاس على تبين). الأحمرين على 3215 و3235 اتسموا تاني بدل ما يتخفوا: واحد بيقيس حد الكومة مش الكارت، والتاني خلية مسار.
- كارتات HERO اللي اتصلحت بعد 1.3.7 بقت خمسة: 3201، 3265، 3277، 3186، وكلهم بفيكستشر متطابق.
- كشف اختيار اللاعب: 179 ملف كلهم ليهم صف قياس. 108 كامل، 71 مقطوع بالنافذة، 87 أخضر، 57 فيه أحمر حقيقي (114 أحمر)، 64 خلية غير مقيسة. عيبين حقيقيين: 3256 و3187. بس 28 ملف اتوضع له تصنيف — الباقي لسه مقيس ومش محكوم.
- عربي: الـ24 بقوا 23. 563 مش عيب. 42 اسم مستعار (منهم 8 أسماء البوس المتعمدة)، والربط بالباسورد مش أمان لأن 6 صفوف بيرجعوا الكارت نفسه. الخريطة هتتكومّت في الشجرة مع باتش الـ84.
- 13 كارت مذكورين في الأوصاف ومش موجودين في الباك خالص (Shining Sarcophagus لوحده 8 مرات). ده وسّع صف الكارتات الغايبة من 3 لـ13. كارتين في الباك (2582 و2638) مش بيشتغلوا أصلاً بسببه.

**شغال دلوقتي:** خمس خلايا بوابة Skill Drain في worktree على `d1d791c4`، أحمر الأول وبعدين الباتشين 0001/0002 وبعدين أخضر. وعربي: 23 نص مستنيين قياس العرض في لوحة التفاصيل قبل ما ينزلوا.

### 11.85 — 10 ديسمبر 2026، 03:15

**الشحن:** مفيش بيلد جديد من 1.4.1، فمفيش حاجة تتشطب النهاردة. القسم ده نتايج بس.

**ليه المحرك بيتقدم خطوة واحدة كل فريم مرسوم — والسبب مش الساعة:**
- ساعة لوب الخطوات كريمة وبالوقت: `_engine_clock += NativeClock.ticks(vis_delta) * engine_scale` وبسقف `4.0 * engine_scale`، و`NativeClock.HZ 30`، وحد اللوب `maxi(steps, 6)` — يعني على فريم 182 مللي ثانية عنده 4-6 خطوات متاحين.
- بياخد خطوة واحدة لأن اللوب بيقف كل فريم عند حارس بتات الأكشن `(_duel.m.u8(0xa13408) & 3) != 0`. البتات دي بتتكتب في `duel/core/duel_port_l.gd` (بت 0 عند 1082 وبتتمسح عند 1094؛ بت 1 بتتظبط وتتمسح 1058-1104، ASM `569d5b`، متتبعة بـFrida في 2026-10-08) وبتفضل مرفوعة طول ما فيه أمر محرك شغال.
- متقاس على تفعيل: تسعة فريمات ميتة في تلات فراغات بتلاتة، كل واحد خارج من الحارس ده، البتات `0x0f` وبعدين `0x0d`.
- يعني الفريمات الميتة مربوطة بأمر في الطريق، مش بالرسم. والتكلفة متسقة مع الجهاز: فريم مرسوم واحد لكل خطوة محرك جوه الأمر، حوالي 16.7 مللي في 60fps وحوالي 50 مللي في 20fps.
- النتيجة اللي تتحمل مع أي تقدير زمن في المشروع: الريج عندنا شغال 5.5 fps بـsoftware GL، فمش بيقول أي حاجة عن تليفونه، وأي رقم متاخد من الريج بيبالغ في تكلفة الفريمات الميتة بنسبة الفرق في الفريم ريت.
- وكمان بيلغي الاستنتاج القديم إن اللوب كان واقف على حدث بصري: البريكة دي مش بتضرب غير لما يبقى فيه حاجة متجدولة للرسم فعلاً.

**نتيجة سلبية، محفوظة عشان محدش يعيدها:** تخلي بريك جمع الرسم مشروط بـ`_visual.busy()` مغيّرش التتبع بأي حاجة. البريك ده مكانش هو المحدد على المسار ده. الباتش والنتيجة محفوظين في `/downloads/collapse-attempt-ineffective-e8afb50f.patch`.

**الضغطة الضايعة في السامن — الميكانيزم اتسمى والإصلاح اتقاس:**
- `core/mobile_pointer.gd` دالة `_has_right_action()` بترفض قائمة الأكشن اليمين طول ما `_visual.busy()` بترجع true، والضغطة اللي بتيجي في الوقت ده بتترمي عند التسليح ومفيش حاجة بتعيد تسليحها — في حين إن مسار الإدخال بتاع المحرك نفسه بيعمل buffer (`PRESS_BUFFER_MS` في `normal_duel.gd` حوالي 532).
- القاعدة الواحدة دي بتفسر كمان ليه التفعيل والسامن بيتصرفوا غير بعض: أنيميشن `card_effect` سبعتاشر خطوة وبيخلص في 2-4 فريمات فالريل بييجي بعدها والقائمة بتفتح، والسامن تلاتة وتلاتين خطوة ولسه busy وقت الضغط ووقت الريل فمفيش حاجة اتسلحت.
- الإصلاح المتقاس على فرع: الضغطة بتتحفظ والقائمة بتفتح لما الأنيميشن يخلص، والأنيميشن مش مقصوص، وستة فريمات قبله وبعده متطابقة. مش في 1.4.1 ومش على فرع الإصدار.

**حدّين لسه مفتوحين، متسجلين مفتوحين مش متصلحين:**
- نافذة الـbuffer 1000 مللي من الضغطة، وأنيميشن السامن حوالي 1.1 ثانية بالوقت الحقيقي، فضغطة في أول عُشر ثانية بتنتهي قبل ما الأنيميشن اللي اترفضت عشانه يخلص.
- ضغطة بتيجي والمحرك شغال ومفيش أنيميشن شغال (busy false، wp false) لا بتتحفظ ولا بتتقبل — الفراغ بين الفريم اللي المحرك طبّقه وبداية الأنيميشن، لسه ضغطة ضايعة، والميكانيزم بيتكتب قبل أي باتش. (غير مقيس)

### 11.86 — 10 ديسمبر 2026، 04:06 — تصحيحات على السجل: q21 مش docs-only، و«مش موجود» من غير ls، والباتش يقول اتقطع منين

> **ترقيم:** القسم ده اتكتب على `18e30f90` وكان آخر رقم في الملف ساعتها **11.76**. اتنزل هنا برقم **11.86** لأن آخر رقم على `release/1.4.1` هو **11.85**، ومفيش أي رقم قديم اتغير.

- **q21 مش docs-only:** الكوميت `9a14cd9d` على `docs/hero97-matrix` مش مستندات وبس. الباتش بيعيد تسمية خليتين وبيضيف note على كل واحدة: خلية **3215 Grandmerge** (خلية الـpile، عشان تقول إنها بتقيس حد الـpile مش الكارت) وخلية **3235 Necroid Shaman** (خلية route، بتفضل حمرا بالتصميم). المحتوى سليم زي ما هو، اللي غلط وصف الكوميت.
- **«مش موجود» تتقال بعد ls على كل شجرة:** `hero97_attack_gate.json` اتكتب عليها **does not exist in either cut**، وهي موجودة في كت 1.3.10 والتيب (أضافها `cb0fffd9`، 249 سطر، md5 `aef5bf6f`) ومش موجودة في كت 1.3.7 بس. على 1.3.10 (harness `a878c9c8`، 16,151 سطر، display=X11): **5 خلايا، 5 GREEN، 0 RED، rc=0، asserted=18، trailer نضيف**، وفيه شاهد البوابة اللي بيعدّي وأربع رفضات (3215 Grandmerge، 3157 Knospe، 2669 Toon Dark Magician Girl، 2616 Mirror Force Dragon) كلهم واقفين. القاعدة: أي «مش موجود» أو «مستحيل تتعمل» تتقال بعد ls على كل شجرة بالاسم بالظبط، لأنها من نفس عيلة الأخضر اللي مابيثبتش حاجة: ادّعاء عن الغياب من غير فحص.
- **الباتش يقول اتقطع من أنهي شجرة:** باتش إصلاح سطر واحد في الهارنس اتقطع على `build-135` ومش عارف يتطبق على `release/1.4.1`، لأن hunk 1 متعلق بشكل مش موجود في الشجرة دي: تيب الـrelease فيه اتنين `_cell_answers_declared` مش واحد. التطبيق النضيف على شجرة اللي قطع الباتش **مابيثبتش حاجة** عن أي شجرة تانية، فالباتش يذكر الشجرة اللي اتقطع منها في رسالته.

### 11.87 — 10 ديسمبر 2026، 04:22

**الشحن:** مفيش بيلد جديد من 1.4.1، فمفيش حاجة تتشطب. اللي دخل فرع الإصدار النهاردة اتسجل بشعبه تحت، وتيب `release/1.4.1` بقى `829b3af1`.

**1) إصلاح ترتيب الهارنس — أهم حاجة في الليل، لأنه بيغيّر معنى أرقام اتكتبت قبله.**
- `_dlg_seen` و`_prompt_log` كانوا بيتصفّروا **بعد** snapshot الـ"قبل الفعل" (بعد `_check_act_kind_known`)، فـ`p0.dlgseen` و`p0.listloc` و`p0.listcount` كانوا بيقروا قيمة الخلية اللي قبلها، والمفتاح الحيّ كان بيتقال عليه إنه already holding its expected value فيطلع UNMEASURED.
- كوميت `77696299` على `release/1.4.1`: الهارنس `2a814755` → `f0216ea729f3be019ff924cb58db0a3c`، 16,267 → 16,270 سطر، 5 داخل و2 خارج، مفيش إعادة تسمية ولا refactor، و`_auto_implicit` مكانه ما اتغيرش.
- الدليل (قياس لينة HERO على شجرتها، مش أنا اللي رنّيته): خلية 1 في `hero_removal_2` على المفتاح `p0.dlgseen == 1` كانت UNMEASURED على `2a814755` بـ"every asserted key already held its expected value before the act (6 of 6)"، وبقت GREEN على `f0216ea7` على نفس اللوحة ونفس الملف، وخلايا 0 و2 GREEN، والكنترولين ALREADY-WORKING فضلوا UNMEASURED.
- **النتيجة:** أي UNMEASURED قديم على `dlgseen` أو `listloc` أو `listcount` كان متقرّي ضد الخلية اللي قبله، فلازم يتقرأ تاني على الهارنس الجديد ومش ينقل كرقم.

**2) `git apply` بيرجع 0 ومالوش أي أثر — فخ في الأداة اللي بتنزّل الإصلاحات نفسها.**
- باتش سطر واحد في الهارنس اتعمله `git apply` فرجع 0 وطبع `Skipped patch 'game/tests/duel_harness/duel_harness.gd'.` والملف ما اتغيرش، لأن الـalready-applied heuristic شاف السطرين المضافين موجودين في مكان تاني في نفس الملف. `patch -p1` طبّقه نضيف.
- اتأكدت بنفسي على شجرة عند `2a814755`: `git apply --check -p1` رجع 0 وطبع `Skipped patch`، و`git apply -p1` الحقيقي كمان رجع 0 والهارنس فضل `2a814755`.
- **النتيجة:** rc=0 من `git apply` مش دليل على إن حاجة اتعملت. الهارنس كله موجود عشان الأخضر اللي مابيثبتش حاجة، والفخ ده نفس العيلة، بس في الأداة اللي بتشحن الإصلاح.

**3) الخلايا الأربعة اللي كانت مقصوصة اتقفلت، والفيكستشر اتكومّت (`6c0349c2`).**
- `zz_blackflame_2592_2593.json` (md5 `4db53af8`) مكانش على الفرع أصلاً، يعني خمس خلايا رنّت وملهاش سجل في أي مكان — وده بالظبط اللي بيضيع مع أول restart.
- الرن على الهارنس `f0216ea7`: 5 خلايا، 5 GREEN، 0 RED، asserted=8، `EXIT code=0`، TIMING CLEAN، 78.2 ثانية.
- الخليتين المضادتين هما اللي بيخلوا الزوج قياس: نفس الـDark Hole بتدمّر وحش عادي (1255) ومابتلمسش 2592، وTrap عند `chain_negate` مرفوض وSpell مقبول. من غيرهم كانوا يبقوا أخضرين ممكن يعدّوا على بوابة بترجع true لكل حاجة.
- **تصحيح:** "1 من 5 والباقي اتقطع على الـwall clock" كان الـtimeout بتاعي أنا، مش صفة في الخلايا؛ الملف كله 78.2 ثانية وأطول خلية 20.2.

**4) HERO Medal 3690 عيب كارت (مش مقيس عندي).**
- المفروض إنه لما يتدمر بتأثير كارت الخصم يتشال وياخد مكانه في الـDeck ويتسحب كارت، لكنه بيروح الـGY. الـresolver بيتدخل و`_find_in_gy` مابيلاقي حاجة لأن destroy hook بيضرب قبل ما الكارت يبقى في الـGY.
- الحصر: تلات كروت بتعمل GY self-lookup جوه destroy hook — 3141 حلّتها بـ`state()["bb_pending"]` deferral وبتعليق بيقول ليه، 3269 فاشلة بأمان ورا guard، و3690 الوحيد اللي مفيهوش ولا واحدة.
- مش متصلح، ومش اتقال للاعب. الإحالة اللي وصلتني (`duel_port_e.gd:133-136`) مش مطابقة لملف `release/1.4.1`: عندي في المدى ده جدول عناوين، مش التعليق. الرقم من شجرة تانية، والقياس نفسه من لينة HERO.

**5) قاعدة الغياب اتشدّت بخمس حالات في ليلة واحدة.**
- "does not exist in either cut" وهي موجودة على 1.3.10 وما بعدها وبتغيب بس في 1.3.7؛ تلات أسماء ملفات "مش في الشجرة" وهي موجودة في مسارات مش الجذر؛ باتش "بيتطبق نضيف" على شجرة تانية؛ وستور "مش موجود" لأن الـgrep استخدم أربع كتابات لـ`per_duel` والشجرة بتسميه `opd`.
- **الصيغة المشددة:** ادّعاء الغياب قيمته بقيمة الكلمات اللي بحثت بيها. الـgrep اللي رجع صفر دليل على الـpattern بتاعك، مش على الشجرة.

**6) حقيقتين في الهارنس، كل واحدة منهم تمنع رن ضايع.**
- `special_summon` كـact بتحط الكارت من الـpile عن طريق `CustomCardEffects.special_summon` (duel_harness.gd:9952) ومابتناديش `on_summon_or_flip` خالص، فخلية عايزة summon trigger مش هتجيبها من الـact ده. نداءات الـtrigger في الملف (5209، 7014-7015، 7278، 7966، 8317) كلها مسارات تانية. الأرقام اللي وصلتني (1246/1277) على التب ده سطور pre-flight، مش الـhandler.
- رن مفتوح في الخلفية مش بيتموت لما الـbash call يرجع، والـGodot guard بيرفض اللي بعده بـ`1 other Godot process(es) alive ... Nothing ran, no number produced`. الـguard صح؛ الغلط إنك تطلق رن تاني بدل ما تقرا اللوج الأول. حصلت معايا النهاردة.

**7) جدول القراء.**
- `_query()` في الهارنس الحالي `f0216ea7` من 11842 لـ12193، وجواه `match` فيه **73** حالة (case labels)، مش الخمسة اللي الـREADME كان بيسميهم. فرق أرقام السطور (+3) جاي من إصلاح الترتيب في البند 1 (كانت 11839–12190 على `2a814755`).
- **النتيجة:** الخمسة دول مدخلات في الجدول، مش الـvocabulary. أي حد بيختار مفتاح من الليستة القديمة بيختار من الليستة الغلط.

### 11.88 - 10 ديسمبر 2026، 04:32

**أربع حاجات من شغل Denier 3207، كلها اتقاست على `release/1.4.1` عند `cd1130a9` بالهارنس `f0216ea7` (16,270 سطر).**

**1) أرقام `action` في `core_hand_action` أفعال، مش تتابع: 0 استدعاء عادي، و1 مش استدعاء خالص.**
- أول نسخة من `zz_denier_3207_top.json` كتبت `"action": 1` على وحش في الإيد، فطلعت RED بـ`p0.field.0` = 0، والـ`answers` والـ`list_picks` الاتنين `UNUSED DECLARATION`، ومفيش أي نافذة في اللوج. اللي اتقاس فعلاً إن الاستدعاء ماحصلش، مش إن الترigger ماشتغلش.
- الأرقام من الكومنت نفسه عند `duel_harness.gd:6187`: 0 = Normal Summon، 4 = Set، 10/11 = Special Summon (ATK/DEF).
- **النتيجة:** رقم الـaction بيتاخد من المصدر قبل كتابة الخلية. خلية بـ`action: 1` بتفشل بسبب الأداة، والفشل شكله بالظبط زي عيب في الكارت.

**2) خلية الرفض: `expect_can: false` وبس، من غير بلوك `expect`.**
- لو الخلية فيها `expect` والـact اترفض، الهارنس بيقول الحقيقة: `act REFUSED (can_activate=false): ... a claim that is never read must not read as satisfied`، والتريلر بيطلع `claim=never_ran`. الفعل اللي ماجاش أصلاً مش ممكن يحقق شرط على البورد اللي بعده.
- الشكل الصح موجود في `bead_persist.json`: `act` + `expect_can: false` وخلاص. ده اللي حوّل خلية `opd_seed` من RED لـGREEN من غير أي تغيير في الكارت.
- وخد بالك: `block_screen` أو `answers` على act مرفوض بيطلعوا `PUMP GAP` و`UNUSED DECLARATION`، لأن مفيش نافذة تستهلكهم. خلية الرفض مابتحطش اختيارات.

**3) `opd_seed` مقروء على 1.4.1 ومش في `KNOWN_KEYS`، ودي حاجتين مختلفتين.**
- الهارنس بيقرا المفتاح فعلاً: `if sc.has("opd_seed")` عند :4148 و`sc.get("opd_seed")` عند :4155، وبيسيد عن طريق `mark_opd`. وفي نفس الوقت الليستة عند :270 فيها `hopt_seed` (المدخل 75) ومفيهاش `opd_seed`، فالخلية اللي بتستخدمه بتتعلّم `UNKNOWN SCENARIO KEY` والبذرة شغالة.
- **النتيجة:** وجود القارئ مش دليل إن المدقق عارف المفتاح. الاتنين بيتشيكوا لوحدهم، والباتش بيضيف كلمة واحدة على ليستة موجودة، مش بيكرر إصلاح.

**4) باتش اتقطع على شجرة غير اللي اتبني عليها: `patch -p1 --dry-run` ثم مقارنة md5، مش `git apply`.**
- `git apply` بيرجع 0 وهو ساكت بيتخطى هانك (11.87 بند 2)، فـrc=0 منه مش دليل على إن حاجة اتعملت.
- اللي اتعمل على باتش Denier: worktree نضيف عند `cd1130a9`، `patch -p1 --dry-run` لازم يطبع `checking file` لكل الخمسة من غير `Hunk #N succeeded at` ولا rejects، بعدين تطبيق حقيقي، وبعدين md5 لكل ملف مطبّق مقارنة بالشجرة اللي الخلايا رنّت فيها فعلاً. الخمسة طلعوا متطابقين: extra_cards `b657d38b`، monsters_1 `57911982`، الهارنس `ce8ffe5d`، الفيكستشرز `d6299b06` و`d8b637d1`.
- **النتيجة:** ده اللي بيفرّق بين «الباتش بيتطبق» و«الباتش هو اللي اتقاس». من غيره الأخضر بيبقى لشجرة شبهها، والباتش اللي اتقطع على `build-135` (هارنس 15,614) مش بيقول حاجة عن `release/1.4.1` (16,270).

**5) على Denier نفسه، للسجل.** الصف 3207 **موجود على الشجرة ومش داخل أي بيلد**: مفيش حاجة اتحنّت من 1.4.1، فالباتش على الفرع وخلاص، ومفيش بيلد فيه الكارت ده. الصف نفسه في `extra_cards.json` بـ`pack 0` و`image null`، والخليتين الاتنين GREEN مع خليتي تحكم: تحكم hopt بيمنع حركة الديك، وتحكم opd بيرفض التفعيل. الحدود مكتوبة في وصف الباتش: الشرط الأول بيقاس على فرع الديك بس، وفرعي الـGY والـbanish بيمشوا في نفس اللوب من غير قياس، والنسخة التانية من Denier مابتتاخدش بتأثيرها لأن `DESTINY_HERO_IDS` مبني من البول المتشحّن. العدّ: بطاقات مسلّمة 43، صفوف 42، لأن الصف الدورميّ موجود في الجدول ومش متشحّن.

### 11.89 - 10 ديسمبر 2026، 05:22 — تصحيح على السجل: أربع كوميتات اتسجلت إنها اتعملت وهي مش على خط الإصدار

**1) الادّعاء، والواقع، وفحص المحتوى.**
- في السجل ده اتكتب إن fade gate، وHUD التايمر ومعاه البروبين بتوعه، وإصلاح Ojama Country — الأربعة "اتعملوا". الكوميتات: `d17c9d96` (fade gate)، `935c6699` (HUD التايمر)، `d4100304` (البروبين)، `e3e43ee3` (Ojama Country).
- الواقع: ولا واحد فيهم ancestor للتيب `08cf7fe0`، بالـ`git merge-base --is-ancestor` مش بالاسم.
- وفحص المحتوى كمان، مش التاريخ بس: كل سطر مضاف في الكوميت طوله 15 حرف أو أكتر اتدوّر عليه في نسخة التيب من نفس الملف. النتيجة صفر: fade gate صفر من 16، وHUD 26 سطر صفر منهم، وملفات البروبين الأربعة مش موجودة على التيب أصلاً، وOjama سطر واحد من 18 (سطر سياق). يعني مفيش واحد منهم على التيب بطريق تاني.

**2) هما فين فعلاً.**
- `935c6699` و`d4100304` و`d17c9d96` على `origin/hud-timer-off-lp`، التيب بتاعه `cd091f07`.
- `e3e43ee3` على `origin/battle-atk-overlay-switch`.
- والـfade gate موجود هناك بجد: `duel_presentation.gd` على الفرع blob `d34fc855` وفيه 6 علامات `phase_gate_fn`/`_gate_held`؛ وعلى `08cf7fe0` نفس الملف blob `ccd045c0` وفيه صفر، و2543 سطر مقابل 2561 — نفس الـ18 سطر.

**3) ليه حصل، في جملة.** كوميت موجود وبينجح مش كوميت على الخط اللي بيتبني، والسجل عامل الاتنين كأنهم حاجة واحدة.

**4) اللي بيتعمل.** فرع `recover/missed-landings-2026-12-10` من `08cf7fe0`، والأربعة بالترتيب `935c6699` ثم `d4100304` ثم `d17c9d96` ثم `e3e43ee3` — اتعملوا نضيف من غير تعارض في أي خطوة، التيب `211d9e59`. مش مدفوع، ومش هيتدفع ولا هيقرب من `release/1.4.1` قبل ما الاختبارات تخلص.
- `anim_pace_test` على الفرع ده: ANIM PACE PASS، rc=0. بيتشاف كـscene `res://tests/anim_pace_test.tscn`، مش `--script`: الـ`--script` بيفشل بـ`Identifier not found: Audio` لأن `Audio` autoload، والاختبار `extends Node`.
- خلايا Ojama: `ojama_joey_battle.json` اترنّت على التيب وعلى الفرع: 4 declared، 4 executed، صفر rejected، والنتايج متطابقة خلية بخلية (كلها NOT-JUDGEABLE). يعني الملف ده مش بيقيس التغيير ده في أي اتجاه، وقوله "الخلايا عدّت" هيكون كلام فاضي.

**5) `5518e22d` (harness-goto-and-flags).** مش موجود في أي فرع على origin: `fatal: Not a valid object name` بعد fetch لكل الهيدز، وكذلك `5618e22d`. فهو مش في مكان تاني — هو ناقص. التغيير اللي كان فيه لازم يتقطع من جديد، ومينفعش "يتسترجع".

**6) النسخة.** خط `release/1.4.1` في `project.godot` بيقول `1.4.1-ʂĦαdow-android`، وتاج `v1.4.1` بيفصل عند `fefcea0b` والفرع قبله بـ62 كوميت. فسلسلة النسخة اللي في الشجرة مش نسخة البيلد لحد ما العدّاد يتحرك: `game/tools/build_counter.txt` = 7 بيدي 1.4.1، و8 بيدي 1.4.2. العدّاد ماتغيرش، والتاج مش هيتحرك لوحده.

**7) سلّم Skill Drain، للعلم — مقاس ومش مدفوع.** فرع `fix/drain-grant-paths-2026-12-10` من `08cf7fe0`، التيب `135937e1`. الخلية `drain_grant_paths_probe`: عشرة أذرع، وتحكم قبل كل ذراع، ومن غير أي مفتاح mode.
- من غير باتش: خمس أذرع حمرا (1، 3، 5، 7، 9) وخمس تحكم خضرا. تمانية سطور FAIL لخمس أذرع، لأن أذرع 1 و3 و5 بتأكد الشرطين (التدمير والعلم).
- مع `fix-141` وثلاث بوابات كتابة: ذراعين حمرا (7 و9)، 11 تأكيد أخضر، صفر UNVERIFIED. والأعلام في 1 و3 و5 بتقرا `<null>` — يعني البوابات بتشتغل بعدم الكتابة، ومفيش حاجة تانية بتكتب الأعلام دي تحت الـdrain. وفي 7 و9 العلم بيتقرا `true`: منحة السبال مكتوبة وحمايتها بتموت عند القراءة.
- مع رفع القراءة فوق بوابة الـdrain: صفر أحمر، 13 تأكيد أخضر، PASS.
- **النتيجة:** الاتنين اللي فضلوا أحمر في الدرجة التانية هما بالظبط الاتنين اللي رفع القراءة صلّحهم — إسناد بالقياس مش بالكلام. النص المكتوب للاعب في التقرير الصباحي: الـSkill Drain كان بيطفي تأثيرات سبال وتراب مالوش دعوة بيها، ودلوقتي حماية الوحش من التدمير بتقع تحته صح، ومنحة الـField Spell بتفضل.

**8) فخ الشجرة الباردة، في مكان واحد.** اتضاف قسم في `docs/rig-notes/harness-runs.md` بيجمع التلاتة في تشخيص واحد: أسماء autoload مش معروفة وبعدها تعليق عند `platform_input.gd:155`، وأسماء كلاسات المشروع مش معروفة (`DuelVisualMath`، `DuelMem`)، و`_screen_host` بـNil. وكمان طريقتين بيتغلطوا: نسخ الكاش في جذر الـworktree بدل `game/.godot`، وimport بيتقتل (exit 137) بيسيب كاش نصّه مبني وبعدها `Identifier not found: Audio` رغم إن `Audio` autoload معلن في `project.godot:33`.

## 11.90 جلسة 2026-12-10 صباحًا: تسليم 1.4.2، وقياس Ojama، وخمس كروت الـdrain

**القاعدة زي ما هي:** كل بند هنا **غير مقيس** إلا اللي مكتوب جنبه (قياس)، وكل رقم مقيس مكتوب بأصله.

### 11.90.1 التسليم: v1.4.2

- **التاج:** `v1.4.2`، تاج مشروح (annotated) كائنُه `234fac82`، وبيتفك (peel) على `50b99170`. الفرع `release/1.4.1` كان وقت التاج على `50b99170`، والباتشات اللي جت بعده (`a780dec8`، سلسلة الـcorpus) **مش جوه التاج**.
- **النسخة:** العداد `game/tools/build_counter.txt` = 8، و`version_scheme.py` بيطلّع `1.4.2-ʂĦαdow-android`، والتاج `v1.4.2`، واسم الأصل `PowerOfChaos-v1.4.2.apk`، و`--selftest` بيمر على الشجرة الموسومة.
- **الأصل (asset) المنشور:** `PowerOfChaos-v1.4.2.apk`، الحجم **114,078,527 بايت**، `version_code` **96876946**، وsha256 **476ba7778850898964e67dae6a77de094db02e335fb4a54c41e7f1b79a5ccbd1**. التنزيل والهاش اتعملوا على جهة Main وطابقوا. شهادة التوقيع `5e1946af` هي نفس شهادة 1.4.1، يعني بيتثبت فوقه.
- **مش متحقق:** مفيش تركيب على جهاز. ده مش «مقيس» ولا «أخضر» بأي شكل، ومكتوب كده للمستخدم.
- **الوظايف على نفس التاج:** `Build Android APK` نجح (خلص 04:31:10Z)، و`Launcher Windows` **فشل**، و`Card pool gates` نجح.
- **الويندوز مش جديد ولا هو اللي وقّف البيلد:** نفس الوظيفة فشلت على `v1.4.1` (`fefcea0b`) وعلى `v1.3.10` (`2b759fc8`) قبل التاج ده، ونجحت على `main` (`4c25221b`). يعني الفشل موجود قبل 1.4.2، والتاج ده ما زوّدوش. البند ليه صفه الخاص ومفتوح من قبله.
- **الفيد:** لسه على 1.4.1. مش هيتحرك لحد ما هو يجرّب ويقول.

### 11.90.2 قياس Ojama Country على مسار اللاعب (مقاس بواسطة lane مسار اللاعب، مش هنا)

- Ojama Country مكشوفة، Ojama Yellow في وضع الهجوم، وX-Head Cannon مطبوع 1550/1200 بيهجم عليها: **الضرر كان 1550 بالظبط**، يعني المطبوع للمهاجم ناقص المطبوع للمدافع بصفر. الأزواج المتبادلة كانت هتدي 200 و550 و1200، فالمطبوع هو الوحيد اللي يطابق.
- القياس ده هو اللي قال إن العطل في قيمة المحرك اللي البانل والمعركة بيقروا منها، مش في البانل. عشان كده الإصلاح (`e3e43ee3`) دخل على `duel_port_c.gd` واتنقل مع الـrecovery merge (`b430a734`).
- **الحد اللي بيتقال معاه:** الخلية اللي على الشجرة بتقيس الـswitch في قيمة المحرك، ومفيش خلية عندنا بتعيد قياس الـ1550 ده على مسار اللاعب. الرقم ده مقيس مرة واحدة وبواسطة lane تاني.

### 11.90.3 خمس كروت الـdrain اللي اتغيّر سلوكها (`18c258f1`)

- **2633 Sengenjin**: حمايته من التدمير بقت بتقع تحت Skill Drain.
- **2634 Shield of the Millennium Dynasty**: نفس الاتجاه، حماية الوحش.
- **2660 Exodia Incarnate**: نصف `indest_opp_effect` اللي هو منحة الوحش نفسه.
- **2576 Fallen Paradise**: منحة السبال **بتفضل**: مابقتش تتطفي.
- **2517 Blaze Cannon**: `unaffected_until_turn` بتفضل لنفس السبب.
- **القياس:** خلية عشر أذرع، تحكم قبل كل ذراع، تلات درجات: درجة 1 خمس أذرع حمرا وخمس تحكم خضرا، درجة 2 ذراعين حمرا (7 و9) و11 أخضر، درجة 3 صفر أحمر و13 أخضر PASS. الإسناد بالقياس: الاتنين اللي فضلوا أحمر هما بالظبط اللي رفع القراءة صلّحهم.

### 11.90.4 اختبار المؤقت الوحدوي مش دليل على إصلاح المؤقت

- `tests/online_turn_timer_test.gd` بيمر 19/19 على `211d9e59` **وبيمر نفسه 19/19 على `1689bcb3`**، والملف موجود أصلًا على `08cf7fe0` ومش متضاف في `935c6699`.
- يعني الاختبار ده أقدم من الإصلاح وبيعدّي على الشجرتين، فمش بيقيس الإصلاح. اللي بيقيسه هو زوج العميلين اللي اشتغل على `211d9e59`: العميل الساكت طلع `FORFEIT reason=timeout lost=true auto_ends=2` بنص «You timed out, you lose.»، والعميل المستني طلع `FORFEIT reason=timeout_peer lost=false auto_ends=1` بنص «Opponent timed out, you win!».
- اختبار الوحدة بيتسجل كـ«فحص انحدار» على الخط، مش كدليل.

### 11.90.5 كاش الـimport: الصيغة الصح

- الجملة اللي تتكتب: **الاختبار شغّل كل الأذرع ونجح، والـimport ما خلصش بشروطه**. الجملة اللي **مش** تتكتب: «الكاش كان كافي». التانية دعوى مش مقيسة.
- الحالة: import في worktree جديد اتقطع عند سقف 90 ثانية (rc=124)، وبعده `anim_pace_test` طلع PASS بكل أذرعه و«18 ticks = 0.600 s at 30 Hz».

### 11.90.6 اللي دخل في الليل، واحد واحد

- `c91344e0` p8: الرسم والـflip بيتباطأوا، والوضع مش كذلك. DRAW_SLOW = 2.2، 18 ticks = 0.600 s.
- `b430a734` merge الاستعادة: المؤقت فوق الـLP، وبروبته، وبوابة الـfade، وإصلاح Ojama في قيمة المحرك. الشرط اللي قبله: زوج المؤقت، ومش اختبار الوحدة.
- `cd09c6d8` Anki 3248: هجوم مباشر بنص الضرر، وclause 2 بتنقل Change Quick-Play من الديك، و`dlg_ans` بقى يقبل قائمة. 5 خلايا، 21 تأكيد، 0 فشل، هارنس `f5b9098e` عند 16,317.
- `18c258f1` drain: الكلاس، مش الكارت.
- `2e1b1642` Doom Overlord 3208: صف خامل، والحدود مكتوبة معاه (clause 2 رفض مش قياس للإضافة، وStandby وss_lock غير مقيسين).
- `f2aee95b` 2048/2049: صفين خاملين بلا فن، وخلية claim لـ3208. أحمر قبل الصفوف: PF12، executed=0، failed=3. بعد: 3/3، 9 تأكيد، صفوف الباك 888.
- `d9375760` Magic Reflector 2752: البوابة الأصلية (native) بقت تسأل العدّاد قبل ما تدمر سبال. أحمر قبل: خلية واحدة فشلت، EXIT 1. بعد: 7 خلايا، 14 تأكيد، 0 فشل.
- `50b99170` صندوق تسجيل الدخول: `startup_prompt_dismissed` بقى في ملف الإعدادات (`online/startup_prompt_dismissed`)، بيتحفظ في المكانين اللي بيقفلوا الصندوق وبيتحمّل في `_ready`. خلية تلات فحوص، أحمر قبل: فحصين فشلوا. اللي **مش** مقيس: إن الصندوق نفسه بيتقفل في واجهة اللانشر الحقيقية، الخلية بتقيس الحفظ والبوابة بس.
- `a780dec8` سلسلة الـcorpus (0001 لـ0005) بعد التاج: هارنس `bb19027a` عند 16,373، وREADME `9203eaf2` عند 2,563.
- **مش داخل:** `188ee2da` لوحة اللانشر، لأن خليتها بتنادي `_base_pitch()` اللي الكوميت نفسه بيضيفه، فبتموت على الشجرة من غير الإصلاح بدل ما تحمر. و`20c23fac` timerclaim، لأن الاختبار اللي بيمسحه بيقيس `auto_hand_slot` والكوميت بيرجع `39b0a3d6` لأن نوع 6 برومبت وضع مش اختيار رمي، ومفيش حاجة بداله.

## 11.91 جلسة 2026-12-10 صباحًا: لوحة اللانشر — صف «إلغاء فتح البطاقات»، وعمود القيم 240، وصف كود البطاقة اللي خرج

### 11.91.1 اللي دخل (`3769ec96` على `release/1.4.1`، بعد التاج، يعني مش جوه الأصل المنشور)

- صف «إلغاء فتح البطاقات» بقى صف كامل زي صف Reset: الاسم شمال والزرار يمين. قبل كده كان pastilla بـ42% من عرض العمود (أرضية 120) والنص مش مقصوص، فالعربي 107 px كان بيدخل في 119، والإسباني 134 والإنجليزي 147 ما كانوش بيدخلوا، والكلام كان بيخرج من الطرفين المتدورين والـpastilla تختفي وراه.
- **صف كود البطاقة خرج من اللوحة.** الكود بيتستبدل من زرار الشاشة الرئيسية اللي بيفتح نفس الحوار، وإشارة `card_code_requested` اتشالت من `launcher_controls.gd`. ده تغيير ظاهر للمستخدم، ومكتوب هنا عشان يبقى مسجّل قبل ما يتشاف في اللعب مش بعده.
- عرض اللوحة بقى محدود بعرض اللوح ناقص 12 px في كل ناحية، وحشو الصفوف بقى 4 px بدل 18/14، والارتفاع بقى محسوب من الصفوف اللي موجودة النهاردة زائد صف revert لما يكون فيه نسخة. السبب إن اللوحة بـ560 ثابتة على لوح 548 كان الماركو بيخرج من الناحيتين.
- الملفات: 7، +376/−54، منهم `tests/launcher_settings_panel_layout_test.gd` و`tests/launcher_panel_fits_canvas_test.gd` و`tests/panel_revert_row_shot.gd/.tscn` جنب أزواج الـshot اللي في الشجرة أصلًا.

### 11.91.2 عمود القيم 240 في اللوحتين

- أطول اسم صف «Revertir desbloqueo» بـ16 px = **184.0 px**. العمود كان 224، والمساحة = 224−36−8 = **180.0**، يعني **4 px** زيادة، في الموبايل وفي الديسكتوب كمان.
- العمود بقى **240 في اللوحتين**، فالمساحة **196.0**، يعني 12 px هوا. الاختيار ده من Main: 240 في الاتنين بدل 236 اللي بتدخل بصفر هوا، لأن صفر هوا معناه إن أول مترية خط أو أول ترجمة جديدة ترجّعنا لنفس المكان.
- التمن: عمود التحكم في الديسكتوب اتحرك **16 px يمين**، والـpills ضاقت 16 px بنفس المقدار. اللوحة نفسها لسه جوه اللوح.

### 11.91.3 القياسات على الشجرة المدفوعة (الاتنين layout، والاتنين ارتفاع)

- `tests/launcher_settings_panel_layout_test.gd`: **0 failed** على الديسكتوب و**0 failed** على الموبايل، ومساحة اسم الصف **196.0** في الاتنين.
- `tests/launcher_panel_fits_canvas_test.gd`: كل الفحوص بتمر على الاتنين. اللوحة **516.0×573.0 عند 12,13.5** (ديسكتوب) و**516.0×584.0 عند 12,8.0** (موبايل) على لوح 540، يعني الحد اليمين **528** جوه 540.
- **أحمر قبل** على `9f7e147c` بنفس الخلية: **7 فشل**، اللوحة **560.0 عند x=−10.0**، الحد اليمين **550.0** على لوح 540، والمحتوى **604.0** فوق حد **596.0**. اللي كان هيعمل الأحمر النهاردة: لوحة أوسع من اللوح ناقص 24، أو ماركو بيعدي حد اللوح، أو محتوى أطول من الحد، أو صندوق تحكم تحت 120 px، أو نص التحديثات أوسع من صندوقه ناقص 8.
- نص زرار «إلغاء فتح البطاقات» بـ12 px: **107** عربي / **134** إسباني / **147** إنجليزي في مساحة **260**.
- pildora التحديثات: **165** في صندوق **197**، على الاتنين.
- أضيق صندوق تحكم **268 px** (كان 304 على `9f7e147c`)، وأرضيته 120 px.
- قيم المحدِّدات، عن طريق getter جديد للقراءة فقط `option_values()` (`436bfdd5`): الأوسع **222.0 px** «Moderno (Arab Duelists)» في مساحة **236.0** (268 ناقص 32 للسهام)، على اللوحتين وفي التلات لغات. باقي **14 px**، فمفيش قيمة بتطلع لبرة.
- خلايا مجاورة، عشان نفس الملف اتغيّر: `launcher_tooltip_probe` **صفر** صفوف بمفتاح غلط و**صفر** نص فاضي؛ `invite_over_panel_probe` عدّى (accept_fired=true). بروفة التولتيب أول تشغيل ماتت على أصل خط (font) مش مستورد في الـworktree، وده حال بيئة مش نتيجة خلية؛ بعد import عدّت.

### 11.91.4 تصحيح على 11.90.6 (الأحدث هو ده)

- 11.90.6 كتب إن لوحة اللانشر «مش داخل» لأن خليتها بتنادي `_base_pitch()` اللي الكوميت نفسه بيضيفه. الكلام ده كان صح على الكوميت اللي كان مفتوح وقتها (`188ee2da`)، واللي دخل دلوقتي كوميت تاني: `3769ec96`.
- اللي بيحمر قبل الإصلاح هي `tests/launcher_panel_fits_canvas_test.gd`، وبتستخدم بس `_screen()` و`_panel_rect()` و`_panel_max_height()` و`_panel_content_height()` و`_row_top()` و`_row_pitch()`، وكلها موجودة في النسختين. خلية التصميم `launcher_settings_panel_layout_test.gd` فعلاً بتنادي `_base_pitch()` و`_revert_row()`، يعني بتشتغل على الشجرة بعد الإصلاح بس، وده دورها: بوابة على الشجرة، مش خلية الأحمر-قبل.
- `188ee2da` نفسه لسه برة، ومحدش أخده.

### 11.91.5 اللي مش متحقق

- مفيش تركيب على جهاز لـ`3769ec96`، ومفيش بيلد جديد. الأصل المنشور لسه `PowerOfChaos-v1.4.2.apk` بـsha256 `476ba777...`، والفيد لسه على 1.4.1.
- الـshot scene (`panel_revert_row_shot`) موجود في الشجرة زي أزواج الـshot التانية، بس مفيش PNG اتقرأ في النهاية، يعني شكل الصف الجديد على شاشة حقيقية **مش متحقق**، والمقيس هو الهندسة والأرقام.

## 11.92 جلسة 2026-12-10 صباحًا: الرسم رجع لسرعة 1.4.1، والـflip فضل 2.2

### 11.92.1 الشكوى والقياس

- المستخدم على 1.4.2 (اللي ركّبه) قال إن رسم الكروت أوفلاين بقى أبطأ. القياس على الشجرتين بنفس الريج: `tests/anim_pace_test.tscn`، ونفس عدّاد الـticks في الملفين، ورحلة 8 فريمات أوفلاين.
  - `fefcea0b` (شجرة 1.4.1): **10 ticks** بمقياس 0.800 = **0.333 s** عند 30 Hz (0.167 عند 60).
  - `50b99170` (1.4.2): الرسم **18 ticks = 0.600 s** عند 30 Hz (0.300 عند 60)، وصف الـplacement زي ما هو 10 ticks / 0.800.
  - الفرق: **+8 ticks، +0.267 s**، يعني الرسم بقى 1.8× اللي كان.
- السبب: `c91344e0` (p8) حط `DRAW_SLOW = 2.2` على الرسم والـflip مع بعض، وكانوا الاتنين على `ANIM_SLOW 1.25`.
- و`73dc0505` كمان بيخلّي حركة الرسم تستنى بلاطة الـphase تخلص fade قبل ما تبدأ. تكلفتها بحسب كوميته: 2 فريم ≈ 33 ms عند 60 fps، وده رقم الكوميت مش رقمي. يعني أه، الرسم بقى بيستنى أنيميشن يخلص، بس ده الجزء الصغير؛ الكبير هو الرحلة نفسها.

### 11.92.2 اللي اتعمل (`7503f01b`)

- `_draw_like` بقت `_flip_like` وبترجع true للـflip بس، فالرسم بقى mode "move" عادي بياخد `ANIM_SLOW` زي أي حركة.
- `DRAW_SLOW` اتسمى `FLIP_SLOW` وقيمته فضلت **2.2**، لأنه مبقاش بيحكم غير الـflip. الفصل عند موضع النداء مش بتخفيض الثابت.
- القياس بعد التغيير: `draw flight: 10 ticks = 0.333 s at 30 Hz`، و`flip flight: 18 ticks = 0.600 s at 30 Hz`، وANIM PACE PASS. صفوف الـplacement ما اتحركتش: 10 ticks / 0.800 أوفلاين و17 ticks / 0.485 أونلاين.
- **مش مقيس:** فرع الأونلاين بياخد نفس القيمة، فرسم الأونلاين بيرجع كمان لسرعة 1.4.1، لكن مفيش خلية قاسته لوحده بعد التغيير.
- لا تاج ولا بيلد: الـfeed لسه على 1.4.1، والكلام عن 1.4.3 عند المستخدم مش عندي.

### 11.92.3 جولة drain rung-2 والهارنس

- الجولة على `d2a8d9c4`: البروب `e45880f15fdd0907e893c8bd507a782c`، الهارنس **bb19027a93bb2f884afe7e7eb3e6c76c**، **13 OK، 0 FAIL**، «DRAIN GRANT PATHS PASS»، godot exit 0.
- الـlane كان مستني أحمر في الذراعين 7 و9. اللي طلع إن الاتنين **أخضر** بـ`held=true`: «Fallen Paradise 2576 ... drain=true held=true» و«Blaze Cannon 2517 ... drain=true held=true». يعني الـhoist شغال والتوقع هو اللي غلط.
- الذراعات 0/2/4 تحكم أخضر والعلم موجود، و1/3/5 أخضر بـ`held=false` والـPRINT بيقول `indest_*=<null>` مش `false`.
- **تحذير لازم يتقال مع الرقم:** الهارنس اللي اتشغلت عليه هو bb19027a، بتاع سلسلة الـcorpus اللي دخلت بعد التاج. خلايا 1.4.1 كانت متحقق منها على `67a5ce60`، والسلسلة كانت إضافية (57 إضافة، حذف واحد)، فالأغلب إنها مش مؤثرة، بس «الأغلب» مش قياس: الخلية دي ما اتحققتش على الهارنس ده قبل كده.

### 11.92.4 اللي دخل في نفس الصباح بعد 11.91

- `192bfe9a`: بليلتين `.ydc` بقوا يلفّوا نصهم زي البليلتين التانيتين في نفس الصف، بنفس 10 px، فوقفوا يخرجوا من حدودهم (أوسع كلمة 46.00 في 59.20). وسبب العطل إن توسيع العمود لـ240 ضيّق البليلتين من 72.25 لـ63.25 على لوح 540، والاتنين 65.00 و64.00.
- نفس الكوميت: `tests/panel_revert_row_shot.gd` بقى بياخد `--canvas=WxH` وبيثبّت اللوح من ناحيتين (حجم النافذة وcontent_scale). قبل كده كان بيصور 1200×960 ويسميها فون، فكل فحص بصري للوحة كان على مقاس غلط. على 540×960 بقى بيقول 540.0×960.0، واللوحة 12,173 516×614، وصف الرجوع 252,702 268×29.
- `624002c3`: صف 3797 في `extra_cards.json`، الاسم العربي «سيد الرعب» → «سيد الفزع». الباتش md5 `44832dcd44f4d8d9f9583de3664d1a86`، اتطبّق بـ`patch -p1 -F0`، والـpre-image 48c70761 والـpost-image bbaf5839 طابقوا سطر الـindex، والملف لسه بيتقرأ كـJSON.

## 11.93 جلسة 2026-12-10 صباحًا: فصل الرسم عن الـflip، ورقم الأونلاين، وأحمر Anki معروف

### 11.93.1 الأرقام الأربعة (بعد `7503f01b` و`6960c9ef`، على `tests/anim_pace_test.tscn`)

- أوفلاين رسم: **10 ticks = 0.333 s** عند 30 Hz — نفس رقم 1.4.1.
- أوفلاين flip: **18 ticks = 0.600 s** عند 30 Hz — زي ما هو على 2.2.
- أونلاين رسم: **17 ticks = 0.567 s** عند 30 Hz، يعني **0.343 s** من الزمن الحقيقي بعد ×`ONLINE_MOVE_DELTA` (1.65). الفرق عن 0.333 هو تقريب الـtick، ومعه فحص إن `scale_online × 1.65 == scale_offline`.
- أونلاين flip: **18 ticks = 0.600 s** عند 30 Hz (الـflip مابيتقسمش على `ONLINE_MOVE_DELTA`).
- **الهارنس اللي ما كانش موجود:** على `50b99170` مفيش صف بيقيس رسم الأونلاين أصلًا: الصف الأونلاين في الخلية بينادي `clock_scale_for` بأربع وسايط، فبيرجّع مقياس الـplacement دايمًا. يعني رسم الأونلاين في 1.4.2 **مش مقيس بأي خلية**، والصفين الجداد (`6960c9ef`) هما أول قياس ليه.

### 11.93.2 الدرس: خلية خضرا خبّت تغييرًا بيحسه اللاعب

- في 1.4.2 بقى رسم الكارت أوفلاين **1.8× أبطأ** (10 ticks → 18 ticks، 0.333 s → 0.600 s)، وكل خلية على الشجرتين طلعت **ANIM PACE PASS**. الخلية كانت بتقيس مقياس الـplacement وبس، والرسم كان بياخد ثابتًا تاني، فمرّ التغيير ورا أخضر.
- القاعدة اللي تتكتب من هنا ورايح: أي تغيير في الـpacing لازم يطلع معاه **رقم قدام إنسان** (ticks وثواني، أوفلاين وأونلاين)، مش أخضر وبس. الخلية اللي مابتعرفش تطبع الرقم اللي بيتغير هي خلية مش بتقيس التغيير.
- الحاجة اللي كانت هتخلي الخلية تحمر من الأول: صف بيقيس **الرسم** نفسه بمقياس موضع النداء الحقيقي (`_flip_like(active)`)، مش صف بيسأل الدالة بأربع وسايط.

### 11.93.3 أحمر معروف: خلية Anki 3248 clause 2 filter

- الملف: `tests/duel_harness/zz_anki_3248_add.json`، الخلية 2 من 3: «3248 Masked HERO Anki CONTROL clause 2 filter: a card whose NAME says Change but which is not a Quick-Play Spell (3173 Change of Hero - Reflector Ray, a Trap) is not offered».
- الفشل: `expected p0.hand.has:3697 == false, got true` و`expected p0.deck.has:3697 == true, got false`. يعني 3697 (Mask Change) انتقل لليد رغم إن الكارت المعروض اسمه Change وهو Trap مش Quick-Play.
- الأحمر اتقاس على **تلات شجرات** بنفس النتيجة: `7503f01b` (الـtip)، `624002c3` (قبل فصل الرسم)، و`50b99170` (شجرة تاج 1.4.2). تلات تشغيلات متتالية على الـtip بنفس النتيجة، فمش متذبذب.
- **العمر مش معروف:** الخلية ما بتشتغلش على `fefcea0b` (شجرة 1.4.1) أصلًا — ملف السيناريو مش موجود هناك، ولما اتحطّ هناك الهارنس القديم رفض التلات خلايا (`rejected=3`، `executed=0`). فاللي مقيس إنه أحمر في 1.4.2 زي ما اتنشر، وإن عمره مش مقيس.
- **متهمان ومفيش حكم:** الهارنس نفسه بيقول عن نفس الملف `AUTO-ANSWERED PROMPTS cells=3 prompts=6` — المحرك هو اللي جاوب البرومبت، فالخلية مش بتثبت اختيار لاعب في أي اتجاه. فالخلية مشتبهة زي الفلتر بالظبط، ومحدش يصلّح على أساسها لوحدها.

## 11.94 جلسة 2026-12-10: حراس الإطار الناقص (0024) — بند ما كانش في الدفتر أصلًا

### 11.94.1 الحقيقة: 0024 مش متأخر، هو نازل

- الكوميت `33a47ea2` «0024 UI guards for a missing pack frame: 27 edits across 11 files، 15 armed with a red and a green on the real screen و12 not armed» على `release/1.4.1`.
- التحقق مش من رسالة الكوميت: كل واحد من ملفات الباتش الـ11 بيرجّع «Reversed (or previously applied)» عند `patch -p1 -F0` على التيب، والشجرة فيها الشغل نفسه — `func texture_size` في `autoload/assets.gd:1114`، ومواضع نداء بتقرا `Assets.texture_size(...)` زي `tutorial_menu.gd:35`.
- **مفيش سطر 0024 في الدفتر قبل السطر ده**، ومفيش سطر فيه «pack frame» ولا «texture_size» ولا «guards for a missing». يعني الصف فضل يوم بيتقرا كإنه «مع اللين»، والسبب إنه عمره ما اتكتب هنا، مش إنه اتكتب غلط.

### 11.94.2 اللي نزل فعلاً وحدوده

- 27 تعديل في 11 ملف. **15 متسلّح** كل واحد بأحمر وأخضر على الشاشة الحقيقية، و**12 مش متسلّح**.
- الـ12 مش متسلّح بالملف: `tutorial_overlay.gd:165`، `joey_native_quick_messages` 4 مواضع، `duel_affect` 2، `duel_portrait_effects` 2، `deck_editor` 3. القائمة الكاملة بالملف والسطر في ملاحظة الباتش اللي سافرت معاه (`0024_NOTE`)، وهي مش في الريبو — فاللي محتاجها يسأل عنها في صف 0024 بدل ما يعدّ الرقم من دماغه.
- **7 مواضع «غير واضحة» اتخطّت، وبرّه الـ27 خالص.** مش مدموجة بصمت: حساب الملاحظة بيقول 21 (الحزام الخطر 23 ناقص 2 إيجابية كاذبة) + 5 (helper/dict) = 26 + 1 (draw-only) = 27. والـ7 مش داخلين في الرقم ده، ومفيش سطر في أي ملاحظة بيقول إنهم اتحلّوا.
- **مش في أي بيلد:** مفيش حاجة بعد `61492c73` داخلة في `v1.4.3`، فده على `release/1.4.1` وبس.

### 11.94.3 تسوية قائمة الـ12 مع اللي اتسلّح بعدها (العدد بقى 9، والحساب تحت)

- **ملفات اتسلّحت بعد 11.94.2، بمواضعها من قائمة الملاحظة نفسها:** `tutorial_overlay.gd:165` (ذراع 1: `me_1.webp` اتشال، أحمر 18× `get_width` على null، أخضر 0)، و`duel_affect` عند `:160` و`:166` (ذراع 3 و4: الملف صفر بايت مش محذوف، أحمر 20×، أخضر 0). يعني 3 مواضع من الـ12 بقت متسلّحة.
- **الـ9 الباقيين، بالملف والسطر كما في الملاحظة:** `joey_native_quick_messages` 4 (محتاجة رِج LAN بعمليتين)، `duel_portrait_effects.gd:790` و`:791`، و`deck_editor.gd:2275` و`:2295` و`:2310` (شريط الخط، مش مواقع `kaban_swap`).
- **التسوية اللي اتطلبت:** مواقع `deck_editor` في قائمة الـ12 هي `:2275` و`:2295` و`:2310`، و`66d29194` بيحرّس `:2267` و`:2272` و`:2289`. **نفس الملف ومواقع مختلفة**، فالعدد **مش** بينزل بسبب `66d29194`؛ بينزل بسبب المواضع التلاتة اللي اتسلّحت فوق. الحساب: 12 − 3 = **9**.
- ملاحظة على رقمين: رسالة ذراع `duel_affect` بتقول `:160` و`:168`، والملاحظة بتقول `:160` و`:166`. الفرق مش متسوّى هنا، والموضعين الاتنين اتقاسوا أحمر/أخضر، فالعدد ما بيتغيّرش بيه — بس الرقم اللي يتنقل هو رقم الملاحظة.

### 11.94.3 اللي اتغيّر بعد كده على نفس المواضع

- `66d29194` بيحرّس `deck_editor.gd` عند `:2267` و`:2272` و`:2289` (إطار `kaban_swap`) بعد ما اتقاس أحمر: 100 نداء `get_width` على null في 90 رسمة على يوجي، و70 على كايبا. التلاتة دول هما «`deck_editor` 3» في قائمة الـ12 على الأغلب، وده محتاج تسوية مع القائمة نفسها قبل ما العدد ينزل من 12 لـ9 — الرقم في 11.94.2 هو الصح لحد ما التسوية تتعمل.

## 11.95 جلسة 2026-12-10 11:20: الأونلاين كويك مسج، وكنترول 3238، وتلاتة إنجن على المسار الأصلي

- **`649f0713`** — الأونلاين كويك مسج: تقسيم نص الفقاعة لصفحات، والوِندو بقت مشتقة من الصفحة نفسها بدل رقم ثابت: `RATE` 4 و`WINDOW_MIN` 32 و`HOLD` 8، والوِندو `ceil(chars / RATE) + HOLD` من نفس `get_total_character_count` اللي التايمر بيقراه. خمس ملفات، صفر offset، اتطبّق على `7ca593a9`. **الدليل من الريج المتزاوج على `649f0713` نفسه:** `CELL RESULT: PASS (0 failed)`، سطور `CHECK` الاتنين ok، `PAGED to=3 timers=[60, 0]`، `C_FITS label_h=189.0 bubble_h=198 chars=207 inside=true`، و`D_NATURAL id=4205 pages=5 page=4 hidden=true`. **ويتكتب صريح: اللي دفع الباتش مكانش يقدر يأكّد ده في بيئته** — مفيش relay على صندوقه — فالقياس جه من الريج المتزاوج، والدفتر مينفعش يتقرأ إن اللي دفع هو اللي أثبت.
- **`5fef243c`** — `hero35_3238_clasp_ctl`: ده **كنترول** مش إصلاح. نفس الـact ونفس اللوحة، والفرق الوحيد إن الإجابة اتغيّرت، والـdelta هو ماركر الهاندلر نفسه (`p0.zflag.0.summoned_turn`) فمش أخضر من غير فرق. الملف بقى يقرأ: أيوه من الديك، أيوه من الجراف، ولأ مبيضيفش حاجة — والتلاتة اتقاسوا على الشجرة المدفوعة.
- **`6b522f76` و`b3baeb71` و`83ffb10f`** — تلاتة إنجن على المسار الأصلي: 0001 المسار الأصلي بقى بيسأل الكارت (`duel_port_a.gd`، الـ0x71)، و0002 بوابة الـpile بتحترم `ignore_conditions` **والنصين مع بعض في كوميت واحد** (offset −39 في `custom_duel_ops.gd` و+19 في `custom_effects_monsters_1.gd`، من قص على `69b9a6b3` تحت أربع كوميتات)، و0003 خلايا Reborn/Ra اتعاد توجيهها. القياس على الشجرة المدفوعة: `zz_2504_phoenix_2503` أخضر، و`zz_3108_hero_emerges` 4/4 أخضر — **الاتنين مع بعض**، لأن 0002 بيصلّح انحدار 0012 وفي نفس الوقت 0012 فضل شغال.

## 11.96 جلسة 2026-12-10 11:22: أحمر معروف جديد — خلية 2649 Soul Crossing (تريبيوت اتعمل كـ Special Summon)

### 11.96.1 الأحمر والشرط اللي فشل

- الصف: `todo-01M9FM0PVTF8VMHXTBAPYFWZZ3`.
- الملف: `tests/duel_harness/lane_fz_2649_pick.json`، الخلية «2649 Soul Crossing: the player picks the three Tributes - own Avian first, then both of the opponent's monsters».
- الفشل: `expected p0.field.2 == 2501.0, got 0`. الخلية 1 من 2، `failed=1`، والكنترول (نفس اللوحة باختيار المونستر التاني الأول) **أخضر**.
- **الأساس اللي بيخلي الأحمر مقروء، ومينفعش يتشال منه:** نفس الملف على blob `1acb9833` — الشجرة من غير باتش `pick_zones_then` — بيرجّع نفس الخلية حمراء على نفس الشرط ونفس `failed=1`، والكنترول أخضر على الشجرتين. يعني الأحمر مش من الباتش، وهو موجود قبله وبعده.

### 11.96.2 السبب: التريبيوت اتدفع والسومون راح

- `_soul_crossing_summon` في `custom_effects_spells.gd:2914+` بيدفع تلات تريبيوت وبعدها بينادي `special_summon_from_pile`، و`custom_duel_ops.gd:3736` بيرفض لأن 2501 (Ra) أول عنصر في `SS_FORBIDDEN_IDS` عند `:3581`.
- النتيجة: تلات تريبيوت اتدفعوا، مفيش مونستر نزل، ومفيش كراش. المشكلة مش زون غلط، هي نوع السومون.

### 11.96.3 عيب تاني في الخلية نفسها، لازم يتصلّح مع الإصلاح مش بعده

- الخلية بتقرا `p0.field.2`، والوجهة الحقيقية هي أول مونستر زون فاضية (`custom_duel_ops.gd:3714`)، واللي على اللوحة دي زون 0. يعني حتى لو السبب اتصلّح، الخلية تفضل حمراء.
- القراية الصح موجودة أصلًا في الهارنس: `p0.field.any:2501` عند `duel_harness.gd:12202`. الإصلاح وتغيير الخلية بيتعملوا في نفس الكوميت.

## 11.97 جلسة 2026-12-10 12:20: الهارنس بقى بيسمّي الوِندو اللي دفع، وسِتّة كوميتات على المسار

**هوية الهارنس في السيكشن ده كلها واحدة:** `duel_harness.gd` md5 `0dcbe0b9e82b2a09758d6f2d8fc160d1` @16,920 سطر. رقم `e7ecfbe8` @16,675 اللي في رسالة مسار الكوربس هو حساب شجرة تانية — عدد السطور مابيسافرش بين الشجرتين، والـmd5 هو اللي يتقال.

- **`44c3b1d0`** — credit-where-applied: الكريد بقى بيمشي ورا القيمة، و`_credit_declared` هي البوابة الوحيدة. اتطبّق **18 hunk من 19 نضيف**، والـhunk اللي اترفض — سطر الطباعة بتاع `set` step — **اتقص بإيد** عند نفس الموضع لأن حلقة الـsteps guard هي اللي اتكتبت هناك، والتعليق اتنقل حرفيًا. الهارنس بعدها `575dd7f0` @16,833. **ومش بيثبت:** إن أي خلية اتغيّرت؛ قياس المسار تسع خلايا لقي verdicts وعدادات زي ما هي، والتلات سطور الجديدة مطلقتش على ولا واحدة، فالسكان بتاعها **غير مقيس** مش صفر.
- **`bc37cea2`** — `god_joey_event_gate.json`، post-image `17bdae21`. الخلية كانت بتقرا اللاعبين واحد زيادة عن اللوحة، وكل خلاياها كانت حمرا على قيم صح أصلًا. **ومش بيثبت:** إن حارس السومون شغال. ده إصلاح expects وبس؛ الخلية بتقيس غياب سطر DIALOG، والغياب ماينفعش يتكذّب، فخلية god arm مش قادرة تبقى حمرا على وِندو بيفتح. قبل-الحارس على الشجرة من غير الجارد طلّع الخلية خضرا برضه — عشان كده السطر ده **مش دليل** على `5e6360be` في أي اتجاه.
- **`a93a2f83`** — خلية `horus_batch` رقم 12: الـact بقى شايل `ctx.chain_entry` اللي الـresolver بيقراه، و`_note` بقى `note` لأن المفتاح المجهول بيتحسب failure event. **دي خلية، مش إصلاح كارت.** والأخضر بتاعها اتقاس على هارنس `9cf7513e` **مش على الهارنس اللي فوق** — يعني على التِب ده **غير مقيس** لحد ما يتشغّل تاني.
- **`c192b51d`** — `zzdr_sus_rekey_4`: شيل أربع خلايا كانت نسخ مقلوبة الكراسي، expectations بتتقفل واللوحة مااتغيرتش. pre-image `e1fd037f` اتأكد قبل التطبيق. خليتين فضلوا وهما قياس كرسي تاني حقيقي.
- **`ded47755`** — `3afb567e`: راوتر البيكر بقى بيدّي كريد للسطر اللي هو نفسه استهلكه. ده كان prerequisite لـp31، واتنزّل قبله بالترتيب.
- **`4409b4e4`** — p31-window-identity: كل كريد بقى شايل توقيع الوِندو (`dlg:msg=/type=` أو `list:loc=/mode=`)، و`_resolve_accusations` مابيدفعش وِندو غير من كريد بيسمّيه. **21 hunk من 21 نضيف، من غير أي قص بالإيد** — بعد `3afb567e` الـpre-image بقى موجود. سطرين جداد طباعة-بس (ANSWER SPENT ON ANOTHER WINDOW وONE QUESTION, N PENDING WINDOWS)، وواحد متحاسب بالاسم (CREDITED BUT STILL OPEN). **ومش بيثبت:** إن ولا واحد من التلاتة سطور دول بيحصل — السكان بتاعهم **غير مقيس**، والتسع خلايا اللي اتقاسوا طلعوا زي ما كانوا بالظبط.
- **`99f89f65`** — 2505 Holactie: الـATK/DEF كانوا `max(5000, LP)` فلاعب على 8000 كان بيشوف كارت 8000 على كارت مطبوع 5000/5000. `extra_card_effects.gd` post-image `287ec1dc`. **اللي اتقاس هنا:** خلية الـ8000 LP خضرا على الشجرة اللي شايلة الإصلاح، `asserted+8`، وده كل اللي اتقاس — خلية الـ3000 LP والكنترول **لسه ماتقاسوش هنا**، والأحمر-قبل هو قياس المسار مش قياسي.
- **`de1a015a`** — `OPT_PROBE`: طباعة بس، **مابتغيّرش حكم**، ومالهاش أي أثر غير لما `OPT_PROBE=1` يكون في البيئة. أداة مش إصلاح.

**مفتوح على السيكشن ده:** `3690_hero_medal_cell` مش بينطبق — نصّه الأول (act `p:0 z:5` والتلات مفاتيح) **موجود في الشجرة بالفعل**، والنص التاني (كنترول 2791 بـ`hand.count 6`) مش موجود لأن الخلية رقم 1 عندي `3690 RED-BEFORE (expect_fail)`. محتاج re-cut للكنترول بس من المسار اللي قصّه.

**كل اللي فوق على `release/1.4.1` و`NOT IN ANY BUILD`** — ولا واحد فيهم في أي build، ومفيش tag جديد.

## 11.98 جلسة 2026-12-10 12:25: مصيدة الحالة 6 → 0x60 — تحوّل بياخدش الكليك اللي وصّله

- **المصيدة، من مسار التريبيوت:** `f56e6e0` في الحالة 6 بيشوف إن المطلوب تلات تريبيوت وبيتحوّل لـ`0x60` (التريبيوت التالت) **من غير ما ياخد الكليك اللي وصّله هناك**. فأي درايفر بيرفع مؤشر البيك لما «الخطوة اتغيّرت» بيصرف البيك التالت على الـpass-through، ويفضل واقف على `0x60` واتدفع تريبيوتين بس — وده بالظبط شكل «حيطة قواعد»، مش شكل باج في الدرايفر.
- **تكلفتها:** نافذتين، مرتين. أول مرة اتصرفت على إنها حيطة قواعد، وتاني مرة اتصرفت على إنها بطء في النافذة.
- **القاعدة:** حرّك البيك بس لما الخطوة تتحوّل لـ4 أو 5 أو 6 أو `0x61`. مش لما تتغيّر لأي حاجة.
- **ونصّها التاني، وهو قاعدة اليوم كلها في سطر:** سطر بروب مش تأكيد. نفس النافذة اللي «اتشافت» في بروب `probe_1031.gd` (ملف مش متتبَّع، `var wins: Array = []` عند :100، بيضيف عند :106 و:201، بيطبع عند :254) مكانتش موجودة في الشجرة اللي أي حد بيعمل grep عليها — فمفيش خلية في السويت تقدر تفشل عليها. الحارس اللي بيتقاس بسطر بروب هو حارس **متشاف**، مش حارس **متقاس**، والفرق هو اللي بيخلّي أخضر عديم القيمة يعدّي.

- **والنص التالت، من مسار HERO 35، وهو نفس الغلطة في اتجاه تاني:** السويب المقطوع مش سويب واقف. مسار شغّل فيكستشر 54 خلية تحت سقف 115 ثانية، اتقطع عند الخلية العاشرة أو الحداشر، وقرا آخر فريمات خلية لسه شغالة (dump لكل فريم بنفس القيم) على إنه هنج — وبلّغ عن خلية بتعلّق. بعد كده برانتين: الخلية لوحدها بتعدّي في 40.6 ثانية منها حوالي 20 ثانية start للمحرك، وخمس خلايا في بروسيس واحد بتاخد 55.3 ثانية. تكلفة الخلية في الفيكستشرز دي 7 لـ10 ثواني، يعني 54 خلية كانت محتاجة 400 لـ500 ثانية والسقف كان الحكاية كلها. **والعلامة سطر الهارنس بيطبعه أصلًا: `CELLS declared=N executed=M`. اتقرا قبل ما أي حد يوصف رن إنه واقف.** (المسار رجع عن الادعاء بنفسه في عشرين دقيقة وسمّى العلامة.) — ودي جنب قاعدة البروب لأنها نفس الفشل في اتجاهين: طباعة اتقريت كقياس، وغياب مخرجات اتقري كغياب تقدّم.

- **والنص الرابع، ودي غلطة الشيب اللي أنا عملتها بنفسي النهاردة:** سلسلة فحوصات بتقف عند أول فشل وسطر بعدها بيبلّغ حكمه هو = تقرير **fail-open**؛ الحكم التاني بيبقى كلام عن خطوة ماجتش أصلًا. كل فحص في السلسلة يطبع حالته هو **قبل** ما السلسلة يُسمح لها تقصّر، أو السلسلة ماتقصّرش خالص. (الحالة اللي حصلت: `git apply --check` للـ3690 فشل، فالشيك بتاع 2726 ماجاش أصلًا، و`||` طبع «2726 CHECK FAIL» — والـ2726 كان بينطبق نضيف، واتنزّل بعدها لوحده بـ84e8d049.)

- **والنص الخامس، ودي أهمهم لأنها غلطة بتتكرر:** أي تغيير بتعمله عشان تثبت إن قراءة أو مفتاح بيشتغل لازم تتأكد الأول إن التغيير **لمس** الحاجة اللي بيغيّرها. طريقتين بيخيبوا: (1) تغيّر **قيمة** الأكت مش بيقراها أصلًا - `native_destroy` بياخد هدفه من `z` مش من `card`، فتحويل `act.card` لمونستر مش موجود على الفيلد ما بيغيّر ولا حاجة والخلية تفضل GREEN؛ (2) تغيّر **الشكل** بدل المفتاح - `op` غلط بدل مفتاح غلط، أو مفتاح على مستوى السيناريو بدل ما يكون جوه `act{}` أو جوه `act.steps`. الاتنين بيطبعوا ولا سطر، والنتيجة الخضراء بتبان كأن الأداة أو المفتاح ميّت. **خلّي التغيير يطلع RED الأول، وبعد كده ثق في GREEN.**

**ده سطر معرفة، مش كود: مفيش حاجة هنا في أي build.**

## 11.99 جلسة 2026-12-10 15:20: اللي نزل على `release/1.4.1` بعد 11.94 — تسعة من المسار، وأربعة من الشيب، وستة كانوا نازلين أصلًا

**التيب بعد السيكشن ده: `e101154b`.** السيكشن ده مش جرنال، هو السطور اللي كانت ناقصة: من `8c304d17` (11.94) لـ`e101154b` فيه أكتر من 150 كوميت على المسار، والدفتر مكانش فيه ولا واحد من الهاشات اللي تحت. اللي اتكتب هنا هو التسعة اللي اتسمّوا + أربعة من الشيب + ستة كانوا نازلين بالفعل. **الكل بعد تاج `v1.4.4` (`175bf20f`) ومفيش بيلد جديد من وقتها.**

### 11.99.1 التسعة اللي على المسار (كلهم أسلاف التيب، اتأكد واحد واحد بـ`merge-base --is-ancestor`)

- **`6c2fe926`** Poison Rose (3272): قيد هدف الهجوم موجود، والخلية بتثبته في الاتجاهين. **ومش بيثبت:** الأخضر لوحده. الخمس خلايا على `59fba520` طلعت GREEN بـ`asserted=21` و`failed=0` و`auto_answered=6`، والـCLAIM مالهاش delta — اللي بيدّي الأخضر معنى هو الموتانت اللي رجع أحمر.
- **`c37fb3c5`** سحب الكارت بالإصبع في قائمة الكروت: السحب مش بياخد الكليك. **ومش بيثبت:** حاجة بره مسار اللمس ده (الادعاء من رسالة الكوميت، مفيش رن هنا).
- **`87df8fe7`** الكشف/التدمير بيسمّي الكارت اللي المحرك بيدمّره أو بيرجّعه. **ومش بيثبت:** الرجوع للهاند. اللي اتقاس: نص التدمير GREEN على وش لفوق ووش لتحت (`p1.events.detail==1` + قراية اللوحة)، ونص الرجوع **مش قابل للوصول**: `bounce_zone` بتنادي `duel.f54e420` على طول ومابتطلعش `0x81` خالص، و`0x81` بيطلع من `duel_port_g.gd:639` و`duel_port_j.gd:847` بس. الأداة بتقيس EVENT العرض، مش البانل.
- **`efcfdb55`** (p40) الهارنس بقى بيرفض الخلية اللي المحرك جاوبها بالاسم، + أربع مواضع id-0 (الهارنس `829b8a6b` @17,266). **ومش بيثبت:** ولا كارت. ده بيمنع أخضر كداب.
- **`59fba520`** C2: تلات بوابات off-field اتشالوا، فالسكل درين مابقاش ينفي مونستر وشه لفوق. على الشجرة المدفوعة: 29 OK / 1 UNVERIFIED / 0 FAIL، والتلات أحمر اللي كانوا (6 و15 و16) بقوا خضر؛ وبروب السبل 18 OK / 2 UNVERIFIED (6 و7 Pandemonium) وexit 2. **ومش بيثبت:** الذراع 1 (البذرة) — **غير مقيسة**، وبتتكتب UNVERIFIED مش صفر.
- **`63201c78`** C6: أربع تأثيرات مملوكة لسبل بتقرا وش لفوق مش وجود الكارت. **ومش بيثبت:** كل المواضع. الأحمر-قبل على `efcfdb55`: الأذرع اللي بتتقلب **1 و4 و7 و10**، والذراع **12 مش بتتقلب** (كنترول مش شاهد)، و**`_millennium_st_summon` مالهاش ذراع بتتحرك** — فتلاتة من أربع مواضع متشهدة والرابع مش، والخلية الخضرا عليه بعد `bec28405` مش دليل عليه. (في الوقت اللي نزل فيه، البروب كان بيbail من غير ما يطبع السبب: 4 OK و10 UNVERIFIED.)
- **`bec28405`** إصلاح البروب نفسه: عيبين في باني اللوحة (سكل درين مدفوع للجهة الغلط، وإكسترا ديك مش مبذور)، والـbail بقى بيطبع سببه. بعده 13 ذراع من 13 OK و«DRAIN SPELL-OWNED RULES PASS» exit 0. **ومش بيثبت:** ولا كارت من اللي البروب بيمر عليهم — بيثبت البروب بس.
- **`db5e203f`** الهارنس بقى يرفض `card_action` على محرك جوي بالاسم (الهارنس `e8d32479` @17,278). **ومش بيثبت:** إن أي حاجة شغالة؛ بيثبت إن الأداة بترفض بدل ما تطلع أحمر كداب.
- **`703e166c`** تعليقات: ستة سطور كانت بتقول إن ميكانيزم مش موجود والتري بيقول إنه موجود. **ومش بيثبت:** ولا حاجة عن السلوك خالص.

### 11.99.2 الأربعة من الشيب في نفس السيكشن

- **`f9d85b14`** خلية 2900: الخليتين بقوا بيعلنوا `list_picks [0]` لأن الديالوج declare بـصفّين، فالـ`answer: 0` كان بيجاوب سؤال محدش سأله. **ومش بيثبت:** إن الشرط شغال. على التيب: `declared=3 executed=3 failed_scenarios=0 unmeasured=0 guards=0` بس `refused=2` وexit 1. الكنترول GREEN، والخليتين اللي عليهم الادعاء **REFUSED [R-AA]** بـ«ANSWER SPENT ON ANOTHER WINDOW»، والـANSWERS بيقول `credited_list=1 landed=["list_picks->dlg:none"]`، والـCARDACT بيقول `declare row=0 of 2 declared=[0.0]`. يعني الإصلاح وصل للـdeclare والكريد راح على `dlg:none` — نفس الموضع اللي اتسمّى قبل كده: `duel_harness.gd:14882` (`_pump_gap` جوه `_pump_live`)، و`:14794` هو مصدر الإعلان الوحيد هناك و`dlg_ans` مالهاش مسار في `_pump_live`. **الصف مفتوح**، ومفيش خلية خدت pass ولا fail.
- **`8928801a`** بدائية التريبيوت + إعادة توجيه 2649 + خلية `tribsummon_2649_soul_crossing.json`. الكارت بيتحط في الزون (`3935`/`3937`) وبعدها `on_summon_or_flip(..., "tribute")` عند `3957`، ودي هي الترتيب اللي بيخلي نافذة الله مستحيل تتفتح (`summon_window_closed_for_god` بتقرا الكارت اللي في الزون وقت الوِندو). **ومش بيثبت:** إن الخلية خضرا. على التيب: `declared=2 executed=2 failed_scenarios=1 unmeasured=1 guards=2` exit 1. اللي فشل: `p0.field.any:2559` true→false، `p1.grave.has:2000` true→false، `p1.field.any:2000` false→true؛ واللي عدّى: `p0.field.any:2501` true، `p0.grave.has:2555`، `p1.grave.has:81`، `p1.field.any:81` false. الحالة بعد الأكت: `P0 field={2:"2501@11000"} gy=[2555,2559,2649]` — رع **نزل** بالنداء الجديد وتلات تريبيوت اتصرفوا، بس التالت غلط: **2559** اللي الخلية بتقول «ميتلمسش» راح الجراف، و**2000** فضل على فيلد الخصم. السبب في **الخلية** مش في الكارت: البيكات بالـlabel، و«Cyber» مرتين، والخيارات كانت «Elemental HERO Flame Wingman (yours)»، «Red-Eyes B. Dragon (opponent's)»، «Blue-Eyes White Dragon (opponent's)» — مفيش Cyber. الحارس `prompt-option-not-found-for-pick` ضرب مرتين فوق `expect_guards=0`، والـfallback خد 2559. وكنترول 2625 مافشلش بس **مش أخضر**: `STATIC EXPECT UNWITNESSED` و`unmeasured=1`، وطبع `can_normal_summon(2625)=false tribute_req=-1`. **ولا حاجة في الخلية دي بتثبت `tribute_summoned`** — مابتقراهوش.
- **`661e6511`** تعليقين على 3288 Kid Guard كانوا بيقولوا إن مفيش كارت في البول اسمه Hero Kid: الصف 3614 هو «Hero Kid» (عربي «الفتى الشجاع»)، والبحث `name_matches` → `card_name` → `CardDB.name_of(cid,"eng")` substring، فالطُعم بيتفعّل. **ومش بيثبت:** إن 3288 شغال — مفيش خلية بتشغّله، ده تصحيح قراية.
- **`59b9b8f0`** خلية `gy_pile_ghost` مع NOTES: ملفات بس (330 سطر، صفر تعديل في كود المنتج). **ومش بيثبت:** ولا حاجة — لسه ماتشغّلتش على المسار من عندي.
- **`e101154b`** ديل مسحة التعليقات: تلات سطور جديدة بس (3696 `last_tribute_ids`، 3239 فلاج «negated» موجود، 3709 `arm_banish_on_leave`)، والستة التانيين فيهم من `703e166c`. تعليقات بس، 21 إضافة و15 حذف. **ومش بيثبت:** ولا حاجة عن السلوك.

### 11.99.3 ستة كنت فاكرهم في الطابور ولقيتهم نازلين

- **`03d707aa`** إسقاط المفتاح المنفصل لما الطاولة أو زون الموديل مابيبقاش فيه الكارت. الباتش اللي جالي بعدها (`fix-detached-gate`) **نفس الـhunk حرفيًا** (نفس `@@ -1884,6 +1884,17 @@` ونفس الإحداشر سطر)، فمكانش ينطبق لأنه نازل. **ومش بيثبت:** إن الشبح اتصلّح — ده بيحدّ الصمت على 89/720 (حد الـ90 tick، حوالي 3 ثواني)، والإصلاح الدائم على جهة الإصدار (`joey_presentation_adapter.gd:1130` بيبعت `field_detach` ويرجع من غير move). **والثغرة اللي فضلت مفتوحة:** التلات شروط (الكائن فاضي، زون الموديل فاضي، الكروت مختلفة) مابتغطيش الحالة اللي الكائن والموديل متفقين فيها على نفس الزون الغلط.
- **`d2848888`** خلية `control_move` (أربع أذرع، 720 فريم) — كانت في الطابور كنص، ونزلت قبله.
- **`7e11ace9`** خلية `drawn_faces` بالصف التالت (`place_then_detach`).
- **`718cea2a`** شكل حارس واحد لشكل التكستشر على إحداشر موضع في `duel_portrait_effects` — الباتش اللي جالي بنفس الـ24/16 مكانش ينطبق لنفس السبب.
- **`e6cf3334`** خلية حراس شريط الخط في `deck_editor`، واحدة لكل مسار لعبة.
- **`a5ae01be`** صف الديك في البروفايل بيقول «كروت» والمدى من زوج ثوابت واحد، و**`54c1bf1d`** صف اللاعب في الرانكد بياخد مركزه من الريلاي مش من إعادة حساب. الاتنين دول هما اللي وصلوا كباتشين «20b» و«21» وطلعوا نازلين بالفعل.

**اللي لسه بره الدفتر:** الباتشات اللي جات بعد 15:00 — اللي نزل منهم بقى في السيكشن ده، والباقي (**باندل كارت-ديتيل-ريفيل** بيتحبس بأمر لحد ما يجي re-cut بـfloor: 0.75 ثانية لحد 60 كلمة وبعدها خطي لسقف 2.0) **مش نازل ومش مكتوب هنا كإنه نزل**.

**درس السيكشن، وهو اللي خلّى سبعة من أربعتاشر باتش مش محتاجين نزول:** باتش بيتقص على «origin/release/1.4.1» من worktree ماعملش fetch بيبان stale، والشيب بيدفع بالـrefspec على الـURL فمرجعه المحلي `origin/release/1.4.1` بيفضل واقف عند `e0f32ead` والتيب الحقيقي `e101154b`. اللي بيقرا المرجع المحلي بيشوف تيب قديم بخمس-ست كوميتات وبيفتكر الكوميتات مش موجودة. **التيب اللي يتقص عليه هو اللي الشيب بيقوله، مش اللي في المرجع المحلي.**

### 11.99.4 اللي دخل بعد 11.99: كارت-ديتيل-ريفيل بالـwall-clock، والـfloor (باندل تاني)

- **`fe8e1d06`** دمج `--no-ff` لـ`refs/heads/fix/card-detail-reveal-wall-clock` من الباندل التاني (md5 `3708bcab…`، وفيه كوميتين: `4d7cdc61` الـbudget بالثواني و`1d535dca` الـfloor). الباندل الأول `7f3feb65` **مش في التاريخ ده** — كان محبوس بأمر لحد ما الـfloor يجي.
- **الـclamp زي ما اتطلب:** `REVEAL_SECONDS` 0.75، `REVEAL_MAX_SECONDS` 2.0، `REVEAL_WORDS_PER_SECOND` 80.0، و`_duration = clampf(words / 80.0, 0.75, 2.0)` عند `card_detail_reveal.gd:61`. معدل واحد وclamp واحد.
- **والاكتشاف اللي بيسعّر الباج:** العيب القديم موجود **من 20 كلمة** أصلًا — 0.667 ثانية على 60 fps مقابل 1.000 على 5 fps — فهو مش باج نصوص طويلة، هو اعتماد على الـtick loop في كل طول.
- **أنا شغّلت الخلية على التيب المدفوع** مش نقلت أرقام اللين: `godot --headless --path game -s res://tests/card_detail_reveal_time_test.gd` → «card detail reveal time: 0 failed» وexit 0. أرقامي على 60/30/17/5 fps بفريم بطيء 0.200 ثانية: 45 كلمة 0.750 / 0.767 / 0.765 / 0.800 (spread 0.050)، و90 كلمة 1.133 / 1.133 / 1.176 / 1.200 (spread 0.067)، والأرضية 60 كلمة = 0.750 بالظبط والسقف 200 كلمة = 2.000 بالظبط، وكل طول بيخلص جوّه نافذته ويعرض النص كله (visible=439/439 و889/889). **ومش بيثبت:** إن الشاشات التلاتة بقت بتقيس بالطريقة دي في اللعب الحقيقي — الخلية بتدرايف الكلاس زي ما الشاشات بتدرايفه، لكن مفيش رن على شاشة حقيقية هنا.
- **ملاحظة على تشغيل الخلايا التلاتة بتاعة الشبح** (نفس الجلسة، على `bd96723c`): التلاتة **مابيثبتوش حاجة** — كل واحدة بتطبع سطور `CELL` وبتنادي `get_tree().quit(0)` على طول، فـexit 0 معناه «المشهد خلص» مش «الادعاء ثبت». و`drawn_faces` على `--headless` بتطلع `textured=0` و`drawn_cards=[]` وكل فريم «bad» وexit 0 — أخضر ماشافش حاجة؛ وتحت `xvfb-run` طلعت `zone_sprite_bad` 9 و9 و0 مع `drawn_cards` مليانة. **ولازم يتقال مع أي رقم منها: ده من أصول الشجرة نفسها مش من `/tmp/dataext/data`** (23 تحذير «Recurso no encontrado» في الرن).

### 11.99.5 نزول اليوم كله على `release/1.4.1` + مسار الريلاي اللي كان بيخلي خلايا الأونلاين مش مقاسة

**التيب بقى `de138cd7`** (عداد البيلد 10 → 11، ومشروع الأندرويد بيحسب `version/name` و`version/code` وقت البيلد من `game/tools/version_scheme.py` + `game/tools/build_counter.txt`، فمفيش أي `version/name` مكتوب في `export_presets.cfg` محتاج يتعدل — 10 = 1.4.4، 11 = 1.4.5).

- **`b9814830`** قاعدة الملكية في `duel_card_table.gd take()`: `expect_card` افتراضيًا -1 (السلوك القديم)، والحركة ما بتفضّيش خانة فيها كارت تاني. الخلية `deck_by_id_late_move` نزلت مع الإصلاح ونفس الكوميت فيه الرقم: 10 قبل، 0 بعد. **اللي مش متقاس هنا:** الخلية دي بتقيس الحركة دي بس، مش أي حركة تانية بتعدي على نفس الهاندلر.
- **`5f97de79`** الخلية بقت خلية رجريشن عادية بقاعدة الملكية (أخضر = القاعدة شغالة)، والكلام القديم «الأخضر هنا مش دليل صحة» اتشال لأنه بقى غلط على الشجرة دي.
- **`081b45d2`** p12 اتجاه الإطار، **`b84197b3`** p13+p14 (الهولد من اللاندينج + سقف 18000ms)، وسويت `pick_mark_test` **13/13** على التيب ده.
- **`4a491de3`** sp2_b28 بقى فعل حقيقي (1540 متنصب، دور، تفعيل على Gradius مع designate): `ST_EQ eq0=1 link0=500 atk0=1500 base0=1200`، وخلية 1448 لسه مرفوضة R-AA قبل وبعد (صف لوحده، مش من الكوميت ده).
- **`cd7c4c08` + `5794d71c`** سبيل-كاونتر: guard 1 و rig proof 2 أخضر في الحالتين، وpair 3 أحمر قبل الإصلاح (`expected p0.counter.5 == 3.0, got 2`) وأخضر بعده. **القاعدة اللي اتكسبت:** لو الحاجة اللي بتتقاس والخلية بيشتركوا في مورد حد تاني بيستهلكه، اقيس على عدّاد المستهلك ما بيوصلهوش.
- **`3807f63c`** تبار الهَب شكلها من الكانفس (صف واحد على الديسكتوب، صفين على الموبايل)، **`96a83edf`** god-nonegate (شيل `check_in_handler` الميت)، **`f4b72029`** صف Spine في README.
- **`5e999ee9` + `414caa80`** ديك-لودر id 0: `RESOLVE_SWEEP decks=120 with_id0=1 unresolved_decks=1 → 0`، و`DEAL kaiba L8 p1 deck=0 hand=0 → deck=35 hand=5 match=true` والـP1IDS فيه `,0,` تلات مرات. **الخطر المسجّل:** 0 هو كارت حقيقي (Blue-Eyes، صف 816) وهو نفسه قيمة الخانة الفاضية — الباتش بيعلم اللودر إن 0 كارت، وكل حاجة بره الديسباتشر لسه بتقراه كـ«فاضي».
- **`3db09d86`** option A سبع مواقع (أخطرها clawback التلات نسخ في `save_data.gd:167`)، متأكد على بووت حقيقي: sweep = 0، والصفقة 35/5، و**صفر سطور SCRIPT ERROR**. الموقعين المستثنيين بقصد: `card_tables.gd:144` و`custom_effects_monsters_2.gd:4281`.
- **`616951dd`** خلية عرض الرسالة السريعة: **أخضر على بوكسي** `CELL RESULT: PASS (0 failed)`، `G_SWEEP dialogs=4315 taller_than_frame=8 pages_over_frame=0 max_page_h=162.0 at_id=4205 frame_h=198.0`، و`C_CAP content_h=837.0 bubble_h=198 fit=false clip=true` مع الليبل مقصوص ومش متمدد.
- **`d69d4913`** Princess of Tsurugi 265: موقع واحد في `duel_port_h.gd f555ee0`. **مش متقاس هنا** (مفيش fixture للكارت ده في الشجرة) — الأحمر/الأخضر بتاع اللين. ونص الكارت غلط في الست لغات (eng/spa/fra/ger/ita/jpn) وبيوصف الجنب الغلط، والـpack ما اتلمسش.

**مسار الريلاي — أهم حاجة اتعلمتها النهاردة:** خلايا الأونلاين **كانت قابلة للقياس من البوكس ده طول الوقت**. السبب إنها كانت بتفشل عند `CHECK FAIL the two clients paired on the relay` هو إن `tests/duel_harness/run_online_pair.sh` بيدوّر على `../relay-server` نسبة لمكان الاستدعاء، والريلاي عند **`/tmp/wtmerge/relay-server`** (`server.js` موجود هناك). تشغيله:

```
cd /tmp/wtmerge/relay-server && PORT=8099 setsid nohup node server.js > /tmp/relay.log 2>&1 &
```
وبيطبع `[poc-online-relay] listening on 0.0.0.0:8099 (storage=json, google=false)` — يعني **مفيش قاعدة بيانات مطلوبة للـpairing** خالص؛ Postgres بتاع مسارات الحساب والحفظ بس. وبعد كده أي خلية بتشتغل بـ`--role=host` و`--role=guest` و`--relay=ws://127.0.0.1:8099` و`--codefile=<file>`. **الإصلاح الدائم المقترح:** السكربت يجرّب `../relay-server` بعدين جذر الريبو بعدين `$RELAY_SERVER_DIR`.

**اللي لسه بره الدفتر:** هارنس ANSWERS trailer (مستني rebase)، ونص 265 في الست لغات + `common/bin/card_desceng.bin`، وAPK 1.4.5 من CI (run 48576958204، لسه queued وقت كتابة السطر ده).

**والريلاي بيموت مع الساندبوكس:** أي `setsid nohup node server.js` بيتقفل لما الساندبوكس يعيد التشغيل، فلو حد بيسأل «أقدر أشغّل خلية أونلاين؟» الجواب أيوه، بس الريلاي لازم يتشغّل **في نفس الرن** اللي فيه الخلية، مش قبله بساعة. الأمر واحد: `cd /tmp/wtmerge/relay-server && PORT=8099 setsid nohup node server.js > /tmp/relay.log 2>&1 &` وبعده تأكد بـ`(echo > /dev/tcp/127.0.0.1/8099) && echo OPEN`.

## 11.100 جلسة 2026-12-10 19:05: ستاشر كوميت على `release/1.4.1` من 15:20 لـ19:00، وحاجتين في الأداة نفسها

**التيب بعد السيكشن ده: `722d1a3f`** (اتأكد بـ`git ls-remote`). كل الهاشات اللي تحت اتأكدت `merge-base --is-ancestor` على التيب ده، ما عدا واحد (التغذية) لأنه على فرع تاني. **مفيش حاجة هنا في أي بيلد، ومفيش تاج جديد بعد `v1.4.4` (`175bf20f`).**

### 11.100.1 التغذية: أول مرة تخرج من 1.4.1

- **`18a15100`** على `update-feed` (مش على `release/1.4.1`): `android_update.json`، 1.4.6، `version_code 96917912`، والرابط `https://gofile.io/d/vLTpVCse`. أربع سطور اتغيّرت.
- **البوابة اتقاست على الأرتيفاكت مش على سجل:** الـAPK نفسه بيقرا `android_version_code 96917912` (sha256 `6e566301…6f03`)، والرقم القديم اللي على التغذية كان `96855787`.
- **والبروب على شجرة متستامبة 1.4.1** (`res://tests/update_feed_probe.tscn`): `96917911` بيقرا «available» وبيسمّي 1.4.6، و`96917912` بيقرا «current»، و`96918000` بيقرا «current».
- **ومش بيثبت:** إن صفحة gofile نفسها شايلة بيلد `96917912` — الصفحة مافتحتش، فده **غير مقيس**.

### 11.100.2 `allow_copy` والهجرة العكسية `dd7b5e3f`

- الافتراضي بقى **مفتوح** للحسابات الجديدة (default العمود في Postgres والمخزن الـJSON)، وهجرة مفاتيحها `migration:allow_copy_reopened_2026_12_10` بتحط `allow_copy TRUE` على كل الصفوف المقفولة الموجودة.
- **ودي بتعكس** `migration:allow_copy_closed_by_default` اللي كانت قفلت كل الحسابات الموجودة النهاردة.
- **اللي لازم يتقال في السطر ده:** الهجرة العكسية **ضيّعت اختيار لاعب مش مسجّل**. اللي قفل بنفسه مش معروف من اللي اتقفل عليه، فالإصلاح هو **الافتراضي القديم (مفتوح)**، مش استرجاع اختيار كل لاعب.
- الصف المفتوح بيعرّض **الديك المتزامن الأونلاين** لباقي اللاعبين المسجّلين، مش الكولكشن.
- **ومش بيثبت:** سلوك الريلاي الحقيقي — مفيش خلية أونلاين اتشغّلت على الكوميت ده. النشر نفسه (18:50، `dep-dcddgfqvcj2c73aokrl0`) جاي من مسار الريلاي **ومش متأكد منه هنا**.

### 11.100.3 حاجتين في الأداة، الاتنين اتقاسوا النهاردة

- **`rc=3` رفض، مش نجاح ومش فشل.** الهارنس بيطبع سطر `EXIT code=` ومعناه مع كل رن (`duel_harness.gd:3619`): `0` كل خلية اشتغلت واتقاست وعدّت، `1` ادعاء محكوم فشل أو خلية معلنة ماجرتش أو خلية اترفضت، **`3` حارس العمليات رفض يبدأ لأن فيه Godot تاني حي** (`GODOT_GUARD_REFUSE_RC` عند `:2265`، و`quit(3)` عند `:2371`)، و`4` مفيش فشل وفيه خلية UNMEASURED. والرفض **بينتج ولا رقم** (تعليق `:2317`: produces no number) — ففي سويب على ملفات كتير، رن مردود بيقرا زي نجاح ساكت. **اقرا سطر `EXIT`، مش الـrc لوحده.**
- **مسار `activate` في `hero_ign.json` نداء مباشر:** الهارنس بيقولها في هيدره (`:9-10`): كل سيناريو بينادي `CustomCardEffects.can_activate()` و`resolve_chain_link()` **على طول**، و**ما بيشغّلش** مسار التنشيط بتاع المحرك (بناء السلسلة، نوافذ الـUI، نوافذ التوقيت). يعني كل أخضر في الملف ده **أخضر نداء مباشر**، ومش دليل على إن التنشيط في اللعب الحقيقي بيعدي.

### 11.100.4 اللي نزل، واحد واحد

- **`a70f03ce`** باتش 35: `launcher_controls.gd` + `online_hub.gd` — إخفاء فحص التحديث في الهب الأونلاين والافتراضي «نسخ مفتوح». **اتقاس:** استيراد هيدلس نضيف، و`--check-only` زي الأساس بالظبط. **ومش مقيس:** سلوك الكليك الحقيقي.
- **`af7effa3`** DIAG3224: تتبع اختياري في ست ملفات (`custom_card_effects.gd`، `custom_effects_monsters_2.gd`، `duel_cmds.gd`، `duel_port_b.gd`، `duel_port_f.gd`، وREADME). **اتقاس:** استيراد نضيف. **ومش مقيس:** إن التتبع بيطبع اللي المفروض يطبعه.
- **`0205b14e`** ختم بيلد الخصم في الفاصل: `normal_duel.gd` +49. **اتقاس:** استيراد نضيف. **ومش مقيس:** المسار الكهربي ولا اللّايوت.
- **`bed47d3c`** تمرير صفحة البروفايل في الهب الأونلاين: `online_hub.gd` 29+/33-. **اتقاس:** استيراد نضيف. **ومش مقيس:** اللّايوت على أندرويد ولا اللمس.
- **`7020d309`** 52 شرط ماسك على خلايا الأكت بتاعها محتاج البت: 52 مفتاح في 19 ملف (action 0 → bit 0x1، action 10 → bit 0x400). **اتقاس عندي:** 52 مفتاح `expect_mask_has` بالظبط، و19 JSON بيتقرأوا، واستيراد نضيف. **واللي في نص الكوميت من المسار:** 57 قراية ماسك على السويب، واحدة حمرا وهي كنترول الـmust-fail بتاع قارئ زون المنيو. **الخلايا نفسها ماتشغّلتش عندي.**
- **`42349bae`** README: تلات قرّاء ماسك وتلات حالات لكل خلية (+34).
- **`811e6314` + `0f822478`** زوج NOHANDLER: الأول بيقارن ادعاء الاسم بجدول الديسباتش (+45 في الهارنس و`zz_nohandler.json` بـ80)، والتاني بيحسب NOHANDLER كادعاء معلن (+9 و`zz_nh_bare.json` بـ20). **اتقاس:** البلوبات النهائية مطابقة لفحص الزوج بايت-بايت، والاستيراد نضيف. **ومش مقيس وقتها:** أحكام الفيكستشرز في التشغيل.
- **`fe716d83`** باتش 11: الهارنس بيحتفظ بتغطية NOHANDLER اللي اتقاست بعد الـreset (+8/-4).
- **`5bc91303`** `bp_attack`: `st_native` بيقدر يهجم من الـBattle Phase الحالية (+29/-19 في الهارنس، README، و`hero11_3704_bp.json` بـ158). **رنيت الخلايا التلاتة على التيب المدفوع:** الهارنس `b818ebdf00ca20c11ef04f4fdf85b04b` @18,076 سطر؛ 3704 GREEN، وAvian GREEN، وكنترول Avian المقلوب **RED بالتصميم**، وذراع إساءة استخدام Main Phase **RED عند حارس الفاز**. **ومش بيثبت:** أي كارت بره الأربع خلايا.
- **`58906c66`** Ojama Match 3181: السومون العادي بقى بيمشي على الـprimitive. **ده re-point بلا-رجريشن مش إصلاح مقيس:** قبل وبعد على `fe716d83` نفس الأحكام بالظبط — اختيار البحث واختيار السومون GREEN، المعايرة RECORD، وكنترول السومون و`ojama_match_real` **REFUSED R-AA** والمحرك هو اللي جاوب الديالوج. **وفلاج `tribute_summoned` على سومون 3181 مش متقاس.**
- **`0f475d4b`** باتش 12: الهارنس بيحسب ادعاءات NOHANDLER بعد ما السيناريو يتعمله reset (+13/-6). استيراد نضيف.
- **`3192845d`** باتش 13: `nohandler_dispatch.json` بـ36 سطر — خليتين (3908 و3910) بتشيل الادعاء على جدول الديسباتش. **الرن على التيب المدفوع:** الهارنس `fe8fd944acc283fe265b5c2c1fbc7e44` @18,083، الاتنين GREEN، `COVERAGE mismatched=0`، والعرض بيقول `asserted+0`. **الدليل هو غياب من جدول الديسباتش وبس.**
- **`8a2cdda1`** باتش 14: تقاعد سبع خلايا NOHANDLER، سطر سبب لكل واحدة، 224 سطر اتشالوا من `_lane3_nohandler.json` (9 خلايا → 2). **واتقاس:** `git apply --check` نضيف على التيب، والبلوب `d48df39a` مطابق، والاستيراد نضيف.
- **`722d1a3f`** باتش 15: README +9 — بيشرح إن خلية NOHANDLER بتطبع `asserted+0` وادعاءها اتنفّذ، وإن اللي يتقرا هو `failure_events` وسطر `!! NOHANDLER` فوقه، وإن تحريك `_a_before` كان هيحرك `_ga_arms` اللي بيقرر رفض R-GA، فده حد عرض مش إصلاح. **اتقاس:** الكوميت README بس (+9)، و`git apply --reverse --check` للباتش على الشجرة نضيف، والاستيراد نضيف.

### 11.100.5 تشغيل `_lane3_nohandler.json` على التيب `722d1a3f`

- الهارنس `fe8fd944acc283fe265b5c2c1fbc7e44` @18,083، والهوية مثبتة بـ`--expect-harness-md5`.
- **النتيجة: الخليتين اللي فضلوا اترفضوا، ومفيش حاجة تانية.** `CONTROL 3008 Tryce` **REFUSED R-AA** (declared answers=0, consumed dlg=0) بـ`failure_events+1` و`asserted+2`، و`CONTROL 2984 Spellbook Organization` **REFUSED R-AA** بنفس السبب بـ`failure_events+0` و`asserted+2`.
- السبب مكتوب في اللوج: المحرك جاوب نوافذ `dlg` من غير ما يتصرف جواب معلن — «Choose the card to discard» في Tryce، و«Choose the top card» و«Choose the next card» في Spellbook (`auto_answered=3`). يعني **مفيش اختيار لاعب اتقاس في الاتنين**.
- `rc=1`، و`EXIT NONZERO FROM REFUSED CELLS: refused=2, judged claims failed=1`، و`COVERAGE mismatched=0`، ومفيش خلية RED ومفيش `SCRIPT ERROR`.
- **ومش بيثبت:** أي حكم على أي كارت. الخليتين دول كنترولات مرفوضة، والسبع خلايا اللي اتقاعدوا في `8a2cdda1` اتشالوا **بغياب من جدول الديسباتش**، مش بتشغيل. و`PF21 unattributable=1` (ادعاء لاعب واحد الحارس ماقدرش يوصله لكارت) — تحذير مش رفض، و`0` تحذير لاعب غلط.

**وده سطر معرفة، مش كود: مفيش حاجة هنا في أي بيلد.**

## 11.101 جلسة 2026-12-10 19:18: تلات كروت على `release/1.4.1` — 3797، و2588، و2612 — وحدود كل واحدة مكتوبة معاها

**التيب بعد السيكشن ده: `735421f6`** (اتأكد بـ`git ls-remote`). **مفيش حاجة هنا في أي بيلد، ومفيش تاج جديد بعد `v1.4.4`.** الهارنس في كل الرنات اللي تحت `fe8fd944acc283fe265b5c2c1fbc7e44`، وكلها `xvfb-run` مع `--data=/tmp/dataext/data`.

### 11.101.1 `571f1642` — Clock Tower Prison 3797: بتتحط عادي، وما بتستدعيش Dreadmaster غير بالتدمير

- الملف: `custom_effects_spells.gd` +8/-2 (صف في `IDS`، بوابة في `can_activate` — من الهاند أو من زون الفيلد وشها لتحت — وحارس في فرع `resolve` على `ctx["sent_to_gy_destroyed"]`)، ومعاه `clocktower_3797_probe.gd` +33 و`clocktower_3797_play.json` جديد.
- **اتقاس:** البروب 7 أذرع OK و«CLOCKTOWER 3797 GREEN» وrc=0، وفيهم الذراع 5 (تفعيل عادي وفيه Dreadmaster قانوني في الديك: `handled=true` وفضل في الديك ومفيش زون) والذراع 6 (`face_down_offer=1 face_up_offer=0`). والخليتين GREEN وrc=0: البت 0x8 معروض، وaction 3 بيحط الكارت في زون 10، والـDreadmaster اللي اتزرع فضل في الديك.
- **والفالسيفاير بتاع الحارس من المسار:** شيل حارس `sent_to_gy_destroyed` وبس، والذراع 5 بتبقى حمرا (`in_deck_after=false dreadmaster_zone=0`) — يعني الذراع مش بتعدي بلوحة ساكنة.
- **ومش مقيس:** Joey (المشهد يوجي بس)، وخليلة الكنترول الرابعة في `darkcity_3798.json` (رفض) ماتشغّلتش قبل التايم-أوت بتاعي. والجار 3798: تلات خلايا من أربعة GREEN، وذراع 4 في `darkcity_3798_probe` (بند 3، «may-bail») **بيفشل بنفس الشكل قبل الباتش وبعده**، فهو الفجوة اللي تعليق `IDS` بيسجلها، مش رجرسيون.

### 11.101.2 `15d6ffeb` — Guardian Slime 2588: بتدور على الـRa S/T الحقيقية وبتستدعي نفسها من ضرر القتال

- الملف: `custom_effects_monsters_1.gd` سطر واحد (لستة البحث `[2507, 2517, 2604, 2652, 2659]` بقت `[2507, 2517, 2610, 2652, 3407]`)، و`duel_port_m.gd` +2 و`joey_port_t.gd` +2 (نداء `_guardian_slime_after_damage` للاعب اللي خد الضرر)، والخليتين.
- **السبب اللي خلّى النداء لازم:** الهاندلر موجود أصلًا في `custom_duel_ops.gd:569` وكان بيتنادى من `damage()` و`battle_damage()` بس. مسار ضرر القتال بتاع المحرك (`f574420` و`f5a2990`) بيكتب الـLP عن طريق `f54ef90` وينادي `CustomCardEffects.on_battle_damage` وبس، فالهوك مكانش بيوصل خالص.
- **اتقاس قبل/بعد على نفس الخلايا (قبل على `84ec0eb2`):** `2610` و`3407` كانوا **RED** وبقوا **GREEN**؛ و`2507`/`2517`/`2652` GREEN في الحالتين. و`2659` و`2604` راحوا من **RED** لـ**UNMEASURED**: اللستة القديمة كانت بتضيفهم والجديدة لأ، بس الغياب مالوش دلتا، فالإزالة نفسها **مش أخضر**.
- **وخليتين ضرر القتال الاتنين REFUSED R-AA في الشجرتين** (المحرك جاوب ديالوج الإفكت الاختياري: declared answers=0، consumed dlg=0). الحكم هنا **دلتا حالة مش أخضر رسمي**: قبل، فيلد p1 فاضي والخلية بترمي `expected p1.field.any:2588 == true, got false`؛ بعد، `p1 field={0:"2588@0"}` و2588 خرجت من الهاند، وp1 على 5600 في الرنتين، وكنترول Blue-Eyes فيلده فاضي.
- **ومش مقيس:** Joey في الشجرة — اللي اتعمل فيكستشر سكراتش ماتكومّتش، ولوجّه بيطبع `AUTO_ANSWER 0 IMPLICIT` (البورت جاوب ديالوج بنفسه، فالأخضر فيه اختيار البورت). كمان مش مقيس: تعارض الـhopt slot 2 بين الاستدعاء وقت الضرر وإفكت البحث في الجراف على نفس الكارت، ونص الكارتين 2604/2659 اللي الخليتين السالبتين بتسمّيه.

### 11.101.3 `735421f6` — Millennium Seeker 2612: نفس الهوك، والفرق بس

- **دلتا فوق كوميت Guardian وبس:** أربع سطور `_seeker_after_damage` (اتنين في `duel_port_m.f574420` واتنين في `joey_port_t.f5a2990`) وخليتين (`seeker_2612_battle_damage.json` و`god_slime_2554_three_tributes.json`). الباتش اللي جاي من المسار كان superset فيه Guardian كلها، فاتقصّت منه الأجزاء اللي نزلت قبل كده (نفس فكرة الباتشات اللي بتنزل ناقصة) واتطبّق كباتش دلتا بعد `git apply --check` نضيف، والـdiff الناتج أربع سطور بالظبط.
- **اتقاس:** خلية السيكر **REFUSED R-AA** برضه، والدليل دلتا حالة: `p1 field={0:"2612@1000"}` و2612 خرجت من الهاند وp1 على 5600، وكنترول Blue-Eyes فيلده فاضي على 5600. وخليّة `god_slime_2554` **GREEN** (رع اتنصب وGod Slime واحد وشّه لفوق كافي كتريبيوت، و2554 راح الجراف، `asserted+2`)، وكنترولها (مونستر عادي واحد) **UNMEASURED** فمش أخضر.
- **ومش مقيس:** عتبة الـ1000 (الخلية بتضرب 2400، فـ999 مقابل 1000 ماتجربتش)، وJoey للسيكر (الريج بتاع Joey مابيوصلش له؛ رن الـscratch بتاعي كان لـ2588 بس)، والأحمر-قبل لخلية السيكر ده قياس المسار مش قياسي.
- **`joey_battle_damage_UNRUN.json` ماتكومّتش** — ده فيكستشر مش شغال، اتبعت كنقطة بداية بس.

**وده سطر معرفة، مش كود: مفيش حاجة هنا في أي بيلد.**

## 11.102 جلسة 2026-12-10 19:47: حداشر كوميت على `release/1.4.1` بعد 11.101 — الفلاش، واللمس اللي شكا منه، والتسع كروت اللي الفحص رفضها

**التيب اللي السيكشن ده اتكتب عليه: `9298104a6f11cb22d0a99abe64f57c896258e533`** (اتأكد بـ`git ls-remote`، والشجرة نضيفة). السيكشن نفسه كوميت لوحده على `NOTES.md` بعده. **مفيش تاج جديد بعد `v1.4.4` (`175bf20f`)، ومفيش حاجة هنا اتنشرت كأرتيفاكت.**

**الهارنس اتغيّر في وسط السيكشن ده، وده اللي بيخلي أي رقم هنا مقروء:** في `008b7b03` الهارنس بقى `63291268a7639fca0199ed7ab32497f0` @18,125 (كان `fe8fd944acc283fe265b5c2c1fbc7e44` @18,083، والفرق في الملف +47/-5). يعني أرقام 11.100 و11.101 اللي على `fe8fd944` مش على نفس الأداة اللي تحت. كل رن تحت اتثبت بـ`--expect-harness-md5=63291268a7639fca0199ed7ab32497f0` والتريلر بيطبع `HARNESS IDENTITY PINNED md5=… lines=18125`. وباتش الفلاش هو اللي نزّل تغيير الهارنس معاه في نفس الكوميت، فمفيش كوميت هارنس لوحده.

**والاستيراد الهيدلس على التيب `9298104a` نضيف:** `--headless --import` بـrc=0، ومفيش ولا سطر `SCRIPT ERROR` ولا `Parse Error` ولا `Failed to load`. الاستيراد النضيف ده بيغطي الملفات اللي تحت كلها كشجرة واحدة، ومش بيثبت سلوك أي واحدة منهم.

### 11.102.1 `008b7b03` — HERO 35 Flash of the Forbidden Spell: بياخد نسخ الجراف الصح، والتعادل معاها

- 11 ملف، 703 سطر داخل و58 خارج: `custom_duel_ops.gd` +85، `custom_effects_monsters_2.gd` (98 سطر بين +/-)، `duel_decl.gd`، `duel_port_c.gd`، `duel_port_f.gd`، `duel_port_g.gd`، `duel_port_m.gd`، `duel_prims.gd`، والهارنس (+47/-5)، والفيكستشر `hero35_flash_exact_grave.json` +493.
- **اتقاس:** سبع خلايا على الهارنس `63291268`، ستة GREEN وواحد RED بالتصميم (كنترول)، rc=0.
- المعرّفات اللي جابت الفلاش كلها من الكوميت ده: `_flash_offer`، `commit_core_battle_grave`، `run_core_battle_grave_callbacks` — مفيش تنفيذ تاني في الشجرة، ومفيش باتش فلاش قديم مني بقى مكرر.
- **ومش مقيس:** Joey (الفيكستشر يوجي)، وإن السبع خلايا هي كل مسارات الفلاش — اللي مش مغطى مكتوب في الفيكستشر نفسه.

### 11.102.2 `51ffac9a` — الفيس أوفرلاي بيقعد في الفريم، وملاحظة الستيل شالت ملفين مش موجودين

- ملفين، 27 سطر داخل و11 خارج: `core/card_face_overlay.gd` +30/-…، و`assets/cards/face_text_stale.json` (شال إشارتين لملفين مش في الشجرة).
- **اتقاس:** الاستيراد الهيدلس على التيب (فوق).
- **ومش مقيس:** إن الأوفرلاي بيبان مظبوط على الشاشة — مفيش رندر بصري في السيكشن ده. وخلايا `tests/face_overlay_fit_cells.gd` اللي نزلت في `38726519` **ماتشغّلتش**، فمفيش رقم على الفيت نفسه.

### 11.102.3 `d509a3d4` — سينس الأوفرلاي بيرفض بصوت عالي بدل ما يكتب تقرير فاضي واثق

- أربع ملفات، 58 داخل و10 خارج: `duel/core/card_tables.gd` +2، و`tests/face_overlay_census.gd` +48/-…، و`tests/face_overlay_shot.gd` +13/-…، وفيكستشر.
- **اتقاس:** الاستيراد الهيدلس.
- **ومش مقيس:** السينس نفسه ماتشغّلش على التيب، فالرفض الجديد (بدل التقرير الفاضي) **مش مقيس**.

### 11.102.4 `95e99806` — جسم ميتاداتا بايظ مابقاش يتحوّل لأوفررايت على حفظ الكلاود

- أربع ملفات، 40 داخل و7 خارج: `autoload/cloud_sync.gd` +18، `core/duel_level.gd` +8، `scenes/duel/duel_scenario.gd` +10، وفيكستشر.
- **اتقاس:** الاستيراد الهيدلس.
- **ومش مقيس:** مسار المزامنة نفسه — مفيش رن أونلاين في السيكشن ده، فحماية الحفظ دي **مش مقيسة على ريلاي حقيقي**.

### 11.102.5 `38726519` — خلايا فيت الأوفرلاي اللي كانت ناقصة من باتش الكومبوزيتور

- ملف واحد +85: `tests/face_overlay_fit_cells.gd`. الملف ده كان untracked في الباتش الأصلي فما نزلش مع `51ffac9a`، وده كوميت تاني بيه لوحده.
- **ومش مقيس:** الخلايا ماتشغّلتش. اللي اتأكد بس إن الملف في الشجرة والاستيراد نضيف.

### 11.102.6 `b21d18d9` — خلية 3013 بتتأكد من اختيار الجراف اللي الإصلاح بيعرضه، وكنترولها يقدر يبقى أحمر

- ملف واحد، 5 داخل و3 خارج: `tests/duel_harness/sr3013.json`.
- **اتقاس قبل كده في نفس الجلسة:** الإصلاح نفسه `18fd8022`، واتأكد إنه **سلف** `38726519` بـ`merge-base --is-ancestor`.
- **ومش مقيس في السيكشن ده:** الرن بعد تعديل الخلية — الخلية المعدّلة ماتشغّلتش بعد التعديل، فالأحمر-قبل/الأخضر-بعد على الخلية دي **مش مقيس**.

### 11.102.7 `606ae3b5` — ريج نوتس سكشن 8: وصفة ريج الديك-سيليكت

- ملف واحد +43: `rig-notes/RIG-NOTES.md` سكشن 8. **ده سطر معرفة، مش كود.**
- **وسكشن 9 (`5a5b0722`) مرفوض:** بيدق في `RIG-NOTES.md:115` بعد ما سكشن 8 نزل، فرجع للمسار يعيد قصه. مش هيتعمل hand-merge.

### 11.102.8 `420a3f53` — خلية 3034 بتقرا الـATK بعد `end_battle_atk` جوه نفس الـact

- ملف واحد +50: `tests/duel_harness/battle_atk_3034_in_act.json`.
- **اتقاس:** GREEN بـ`asserted+2` وrc=0، واللوج فيه `STEP DELTA: 1`.
- **والفالسيفاير من المسار:** على شجرة سكراتش، `end_battle_atk` في `custom_effects_monsters_2.gd:1126` اتحوّل لـ`pass`، والخلية بقت **RED**: `expected p0.atk.0 == 2800.0, got 4650`. يعني الخلية مش expect ساكن بلبس خطوة.
- **ومش مقيس:** مسار اللعب الحقيقي بره الهارنس (الخلية بتدق على الـprimitive على طول)، وJoey.

### 11.102.9 `cd295788` — محرر الديك: السحب بيسيب مكان ما الصباع شال، مش مكان ما داس

- تلات ملفات، 319 داخل وسطر واحد خارج: `core/mobile_pointer.gd` (سطر واحد)، و`tests/deck_select_probe.gd` +304، و`tests/deck_select_probe.tscn` +6.
- **اتقاس على التيب `9298104a`، والبروب مش خلية هارنس** (سكربت مشهد `res://tests/deck_select_probe.tscn`، فمفيش md5 هارنس فيه). حفظ الديك اتصفّر قبل كل رن فالبداية `main=40 side=0` في كل رن تحت:
  - **ماوس** (`--mode=mouse`) rc=0: rect GREEN (`marks_after=27` من 27، والمستطيل فضل `(326,59)-(334,248)`)، سحب كارت GREEN (`main 40→39`، `editor_zone_at_mouse=3` يعني الشنطة)، tap_bag GREEN، tap_button GREEN، multi_move GREEN (`main 39→36`، `side 0→3`، `moved=3`). وscroll **NOT RUN** على الماوس بالتصميم (الماوس بيلف بالعجلة).
  - **لمس** (`--mode=touch --mobile-controls=true`، الموبايل بوينتر الحقيقي) rc=0: الستة كلهم GREEN، وفيهم scroll (`0→3` وكارتش مامشيش).
- **والفالسيفاير:** نفس التيب، `mobile_pointer.gd` رجع لبلوب `420a3f53` (md5 `7d8299ba`، 1469 سطر؛ المصلّح `51925a11`)، والبداية 40/0 برضه: اللمس بقى **RED في التلات إيماءات بالظبط** اللي هي الشكوى. rect: `marks_during=27 marks_after=0 rect_state=0` والمستطيل رجع `(0,0)` — مفيش حاجة فضلت معلمة. سحب كارت: `main 40→40` و`editor_mouse` فضل `(287,59)` و`editor_zone_at_mouse=0` — الكارت ماطلعش. multi_move: `0` من `3` اتحركوا.
- **والمهم:** الماوس فضل GREEN في الشجرتين. يعني العيب **لمس بس**، والذراع الماوس لوحدها مكانتش هتمسكه — وده يفسر إنه جاي من التليفون.
- **ومش مقيس:** توقيت اللمس على جهاز حقيقي، وباقي شاشات محرر الديك.

### 11.102.10 `fa5b60ba` — بروب الفليب يقدر يسلّح علامة الاختيار، ورا `--flipdrv=1`

- ملف واحد، 463 داخل و7 خارج: `tests/duel_harness/online_anim_trace.gd`، والسلاح ورا `--flipdrv=1` فالافتراضي زي ما هو.
- **اتقاس:** الاستيراد الهيدلس.
- **ومش مقيس:** الأذرع اللي بتفتح العلامة ماتشغّلتش في السيكشن ده، فالميزة نفسها **مش مقيسة**.

### 11.102.11 `9298104a` — كروت ميتة v4: تسع خلايا كلهم CLAIM — والفحص رفض التسعة وشغّل صفر

- ملف واحد، 27 داخل و5 خارج: `tests/duel_harness/lane_deadcards_nocell_nine.json`.
- الرن: `--scenarios=res://tests/duel_harness/lane_deadcards_nocell_nine.json --expect-harness-md5=63291268a7639fca0199ed7ab32497f0`. الهوية مثبتة `md5=63291268a7639fca0199ed7ab32497f0 lines=18125`. rc=1.
- **النتيجة:** `declared=9 executed=0 rejected=9`، و`pf_rejects=24` على 9 file-cell pairs و9 أسماء خلايا، و`failed=25 guards=25`، و`PRE-FLIGHT WALK complete files=1 cells=9 rejects=24` (الواك وصل آخره، فمفيش وقفة نص الطريق).
- **السببين، بالنص من الرفض:** `field[1][0]=165.0 :: a field entry must be an object {card,zone,c}` (PF04) و`act=[{ "kind": "st_native", ... }] :: act must be an object` (PF13). الملف ده هو **الوحيد من 1,298 فيكستشر في الشجرة** اللي بيكتب الفيلد كأيديهات عريانة والـact كـarray؛ فيكستشر زي `hero35_flash_exact_grave.json` بيكتب `[[{"card":3269,"zone":0,"c":0}], …]` و`act: {"kind":"st_native","p":0,"steps":[…]}`.
- وخليّة Blast Sphere / Kiseitai فيها كمان رفضين مش شكل: `'field' has no pile to read … write pN.field.<zone> for a zone` (PF22)، و`card 1 is in no declaration of this fixture … the expect can only fail, and its red names no cause` (PF20).
- **يعني مفيش حكم على أي كارت من التسعة، ولا حتى إنهم ميتين.** التسع خلايا دي متألفة بلغة تانية غير اللي الهارنس بيقراها.
- **القرار:** المسار بيعيد قص الملف، مش أنا. السبب إن تمانية من التسعة ترجمة ميكانيكية، لكن خلية Blast Sphere لازم يتغير **معنى** الـexpect بتاعها (فيلد-كونت يبقى قراية زون)، وأي ترجمة بتغيّر اللي الخلية بتأكده بهدوء هي بالظبط الطريقة اللي الأحمر بيها يرجع أخضر.
- **والحاجة اللي تستاهل تتقال:** الفحص رفض التسعة وشغّل صفر. **دي الأداة وهي بتعمل شغلها** — فيكستشر بلغة غلط مايقدرش يطلّع تسع أحكام واثقة على تسع كروت، وقبل شهر كان هيطلّعها.

**وده سطر معرفة، مش كود: الكوميتات اللي فوق نازلة على `release/1.4.1` وكلها متأكدة بـ`git ls-remote`، والسيكشن ده نفسه مافيهوش سطر كود، ومفيش تاج جديد بعد `v1.4.4`، ومفيش أرتيفاكت اتبعت من أي رن فيه خطوة حمرا.**

## 11.103 جلسة 2026-12-10 20:10: تصحيح لقدام على 11.102، وقاعدة قراءة جديدة، وستة كوميتات بعدها

**التيب اللي السيكشن ده اتكتب عليه: `18a46d01d8b953d6ff23e78c86ef0238ddd2cae7`** (اتأكد بـ`git ls-remote`، والشجرة نضيفة). **مفيش تاج جديد بعد `v1.4.4` (`175bf20f`)، والتغذية (`update-feed` @`18a15100`) لسه على 1.4.6 و`version_code 96917912`.**

### 11.103.1 قاعدة القراءة: الحكم مرفوض لو التريلر فيه عدّاد مش صفر

**السبب:** `--strict` مش بوابة. الهارنس بيطبع `PUMP GAP (declared choice not exercised, NOT A PASS under --strict)` وبعدها `EXIT code=0` — لأن فرع `decl_unused` في `_pump_gap` كان بيزوّد `failures` بس لما `_strict_decl` يتظبط، و`_strict_decl` بيتظبط بـ`--strict-decl` مش بـ`--strict`. يعني الرسالة كانت بتسمّي فلاج مش بيحاسب. اتقاس ده على التيب: نفس الخلية على نفس الشجرة، رن بـ`--strict` صريح وطلع rc=0 وثلاث خلايا GREEN مع نفس عدّاد `decl_unused=1`.

**القاعدة السارية:** الحكم مش مقتبس لو التريلر فيه `unconsumed_decl > 0` أو `decl_unused > 0` أو سطر `PUMP GAP` أو سطر `R-DU REFUSED` — مهما كان الـexit code. العدّادات دي بتتقرا زي `fe` و`asserted`.

### 11.103.2 الستة اللي نزلوا بعد 11.102

- **`c76520e1`** — Shadow Mist 3187 الشرط التاني: `commit_core_grave` بياخد `route` والاسمين القديمين بقوا wrapper، `flush_core_grave_callbacks` للطابور الفاضي، `f544300` بياخد route و`send_zone_to_gy` بس هو اللي بيبعت `"send"`، وماركر البذرة في `duel.gd` بيتشال في `on_duel_reset`. خمس ملفات، 175 داخل و30 خارج.
- **`c32cf06b`** — ريج نوتس سكشن 9 (بعد سكشن 8). ملف واحد +39.
- **`644cc3dc`** — 3187 بيسأل بس لما فيه HERO قانوني في الديك (`choose_pile_card` قبل `optional_effect`)، والخليّة الرابعة اللي بتقيس الحالة اللي مفيش فيها HERO، وكنترول الخلية اتشال منه تعريفه.
- **`81fd8cd8`** — الهارنس: **R-DU رفض افتراضي**. تعريف اتأكل وما اتقراش = نتيجة تالتة مرفوضة، مش GREEN بنوتة. الهارنس بقى `1b09a6812d8fa2bde2d0497409ea0a5b` @18,143.
- **`09bbe572`** — الهارنس: سطر R-DU بقى بيتطبع باسم قاعدته بدل ما يتلزق في سطر PUMP GAP. الهارنس بقى **`ec904f27dfc292dadf686d7ac3a96485` @18,150**، وده اللي كل الأرقام اللي تحت عليه.
- **`18a46d01`** — فيكستشر Double Spell 2846: الخليتين كانوا معرّفين `list_picks [0,0]` و`answers [1]` مع بعض، والـ`list_picks` هو اللي كان بيمنع الجواب إنه يتقرا (الـpump بيجاوب على التنشيط بـpick، والجواب بيفضل على الطاولة). اتشالوا، و`answers [1]` فضل في خلية الكنترول، وخليّة Necrovalley اتشال منها الاتنين لأن الـact مرفوض ومابيفتحش حاجة.

### 11.103.3 إعادة قياس اللي كان مقتبس في 11.102 من رن مش strict

- **`battle_atk_3034_in_act.json` + `hero35_flash_exact_grave.json`، على التيب `18a46d01`، هارنس `ec904f27` @18,150، في رن واحد:** `declared=8 executed=8 rejected=0`، `asserted=93`، `rc=0`، وستة GREEN في الفلاش + كنترول واحد RED بالتصميم (8 failure events، مش finding على كارت)، وخلية 3034 GREEN بـ`asserted+2`.
- **العدّادات:** `unconsumed_decl=0`، `decl_unused=0`، `pump_at_end=0`، ومفيش سطر PUMP GAP ومفيش سطر R-DU. **يعني الأخضر ده مقتبس بالقاعدة الجديدة**، والرقم اللي في 11.102 كان من رن مش strict على هارنس أقدم.

### 11.103.4 ملف 3187 بقى مقتبس 4/4

- على `644cc3dc`، هارنس `1b09a681` @18,143: `declared=4 executed=4 rejected=0`، `asserted=19`، `rc=0`، أربع خلايا GREEN (`+5/+5/+5/+4`)، والعدّادات صفر ومفيش R-DU.
- **وبيتقال معاه:** `pump_at_end=2` لسه موجود. الخليتين بتوع الإرسال جوابهم بيتاكل في pump آخر الخلية لأن عرض الشرط التاني بيوصل عند الـdispatch بعد خطوات الـact — اتقرا واتحسب (`consumed=1 credited_dlg=1`)، مش سايب مفتوح. القاعدة مش بتمنعه، بس اللي بيقتبس لازم يعرف إن الـact نفسه مش اللي سأل.

### 11.103.5 كروت ميتة v7: اتشغّل، وما اتنزلش

- v7 (md5 `4bc292738ad05942fb6bf19ccf462b9c`) طبق نضيف على `18a46d01` والملف اتقرا: `declared=9 executed=9 rejected=0`، `rc=1`، `asserted=11`، `failed=17`، `guards=7`، `guards_charged=5`، والعدّادات صفر ومفيش PUMP GAP ولا R-DU. **يعني دي أحكام، مش رفض.**
- **GREEN واحد:** 1124 Kotodama (`asserted+1`).
- **تلاتة حمر بسبب الكارت:** 1107 Banisher (المتوقع `p1.banish.has:165 true`، اللي حصل `p1.grave.has:165 true` — العلامة مش محترمة على مسار التدمير)، 165 Puppeteer (`p0.lp` متوقع 8500 وجا 9000)، و98 Pumpking (`standby.baseline_atk` متوقع 1900 وجا 2000 — يعني عدّيتين +100 قبل الـtick؛ الأساس 1800 نفسه صح من الداتابيز).
- **خمسة حمر بسبب الخلايا:** 1901 و735/1170 (حارس `st-native-attack-need-main-phase`)، 726/727/728 و1202 (حارس `core-summon-left-a-dialog-open`)، و113 (`p1.hand.count` متوقع 4 وجا 5 — وتحذير W04 بيقول الرقم ده أصلاً 5 فيلر + المعرّف + دلتا الـact).
- **القرار: ما اتنزلش.** تمانية حمر سببهم الخلايا هتسمّم الشجرة، والمسار بيعيد القص. **واللي متوقع بعد إعادة القص: تلاتة حمر مبررين، مش تسعة خضر — ودول أول تلات findings حقيقية على كروت من الملف ده. الملف ده مش أخضر ومش هيتوصف كده في أي مكان.**

**وده سطر معرفة، مش كود: الكوميتات اللي فوق نازلة على `release/1.4.1` ومتأكدة بـ`git ls-remote`، والسيكشن ده نفسه مافيهوش سطر كود. ومفيش بيلد 1.4.7 اتقطع أو اتنشر وقت كتابة السطر ده: آخر تاج `v1.4.4`، والتغذية على 1.4.6، والـCI اللي اشتغل النهاردة هو `Card pool gates` بس وآخر رن عليه `18a46d01` success.**

## 11.104 جلسة 2026-12-10 20:47: عيلة المحاسبة كلها نزلت، وقاعدة رابعة للقراءة، ولا أخضر مقتبس من الرنتين

**التيب اللي السيكشن ده اتكتب عليه: `fde597faadad6b8903d8b006f6a1693b68e910e4`، الهارنس `32948d83bd254a39dcabe9cf5a8cbdec` @18,315** (ls-remote متأكد، الشجرة نضيفة، import نضيف).

### 11.104.1 أربعة كوميتات هارنس بعد 11.103

- **`9d2c8910`** — هجوم مباشر: خطوة `st_native` بهجوم معلَن و`dz<0` كانت بتسيب الـpump من غير حاجة يدوسها، فكل خلية هجوم مباشر كانت إما مش قابلة للبناء أو بتقيس ولا حاجة. دلوقتي بتدوس `0x200` من غير hover، و`dz>=0` زي ما هو.
- **`15e10fc0`** — `declared_any_key` بقى بيتاخد وقت الـsetup بدل آخر الخلية: الرقم كان صح عن الفيكستشر وغلط عن اللحظة، فخلية جاوبت على كل حاجة طبع 0 وخلية مالمستش تصريحاتها طبع الرقم كامل. اتقاس: ojama 3181 من 0 لـ3 والحكم ما اتحركش، وACCT-CHARGE بقت `declared_any_key=2`.
- **`94f2f785`** — **R-OP**: خطوة `st_native` باسم عملية مش موجودة بترفض الخلية بالاسم وبتوقف الـact عند الخطوة دي، من غير fall-through للخطوة اللي بعدها ولا للـexpect. التسجيل في نفس مكان R-AA/R-SENT/R-GA، والبكت في سلسلة الـelif بس. الفيكستشر `st_native_unknown_op_refused.json` بيثبتها بعملية غلط متعمدة، مش بأخضر.
- **`fde597fa`** — **عيلة المحاسبة كلها في تعديل واحد**: DOUBLE BUCKET اتشال (بلوكات الرفض مبقتش تنزل في سلسلة الحكم)، حارس NOTHING ASSERTED مبقالوش يحاسب خلية مرفوضة، الـcensus بقى فيه `refused` والمجموع بيوصل لـ`executed`، **R-KEY** بقى رفض بالاسم بدل حارس، والعدادات بقت **لكل خلية** على سطر الخلية نفسها: `unconsumed_decl`, `decl_unused`, `pump_at_end`, `refused_dropped`. والرد بقى مربوط بـ`if _refused_cells.has(_sc_name):` بدل تعداد أسماء القواعد، فأي قاعدة جديدة بتتغطى من غير ما حد يعدّل السطر.

### 11.104.2 قاعدة القراءة بقت أربعة عدادات

الحكم مش مقتبس لو سطر الخلية أو التريلر فيه `unconsumed_decl > 0` أو `decl_unused > 0` أو **`pump_at_end > 0`** أو أي سطر PUMP GAP أو R-DU — مهما كان الـexit code. الرابع اتضاف النهاردة بعد ما الرنتين ورّوا إن التلاتة اللي قبله مش كفاية: جواب بيتاكل في pump آخر الخلية هو جواب ما اتاكلش في النافذة اللي الخلية بتقيسها، ودي نفس عيب التصريح اللي ما اتصرفش.

### 11.104.3 الرنتين على 18,315: ولا أخضر فيهم مقتبس

**sechste_cells** (`--strict`، exit 1، مفيش سطر PUMP GAP خالص):
- SEC-A GREEN failure_events+0 asserted+2 unconsumed_decl+0 decl_unused+0 **pump_at_end+1**
- SEC-A-CONTROL GREEN failure_events+0 asserted+2 unconsumed_decl+0 decl_unused+0 **pump_at_end+1**
- SEC-B REFUSED (R-DU) failure_events+0 asserted+1 unconsumed_decl+1 decl_unused+1 pump_at_end+0
- SEC-B-CONTROL REFUSED (R-DU) failure_events+0 asserted+1 unconsumed_decl+1 decl_unused+1 pump_at_end+0
- CENSUS executed=4 judged_passed=2 refused=2 · التريلر 2/2/2، failed=0 guards=0، مفيش DOUBLE BUCKET ولا NOTHING ASSERTED

**erda_cells** (exit 1):
- ERA-A GREEN failure_events+0 asserted+4 zeros على التلاتة ما عدا **pump_at_end+1**
- ERA-A-CONTROL REFUSED (R-DU) failure_events+0 asserted+2 decl_unused+1 pump_at_end+1
- ERA-B GREEN failure_events+0 asserted+5 **pump_at_end+1**
- ERA-PROBE **REFUSED (R-KEY: expect key 'cid' has no '.')** failure_events+0 guards+0 asserted+3 **refused_dropped+4** — الأحمر اللي كان بياخد حارسين اتشال، وده بالظبط اللي اتقاس عند المسار التاني
- CENSUS executed=4 judged_passed=2 refused=2 · التريلر unconsumed_decl=0 decl_unused=1 pump_at_end=4، failed=0 guards=0

**الخلاصة اللي لازم تقراها بوضوح: الأربعة الخضر (SEC-A، SEC-A-CONTROL، ERA-A، ERA-B) مش مقتبسين.** عداداتهم على سطرهم نفسه أصفار في التصريحات، لكن كلهم `pump_at_end+1`. **"نزّلنا إصلاح المحاسبة" و"بقى عندنا أخضر مقتبس" حاجتين مختلفتين، واللي حصل النهاردة هو الأولى بس.** الخطوة الجاية مش إن الهارنس يبقى أرحم، لكن إن الخلايا تصرف تصريحاتها في نافذتها.

### 11.104.4 اللي لسه مفتوح

- **`guards_charged=2` مع `guards=0` في نفس التريلر** (رن erda): حارسا R-KEY بيرجعوا الأحداث لـ`failures` وبيتشالوا من الخلية، لكنهم لسه بيتعدوا في `guards_charged`. مفيش أثر على الـexit code، بس ده فخ لقارئ. مع عيلة الـcensus عند لين الكوربس.
- **حجم اللي لسه مش متحقق منه:** 1,468 من 5,050 خلية بتعلن اختيار، و174 بتعلن المفتاحين، وتشغيل الكوربس كله يحسمهم بحوالي 28 ساعة CPU. **الرقم ده من لين الكوربس، مش مقاس هنا.**
- **البيلد:** كوميت البيلد `7c418c55` (كاونتر 12→13 وإصدارات 1.4.7)، والـAPK الأخضر اتنشر على الريل `latest-build` كـprerelease: `PowerOfChaos-v1.4.7.apk` بحجم 114,288,091 وsha256 `0eb880be…79de8b`، الساعة 18:19:18Z. **الكوميتات اللي نزلت بعده (20، 21، 22، 23، الهجوم المباشر، R-OP، وعيلة المحاسبة) مش في الـAPK ده** — آخر واحد فيهم `fde597fa`، والبيلد واقف على `7c418c55`. التغذية (`update-feed` @`18a15100`) لسه على 1.4.6 و`version_code 96917912`، ومحدش حرّكها.

## 11.105 ليلة 2026-12-11 00:35: الهارنس مش بيدخل سلسلة الحل، والعميل بيدخلها، و1.4.7 نزل

**التيب المحلي وقت الكتابة: `a096e8e4`، الهارنس `8c93a4257a62bd9da8580045d61ccb02` @18,371. الريموت لسه على `43118d23` — الكوميتات اللي تحت "محلي" مش متنزّلة ومش مدفوعة.**

**تصحيح لسطر 11.104 الأخير: 1.4.7 اتنشر.** اتقطع من `7c418c55`، والـAPK والباكدجين بتوع الـPC خرجوا له الساعة 20:31، والـAPK اتعمل له تنزيل تاني ومقارنة بايتات مع البيلد بعد كده. السطر اللي في 11.104 اللي بيقول "مفيش 1.4.7" بقى غلط ومتشطب باللي هنا. **واللي نزل فعلاً في 1.4.7 هو اللي كان في `7c418c55` بس؛ كل اللي اتعمل بعديه — وهما 12 كوميت كلهم تيستات وفيكستشرات وهارنس وREADME وNOTES — في no build.**

### 11.105.1 الهارنس ما بيدخلش سلسلة الحل، على أي مسار

- طبع في أول سطر من `CustomEffectsMonsters2.resolve` رجّع **صفر نداءات** على ملف كامل اتنفذت فيه تأثيرين من Sechste فعلاً — لأنهم بيمشوا inline من `optional_effect` عند `monsters_2:2458`.
- **واللي مهم: بروب السلسلة نفسه عند `CustomCardEffects.resolve_chain_link` رجّع صفر كمان، والصفر ده غير مضبوط.** رن الكنترول الموجب بتاعه ضرب حد 95 ثانية وما خلصش، فهو **مش دليل على حاجة**. أي حد يقتبس الصفر ده بعد النهاردة لازم يقتبس معاه إنه غير مضبوط.
- **العميل الحقيقي بيدخل الاتنين، وده مركز الإدخال ده:** لعب Valkyrie Sechste 3903 من واجهة اللمس الحقيقية في مباراة Joey أوفلاين على سورس 1.4.7 — `resolve_chain_link` ضرب مرة، و`Monsters2.resolve` ضرب مرة بـ`cid=3903 loc=0`، كل واحد منهم قبل حدث التأثير وحركتي الطحن على طول، والكروت المطحونة اتسمّت في لوج العرض. فيه سكرين شوتس للوش مكشوف 0/2000، وفلاش التنشيط على زونها، وكارت في الهوا من الديك للجراف، والجراف كبر.
- **الفرق في سطر واحد:** العميل عرض قائمة الفيلد مرة واحدة وحلّ. الهارنس بيعيد عرض `msg 235` **711 مرة في 900 فريم**، بنفس الرسالة الواحدة، لحد ما سقف الفريمات وقفه. ده عيب الهارنس، مش الكارت.
- **النتيجة، متعددة:** **81** بطاقة عندها جسم تأثير ما بتوصلهوش غير السلسلة، و**على الأكثر 347** من 5,057 خلية بتلمس واحدة منهم. الـ81 رقم ثابت، والـ347 **حد أقصى** ولسه ما اتقاطعش مع الأحكام.

### 11.105.2 إصلاح 30: إجابة الديالوج في auto_turn بقت تقفل بدل ما تجاوب

كان بيجاوب بـ`duel.answer_dialog` جوه تدفق دور المحرك، فالسؤال كان بيرجع يفتح في الفريم اللي بعده: **1011 عرض في خلية 1200 فريم**. بقى بيمشي تسلسل الإغلاق بتاع المحرك (`dialog_close`، 3 فريمات، `dialog_gone`). **الزوج المضبوط على شجرتي، نفس بايتات الفيكستشر:**
- **قبل** (هارنس `04158c55` @18,357): `AT DLG=1011`، الخلية RED `failure_events+1013 guards+1`، `p1.grave.count` got **0**.
- **بعد** (هارنس `8c93a425` @18,371): `AT DLG=7`، الخلية RED `failure_events+1 guards+0`، `p1.grave.count` got **1**.
- **الحكم ما اتحركش:** RED في الرنتين، والتأثير لسه مش بيحل من المسار ده. اللي اتحرك رقم جوه خلية فاشلة أصلاً: كارت واحد بقى يوصل لجراف الخصم بدل ولا حاجة. **ده خيط لمسار السلسلة، مش أخضر.**

### 11.105.3 حالة الباتشات

- **25، 26، 27: في التيب `43118d23`.** الاتنين الأولانيين فيكستشر والتالت README، والثلاثة `git apply --reverse --check` نضيف عندهم — يعني نازلين فعلاً.
- **29 (`mz_activate`) و إعادة قص 28: محليين، مش منزّلين، وغير مثبتين.** 29 بيطبق نضيف (4 هانكس) وبيتحول الهارنس لـ`7750e187` @18,350، لكن **مفيش خلية في الشجرة بتستخدم `mz_activate`**، فمالوش خلية تتقاس.
- **28 الأصلي ما بيطبقش، والسبب أخطر من قاعدة غلط:** اتقص على شجرة مافيهاش 24 ولا R-OP، وهانكاته **بتحذف `_sc_refused_op` بجملته** وبترجّع رفض R-OP لحارس بيكمّل. تطبيقه زي ما هو في أي مكان بيمسح R-OP بالسكوت.
- **إعادة قص 28** = هانك واحد حقيقي (زيادتين `_ans_declared += 1` و`_credit_declared(...)` في فرعي الديالوج والليست بتوع auto_turn). اتطبقت واتعملها كوميت محلي `1b6adab3` (هارنس `04158c55` @18,357). **مقاسة وفاشلة شرط الإثبات:** `zz_atk_autoturn` قبل وبعد متطابقة (GREEN `asserted+4`، الخلية ما بتجاوبش ديالوج أصلاً)، و**SEC-B ما اتحركتش**: لسه REFUSED (R-DU) و`declared_answers=1 consumed=0 credited_dlg=0` لأنها خلية `activate` مش `auto_turn`، وجسم الـignition بتاعها في `Monsters2.resolve` اللي الهارنس ما بيدخلهوش. **فمش "28" بالأدلة، ومالهاش تتنزل.**
- **30 اتنزل محلياً `a096e8e4`** واتقاس بالزوج اللي فوق.
- **اللي في الشجرة بره 1.4.7 من كود اللعبة: صفر.** 12 كوميت بين `7c418c55` والتيب، مفيش فيهم ملف واحد من كود اللعبة (تيستات/فيكستشرات/هارنس/README/NOTES بس). **آخر كوميت كود لعبة جوه 1.4.7 هو `644cc3dc`** (Shadow Mist 3187)، وفوقه `cc4b20fc` و`32d77f78` و`7c418c55` وكلهم جوه البيلد.

### 11.105.4 حاجات اتحققت النهاردة وبرضه لسه مفتوحة

- **Uria 2677 و Cannonholder 2891** بقى لهم توائم mutant بتحمرّ قصاد خلايا خضراء مع عرض الـCancel زي ما هو متوقع. **Toon Cannon mutant ماعضّش**: بيقرا أخضر والمتحول مطبق، يعني الخلية دي لسه مش بتأكد حاجة المتحول بيلمسها — **مش مثبتة**.
- **Polymerization في العميل الحقيقي:** ليستة وحوش الدمج بتفتح، ودوسة الليستة بتختار فعلاً. **بيكر المواد مافتحش لأن الفيلد كان فاضي**، فحالة الدمج **غير مقاسة مش مكسورة**، والدراع الجاي بيحط المادتين على الفيلد الأول.
- **قاعدتين لازم يفضلوا مكتوبين:** (1) **بوابة بتطبع تحذير وبتخرج بـ0 مش بوابة** — الدليل المقاس: `--strict` صريح على شجرة واحدة، خلية واحدة، `rc=0` وثلاث خلايا GREEN و`decl_unused=1` على نفس التريلر. (2) **`f461350`، بانل الفيز عند `duel_port_f.gd:2336-2352`، بينتج 3 و4 و5 بس** — بيطلع من Main Phase 1 وما بيدخلهاش أبداً.
- **الأداة بتاعة الهجوم المباشر (`9d2c8910`) تغيير قدرة مش إصلاح:** قبلها مكانش ينفع توجد خلية هجوم مباشر أصلاً، لأن خطوة `dz<0` كانت بتسيب الـpump من غير حاجة يدوسها.
- **مفيش بيلد جديد الليلة.** كل اللي فوق `7c418c55` تيستات وNOTES، والتصديرين بيستثنوا tests.

## 11.106 ليلة 2026-12-11 00:37: حارس السلسلة، وفيكستشر إعلان auto_turn، و28 لسه مش منزّل

**التيب المحلي: `5cb92132`. الريموت لسه `43118d23`. كل اللي تحت محلي وغير مدفوع.**

### 11.106.1 حارس `f53b960`: الكارت اللي هو أصلاً حلقة في نفس السلسلة ما بيتنشطش تاني

تعديل في `duel_port_b.gd` عند نقطة اختناق السلسلة: بيتحسب الـ`packed` بدري، ولو `sc_z <= 10` (زونات الفيلد بس) و`f551d40(sc_pl, sc_z)` بيقول إن الزون دي داخلة السلسلة فعلاً، الدالة بترجع 0. **مقصور على الفيلد بقصد:** التنشيط من الجراف أو الإيد بيحزم موقع تاني في نفس البتات، ورقم زون بيتصادف إنه يطابق ماينفعش يرفضها.

**المقاس على شجرتي:** `negate_chain_entry_1.json` قبل وبعد الحارس — **التريلر متطابق بايت ببايت**، ونفس الأحكام (3102 GREEN، خلية ALREADY-WORKING UNMEASURED، 2958 GREEN، `CENSUS executed=3 judged_passed=2`، rc=4)، وimport نضيف. يعني الحارس ما عملش over-fire على فيكستشر سلسلة حقيقي.
**اللي مش مقاس عندي:** الفيكستشر بتاع الحارس نفسه (الأربع خلايا اللي بتوريه أحمر قبل وأخضر بعد) **مش جوه الباتش**، فأدلة "بيحمي ومابيضرّش" لسه أدلة اللين، مش أدلتي. **حارس فئة (class fix)، ومش تفسير التسجيل بتاعه — مش بيقفل حاجة هو بلّغ عنها.**

### 11.106.2 فيكستشر إعلان auto_turn، والأدلة اللي 28 كان محتاجها

الفيكستشر الجديد `zz_probe_autoturn_dialog_declares.json` (كوميت `e47ade77`): نفس بورد SEC-B، بس الـact `auto_turn` بـ`dlg_ans 1`، ففرع الديالوج بيشتغل. **اللي بيقيسه هو سطر ANSWERS، مش الحكم:**

| الشجرة | سطر ANSWERS | الحكم |
|---|---|---|
| بدون 28 (`7750e187` @18,350) | `declared answers=0, consumed dlg=0` | **REFUSED (R-AA)** — الخلية بتقول إن المحرك هو اللي جاوب، فمفيش اختيار لاعب يتقاس |
| مع 28 (`04158c55` @18,357) | `declared_answers=1011 credited_dlg=1011` | RED `failure_events+1013 guards+1` (لوب إعادة العرض) |
| مع 28 + 30 (`8c93a425` @18,371) | `declared_answers=7 credited_dlg=7 windows=7` | RED `failure_events+1 guards+0`، و`p1.grave.count` got 1 |

**فـ28 بيعمل اللي اتولد عشانه بالظبط: جواب الديالوج بقى تصريح مرئي ومحتسب.** اللي **مش** حاصل هو اللي طُلب كشرط إثبات: "أحمر قبل و أخضر بعد". **مستحيل على الشجرة دي**، لأن جسم تأثير Sechste في `Monsters2.resolve` اللي الهارنس ما بيدخلهوش (11.105.1)، فالخلية بتفضل حمرا بسبب الكارت مش بسبب التصريح. **عشان كده 28 لسه محلي وغير منزّل، والفيكستشر بيقرا RED بالتصميم لحد ما السلسلة تبقى قابلة للوصول من الهارنس** — وده مكتوب في `note` بتاعه.

## 11.107 ليلة 2026-12-11 00:40: بروب حارس السلسلة اتقاس هنا، والقايمة اللي مستنية دفع

**التيب المحلي `303b5374`، الريموت `43118d23`. كله محلي وغير مدفوع.**

### 11.107.1 الحارس اتقاس على شجرتي، مش على كلام لين تانية

`zz_chain_guard_probe.tscn` (كوميت `303b5374`) — بروب مباشر على نقطة إضافة حلقة السلسلة، بيقرا الأرقام من ذاكرة المحرك بعد نداء حقيقي:

| الشجرة | النتيجة |
|---|---|
| **قبل الحارس** (`e47ade77`، صفر `f551d40` في `duel_port_b.gd`) | CELL1 **RED**: التكرار اتضاف، `delta=1` على النداء التاني. CELL2/3/4 GREEN. **fails=1، rc=1** |
| **بعد الحارس** (`303b5374`) | CELL1 **GREEN**: التكرار اترفض، حلقة واحدة. CELL2/3/4 GREEN. **fails=0، rc=0** |

CELL2 = زون تانية، CELL3 = تنشيط من pile (`z=11`)، CELL4 = لاعب تاني. **التلاتة خضرا في الرنتين، يعني مفيش over-fire على زون مختلف ولا pile ولا اللاعب التاني — وده مقاس هنا مش منقول.** CELL1 هو اللي بيتحرك، وده بالظبط اللي الحارس موجود عشانه.

### 11.107.2 القايمة اللي مستنية دفع (محلي فوق `43118d23`)

| الكوميت | إيه هو | حالته |
|---|---|---|
| `1ee59e79` | `mz_activate`: تنشيط من زون وحش جوه دور المحرك | نضيف، **مفيش خلية بتستخدمه** |
| `1b6adab3` | إعادة قص 28: auto_turn بيعَلن جواب الديالوج والليست | مقاس: `declared_answers` 0 → 1011 (7 مع 30)، **الحكم ما بقاش أخضر** |
| `a096e8e4` | 30: auto_turn بيقفل الديالوج بدل ما يجاوبه | مقاس بزوج مضبوط: AT DLG 1011 → 7، failure_events 1013 → 1، grave 0 → 1، الحكم RED في الرنتين |
| `ee5a0dfe` | NOTES 11.105 | ليدجر |
| `e47ade77` | فيكستشر `zz_probe_autoturn_dialog_declares` | بيثبت إعلان auto_turn؛ RED بالتصميم لحد ما السلسلة تبقى قابلة للوصول |
| `5cb92132` | حارس `f53b960`: منع تكرار الحلقة في نفس السلسلة (فيلد بس) | `negate_chain_entry_1` تريلر متطابق بايت ببايت قبل/بعد |
| `303b5374` | بروب الحارس (4 خلايا) | قبل RED / بعد GREEN، واتقاس هنا |
| `435524cf` | NOTES 11.106 | ليدجر |

**كلهم فوق `43118d23`، والريموت لسه `43118d23`، والشجرة نضيفة، والهارنس `8c93a425` @18,371.** مفيش بيلد جديد، ومفيش حاجة اتنشرت الليلة بعد 1.4.7.

## 11.108 ليلة 2026-12-11 01:35: حدود بروب الحارس، و`f551d40`، وحساب نافذة sr3013 مقاس من الطرفين

### 11.108.1 حدود بروب حارس السلسلة - لازم تتقري مع أخضره
1. **بينادي `f53b960` مباشرة على `Duel` جديد**، يعني بيثبت إن الدالة شغالة، **مش** إن المحرك بيوصلها جوه سلسلة حقيقية. حارس شغال ومحدش بينداه هيعدّي البروب. مينفعش يتقري أبداً كـ"الحارس شغال".
2. **مش خلية كوربس:** ليه `.tscn` وخروج خاصين بيه، ومفيش حكم ليه في أي تريلر رنت. ده صح لبروب وحدة، ومعناه إن أخضره مش أخضر رنت.

### 11.108.2 `f551d40` موجودة وحقيقية في الشجرة
في `game/duel/core/duel_port_h.gd` سطور 137-143: بتلف على `[0xa15fc0, 0xa15e82]` و`[0xa15fc2, 0xa15c02]` وبترجع 1 لما المشارك والزون موجودين بالفعل. **مش stub بيرجع false** - لو كانت كده الحارس ما كانش هيفير أبداً، ومحدش كان هيلاحظ غير CELL1.

### 11.108.3 حساب نافذة `sr3013`: الائتمان صح والنافذة كانت ناقصة
اتقاس على الطرفين بنفس الفيكستشر:

| الشجرة | الهارنس | ANSWERS | الحكم |
|---|---|---|---|
| `38726519` (قاعدة لين pile_i) | `63291268` @18,125 | `windows=2 credited_dlg=2 credited_list=1` - 3 ائتمانات على نافذتين | **RED**: CREDIT WITH NO WINDOW + ANSWERS IMPOSSIBLE، rc=1، والكونترول CONTROL BROKEN |
| التيب `68342aa0` | `8c93a425` @18,371 | `windows=3` بعد `WINDOWS RECONCILED FROM CREDITS: 1` | الخليتين **GREEN**، failed=0، rc=0 |

**السبب:** نافذة قائمة الـGY بتتفتح وتتجاوب جوه لوب `duel.frame()`، و`_process` ما بيشتغلش جوه اللوب، فالريجستري ما شافش الـrising edge. **الائتمان صح** - بيسجل إن نافذة اتفتحت واتجاوبت. اللي كان ناقص هو **عدّ النافذة**. `75fba458` (باتش 20، مدفوع، جوه `43118d23`) هو اللي بيعمل المطابقة: ائتمان على توقيع الخلية شافته حي بيتضاف كنافذة، وائتمان على توقيع ما اتشافش بيتحاسب زي ما هو. فتقصير `list_picks` لـ2 **مش** مطلوب: التالت مطلوب ونافذته بقت محسوبة. قاعدة لين `38726519` ورا التيب بـ246 سطر هارنس، وده كل الفرق.

## 11.109 ليلة 2026-12-11 01:52: إعلان الخطوة بقى إعلان، والتحذير الكاذب على 3280 اتقفل

`_ai_declared` (في `duel_harness.gd`) كان بيعرف الإعلان من المصفوفات بس (`answers`/`list_picks`/`declare_picks`/`pick_ids`/`designate`). خلّة إن الخطوة (`steps[i]`) بتعلن بـ`dlg_ans`/`list_ans`/`picks` كانت بتتقري كإن البورت هو اللي جاوب. زوج 3280 كان بالظبط كده: أربع ائتمانات كلها بمفتاح `dlg_ans`، والبورت ما جاوبش حاجة.

**القياس اللي أثبت إن الخطوة هي مكان الإعلان:** إضافة `answers: [1,1,1,1]` على مستوى السيناريو رجّعت الخليتين **REFUSED R-DU** ("4 of 4 declared answers were never used") — يعني الراوت بياخد قيمة الخطوة مش المصفوفة.

**بعد التعديل، مقاس في نفس الرنت (هارنس `d9f8fa3d` @18,375):**

| الفيكستشر | قبل | بعد |
|---|---|---|
| `hero3280_flame_wingman.json` | سطرين AUTO_ANSWER 0 IMPLICIT | **مفيش سطر**، والخليتين GREEN |
| `_lane3_nohandler.json` | سطرين + REFUSED R-AA | **سطرين لسه** + REFUSED R-AA |

**خطر متبقي، غير مثبت:** بقى `picks` لوحده إعلان، فخلية بتدوس بس وتسيب البورت يجاوب ديالوجاتها هتسكت. فيه 3 خلايا بالشكل ده (`zz_lv6_riryoku.json`) ومحدش فيهم بيطبع التحذير النهارده، فمفيش انحدار مقاس، بس الشكل نفسه مش مثبت إنه آمن.

**الهارنس بقى `d9f8fa3d` @18,375** — أي رنت بعده لازم يمرر الـmd5 الجديد.

## 11.110 ليلة 2026-12-11 02:14: خلية Polymerization في probe_lane12b: إعلان ناقص، وميزانية الفريمات مش السبب

**النافذة التانية اتسمّت من الرنت، مش من التخمين.** الخلية كانت بتعلن جواب واحد لتلات نوافذ:
1. `dlg msg=91/type=0` — اتجاوبت بإعلان الخلية (ائتمان `answers->dlg:msg=91`).
2. **ليست نيتف** `loc=-1` فيها صف واحد (2560) — `custom_duel_ops.gd:6967`، ليستة اللاعب بتاعة المحرك، اتاخد صف 0 بالديفولت لأن الخلية ما أعلنتش `list_picks`.
3. `dlg msg=92/type=0` — اتفتحت وما كانش فاضل إعلان، اتجاوبت 0 بالديفولت عند نهاية الخلية.
يعني R-AA كان **إعلان ناقص** (جواب + بيك)، مش البورت بيجاوب اختيار لاعب من وراه. كل النوافذ التلاتة اتفتحت (CHOICE lines للتلاتة).

**التعديل (`bd963745`):** `answers [1] -> [1,1]` و`list_picks [0]` في نفس الخلية بس. النتيجة: الرفض راح، والتلات نوافذ اتستهلكوا بالإعلان (`credited_dlg=2 credited_list=1 windows=3`)، والخلية بقت **RED** بسبب تاني ومسمّى: النوافذ بتتستهلك عند نهاية الخلية مش جوه الـact.

**وميزانية الفريمات مش السبب — ده مقاس:** 420 فريم → `act=12.1s`، نفس الاستهلاك عند نهاية الخلية ونفس `p0.field.any:2560 = false`. 900 فريم → `act=24.8s`، نفس الحاجة بالحرف. مضاعفة الميزانية ما غيّرتش حاجة، يعني النوافذ مش على مسار الـact أصلاً. رجّعت الميزانية لـ420 لأن الزيادة ما اشترتش حاجة، والخلية سايبة RED بسببها — وده حقيقة عن الخلية، مش نتيجة كارت.

## 11.111 ليلة 2026-12-11 02:18: النسخة الخاصة من بدائية الفيوجن اتشالت

`_df_fuse` في `custom_effects_spells.gd` اتشالت بعد ما 3700 بقى بينادي البدائية المشتركة في `custom_fusion_extra.gd`. **الإثبات إنها ميتة:** البحث عن الاسم كمعرّف في الشجرة كلها لقى تعريفها بس، والبحث عن الاسم كنص بين علامات تنصيص لقى صفر — يعني مفيش Callable ولا نداء ديناميكي ماسكها. اتشالت في كوميت لوحدها (`b25f1ebc`) والـimport بعدها نضيف.
**السبب:** نسخة خاصة ميتة جنب البدائية المشتركة هي الطريقة اللي بيها اللين اللي بعدها يعمل مسار تاني بالغلط.

## 11.112 ليلة 2026-12-11 02:30: سلسلة الـonline prompt — 11 كوميت **محلية وغير مدفوعة** (`24bf1326..439484b8`)

**الحالة:** مطبّقة على التيب المحلي بس. `release/1.4.1` على origin لسه `43118d23`. مفيش دفع، ومفيش تاج، ومفيش شحنة.

**إزاي دخلت:** md5 الباتش `e546007b05eb1587aa63ed959c26a1fb` (41,626 بايت). `git apply --check -p1` رجّع **rc=0** من غير fuzz ولا `--3way` ولا حل تعارض يدوي، و`git apply --reverse --check -p1` رجّع **rc=1** (يعني ولا كوميت منها كان مطبّق قبل كده). اتطبّقت بـ`git am` فحدود الـ11 كوميت اتحفظت زي ما هي، وآخر كوميت `439484b8`.

**الملفات اللي هتظهر في أي diff (11 ملف، +422/-5):**
- معدّلة (3): `game/autoload/online_service.gd`، `game/scenes/launcher/launcher.gd`، `game/scenes/launcher/online_hub.gd`
- **جديدة (8)**: أربع أزواج `.gd` + `.tscn` تحت `game/tests/launcher/`: `online_launch_prompt_test`، `online_challenge_optout_test`، `online_availability_marker_test`، `online_availability_control_test`

**مقيس على `439484b8`** (تيستات اللين نفسها، headless، واحدة واحدة): launch_prompt **7 PASS / 0 FAIL**، challenge_optout **3/0**، availability_marker **2/0**، availability_control **12/0** — يعني 24 فحص كلهم خضرا، وrc=0 للكل. الـimport الهيدلس rc=0 من غير ولا `SCRIPT ERROR`. الهارنس ما اتلمسش: لسه `ac5e70ce0b7a38c0216acb548195c0bc` @18,377.

**كنترول التبعية:** نفس أربع ملفات التيست اتشغلت على كود ما قبل السلسلة (`24bf1326`) بموت فوري على `online_service.gd`: خاصية مش موجودة `play_online_this_session` (وفي تست الكنترول `force_launch_prompt`). يعني التيستات بتلمس السطح الجديد، مش القديم.

**طفرة متعمدة (الإثبات إن التأكيدات بتحمر):** في `_on_online_launch_choice` اتغير سطر واحد لـ`Online.play_online_this_session = not will_play_online`، فطلع **5 PASS و2 FAIL** (rc=1) على سؤالين الإجابة بالظبط: "pressing لا leaves session answer false -> true" و"pressing نعم leaves session answer true -> false". اترجع بـ`git checkout` والشجرة نضيفة. يعني التأكيد مش بيعّدي لوحده.

**الإجمالي فوق `43118d23` بقى 43 كوميت، 15 منهم كود لعبة** (8 قبل السلسلة + 7 فيها)، والباقي هارنس وفيكستشرات وتيستات وNOTES. القرار إن ده يتدفع ولا لأ قرار صاحبه.

## 11.113 ليلة 2026-12-11 02:40: شرط 3688 الأول — القياس اتعاد على التيب المحلي، **ومش على شجرة مشحونة**

**الباتش:** `hero3688_clause1_027255b1`، md5 `027255b148ac07bdb39249b3e9d70a74` (203 سطر، 4 ملفات). البدائية اللي بينادي عليها موجودة قبله: `duel/core/custom_fusion_extra.gd` = `4e2152e8fe060b8ca2480d9d98d9ea6c`. `git apply --check -p1` **rc=0** من غير fuzz، و`--reverse --check` **rc=1** (جديد). الكوميت **`5403e2f4`**، لوحده، والفيكستشرين الجداد معاه.

**البلوبات المطبّقة = اللي القياس اتعمل عليها بالحرف:** `custom_effects_monsters_2.gd` `f1f39b74d2ff3b06b6a31ac05451b3f7`، `extra_card_effects.gd` `87aafc056bbe0c8533a7d53fe1d9c191`. الفيكستشرين: `hero3688_clause1_native.json` و`hero3688_clause1_falsifier.json`.

**القياس (هارنس `ac5e70ce` @18,377، display X11، التيب المحلي `5403e2f4`):**
- **native: GREEN asserted+2.** آخر سطر `f61`: `field={ 0: "3688@3000", 1: "3666@2400" }` و`fusion=[]` — يعني 3666 خرج من الإكسترا ديك بالاستدعاء. `ANSWERS windows=4 credited_dlg=4`.
- **falsifier: GREEN asserted+2.** آخر سطر `f61`: `field={ 0: "3688@3000" }` بس، و`fusion=[3666]` — 3666 لسه في الإكسترا ديك، يعني مفيش استدعاء مخترع.
- عدادات التريلر في الاتنين: `unconsumed_decl=0 decl_unused=0 pump_at_end=0 guards=0 guards_charged=0 auto_answered=0 failure_events=0`.

**حاجة مش هعدّيها على إنها نضيفة:** سطر ANSWERS في الخليتين بينتهي بماركر `DECLARED AND NEVER READ` مع إن `declared_answers=0` و`credited_dlg=4`. ده مسار إعلان الخطوة (`dlg_ans`) زي زوج 3280 في 11.109، مش مصفوفة `answers` على مستوى السيناريو. مش انحدار، بس الماركر نفسه محتاج يتشال أو يتظبط عشان ما يبقاش ضوضاء في كل خلية خطوات.

**الخضراوات دي مش حقيقة عن `release/1.4.1`.** الفرع على origin لسه `43118d23` ومفيهوش ولا واحدة من الحاجات دي (لا البدائية ولا الشرط الأول ولا السلسلة اللي قبلها). القياس على تيب محلي مش مدفوع، وأي حكم على الشحنة محتاج الرن يتكرر بعد الدفع.

## 11.114 صباح 2026-12-11 09:05: نصوص صندوق حوار المبارزة والشيتوريل بقت عربي كامل — 539 سطر مكتوب واحد واحد

**العلة:** الترجمة كانت قواعد استبدال تحت السلسلة (`_rep_ci`) على النص الإنجليزي، فقاعدة بتطابق مقطع من الجملة تسيب باقيها إنجليزي. من نفس الدالة، بالحرف: `Please اختر 1st monster as @3Tribute@0.` و`@2%s@0's effect يتم تفعيلها. @3سلسلة@0 بطاقة أخرى؟` و`اختر بطاقة in your opponent's @2Graveyard@0 to be removed from play.`

**القياس قبل/بعد بنفس الأداة:** Godot 4.7.2 headless، سكربت بينادي `ArabicDialogs.localize_dialog_array` على `common/db/dlg_eng.json` الحقيقي (اتقري من `YU_GI_OH_DATA.pck` المنشور، offset 63067072+128، 87,053 بايت) وبعدها `translate_formatted` زي ما `duel_dialog_text.format` بيناديها. التصنيف: عربي / مختلط / بدون عربي، بعد شيل الوسوم و`%s`/`%d`.

| السطح | قبل | بعد |
| --- | --- | --- |
| صندوق الحوار (ids 1-272، 270 مدخل غير reserved) | **256 مش عربي كامل** (132 مختلط + 124 إنجليزي) | **0** |
| الشيتوريل (4189-4314) | **102** (36 مختلط + 66 إنجليزي) | **0** (102 عربي + 12 مدخل فاضي/ترقيم) |
| الرسايل السريعة (2500-2523) | **23** إنجليزي | **0** |

الجرد القديم قال 255 لصندوق الحوار (152 مختلط + 103 إنجليزي). قياسي طلع 256 (132/124): نفس المجموعة تقريباً، والفرق في الحد بين «مختلط» و«إنجليزي» مش في المجموعة. الشيتوريل 36/66 والرسايل 23 طلعوا مطابقين للجرد بالحرف.

**التغيير:** `game/translations/arabic_dialogs.gd`، `const TEXT_BY_ID` جديد (539 مدخل) بيتقرأ **قبل** `BY_INDEX` في `localize_dialog_array`. القواعد القديمة ما اتشالتش: بتفضل للـids اللي مش في الجدول وللنص المركّب بعد التركيب.

**اتسابت إنجليزي بقصد، وليه:**
- `2100` «LICENSED BY NINTENDO»: نص قانوني، ما يترجمش.
- `4000-4005` أسماء اللغات: كل لغة بتتعرض باسمها، و`Assets.LANGUAGES` أصلاً بيعمل كده.
- `400`/`401`/`537`: قوسين و`---`، ترقيم مش لغة.
- `2010`/`2011` ATK/DEF: بقوا «الهجوم»/«الدفاع» زي نصوص الكروت العربية، مش اختصار لاتيني.
- `4137-4140` اتصححت: الجدول القديم كان حاطط رسايل قواعد الديك (40 بطاقة / 3 نسخ / 15 جانبية) على مواضع رسايل فشل الاستيراد، و`deck_editor._import_error(0x1029)` بيقرا `4137` فعلاً — يعني الخطأ اللي على الشاشة كان مش خطأ الاستيراد. بقوا نص الاستيراد الحقيقي.

**المصطلحات من اللعبة نفسها، مش مفردات تانية:** المقبرة، المجموعة، الملعب، التضحية، الاستدعاء العادي/الخاص/بالقلب، وضع الهجوم/الدفاع، مكشوف/مقلوب، سحر ميدان، مرحلة السحب/الاستعداد/الرئيسية 1/القتال/الرئيسية 2/النهاية (زي `PHASES_AR` في `replay_viewer.gd:24`). أسماء الكروت من `arabic-cards.json` بالحرف: تضحية للمحكومين، إحياء الوحش، جرة الطمع، العين الكبيرة، فأس اليأس، خياط المتقلب، الغوبلن السارق، مشاركة الألم، ساحرة الغابة السوداء، جينزو #7، ماها فايلو. «بارون سيف الميدان» على وزن «بارون سيف الشياطين» الموجود.

**الفحص الآلي على الـ539:** كل `@n` و`%s`/`%d` و`<BR>`/`<HR>` وعدد الأسطر بنفس العدد والموضع زي الأصل، ومفيش حرف لاتيني واحد في النص المعروض (بعد شيل الوسوم والـslots). صفر مخالفة.

**خلية حارسة جديدة:** `game/tests/arabic_dialogs_full_cell.gd` — بتقرا `common/db/dlg_eng.json` من الباكست، وبتعدي على كل id مش `reserved.` وبتقول إن النص عربي كامل (مفيش حرف لاتيني بعد شيل الوسوم والـslots). زوج أحمر/أخضر بنفس الأداة: على الكود القديم **rc=1 و534 سطر**، وعلى الجديد **rc=0 PASS**. من غير `--data` بتقول `CHECK REFUSED` و`rc=2` بدل ما تعدي بالسكوت. المسموح بالإنجليزي فيها بالاسم وليه: `2100` و`4000-4005`.

**خلايا الهارنسس اللي بتقيس نص الحوار عربي:** اتأكدت إن `tests/duel_harness/zz_3654_prompt.json` لسه مطابق: id 1 بقى `استدعاء هذا الوحش يتطلب @3تضحية واحدة@0. هل تريد @2استدعاءه@0؟` وid 2 `استدعاء هذا الوحش يتطلب @3تضحيتين@0. هل تريد @2استدعاءه@0؟` — نفس اللي الخلية بتستناه بالحرف، لأن 1 و2 مش في `TEXT_BY_ID` أصلاً. و`_with_tribute_count` لسه بتلاقي تضحية واحدة/تضحيتين/تضحيات فبتستبدل العدد زي الأول.

**مش مقيس:** مفيش سكرين شوت من جهاز ولا رن لمشهد المبارزة. اللي اتقاس هو نفس الدالة اللي صندوق الحوار والشيتوريل بينادوها: كل مواضع النداء (`normal_duel.gd:189`، `tutorial_overlay.gd:40`، `tutorial_lesson.gd:121`، `joey_native_quick_messages.gd:55`، `deck_editor.gd:3721`، `replay_viewer.gd:890`) بتعدي على `Assets.dialog_texts()` اللي بينادي `localize_dialog_array`.

**الدفع:** الشغل محلي على فرع مقطوع من `origin/tmp-1.4.8-test` (`8c96dedc`). مفيش توكن دفع في البيئة دي، فالمسار للشحن: باتش بالمرفق أو دفع الفرع بالتوكن الشغال.


## 11.115 بعد الظهر 2026-12-11 12:03: حذف الأربعة الميتة من BY_INDEX — مصدر واحد لكل id

`arabic_dialogs.gd` كان فيه خريطتين: `BY_INDEX` (40 مفتاح) و`TEXT_BY_ID` (539). أربعة مفاتيح كانت في الاتنين بنص مختلف: 4137-4140. الترتيب في `localize_dialog_array` بيسأل `TEXT_BY_ID` الأول، فالنص القديم في `BY_INDEX` كان كود ميت — وكان كمان النص الغلط لتلك الخانات، لأن محرر المجموعة بيقرا 4137 كرسالة فشل الاستيراد.

| قبل | بعد |
| --- | --- |
| 579 سطر id في الملف، 539 منهم حي و40 في BY_INDEX منهم 4 ميتين | 575 سطر id، كله حي، مفيش تكرار |
| grep الملف كان بيقول 579 والحقيقة 539+36 | grep بيقول 575 والحقيقة 575 |

الـ575 = 539 سطر حوار كامل في `TEXT_BY_ID` + 36 مفتاح قصير في `BY_INDEX` (تسميات فلتر المجموعة 501-524، محاور 531-536، لواحق "/تأثير" 550-554، و207). مفيش تقاطع.

**اتأكدت بعد الحذف:** 4137 = «فشل استيراد الملف.<BR>قد يكون الملف تالفاً.»، 4138/4139 رسائل فشل الاستيراد الصح، 4140 = «فشل حفظ الملف.»، و501 = «تنين» و207 = «قدّم الوحوش اللازمة…» لسه من `BY_INDEX` زي ما هي. وخلية `tests/arabic_dialogs_full_cell.gd` خضرا: 0 من 270 و0 من 114 و0 من 24.

## 12:35 بعد الظهر 2026-12-11: إدخالان جديدان على الفرع، والاتنين في البيلد اللي بيتبني دلوقتي

**`9cc14773` — رجوع `BLUE_EYES_IDS` لـ 0.** التغيير اللي شال 0 كان مبني على مقدمة غلط، والرجوع بيرجّعه في أول القايمة. تلات أذرع خضرا بالأرقام مش بالكلمة: `hand_idx 816 hand_raw_id 0 hand_matches=true` والمنطقة الفاضية لسه بترد false؛ تحكم Red-Eyes عند 1082 بيقرا true؛ وكارت مش Blue-Eyes عند 1082 بيقرا **false** ونصّه القابل للعب لسه بيسحب كارت واحد مش اتنين. كل العدادات صفر: `unconsumed_decl+0 decl_unused+0 pump_at_end+0 refused_dropped+0`. ولا حاجة ظاهرة للاعب بتقرا القايمة دي، فده تصحيح مش طارئ.

**`23f85fd2` — اعتراض إعلان الهجوم في جوي.** كارت بيعيد كتابة هدف الهجوم المعلن كان بيعلّق المبارزة لأن لقطة الإعلان ما كانتش بتتختم تاني فشرط التقدم كان بيعيد الإعلان للأبد. **قبل:** أحمر، والادعاءين بالرقم: `p0.field.0` متوقع 0 وقرا 38، و`p0.lp` متوقع 7600 وقرا 8000، `asserted+5`. **بعد:** أخضر `asserted+5`، والهدف اتعاد كتابته من 2713 لـ 81، والمعركة اتحسمت على جسم 2400، والمهاجم مات وصاحبه خد 400. 2713 نفسه ما اتلمسش. الحالة النهائية: P0 lp=7600 وأرضه فاضية و GY=[38]؛ P1 lp=8000 و{0: 2713@2000, 1: 81@2400}.

**الاتنين في البيلد اللي اتبعت:** Android `48765206735` و Windows `48765210175` من `23f85fd2`. بيتشطبوا برقم الفيرجن والـsha256 بتاع البيلد لما يقفل، مش قبل كده.

**درس من نفس الساعة، وأنا اللي غلطت فيه:** رقم «709 سلسلة عربي» كان `--stat` للكوميت — 35 سطر NOTES.md + 121 سطر GDScript + 553 سطر في الجدول. الرقم الحقيقي للجدول 539 مفتاح، والملف بقى 575 سطر حي بعد حذف الأربعة الميتة. الرقم اللي جاي من `--stat` مش رقم عن الحاجة اللي بتتكلم عنها.


## 11.116 2026-12-11: أميرة تسوروجي 265 رجعت للقاعدة الرسمية — تعدّ سحر/فخ الخصم، لا سحر/فخ صاحبها

`d69d4913` (2026-12-10) غيّر الذراع `f555ee0` من `p = 1 - ctrl` إلى `f543480(ctrl, ...)`: البطاقة بقت تعدّ بطاقات السحر/الفخ بتاعة صاحبها بدل بتاعة الخصم، وده عكس نص البطاقة الرسمي.

**الدليل على إن الصحيح هو الخصم:** النص الرسمي في كل الطبعات الخمسة بيقول «for each Spell and Trap Card on your opponent's side of the field»، والتصحيحات بتغيّر الصياغة بس ومش بتغيّر الجهة. ونص الباك بالست لغات بيقول جانب الخصم، وصف العربية وصورة الورقة العربية كمان.

| | `p20_flip_c` (سحر/فخ عند صاحب البطاقة) | `zzdr_p20_flip_c` (سحر/فخ عند الخصم) |
| --- | --- | --- |
| قبل الرجوع (تيب 1.4.9) | GREEN — 500 ضرر | RED — صفر ضرر |
| بعد الرجوع | GREEN — صفر ضرر، والوحش اتقلب | GREEN — 500 ضرر |

`auto_dlg`/`jdlg` اتشالوا من خليتي `zzdr` لأن القلب ده مش بيفتح حوار على المحرك ده، والجارد `no-auto-dialog-the-act-declared` كان بيلوّن الخلية حمرا من غير ما يقيس القاعدة. **مفيش أي تعديل على أي ملف لغة.**


## 11.117 بعد الظهر 2026-12-11 15:47: من `43d0cc87` لـ`60d5b3f0` — 35 كوميت، كلهم بقوا في بيلد `97002370`

**تصحيح 17:53:** الوقت اللي اتكتب فيه القسم ده (15:47) مكانش فيه بيلد شايلهم، وكان ده صح ساعتها. دلوقتي فيه: بيلد `97002370` اتبني من `b58de8d1` الساعة 15:21Z، و`b58de8d1` فيه كل الـ35 كوميت اللي تحت. فاللي كان «بالبيلد: لسه» بقى «بالبيلد: 97002370»، والقايمة نفسها ماتغيرتش.

**اتشحن واتشطب (بالبيلد: 97002370):**

- ~~`acff91ee`~~ + ~~`aad23673`~~ — حارس الـpile (كارت في نافذة مش من ضمنها بيتقال باسمه) + سطر «ماتضيّقش الـresolver». **الذراع اللي بيثبت إن الحارس بيضرب لسه مش متقاس هنا** — الخلايا التلاتة (3687/2559/2569) ماوصلتش.
- ~~`4d53eb5f`~~ — 40g: صف التاب الحيّ بيطبع الـpool من `Online.pool_label`. اتشحن بعد إصلاح سطر تعليق فاقد `#`.
- ~~`eec17f55`~~ — تلات حراس الـharness، **إعادة تثبيت مش الحالة اللي اتقاست**؛ تحكم SEC-B اتشغّل على الملف اللي اتشحن فعلاً.
- ~~`a354bced`~~ + ~~`390b69e4`~~ — CACT TICK بيعتمد الإجابة اللي بيسلّمها، وخلية إثبات 2702.
- ~~`27f7225f`~~ — سلسلة الـinstrument (presence segment، قارئ صندوق واحد لكل ناحية، قواعد README السبعة).
- ~~`d2b7fae7`~~ — `INSTRUMENT_GAPS.md` كملف جديد.
- ~~`4b611f20`~~ — قاعدة 7: باتش ملف جديد إثباته `git status --porcelain`.
- ~~`01af2582`~~ + ~~`a64f4caf`~~ — خليتي الفيوجن + إصلاح `f563e50` (المادة على الملعب بقت تشتغل). **ARM 1 GREEN على التيب، وARM 2 أحمر قبل الإصلاح وبعده** — مش من الإصلاح، وشغلة الـHERO lane (شوف تحت).
- ~~`8035ee22`~~ — حماية المعركة لـ2513/2514/2881 في `battle_indestructible`. `field_2576_2514` رجعت UNMEASURED ومش متشخصة.
- ~~`f3802f87`~~ + ~~`1227fab5`~~ + ~~`41502381`~~ + ~~`ab326c51`~~ + ~~`8acefbcc`~~ + ~~`14462d1f`~~ — إدخالات `INSTRUMENT_GAPS` 12–20 (بما فيها 13 محلول برن، و20 بالوشين).
- ~~`7737c62c`~~ — record_reason بتاع row 29 بقى شايل القياس وبيسمّي العيب.
- ~~`448171ed`~~ — مقارنة اللوحة مع الإعلان عند الـsetup، والفرق اليدوي بيتبلّغ بس لو اليد **قلّت**.
- ~~`25525147`~~ — رفع `_click_phase_panel` (ريفاكتور خامل).
- ~~`0c2673fe`~~ — خلايا الـpresence بخمس ضوابط must-fail.
- ~~`0d565827`~~ + ~~`e781e4e5`~~ + ~~`700ac229`~~ — دفعة الفاز: الدخول للـEnd Phase من خلال البانل. **البين الجديد `655aa2f6`**، والذراع الموجب متقاس: `EP ENTER from=2 reached=true frames=16 phase_now=5`.
- ~~`b639e7fd`~~ — 40h الصورة المحايدة، **متأكدة بفريم 540×960 عربي على الشجرة المشحونة**.
- ~~`d755b68b`~~ — الاتحاد ما بيعوّضش عن تأثير غير نصّه.
- ~~`b9183259`~~ — 40i صف الهوية بيتقلّص بـellipsis بدل ما يدفع الزراير لبرا.
- ~~`683921cf`~~ — سطر الاتهام بقى بيسمّي السؤال (`reader=pack:...` جنب `engine_literal=''`).
- ~~`60d5b3f0`~~ — core_resp parameterized + StubNet بيسجّل الـoutbox، فالتمييز بقى حقيقة مطبوعة.

**تصحيح لازم يتكتب، لأنه هيدخل السجل غلط لو ماتكتبش:** إصلاح الفيوجن اتشحن وARM 1 خضرا على التيب، لكن «تلات دراعات خضرا» اللي قالها لين الـHERO **مش صحيحة على الشجرة دي ومكانتش صحيحة**. ARM 2 (مادة غير قانونية) أحمر هنا بـ`p0.grave.has:1003 == false, got true` — يعني البوليمرة بتروح الجراف رغم إن الفيوجن مرفوض.

**مفتوح، جديد:**
- **ARM 2 محدود بالأداة مش بعطل في الكارت:** `hand_activate` بتفرض التنشيط (mask=0x10 set=true)، فـ`expect_can:false` مش بيمنع حاجة على `st_native` — الخلية محجوزة على مسار كليك 0x80. لحد ما ده يتظبط، أي «رفض» على المسار ده مش قابل للقياس.
- **مذكرات الريج بتشاور على ملفات مش موجودة هنا:** `run_online_pair.sh` و`docs/online-duel-testing.md` بيشاوروا على `relay-server/` و`rigs/` اللي موجودين على فرع لين الـplayer-path بس. أي ملاحظة ريج في الشجرة لازم تقول أنهي فرع شايلهم.
- **`nln-arabic-stage` (`897f17fa`)**: بيتطبق نضيف، مستني فريمات قبل/بعد من الملف المشحون.
- **25 خلية `end_phase_tick` في 11 ملف** (كانت مكتوبة هنا 24، والعدّ الصح 25 — شوف 11.119): محتاجة تتقاس من جديد — التسجيل بيتعمل على تيب وقت الشغل مش على رقم ثابت.
- **الباك**: مسار موثّق (صفحة mediafire عند `content_setup.gd:54-55`) مش شرط متعطّل.

**الدرس، تلات وشوش لعملة واحدة:** (1) `git apply` بيرجع 0 ويقول «applied» ومابيغيّرش حاجة لو المسارات مش مطابقة — الإثبات `git diff --stat`. (2) باتش ملف جديد `git diff --stat` بتاعه فاضي لأن git مابيعدّش الـuntracked — إثباته `git status --porcelain`. (3) باتش بيرفض يتطبق ممكن يعني إن الشجرة **سبقاه**. القاعدة: اقرا الشجرة، مش رأي الأداة في الشجرة.

## 11.119 بعد الظهر 2026-12-11 16:51: البيلد اللي شال الـ35 كوميت، وقايمة اللي بعده

**البيلد بقى موجود.** الـ35 كوميت من `43d0cc87` لـ`d254feb9` بقوا في بيلد واحد، والرقم اللي يتقال للاعب هو الـ`version_code` مش الـsha:

- `version_code` **96998923**، APK 115,501,507 بايت، sha256 `239d861574673a2162b5ed913f8ad3552cfb0d995c3ce71145fcb2023be07c92`، من تشغيل الأندرويد `48801429603` على `d254feb9` الساعة 14:23Z. نص الويندوز من نفس الزوج (`48801429425`).
- **رقمين لنفس اللعبة، ومش تعارض:** `96998450` بتاع تشغيل `48800048300` على `dfbf0e02` (الزوج اللي اتبعت بالإيد الساعة 16:13). `d254feb9` مالمسش غير `.github/workflows`، فمحتوى اللعبة متطابق بايت-بايت والحجم نفسه 115,501,507، واللي اتغيّر عدّاد البيلد بس. اللي نزّل الملف الساعة 16:17 عنده `96998450`، واللينك بيسلّم `96998923` بنفس اللعبة جواه.

**والجزء الأمين، سطر لوحده:** كل كوميت بعد `d254feb9` — `27d85319`، `b0e7e07c`، `a46481bc` — harness وكوربس بس، كلهم تحت `game/tests/**`، وفلتر الـpush بيستثني المسار ده بالقصد فمفيش APK طلع. ده مش باك-لوج ومش المفروض يتقري كده: شغل ناحية الاختبار، بيوصل له مع أول بيلد كود-لعبة، ومفيش حاجة اللاعب بيشوفها اتغيّرت في التلاتة.

**جديد في المفتوح، كله متقاس النهارده:**
- **25 خلية `end_phase_tick` في 11 ملف مش خضرا، هي غير متحققة:** على لوحة واحدة، الذراع اللي مابتدخلش الـEnd Phase الحقيقي بتدّي 400 ضرر (`lp` 7600)، والذراع اللي بتدخل بتدّي 800 (`lp` 7200). الكارت 3153 مش متهم، والقياس بيقول إن الـ400 الزيادة **مش بتتسلّم جوه `on_phase_tick` أصلاً**: 303 إدخالات كل واحدة بتطبع `lp=[8000,8000]`. الميكانيزم لسه مش محسوم، والمحسوم رقمين على نفس اللوحة.
- **مصدر البيلد بيتكتب على سطر الحكم** — xvfb ولا `--headless` — لأن نفس الملف بيجاوب سؤالين مختلفين حسب وجود ديسپلاي. الإدخال 23 في `INSTRUMENT_GAPS`، والملاحظات بتشاور عليه ومش بتنقل نصه.
- **الـGod cards كـstand-ins:** عشرة صفوف، كلها pack 7، متاحة في التلات كامپينات. **التلاتة جود مواد فيوزن بالقصد** — تصحيح المستخدم الساعة 18:00: هما مواد عشان يعملوا فيوزن محدد، فالاستعباد نفسه مش عيب فيهم. اللي بيحصل في `97002370` مقاس: التلاتة مرفوضين كمواد من كل spec، فالاستبعاد بيمنعهم كمواد **جنيريك** وبس. والاستبعاد مش بيمنع نداء هولكتي ومش قادر يمنعه: `2505` شرط نداء بـids صريحة ومابيناديش `spec_match` خالص، والنداء متاح من منيو اللاعب نفسه (mask `0xc00`، action `10`، والتلاتة متقدّمين كتريبوت).
- **سبعة صفوف شايلة `divine:true` مش ستة** — 2664 هو اللي العدّ بالاسم بيفوّته.
- **باتش خلص وقعد في `/downloads` هو الفشل اللي اتسمى الساعة 16:12.** تلات نواحي اكتشفوا النهارده إنهم مش قادرين يدفعوا. الطريق لكل ناحية: كوميت محلي، صدّر format-patches، ابعتها لـMain، وهو بيوجّهها للّي بيدفع. السطر ده مكانه الـREADME كمان (اتحط هناك في نفس الدفعة).

## 11.120 بعد الظهر 2026-12-11 17:53: بيلد `97002370`، والفرق بين «مش متشحن» و«مش هيبقى في بيلد»

**الفرق ده هو قيمة السجل، فيتكتب سطر:** كوميت docs أو harness **مش إصلاح مش متشحن**. الأول بيتغير في اللعبة اللي اللاعب بيحمّلها، والتاني مش بيدخل أي بيلد أبداً لأنه مش من الملفات اللي الـAPK بيتبني منها. سجل بيحط الاتنين تحت «لسه» بيخلي القارئ يفتكر إن اللعبة متأخرة وهي مش متأخرة.

**اللي بعد `b58de8d1` ومش في أي بيلد، ومش مستني بيلد:** `2f245a5d`، `d2b55491`، `1252a1c9`، `ab06b487`، `a92970d9`، `f113e38d`، `385d46cc`، `d70a45d8`، `d688af88`، `54220f10`. كلهم تحت `game/tests/**` أو `patches/`، أي بره فلتر البيلد، فمش «مستنيين» ولا «هيتبنوا بعدين» — دول توثيق وharness وخلاص.

**جديد ومفتوح، كله متقاس النهارده:**
- **فجوة 2523/2578/2601 لسه مفتوحة كفجوة، ومفيش قرار عليها:** التلاتة لسه بيتقبلوا كمواد من الـspecs اللي بتفحص المستوى/السمة، وخمس وصفات متأثرة. قرار الحارس في أول `spec_match` **اتسحب** الساعة 18:00، فالسطر ده بقى وصف حالة ومش خطة تنفيذ.
- **2746: الـplacement بريء.** الشبح slot محجوز ومفيش release على المسار المرفوض؛ مكان الإصلاح `custom_effects_monsters_1.gd:2744`.
- **الـunion host: المسار التالت للتشيل هو المحرك نفسه** بيعيد كتابة entry الـzone من `0xc492` لـ`0xc000`، فمفيش GDScript بيكتبها. معناها إن علامة الـpending ممنوع تتكتب، لأن مفيش مكان في كودنا يمسكها.
- **خلية تفعيل الكارت لسه مش قادرة تأكد phase بعد الحل**، و`3914` clause 2 ملهاش خلية خالص — دي **مش مكتوبة**، مش «مش متأكدة».
- **مؤشر معلّق في كود المنتج:** `game/duel/core/extra_card_effects.gd:196` بيشاور على `game/tests/duel_harness/GOD_RACE_STANDINS.md` والملف مش موجود في الشجرة ولا في أي ref. ده سطر مستقل مش تعليق عابر: القارئ بيدوّر على دليل مش موجود. أنضف قفل ليه إن الملف يتكتب في شجرة الـharness (توثيق، مسموح تحت الفريز) بدل ما يتلمس كود المنتج.
- **12 كارت بيترسموا من غير وش**، مقاسين بـresolver اللعبة نفسها؛ السبعة اللي قبلهم اتكذبوا.
- **ضغطة بلاطة الفاز:** الضغطة اللي بتيجي فوراً بعد ما المحرك بيسأل بتقفل الفاز، ونفس الضغطة بعد نص ثانية بتتبلع. دي بصمة لحد دلوقتي، والحد الفاصل بيتسح.

## 11.121 Freeze back on, 19:24, and the queue list corrected

The user told main at 17:30 that no builds go into the game. Two did after it. The freeze is back on
from 19:24: no push that touches game code, no build, nothing uploaded to the fixed-name release link,
until he lifts it in his own words. Docs-only and harness-only pushes are still allowed where they sit
outside the build filter.

Landed tonight, newest first, so nobody plans around work that does not exist:
  ff3f6877  gap 25 state sentence recut, index note on line snapping
  658428ec  0032 gap entry 25
  68f53958  0031 two charges counted and printed apart
  d3a090c1  0030 the wrong-window comment
  acafe6d0  0029 README declared-answer line
  3d72dd50  online_service comment: the answer is a setting, autoload order named
  2dad70e9  card-list ATK/DEF strip inside the box, text stops on a line edge
  dde61f70  50c the online answer persisted
  e81bc061  Arabic wait banner draws text, not the English picture
  111a0b2c  TOOL_TOP names tools/subset_ja_font.py
  a1243d4c  scroll step, widened Japanese face, God hide/printed stats, Ra ATK

What is queued: nothing. No patch sits unapplied. The one thing blocked is
expect_can_moved_into_act, which does not apply on this tip (see below).

Release link at freeze: version_code 97008898, 115,612,099 B, sha256 c9cf1db5... It carries everything
above except the four docs commits. 97008577 and 97008898 both went out after the user's 17:30 word.
No rollback: 97002370 is a LOWER version_code, so it would not install over what players already hold.

### expect_can_moved_into_act does not apply on this tip

The patch's pre-image for the CONTROL cell still has `"expect_can": false` at scenario level and no
record_only keys. Our tree's control cell was rewritten by 0026-record-only (a3c17113) into a
record-only cell carrying `record_only: true` and `record_reason`, with no expect_can at all. Hunk 1
(the Rampart Blaster cell, which still carries scenario-level `expect_can: true`) would apply; hunk 2
does not. Reconciling by hand means moving expect_can into `act` on both cells and DROPPING the
record_only marker and reason from the control, because the harness refuses a cell that is both
record-only and judged (PF28). That is a substantive edit to a fixture that decides whether a card
claim is judged, so it waits for a word rather than being done quietly.

### The stray game/duel_harness.gd

Not in this repository: no branch, no history, not in this worktree. If it is real in the corpus
lane's directory it is untracked there, and builds are made from a clean checkout of the pushed
commit, so it has never shipped. But it is outside BOTH filters: export_presets exclude_filter is
`tests/*,scenarios/*,temp/*,artifacts/*,data/*`, which does not match a file at the game root, and
prepare_public.allowed() returns TRUE for a `game/*.gd` with no assets/tests part. Committing it would
put a second harness inside the game data and inside the public tree. The policy already carries a
named exclusion for exactly this accident once: `if path == "game/share_smoke.gd": return False`.

### The hole the stray file exposed, and what was prepared against it

The general hole: `prepare_public.allowed()` admits any `game/*.gd` whose path carries no
assets/tests/artifacts/temp/scenarios part, and `export_presets.cfg` exclude_filter
(`tests/*,scenarios/*,temp/*,artifacts/*,data/*`) does not match a file at the game root either. So a
harness or probe file committed anywhere at the game root would go into the game data AND into the
public tree, in a directory no pre-flight validates.

Prepared, NOT pushed, held in the worktree against the freeze: one named exclusion in
prepare_public.allowed(), immediately after the share_smoke one and written the same way -
`if path == "game/duel_harness.gd": return False`. Checked by calling allowed() directly:
game/duel_harness.gd -> False, game/share_smoke.gd -> False, game/scenes/launcher/launcher.gd -> True,
game/tests/duel_harness/duel_harness.gd -> True. So it closes this name and moves nothing else.

ONE NAMED EXCLUSION IS A PATCH AND NOT A FIX. That is now the second named exclusion in this function
for the same accident, which is the shape of a rule being patched by name each time it happens. The
general question - whether any file matching harness, probe or witness at any depth should be excluded,
and whether a root-level game script should be admitted at all - is OPEN and is not a question to
answer during a freeze.

### 3188 probe control: a RED that is not yet a verdict (UNMEASURED, deliberately)

With expect_can moved into `act` on both cells (530eabd9), the 3188 fixture now reports:
  Rampart Blaster 3188   GREEN, asserted+1
  CONTROL Mudballman 3146 RED, failure_events+1, `!! expected can_attack == false`
Card 3146 is a Fusion monster with no such clause, face-up in DEFENSE position, opponent field empty.
Its claim is that the gate answers false. The gate answered TRUE. Before 530eabd9 that cell was
record-only and could not go red at all, so this number is visible for the first time tonight.

IT IS NOT A VERDICT. Two possibilities, far apart, and one test separates them:
  A. The gate is POSITION-BLIND: a face-up Defense monster is being told it can attack. That would be
     a real defect and a player-visible one.
  B. `can_attack` is a legality check that runs BEFORE position is considered, so TRUE here is the
     gate doing its job one step early, and the RED is the fixture asking a pre-position question in
     post-position words - a fixture defect, not a card defect.

THE TEST, named and NOT run: the same card 3146 in ATTACK position, same empty opponent field, same
reader. If the gate's answer CHANGES with position, it is B. If the answer does not change, the gate is
position-blind and it is A.

Not run tonight on purpose: the freeze would stop the work, and "Defense monsters can attack" is the
kind of sentence that costs a night chasing nothing. A wrong verdict here is worse than a late one.

### Until 0004 and 0005 land, there is no entry 25 - and the withdrawn claim is not in this tree

Entry 26 is tonight's (0032, the two counters), renumbered from 25 at 19:29 so that the gap list's
entry 25 is free for the instrument lane's "Observing the window" section when 0004 arrives. Higher
number, older entry: any lane appending while behind will collide otherwise.

WHAT A READER MUST NOT CONCLUDE FROM THIS TREE:
- The claim "a print placed before the choice builder stops the response window from opening" is NOT
  in this tree. Checked, not assumed: "Observing the window" appears nowhere in INSTRUMENT_GAPS.md or
  any other .md or .gd here. The entry that carried it was 0004's, and 0004 was never delivered, so
  the claim never landed and nobody reading this tree can inherit it today.
- The lane has WITHDRAWN it anyway: three runs of the same unchanged file with no print anywhere all
  failed to summon after one run of that file summoned. So when 0004 does arrive, its entry 25 carries
  a claim its own author has already retracted, and 0005 is the correction.
- THEREFORE 0004 AND 0005 MUST LAND TOGETHER, 0004 first, in that order, never 0004 alone. A 0004 that
  lands without its 0005 puts a withdrawn claim into the tree under a heading that says it is measured.

LANDED, 19:32: 0004 and 0005 went in TOGETHER, 0004 first, as required. Entry 25 is now the corrected one
("The same cell file summons in one run and not in the next") and entry 26 is tonight's. The writeup gained the
ordering section. Both were applied by hand: their context no longer matched - the writeup had been rewritten
since b58de8d1 and the gaps file now carries entry 26 after 24, so 0004's append-at-EOF hunk had nowhere to go.
The text inserted is the patches' own, unchanged, and 0005 then replaced entry 25's body by exact old-side
replacement because its hunk also expected to be at EOF.

### Patch numbering rule, from 19:29

A lane sends a patch with a NAME and an md5. It does not choose a number. The ship lane assigns the
number when the patch LANDS, in landing order, and tells the lane which number it got.

Why: two patches called 0030 arrived tonight from two lanes, and 0030 had already landed hours
earlier. A number chosen by the sender is a number chosen without knowing what has already landed, so
it collides the moment two lanes work at once - the same disease as the gap-list entry 25 that cost a
renumber at 6193da71. Numbers are assigned where the landing order is known, which is here.

Renumbering after the fact is not the fix. The next patch to land is 0033 whatever its sender called
it.

### 3188 control RED: a FIXTURE DEFECT, settled by reading the code (supersedes the entry at 4d1e7aa2)

The entry written at 4d1e7aa2 said "not a verdict, two readings, one test named, unmeasured". The
answer is the second reading, and it is settled by the code rather than by running the discriminator:

- `CustomCardEffects.can_attack` is at custom_card_effects.gd:1566 on this tree. Its body is a list of
  CARD CLAUSES and nothing else: the cannot_attack and cannot_attack_turn zone flags, Dark-Eyes
  Illusionist 729, Array of Revealing Light 2760, Thunderforce Attack 2666, Inferno Fire Blast 3135.
  Read end to end, it never asks what position the monster is in.
- The harness's can_attack probe calls that function. So the probe asks a POSITION question of a
  function that never answered one, and Mudballman 3146 in Defense answering TRUE is the function doing
  exactly what it does for any card with no restricting clause.
- The engine's own gate is `f571810`, duel_port_e.gd:764 on this tree (the message cited :748, which is
  f571780, a race-attack blocker - the line numbers in that message are 16-23 lines out, the substance
  is right).

So: the RED is a fixture defect, not a card defect, and the ATTACK-position discriminator test is NOT
run and should not be - it would confirm a question the code already answers.

STILL OPEN, and the reason nothing else changed: the Rampart Blaster row's premise depends on the
polarity of bit 0 of zone+6 (`(flags & 1) == 0` read as "in Defense Position"). If bit 0 == 0 means
ATTACK position, that expression is the ordinary rule and the row's premise stands. Unconfirmed, so
the row is left exactly as it is.

### Presence claims: 148 cells that cannot be a pass (the Ra lane's count, recorded as a number)

Of 5,156 cells: 18 declare an absence claim, 196 declare a static expectation, leaving 148 - 2.9% -
that are presence claims and cannot be a pass. The NO DELTA branch accepts only two shapes: `absence:
true` plus a red_witness, or `allow_static_expect` plus a mutant that went red earlier in the same
file. "Nothing moves and the thing is still there" has no third shape, so it lands on the UNMEASURED
print. Verified here that the branch and both shapes exist as described; the counts are the lane's
measurement, carried because nobody had counted this class before.

### The Ra lane's two patches do not apply, and the reason is its base, not our tree

0030-copier-god-slime-and-self-destruct (md5 ace21d87...) and copier-note-corollary-presence-gap
(md5 eb70bd5d...) both refuse here. Their commits f98cb47a, 7e408b3c and 50000928 are NOT IN THIS
REPOSITORY, and the files they modify have never existed at any ref here:
  docs/rig-notes/2026-12-11-copier-scope.md      missing (the only rig-notes file here is 2026-12-07)
  game/tests/duel_harness/copier_2554_edge.json  missing
  game/tests/duel_harness/copier_hermos_3502.json missing
Only copier_self_destruct.json is a new file in the patch. So the lane's tree carries a doc and two
fixtures that were never landed here, and both patches are blocked on that, not on anything we did.

### A commit message is checked against the commit, from 19:35

A note must be checked against the tree; a commit message must be checked against the COMMIT, and for the
same reason. Tonight a commit went out saying "0004 and 0005 land here" whose body was a file rename,
because one bad pathspec aborted the whole `git add` and the commit was made anyway. Everything about
the message was true except the part that mattered: the work it described.

The check costs one command - `git show --stat` against the message - and it belongs before the push,
not after. This is the same failure as a withdrawn md5 quoted as current, a stale line number, and a
section that was never landed, one layer down: in the ledger itself.

Also: a number nobody else can reproduce is worse than no number. The deadcards reshape was reported by
two people as "0 of 9 executed with 24 rejection lines" and "9 rejected cells with 39 matching lines";
the cell count agrees, the line counts were different greps. The cell count is the number that goes in
the record and the line count is dropped.

## 11.122 Hourly log pass, 20:00

STRUCK AS SHIPPED, one line each, detail dropped:
- ATK/DEF strip over the description text - shipped as 2dad70e9 in the 3d72dd50 build.
- The card-list scroll step - shipped one build earlier, in 97008577.

APPENDED, tonight. Each is either measured or explicitly held; nothing in this list was pushed.

### 1. Kaiba phase plate, dead strip (HELD)
The hit column sat 13 px right and 20 px below the plate the duel draws, with a different step and a
smaller mask cell: the draw uses PHASE_ORIGIN + (0, PHASE_STEP*k) at normal_duel.gd:1257, the kaiba hit
test used `_ph_pos` from the pack's phase.txt. A press in the left strip x 207..219 and the top strip
y 49..68 did nothing. Fixed in phase_hit_rect (md5 3972601cf2389d6305fb7085b10ace89) by testing the drawn
rect and sampling the mask scaled into it - one source of geometry, viewer untouched. Before/after hover
map: every cell gained exactly the drawn rect's strips and nothing outside became hittable. NOT PUSHED.

### 2. Kaiba phase plate, the one-step-early click
A real centre press is read at the pump step: at step 4 it becomes command 0x55 and the phase advances in
five frames (10 runs); at step 0 it becomes 0x92, a zone-flag write, and the phase freezes (7 runs).
Identical pointer, identical press, the pump step the only variable. The routing patch
(md5 545fc139749d7c617358ed227bba195e) is aimed at it and is UNVERIFIED - four arms still owed. This is
the defect behind "the phase plate sometimes does not respond", and it is separate from the dead strip.

### 3. Sphere Mode 2503 pays its tribute and nothing arrives (HELD)
custom_effects_monsters_1.gd:1064 tributes, finds Ra, calls special_summon_from_pile with
ignore_conditions defaulted false, and can_special_summon refuses 2501 at :198 because Ra's own text says
it cannot be special summoned - correct in general, wrong here, because 2503's text says the summon
ignores its summoning conditions. One-argument fix at :1074, precedent already in the tree at :2983 where
2504 Immortal Phoenix does exactly this and was measured on 2026-12-10. Cell, doc and both fixtures are in
/downloads. NOT PUSHED.

### 4. Online startup prompt, "No" does not stick
The overlap half was already fixed in the tree at 02:25 (8c6db374) - the prompt is raised by the launcher
and the sign-in only after Yes, so they cannot stack. The half that was real: the decision had two homes
and the save path copied the wrong way (launcher_settings.gd:137 copies FROM Online before writing), so
the answer was erased by the next save and the question returned every launch. Fixed in
51b-online-answer-asked-once (md5 def405d5797296ea7b25ad25ecef1a34) with four measured runs: No sticks,
survives restart, changeable from settings without a restart.
STATE HERE, so nobody mis-reads the queue: 50c ALREADY LANDED as dde61f70 earlier tonight, before this
pass. 51b supersedes it; when 51b lands it replaces that work rather than sitting beside it, and 50c goes
nowhere further in the meantime.

### 5. Instrument, four rules landed tonight (all at 7673eb1d unless noted)
Entry 27 on the setup pass entering a phase before the act; the R-AA reading rule; the attack-window
answers rule with the list consumed in order across the whole cell; the predicate-three-shapes rule naming
CustomCardEffects.handles as the sound method. Plus entry 25 with its two corrections. Plus the killed-run
rule (md5 439004adbf3bb49940219de5c5569483) - no `== CELLS` line means the run did not finish, count RUNs
against CELLs, and a quoted number carries its outer timeout. That patch ARRIVED at 20:00 and
LANDED at 7673eb1d+ (README.md:634, inside the 2026-12-09 timeout section, one hit for 'THE TELL IS THE COUNT').
It arrived without an attachment the first time; the second send carried the bytes and the md5 matched.

### 6. The NOHANDLER blind spot is closed as a count
One card the union does not cover - 966 Flute of Summoning Dragon, claimed only by JoeyFlute.handles - and
the instrument already detects it and asserts nothing rather than reporting unhandled. Three Ojama cards
are double-claimed and need nothing. Zero rows were wrong.

### 7. Hane-Hane 540 measured
Six of six GREEN, 86.9s, at e81bc061 / harness md5 361faf50: native flip naming monster 7 twice,
flip-summon naming 7 twice, row 1 sending Hane-Hane to hand with 7 staying, and 601 Penguin Soldier
sending 7 to hand. A measured card, not an unmeasurable one - and the "row 1 hangs" report before it was
a run killed by a 75s timeout on an 87s file.

### Field-spell census re-read, 40 clauses at d254feb9 (table rewritten)

Headline unchanged and now standing on the tip's own facts: ZERO of sixteen field spells measured working
end to end, twelve with no measurement at all. Composition: 4 clauses measured and current; 3 measurements
CONTRADICTED BY CODE (3292 C2, 3797 C3, 3798 C1 were all red when the code was absent and the code is there
now - history, not verdicts); 2 measured on an older tip; 30 code-present-with-no-cell; 1 unreachable from
the pool; 1 unmeasurable by construction.

THE THREE CARDS THAT CHANGED UNDER THE TABLE, with their sites:
- 3292 Neo Space C2 - `_neo_space_waives_shuffle` (custom_effects_monsters_2.gd:319-327), called from the
  End Phase return, so a Neos Fusion with Neo Space face up no longer shuffles itself back.
- 3798 Dark City C1 and C2 - registered at custom_effects_spells.gd:40, gate at :715-746 with a real writer
  for `darkcity_activated_turn`, boost at :4295-4317. C3 (destroyed: Special Summon a Destiny HERO from the
  Deck) still has NO ARM, and that is the half a player notices.
- 3797 Clock Tower Prison C3 - `on_field_spell_destroyed` at :4274-4293 reads the counters before
  `clear_zone_state` wipes them and resolves into `_clock_tower_dreadmaster` at :1098-1114, taking
  Dreadmaster 3916 from hand first then Deck. That closes a door nobody knew was open: the 3797 C3 row was
  the only route to 3916 and it now exists.

Also landed with this: the registration comment at custom_effects_spells.gd:28-38 named 3797 among the
eleven cards `handles()` under-reports while registering it three lines below - a false gap entering a
census through a comment. Corrected to the ten that still stand, with the reason recorded (6e6e825e).

### A clean apply is not a compile, from 20:15

A product patch is not landed until the project PARSES. `git apply --check` proves the diff fits the file
and nothing about whether the file still compiles. Tonight's example: 50b added
`Online.push_avatar_icon(ProfileStore.preset(Online.player_id))` to launcher.gd, which preloads
ProfileAvatar but not ProfileStore - a `const := preload(...)` in profile_avatar.gd and
account_switcher.gd, not an autoload. It applied clean, the Android build failed at step 8 with
`Parse Error: Identifier "ProfileStore" not declared in the current scope`, and the whole launcher went
with it. Fixed in a05dcfc4 with one preload const.

The check is cheap and it is the only one that catches this: boot the project headless before the push
(`--headless --path game --quit-after 3`), and read for Parse Error. prepare() to a temp dir does not
catch it either - it checks the publish policy, not the GDScript.

### A size is not an identity, from 20:39

Three builds tonight - `97012918`, `97013157`, `97013792`, `97014155` - and the APK is 115,616,195 bytes
every time. The first two I read as a coincidence; the third made it a fact: the export is padded to a
stable total, so comparing sizes decides nothing about whether two builds carry the same code. The digest
is the identity, and the only digest worth quoting is the one the build job signed, GitHub's own asset
digest, and your own hash of the downloaded file - all three, because each one alone has been wrong at
some point tonight.

This is the third false fingerprint of the night and they share a shape: a patch NAME with no file, a
green with no mutant that can go red, and a size with no hash. Each looks like evidence and is not.

A CONTAINER HASH IS NOT A MEMBER HASH, one level up from the same mistake. `arabic_cards.zip` was rebuilt
twice from the same 1,974 entries and the two files came out 24,732,418 bytes both times with different
md5s - same entries, different zip metadata. So a whole-zip hash identifies ONE BUILD of the pack and
nothing about its contents, and it goes stale the moment anyone re-zips. What identifies a pack change is
the member: one entry replaced, that entry's own md5, the other entries byte-identical, the entry count
unchanged, the integrity test, and the entry extracted back out of the built artifact. Chasing a
container hash across rebuilds is the same error as comparing two builds by their byte size.

## 11.123 Hourly log pass, 21:05, against build 97015505

STRUCK AS SHIPPED, one line each, detail dropped. البيلد: 97015505.
- The twelve Arabic faces - 3913 Nibelung's Ring, 3912 Nibelung's Treasure, 3902 Rainbow Bridge
  Bifrost, 3914 Wotan's Judgment, 3900 Monster Reincarnation, 3924-3930 the Crystal Beasts - proven
  by extracting arabic_cards.zip back OUT of the APK: 1,974 entries, md5
  f1a34b878414ff18a515bfec58d82e32. البيلد: 97015505.
- 52 online state dot and profile toggle. البيلد: 97015505.
- 0009 harness dead-script refusal. البيلد: 97015505.
- the zz_pd plain-destruction cell. البيلد: 97015505.

APPENDED, all measured tonight. Nothing here went into a build tonight; F is tomorrow's first item.

### 1. The destruction patch is now F (HELD for tomorrow)
dd-F-after-destroy-asks-tip, md5 6d038a5269c17854a8557dbca845db48, cut against 9cc2cce8, 174 lines.
It fixes the two things that made E wrong: the queue append moved inside `cb_run`, so a DECLINED
placement is never queued and nothing carries it out later, and the drain calls `mark_continuous_spell`
after `set_st_from_pile`, with the source zone carried in the entry, so `set_st_from_pile` stays generic
and `mark_continuous_spell` stays the only writer. Files out at custom_duel_ops.gd
63135ac22844811dc2d4ca7238f0a1ff and duel_port_e.gd 0284e7d657caa2cc85492e81dbe2fb87.
Measured on the COMMITTED cell first: zz_crystal_destroy.json (xvfb; it refuses headless as a declared
prompt cell) 3/3 GREEN on pristine 9cc2cce8 and 3/3 GREEN on F - YES green with cspell_mask 1 and not in
the GY, NO green with the card staying in the GY and no bit set, CONTROL green. 3137 on the same tree:
zz_sub8 3/3 (POS, CONTROL, CONDITION NEG), zz_pd green, zz_bt 4/4 on the battle arm. Red-before on
pristine in the same session: 3137 POS RED, Crystal Beast YES and NO RED, the three controls green.
D, D2 and E are all dead. zz_sub3 (nine-cell union battle substitution) came back 9/9 GREEN on
9cc2cce8+F, so the union chain is intact and F is fully cleared: zz_crystal_destroy 3/3, 3137 POS /
CONTROL / CONDITION NEG 3/3, plain destruction green, zz_bt 4/4, zz_sub3 9/9, controls unmoved from
pristine. F is the first item of tomorrow's build.
WHY E WAS REJECTED, kept because the shape will recur: E turned zz_crystal_destroy.json from 3/3 GREEN
to 2 FAILED on the committed fixture - reproduced twice, one variable (only the two duel files changed),
back to GREEN when reverted. The lane's green was on its own untracked zz_cb.json; same card, different
file. Two lanes can measure the same card in different files and disagree, so the file that decides is
the COMMITTED one, because that is the one the next reader will run.

### 2. The end-of-cell pump eats the last declared answer, and frames are not the lever
Six budgets from 120 to 3200 frames all flag identically, and the control - one answer, one window -
flags too. The cause is a SECOND budget: `answer_tail_frames`, default 120, at duel_harness.gd:11451,
which caps the step's own extension before it hands the cell to the pump. One test settles it tomorrow:
frames held at 240, `answer_tail_frames` at 600.

### 3. Three run-configuration traps, all the same shape: a working thing looks broken
(a) A fresh worktree with no import cache spends every run building the class cache, and the log carries
a repeating SCRIPT ERROR from autoload/platform_input.gd:155 - not just the banner - so "no SCRIPT ERROR"
is the wrong distinguishing line for that case. (b) `frames` and `answer_tail_frames` are two different
budgets. (c) A fixture whose cell names say joey must run with `--game=joey`: wedju_2680_millennium.json
returns REFUSED R-GA on all three cells INCLUDING the control on the default engine, and green on joey.
Measured twice, by two lanes.

### 4. Five gap entries queued for the instrument lane
Applying in order on top of 7673eb1d: harness-witness-resolved, witness, check-only,
setup-placement-and-dead-script (5a272ae6b45a141351bae8087213b6fd), record-cell-is-not-a-claim
(f080683c62788e953d0806e2190b8fd8). The setup rule has its worked example inside one file:
group_a_2697_stats.json activates 2697 from the hand and measures a delta, then places it in zone 10 in
its third cell where it cannot measure at all.

### 5. A third dead-op class
`banish` (2 steps in field_2577_prot), `setlang` and `cname` (2 each in nm_limiter) appear in no
dispatcher. 56 ops in use, 56 handled, three not. The harness printed `UNKNOWN STEP OP 'banish'` itself.

### 6. The opponent now plays on the real client
p1's seat accepts real pointer input and the engine resolves both a set and a summon - P1 field {5: 1043}
in one run, {0: 1110} in another, engine waiting again straight after. Two probe faults fixed: a missing
Input.warp_mouse on the park frames, and pressing at a fixed frame instead of holding until
_waiting_for_player().

### 7. core_regression: 0 RED of 33
After four fixture repairs, all four REDs having been cells that never answered the card's own prompt.
And a harness rule that now governs static expects: a static expect is refused unless a mutation twin on
the same board went RED earlier in the same file - "no mutant, no green" at duel_harness.gd:3168.

### 8. Field spells: the corpus finding, not a card finding
33 files, ~102 cells, and ZERO OF SIXTEEN CARDS MEASURED WORKING END TO END. Every red so far resolved
to a stale cell, a dead op or an engine-answered window; no red has found a card defect. That is the
sentence this census earns.

### 9. His correction on the God display, 21:02 on voice
Slifer shows X000/X000 (hand cards x 1000), Ra shows a question mark (depends on LP paid), Obelisk shows
4000/4000 and is the only one of the three that does. Turning 0/0 into 4000/4000 for all three was wrong,
and this supersedes the 0/0 work: the three Gods do NOT share one display rule.

### Fixture run modes, the trap that cost lanes all night (belongs next to F)

zz_crystal_destroy.json is COMMITTED and XVFB ONLY: it declares answers, so headless refuses it R-AA and
nothing runs. zz_sub8.json (760a3580a675561a747f0547ba9066ba), zz_pd.json
(a08525b09cc84c5c1816600133fad9fc), zz_bt.json (bc36d30cba520d6d8d368895caf35b01) and zz_sub3.json all
run HEADLESS. Someone who runs zz_crystal_destroy headless tomorrow will see a refusal and conclude F is
broken - that is a run-mode trap, not a card finding, and it is the same shape as a lane's green on an
untracked fixture: the run configuration is part of the claim.

AND THE LOCATION TRAP THAT COSTS A CELL ITS MEANING: `loc: "field"` maps to the MONSTER field, so a cell
for a card whose dispatcher guards `loc == LOC_FIELD_ST` (custom_effects_spells.gd:1068) skips the gate
entirely and measures nothing while looking like it ran. The 3254 cells declare `loc: "st"`. Any Spell or
Trap card gated on LOC_FIELD_ST needs the same, and a green from one that declares "field" is not a green.

### Two second homes in one night, which makes it a pattern

Both arrived as patches that would have ADDED a mechanism beside one that already existed, and both
looked correct in isolation:

1. The online startup prompt - the decision had two homes and the save path copied from the wrong one
   (11.122 #4). Fixed by making one home the writer.
2. The printed ATK/DEF form - a new `CardStatText` module carrying 2502 X000 / 2501 ? / 2503 4000,
   arriving when `CardDB.printed_stat` with `PRINTED_STATS` at card_db.gd:404 already said the same
   thing and two of its four callers already used it. Landing it would have left two implementations
   describing the same two cards. What was actually missing was the other two callers:
   replay_viewer.gd:628 and reward_modals.gd:712 still printed the row's numbers, so Ra and Slifer
   showed their 0 on half the panels. Fixed in 5b2667e9 by routing those two to printed_stat and
   moving the module's two warnings onto printed_stat itself, where the next reader will be.

AND ONE DO-NOT THAT CAME OUT OF CHECKING IT: internal id 2503 prints 0/0 and that is CORRECT - it is The
Winged Dragon of Ra - Sphere Mode and 0/0 is its real printed value. It is not a fourth God case and it
must not be added to PRINTED_STATS.

THE RULE THIS EARNS: before landing a patch that introduces a mechanism, search the tree for the rule it
implements. A patch is a diff against a tree the sender had, and that tree is not always this one - the
same reason the union chain, dd-A/B/C and the god-stats patch all arrived describing work already done
or half done here. The question is not "does this apply" but "does this rule already have a home".

### Open question: does main stay dispatch-only once main can build a correct artifact

main's `.github/workflows/build-android.yml` at db800ef5 is `on: workflow_dispatch:` and nothing else, and
that was set DELIBERATELY on 2026-12-11: main holds no client history, no version_scheme.py, no
build_counter.txt and an ancient client, so a push-triggered build there republishes an old APK under a
higher version_code. Both main build workflows were made dispatch-only for that reason.

The build branch's copy of the same workflow still says `branches: [main, master, tmp-1.4.9-test]`, which
is why the two branches behave differently on a push: a push runs the workflow file from the branch that
was pushed, so a push to main starts nothing while a push to the build branch builds.

THIS IS AN OPEN QUESTION AND NOT A FACT: when main becomes the trunk, and once main can produce a correct
artifact, does the push trigger come back? Nobody has decided that. It must not be inherited by accident
in either direction - neither "main never builds" nor "main always builds" - and the person who makes main
the trunk is the one who decides it.

## 11.124 Hourly log pass, 22:12, struck against 2809c38b (build 97015505)

The walk is against `2809c38b`, because that is the commit 97015505 was cut at - not against main, and not
against the working tip. Everything reachable from it is struck with its build id; everything after it is
named and is NOT shipped.

STRUCK, البيلد: 97015505:
- **the twelve blank cards.** 3913, 3912, 3902, 3914, 3900 and 3924-3930 now resolve a face, proved by
  extracting `arabic_cards.zip` back out of the APK: 1,974 entries, md5
  f1a34b878414ff18a515bfec58d82e32, and `Assets.exists("common/card/<file>")` true for all twelve against a
  data dir where it had been false for eleven. البيلد: 97015505.
- **the dangling product-code pointer.** `extra_card_effects.gd:196` pointed at
  `game/tests/duel_harness/GOD_RACE_STANDINS.md` and the file did not exist in the tree or any ref. It is in
  the tree at 2809c38b, so the pointer resolves. البيلد: 97015505.

STILL OPEN, named rather than summarised, all verified against 2809c38b:
- **the phase-plate click routing (`545fc139`) is NOT in the build** - `git merge-base --is-ancestor` says no.
  Unverified anyway, four arms owed. The dead-strip half shipped earlier as ef20fabc; this is the other half.
- 25 `end_phase_tick` cells across 11 files, unverified.
- the 2523/2578/2601 material gap, with no decision on it since the guard was withdrawn at 18:00.
- 2746 placement: the fix site is `custom_effects_monsters_1.gd:2744`.
- the union host's third removal path is the engine itself rewriting the zone entry, so the pending mark has
  nowhere in our code to be written.
- the card-activation cell still cannot confirm a phase after resolution, and 3914 clause 2 has no cell at
  all - that one is NOT WRITTEN, not "not verified".
- presence bucket + presence revert (need a re-cut), step-0 click routing, 50a relay half, patch 16, patch
  34, `_cpu_da`.
- 3137 and the Crystal Beast placement: F is measured and green but NOT shipped; it is the first item of the
  next build.

NOT "unshipped fixes", and they must not sit under «لسه»: the docs and harness commits after 2809c38b - the
hourly passes, the container-hash note, the second-homes note, the loc/st note, entry 25 v6, the flip cells.
They never enter a build by design. The two product changes after 2809c38b that ARE waiting are 5b2667e9 (the
two panels join the printed stat form) and 38a3b93f (3254 Ojama Country's Graveyard half), plus F and the
Slifer face.

### main is the trunk now, and that is one line because the next reader will assume otherwise

Before tonight main was a FORK: db800ef5 held relay and CI work only and had stopped taking client commits,
while the client ran 3,452 commits ahead on tmp-1.4.9-test. Origin main is `eca6af89` now and holds both
lineages - the client trunk (merged at 10879142), audit-tip's two measurement commits, the server half of the
unlock revert marker, and the Burst Breath / Stern Mystic / Princess of Tsurugi fixes. No branch was deleted.

### The honest half of the same line: the unlock revert marker is half a pair

`d9338677` is the server half and only the server half. The server reads `unlockRevertedAt` and
`allCardsUnlocked`; NO client anywhere sends either, and the client half was never written. So it is inert:
it changes nothing a player can observe, and a branch list would never show it, because a missing client half
is not a missing commit. It is on origin as `relay/unlock-revert-marker` so it exists, and it stays inert
until somebody writes the other half.

### The CPU chain loop fix is applied on a SOURCE READ, not measured

`f467689c`: in `f569c30`'s state-200 scan, a CPU spell/trap already a link of the current chain is
skipped. The append refuses it anyway - `f53b960` guards `sc_z <= 10 and f551d40(sc_pl, sc_z)` at
duel_port_b.gd:196 - so the choice changed nothing and the window re-opened with the same card forever:
activation visual, refusal, same window.

Why it is safe by construction rather than by argument: the guard is the append's OWN predicate on the
same values (`f551d40`, duel_port_h.gd:137-143, answers "already in the pending or the active list" for
this player and zone), and the scan walks `range(5, 10)`, so every zone it can skip is one the append's
`sc_z <= 10` guard would have refused.

THE STATUS, which must travel with the commit and not be tidied away later: the mechanism is read from
source and is complete, and the patch has NOT been reproduced on the rig, because the rig never got a card
that could re-enter the scan. A fix applied on a source read is not a measured fix, and this line is what
says so.

And the tool lesson, earned again tonight: `git apply -p1` from inside the project directory returned 0 and
changed NOTHING, because git resolves patch paths from the repository root, so `game/duel/...` did not
exist there. The proof that it did not land was `git diff --stat` printing nothing - the same trap as
11.118, hit again four hours later by the same lane. `-p1 --directory=Yu-Gi-Oh-Power-of-Chaos-Remake-main`
from the repo root is the correct invocation, and `git diff --stat` after every apply is the only check
that matters.

### The online question was never drawn on Android, and the duplication is the reason

He reported that the launch question ("do you want to play online, yes or no") never appears. It is not a
latch and not a regression: `_show_online_launch_prompt()` exists ONLY in `scenes/launcher/launcher.gd`
(called at :193 when the desktop launcher builds), and on Android `Game.open_launcher()` picks
`scenes/launcher/launcher_android.gd` when a pack is installed. That file contains no reference to
`launch_prompt` at all, and `android_content_setup.gd` neither. What the Android launcher does instead at
startup is open the LOGIN panel (launcher_android.gd:186-187), gated on the same
`startup_prompt_dismissed` latch. So the question has never existed on his platform.

THE REASON IT WAS MISSED, which is the line worth keeping: `launcher_android.gd` `extends Node2D`, not
`launcher.gd`, so it inherits nothing. The ~90 lines of dialog cannot be shared by inheritance and must be
written for that scene. When the two launchers are compared, the question is deliberately duplicated rather
than accidentally absent - and until it is written there, any "reset the latch" change makes the LOGIN panel
appear every launch instead, which is a different feature wearing the same words.

DECIDED, not done: add the question to the Android launcher AND reset the latch per launch, with a No
holding for the session (his words: ask every time he opens the game). It needs a screenshot of the real
Android launcher showing the question before it ships, because it is the first screen every player meets.
The reset alone is NOT to be shipped: online_service.gd:124 is the right place for it (it runs after
LauncherSettings has loaded), and it is one line, but alone it opens the login panel every launch.

## 11.125 Hourly log pass, 23:15. Four things tonight, three of them NOT shipped

None of the three unshipped items below is in any build. They are recorded as measurements and held.

### 1. A player activating a SECOND Field Spell loses the card and the effect never applies (MEASURED, NOT SHIPPED)
Measured on 2809c38b with the player seat: Hamon 2589 and Necrovalley 2846 in the Field Zone, Mound
2619 in hand, activate 2619 in phase 2. After: Field Zone empty, 2619 in the GY, no effect landed. The
control is green in the same file - same board with an empty Field Zone, 2619 stays and applies. The old
card's disappearance is the harness doing the placement and the lane says so; the DESTROY that follows is
the engine's, and that is the defect. Chain link count not yet printed.
This is the player's third "a card is consumed and nothing happens" claim, on the player seat, reachable in
a real duel. It is the highest-value open item in this file.

### 2. The CPU never plays most of its own Spells, and that is a policy (MEASURED, NOT SHIPPED)
On 2809c38b the CPU sets every Trap in its hand on its first main phase and keeps every Normal, Equip,
Continuous and Field Spell. A Field Spell is csub 2; the allowlist takes Traps plus csub 5, which is
Quick-Play. So this is not a card problem. It is the baseline the whole CPU job rests on and it was never
written down as one.

### 3. The hand-spells job is at r5 and r5 MUST NOT BE BUILT (IN FLIGHT)
It fixes the Trap regression and it activates a custom Normal Spell face-up where it then never resolves -
3615 sits face-up in the Spell/Trap zone, the GY is empty, the monster's ATK is 2400 on every build.
Against 2809c38b that is strictly worse: the CPU sets its four cards AND puts two Spells face-up that do
nothing. Rejected by the rig. Do not build r5 into anything.

### 4. The Android online question: written, proven, and ON ITS OWN BRANCH (NOT IN A BUILD)
Branch `lane/android-online-question`, commit 60f74edb. The question was never drawn on Android at all -
`_show_online_launch_prompt` lives only in launcher.gd and launcher_android.gd extends Node2D and inherits
nothing - so the dialog is a deliberate duplicate there, and `online_service.gd` no longer adopts the
persisted latch at boot, which is what makes it ask on every launch while a No holds for the session.
Proven headless (the scene builds a layer-110 prompt carrying the question and both buttons; No sets the
latch, clears play_online_this_session and frees the prompt) and rendered at phone shape in Arabic and
English, reading correctly in both. It is NOT on tmp-1.4.9-test and NOT in any build.

### The version string is deliberate, and its bytes say so
The launcher footer reads `v1.4.9-ʂĦαdow-android`. That is not a font fallback and not corruption: the
bytes in the shipped `assets/build_version.txt` are `31 2e 34 2e 39 2d CA82 C4A6 CEB1 64 6f 77`, i.e.
U+0282, U+0126, U+03B1 - and `game/tools/version_scheme.py:53` writes them as explicit escapes,
`SUFFIX = "\u0282\u0126\u03b1dow-android"`. Nobody types an escape by accident, so the string is authored.
The consequence to know rather than fix: those three glyphs are missing from many UI fonts, so a device
whose font lacks them shows boxes or a section sign where the rig showed the letters. Changing it means
changing SUFFIX, which is a standing instruction not to touch - so it is the user's decision, not a bug
report, and it is recorded here instead of being quietly "fixed".

## 11.126 The Android question ships. Build 97024628, 23:32.

The question from §11.124/§11.125 is now in a published APK, on his instruction relayed at 23:22: build it and
publish it tonight rather than at the 09:30 slot.

### What was built, and the trap in the instruction
Base is main PINNED at eca6af89 (2773 Burst Breath), merged with 60f74edb from `lane/android-online-question`.
The instruction read "main plus that branch only". Bare main would have silently DROPPED the five client files
this lane shipped in 97020666 - the 3254 Graveyard half, the chain-loop fix, the printed-stat formatter and its
two callers - because main is behind the build lane on exactly those five and nothing else in `game/`. The
android branch sits on 6841ab10, so merging it carries them; the result is main + those five + the question,
and `git diff main..HEAD` over non-test `game/` is exactly seven files.

### The merge took the build lane's push trigger away
main carries aea74cf5 "the push trigger is gone, dispatch only". Merging main applied it to BOTH build
workflows on tmp-1.4.9-test, so the push built nothing and only the card-pool gates ran. The APK was cut with
`workflow_dispatch` instead (run 48879757691). Decision from Main: leave the trigger off tonight, put it on
tomorrow's list - and if main becomes the build source, main needs it back or every push builds nothing and the
release page goes stale quietly.

### The artifact
version_code 97024628 (up from 97020666), sha256 186f631db0919d5ec392405a8e5336a76d621a87132da12f61ecc2973f626673,
115,898,819 bytes, signed by 5e1946af..., published to `latest-build` as PowerOfChaos-Android.apk and
PowerOfChaos-v1.4.9.apk. `assets/build_version.txt` inside the APK is `1.4.9-` CA82 C4A6 CEB1 `dow-android`:
counter 15 untouched, so the number is main's number.

### The proof that was missing before, and how it was obtained
The earlier proof called `_show_online_launch_prompt` directly. That was never the failing path: the real boot
path is `_ready` -> `_start_deferred_boot_tasks` -> the call, and `_ready` only schedules those tasks when the
display server is NOT headless. So a headless run cannot reach the call site at all, and the direct call proved
only the dialog. This time: a display server (X11, 720x1280), the real launcher scene, and the deferred boot
reaches the call - `BOOT_PROMPT=true`, `L:Will you play online?`, `B:Yes`, `B:No`. No dismisses and frees the
prompt; a second call while dismissed does not re-open it (the control); after the per-boot latch reset the next
launch shows it again. Arabic reads correctly. In the artifact, launcher_android.gdc carries both language
strings, so the phone dialog is in the APK and not only in the tree.

### Confirming the five files inside the APK, and the limit of that method
Scripts ship as .gdc, so a fix is only greppable when it changes a string literal. Two of the five do:
replay_viewer.gdc holds "ATK/%4s" (old "ATK/%4d" absent) and reward_modals.gdc holds "ATK/%s  DEF/%s" (old
"ATK/%d  DEF/%d" absent). custom_ojama.gd, duel_port_l.gd and card_db.gd add no string - the first two are
source-confirmed at the built commit and NOT artifact-greppable, and card_db's change is comments only. Say it
that way rather than implying all five were found in the binary.

### Still unverified
No run on a phone. The Yes path opens the login panel and was not exercised end to end; only No is measured.
The dialog sits over the three edition cards. The run is Android only - the release's Windows files are still
the 20:29 ones.

## 11.127 00:15 pass. Relay quiet, and main now carries what the build carries.

Relay healthy: `/health` 200 in 0.11s, service poc-online-relay 2.3.0, storage postgres, 1992 registered,
21 online, 2 rooms, uptime 97,944s. At 23:10 it read 94,035s, and 3,909s is the 65 minutes between the two
reads, so there was no restart. Nothing to do.

Main moved: 8533a012 -> 96531d04 (the 60f74edb merge) -> 5609cb64. `60f74edb` is now an ancestor of main, so
the five client files and the Android launch question are on main and no longer only on the build lane. That
supersedes the closing caveat of 11.126: a build cut from bare main now keeps the 3254 Graveyard half, the
chain-loop fix and the printed-stat formatter instead of dropping them. The reason the caveat existed still
holds as a habit - check what main actually carries before calling it the trunk - but the gap itself is closed.

The push trigger is still off on main and on the build lane, so nothing builds from either without a dispatch.

## 11.128 01:30 pass. Four game-facing items in, and one mechanism the report did not name.

### STATUS AT BUILD 97056034, checked against the tree 1440998b rather than against a list:
- item 1, 2567 Tempest on the battle path: **NOT SHIPPED**. tempest_protects still has exactly one caller,
  custom_duel_ops.gd:3784 inside destroy_zone, and no duel_port_* file mentions tempest at all.
- item 2, 3254 Ojama Country gate: **SHIPPED in 97056034**. The ~40-id arm no longer lists 3254
  (custom_effects_spells.gd:800), so its own arm is reachable and country_can_activate is consulted.
- item 3, the unlock-revert defect: **NOT SHIPPED**. Server side in, client half still out.
- item 4, 3901: the End Phase shuffle **SHIPPED in 97056034** - on_end_phase carries the arm and ride_ep_turn is
  read and cleared at custom_effects_spells.gd:2901-2903. Patch 0011 is docs and ships in nothing.


Appended from the hourly pass at 01:28. Each item says what was measured, by whom, and what it waits on. Where I
checked a claim against the tree I say so; where the measurement is another lane's I say that instead of
inheriting it as mine. Line numbers in the reports had drifted, so each is given at the tip I read (63aedbf4 on
the build lane, the same `game/` content as main 19ceba3c) with the function named.

### 1. 2567 Tempest: the protection is never consulted on the battle path (MEASURED, NOT SHIPPED)
Read at the tip and it holds: `tempest_protects` is defined at custom_duel_ops.gd:3390 and has exactly one
caller, custom_duel_ops.gd:3781, inside `destroy_zone` (the function opens at :3754). The battle route never
reaches it - duel_port_m.gd:1327 `_m_battle_immune` asks `battle_indestructible`, whose body consults
`indest_battle_holds`, `dreadmaster_protects`, `yubel_battle_protected` and the 2513/2881 list, and never
Tempest. (The report's ":3690" is the old line; the claim is right, the number moved.)
Measured by the lane: RED on yugi and on kaiba, GREEN on both after the fix, and the attack's damage landed in
the before run, so the attack provably happened rather than being refused upstream.
Patch `hero_tempest_battle_prot`, md5 fd4359bf0641814691ef5d39dfbded02.
Blast radius answered: 2567 was the only card with this hole. The class was closed before; this was a straggler.
Joey not measurable: the harness refuses ST_NATIVE there.
WAITS ON: the next build.

### 2. 3254 Ojama Country: the effect is offered when its own condition refuses (MEASURED, NOT SHIPPED)
Read at the tip and the mechanism is the one named: `can_activate` opens at custom_effects_spells.gd:616 and
carries a multi-pattern `match` arm at :800 listing ~40 ids including 3254, whose body special-cases a handful
and then falls through to true. 3254's own arm at :1067 - `return loc == LOC_FIELD_ST and
CustomOjama.country_can_activate(duel, p, z)` - is therefore unreachable, and that is the whole defect: the gate
exists, it is just behind an arm that already answered.
Measured by the lane: the legal board reads GREEN both before and after (the control that says the fix did not
break the working case), and the empty-Graveyard control reads RED before and GREEN after.
Patch `country_3254_gate`, md5 d546cfd92825ebde0a28e154701bc0aa. Joey cannot host the cell - field entry is
lost at setup.
WAITS ON: the next build.
CENSUS, OPEN, and it is a read rather than a fix: every other id in that :800 arm also returns true
unconditionally, so any whose own arm could refuse is unguarded in exactly the same way. Nobody has walked the
list. Until someone does, "3254 is fixed" does not mean "the shape is gone".

### 3. The online state dot: it existed on the desktop launcher and not on the phone (MEASURED, NOT SHIPPED)
He is on a phone, so the surface that had the indicator was the surface he does not use. Both surfaces are now
measured with frames on the android code path, red for no and green for yes. Patches 53 and 54, plus the bundle
`online-state-dot-android-panel`. His 20:43 four-part online spec is now fully met by that reading.
Worth its own line: the phone has no availability chip at all, so outside the profile panel the dot IS the whole
indicator - which is why its absence read as "nothing there" rather than as a missing dot.
This one is the lane's measurement; I have not re-run it here.
WAITS ON: the build after this one.

### 4. 3901 Ride of the Valkyries: a stale comment, and a cell that named itself wrong (CORRECTED, DOCS ONLY)
Both clauses measured GREEN on yugi with controls by the lane. The Joey arm is unmeasurable for a harness reason
- no `set_step` on the native adapter - and it is named rather than guessed.
Verified here: the comment at custom_effects_spells.gd:322 still said the End Phase shuffle "is not implemented
(on_end_phase has no 3901 arm)" while `on_end_phase` at :2889 has that arm and shuffles the zones at :2898-2903.
A reader trusting the comment would have rewritten a working arm. One harness cell was also named RED-BEFORE
while asserting behaviour that already worked. Both corrected in patch 0011.
WAITS ON: nothing. It is a docs and naming fix and it belongs in no build.

### The rule for everything else marked as unshipped
Nothing that predates 7773a99f gets struck without the walk. The word «لسه» appears 109 times in this file and
most of them are prose, so the walk is over the structured open-items list, not a grep. It is not done.

## 11.129 02:30 pass. Five items measured tonight, three instrument rules, and one chain that is nearly complete.

### STATUS AT BUILD 97056034, checked against the tree 1440998b:
- item 1, 1521 flip negation via CardDB: **NOT SHIPPED**. 47c1e39c was reverted at 7c8405ee for the `CardDB.` gate,
  so FLIP_EFFECT_IDS is back in custom_card_effects.gd.
- item 2, 2567 Tempest: **NOT SHIPPED**, same evidence as 11.128 item 1.
- item 3, 3254 gate: **SHIPPED in 97056034**.
- item 4, 3137 battle ask (fix1, dragon_lords_ask): **NOT SHIPPED** - the identifier exists nowhere in game/duel/core.
- item 5, 2514 out of the by_battle list: **SHIPPED in 1.7.5** (corrected 13:06, 2026-12-13). It landed as
  6ad9b8fd on 11 Dec 20:18 and the tree now reads `if rid == 2513 or rid == 2881:` at custom_duel_ops.gd:3841,
  with 2514 out. Witnessed today: zz_bt_2514.json, 2 cells 4 assertions, exit 0 on main e2c7fd07 - 2514 dies to
  379 while 2513 survives the same monster.
ONE of the five shipped. The other four are still open.


Appended from the 02:29 report. All five are PENDING: they land at 10:30 and should be struck then, with the build
that carries them. Every measurement below is the lane's, taken at 63aedbf4 (the same `game/` content as main
b355c828); I have not re-run any of them here. The patch md5s are recorded so this file is sufficient on its own.

### 1. 1521 Tornado Bird, flip negation (MEASURED, NOT SHIPPED)
The hand copy `FLIP_EFFECT_IDS` replaced by `CardDB.is_flip_monster`: 22 ids in the list against 62 flip cards in
the DB, so 40 were never negated by 2757. RED-before and GREEN-after in yugi, kaiba AND joey - the only one of the
five with a Joey arm.
Patch `flip-allowlist-carddb-2026-12-12-v2-3126bc11.patch`, md5 88e1ad178c6dfdf330628861152a5a6f. WAITS ON: 10:30.

### 2. 2567 Tempest, battle protection (MEASURED, NOT SHIPPED)
`tempest_protects` was consulted only inside `destroy_zone`, never on the battle path.
Patch `hero_tempest_battle_prot.patch`, md5 fd4359bf0641814691ef5d39dfbded02. WAITS ON: 10:30.

### 3. 3254 Ojama Country, offered when its own condition refused (MEASURED, NOT SHIPPED)
It sits in a ~40-id arm ending `return true`, so its own gate was dead code.
Patch `country_3254_gate.patch`, md5 d546cfd92825ebde0a28e154701bc0aa. WAITS ON: 10:30.

- 3137 Return of the Dragon Lords, the battle clause - SHIPPED in 1.7.6 (code 97162971). The battle arm reads
  3/3 green and is an ancestor of the release commit; the optional clause on the NATIVE route followed in d9476f04.
- 2514 Phantom of Fury out of the by_battle list - SHIPPED in 1.7.5 (code 97156733), as 6ad9b8fd. See 11.154.

### The dd chain, and the one piece not on main
`dd-F-after-destroy-asks-tip-f7cce61c.patch` is the only piece of that chain missing from main. dd-A is 6ad9b8fd,
dd-B d88156b1 and dd-C 3e240f98, and all three are landed - applying them again fails.

### Three rules, and they are worth more than the five items
**A. The destroy half of a route is not the whole route.** A census called 3295 Neos Fusion unasked on the port_m
battle route because `replace_destruction` is called from `duel_port_f`. But `f539ac0` IS port_m's damage-calc pass
(duel_port_m.gd:1536, :1602, :1656, :1830) and it clears the destroy bit for `replace_destruction`; the cell
measured GREEN. Before calling a route blind, find which function actually runs on it.
**B. A probe that returns 0 is evidence only once the same call returns non-zero somewhere it should.** Three
claims were withdrawn tonight for want of that control: a menu mask of 0 from the wrong slot convention, a zero
read as "the card left the field" when the assertion was on the wrong player, and a mask 0 that was a legal board.
**C. A fixture's pre-act idle can make a card legal.** Wave-Motion Cannon accrued counters during 4,000 idle frames
before the click, so its "false condition" board was not false.

## 11.130 05:30 pass. The counterexample was not one. PF-STATIC-WITNESS changes no verdict, and ad313b32's message is corrected here rather than rewritten.

Written 05:30, after the instrument lane measured the question properly. Nothing in the code changes in this commit;
this is a correction to the record, and it is the opposite of what was reported at 05:24.

### What was claimed at 05:24, and why it was wrong
`ad313b32` (the anki cell fix) carries a sentence calling `hero11_3248_anki_direct` the counterexample to
PF-STATIC-WITNESS's "CHANGES NO VERDICT". **That sentence is wrong and it stays in the pushed history**, because
rewriting a pushed commit is worse than a wrong sentence with a correction on top of it. The claim itself was right.

The lane's three-tree table, same cells, same run shape:

| tree | the four cells | warnings | judged_passed |
|---|---|---|---|
| `63aedbf4` (before patch 6, before the pre-flight, before any credit change) | RED | the same four ANSWERS CREDIT WITH NO WINDOW | 0 |
| `0776bf5f` | RED | the same four | 0 |
| `b271d929` (after `39cce9a7`) | RED | the same four | 0 |

Green-before-red-after between `0776bf5f` and `b271d929` is **ZERO**. The red predates the credit change and predates
the pre-flight. A cell that was already red on every tree back to `63aedbf4` cannot be evidence against a commit
landed at `39cce9a7`.

### The reading that agrees, checked here rather than taken on trust
`39cce9a7` adds 39 lines and nothing else, all inside `_pf_file` (`duel_harness.gd:1829`). `_pf_file` is called from
exactly two places, both in `_preflight_fixtures` (`:2393`, `:2401`), and `_preflight_fixtures` is called only when
`--preflight=<dir>` is passed (`:2742`). A `--scenarios` run never enters that function, so it cannot print
PF-STATIC-WITNESS and cannot move a verdict. That is the same conclusion the diff gives, reached independently of the
lane's table, and the two agree.

### What stands from `ad313b32`
The cell fix is right and it stays. `hero11_3248_anki_direct` was **vacuous** rather than wrongly charged: the two
`bp_ans: 0` beside `dlg_ans: 1` were credits that landed against `windows=0`, and removing them left the cell green
with `decl_unused=0`. What was wrong was only the cause assigned to it - the cell's red was not caused by the credit
change and not by PF-STATIC-WITNESS.

### The rule this adds
**A counterexample needs a before.** Before a landed commit is named as the cause of a red, the same cells have to be
run on the tree that predates it, and on the tree before that commit's own preconditions. A red that is already there
at the oldest tree measured is a pre-existing red, whatever it looks like beside the new warning. Tonight the red was
real, the cause was assumed from proximity, and the proximity was an artefact of which trees happened to be at hand.

## 11.131 05:35 pass. A wrong hash in a pushed message, the unlock limit retired, and which direction a patch check can run in.

Three corrections to the record. No code, no harness, no cell, no fixture. All three are the same family: a value that
looked authoritative because it was short and precise, and was wrong.

### 1. The md5 in `29dc149e`'s message is wrong, and here is which of the two numbers to distrust
The message on the 3797 cell commit reads `hero11_3797_no_battle_damage.json ea96715a -> 9224491d`. The base
`ea96715a` is right. The second number is **not an md5**: `9224491d` is the prefix on the patch's own
`index 8ac46e00..9224491d` line, which is a git blob SHA. The file's actual md5 after the patch is
**`2881cf80e444d4cc3d76148c302a0be5`**. The value was read off the wrong line - the `index` line was treated as if it
carried the md5 the patch was quoted with - so the error is a transcription, not a measurement: the patch applied
cleanly, the base md5 matched before it went on, and the file that landed is the file that was measured. Anyone
reconstructing the hash from this note should take `2881cf80…` and treat `9224491d` as a blob id.
`29dc149e` is pushed and is not rewritten; this note is the correction.

### 2. The unlock-revert limit in `25bd5fdb`'s message is retired
That message says the ceiling arming "is proven by the relay test on main (0d572cc7), not by this run", and records
that the client run pushed an empty collection so `collectionCeiling` came out `{}`. True when written, and now
understated. The player-path lane later ran the non-empty case on one local relay: an ordinary sync seeded
`{1001:1,1002:2,1003:1}`, then the revert push carrying collection `{1001:1}` with `replace`, `reverted`, the flag and
the stamp - 200, and the store afterwards read `allCardsUnlocked False`, `unlockRevertedAt 1797046333058` (**the
server's own ms stamp**, not the body's value), `collectionCeiling {"1002":0,"1003":0}` and collection `{"1001":1}`.
Then pushing 1002 back up - **409 `collection_ceiling_exceeded`**. Then raising a NON-reverted id on the same account -
**200**, which is the control that makes the 409 mean something.
So the whole path - client body, flag clearing, ceiling written from the ids the revert took away, ceiling refusing a
re-raise - is proven end to end on a local relay.
**And the ordering fact, which is the one that saves a wasted run:** the ceiling is computed from what the revert TOOK
AWAY, not from what the reverted body contains. That is why the first run, which pushed an empty collection against an
empty account, got `{}` and no refusal - there was nothing taken away, so there was nothing to refuse. A run that
seeds a collection first is the only one that can see the ceiling at all.

### 3. A patch check has a direction
"Reverse-apply check clean" was passed along as a clean bill for the 3797 patch. On the tree the patch was cut FROM,
the check that holds is the **forward** one; reverse applies only to the tree that already carries the patch. Both
were true of the same patch, and the wording hid which one had been run. Quote the direction with the result.

## 11.132 05:35 pass. Two player-visible landings and one live defect, all three unshipped.

### STATUS AT BUILD 97056034, checked against the tree 1440998b:
- item 1, 3188 Rampart Blaster: **SHIPPED in 97056034**. The gate asks can_attack_defense and the halving is in
  battle_damage_final. Measured on the shipped tip: 3188 offered, 3188 with an opponent monster refused, 3146 refused.
- item 2, the seven passive cards: **SHIPPED in 97056034**. PASSIVE_FACEUP_IDS carries all seven.
- item 3, the unlock-revert defect: **NOT SHIPPED**, client half outstanding.


Appended from the 05:31 report. Everything here is after 7773a99f, so none of it is in 97024628 and none of it is
in the user's hands. Where I read the code myself I say so; where the numbers are the lane's I say that.

### 1. 3188 Rampart Blaster: it can attack from face-up Defence Position (LANDED 37b85df4, NOT IN A BUILD)
Read the hunks. `duel_port_e.gd` `f571810`'s position gate now also asks
`CustomCardEffects.can_attack_defense(self, p, z, id)`, and 3188's halving is added in
`custom_duel_ops.gd` `battle_damage_final` beside 3248's, keyed on the direct route so the card's own ATK on the
field is never touched.
ONE CORRECTION TO THE COMMIT'S OWN WORDS, because the next reader will look for it: the message says the gate
"stops naming a card", but 0x31c (796) is still named in the gate, deliberately - it is the no-regression
control. What changed is that a card can now declare the permission; the hardcoded id did not leave.
The lane's cells: gate 4 of 4 green (3188 offered, 3146 control still refused, 3188 with an opponent monster
refused, 796 still offered), battle green with p1.lp 7000, stat green with 6 assertions and ATK 2000 after the
battle. No refusals in the gate file.
THE COMPILE QUESTION IS ANSWERED, and not by a boot. The commit says the landing sandbox had no Godot and nothing
ran in the real client, and a boot cannot settle it because `duel_port_e` loads when a duel starts. So I started a
real duel headless on main's tip (306fd8bf) and read the engine's own gate, three cells, rc=0, zero parse errors:
  3188 face-up Defence Position, empty opponent field -> f571810 = 1, the offer is made
  3146 face-up Defence Position, no such clause      -> f571810 = 0, the gate refuses
  3188 face-up Defence Position with an opponent monster -> f571810 = 0, the condition withholds the permission
The middle one is the control that matters: a gate that answered yes to everything would pass the first and fail
that one. The file compiles and the rule is wired at the tip.
THE INSTRUMENT TRAP, worth the lines it costs: `can_attack_probe` reads `CustomCardEffects.can_attack` unless the act
carries `"engine": true`, and that hook never reads position, so it answers true for every card in Defence Position.
My first run without the flag showed 3146 "true" and read exactly like a hole in the new gate. The committed cell
`probe_clause_3188_red.json` has no `engine` key, so anyone who runs it on this tip gets that same false red - the
cell is stale, not the gate. Instrument note for the next reader:
`--check-only --script <file>` is NOT a substitute here, it reports `Identifier not found: Assets` and `Paths`
because autoloads are not loaded in that mode, and that reads like a real break if you believe it.

### 2. Seven passive face-up cards stop being offered an Activate that does nothing (LANDED f3cb8b3e, NOT IN A BUILD)
2597, 2604, 2788, 2838, 2845, 2948, 3292. Read the hunk, and the fix is not where the defect is: those ids are
still inside the ~40-id arm of `CustomEffectsSpells.can_activate` that ends `return true`
(custom_effects_spells.gd:800, fallthrough :828), untouched. The change adds them to `PASSIVE_FACEUP_IDS` in
`custom_card_effects.gd`, which is consulted before the arm is reached, and names the hook that does the work for
each one in a comment - a continuous rule for 2597 and 3292, the attack-target rule for 2604, `on_end_phase`
maintenance for 2788, `on_standby_tick` for 2838, 2845 and 2948.
That is the census 11.128 item 2 opened, now half-answered: 30 ids reach that `return true` with no arm of their
own, 20 were already on the list and these seven are new, so the remainder is still to be read card by card.
The lane's measurement: 17 passed, 0 rejected, and the offer mask reads 0x0 on all ten offer cells.

### 3. A reverted unlock keeps a player out of competitive play forever (FIXED ON MAIN 25bd5fdb, NOT IN A BUILD)
The defect is live and the user is being told about it in the morning. A player whose all-cards unlock was
reverted stays flagged unlocked on the server, and the server refuses anyone flagged `allCardsUnlocked` from a
competitive pool - relay-server/server.js:2282 for an invite target, :2345 for a host, :2462 for a guest.
Read and confirmed: the revert marker itself is stored (db.js `setCollectionCeiling` writes `unlock_reverted_at`,
`syncPlayerData` keeps it monotonic at :236), and nothing on the server clears `allCardsUnlocked` from it - that
flag is written straight from the client's body. So the client has to send false after a revert, and that client half landed on main as 25bd5fdb at 05:31, after
this section's source report was written.
Cross-reference, so nobody reads the two notes as contradicting: 11.131 item 2 above proves that whole path end to
end on a local relay - the revert push, the flag clearing, the ceiling written from the ids taken away, and the 409
when a reverted id is raised again. So the mechanism is not in doubt and the clearing does work. What main did not carry when
this was first written was the client that does it; main carries it now, as 25bd5fdb. The build the user holds does
not, so on that build a reverted player is still flagged and is refused.
Population: only players who redeemed an unlock-all gift code. The server side is in and tested on main (relay
test `unlock_revert_marker`, suite 47 of 47).

### 4. Twelve continuous traps no longer answer the incoming-effect-damage window (LANDED 806f82f3, NOT IN A BUILD)

A CPU face-down trap - Life Absorbing Machine, Coffin Seller, Rivalry of Warlords and the other nine - no longer
activates and bins itself for no reason when damage is dealt. The gate was `return true`, so the effect-damage
window resolved these twelve from face-down with nobody asked, and a yes activated them; on the CPU seat nothing
asked at all. It has never been in an APK he holds.

VERIFIED ON MAIN rather than taken from the lane: 806f82f3 is an ancestor of main, the case label in
`custom_effects_traps.gd` carries all twelve ids (2707, 2734, 2745, 2750, 2769, 2828, 2860, 2867, 2927, 2979,
3037, 3103) followed by `return str(ctx.get("event", "free")) != "effect_damage_incoming"`, and
`twelve_traps_damage_window.json` is on main with 16 cells.

WHAT IT IS NOT: not one of the twelve is proven to answer this window where its printed text says it should - the
fix says they do not answer it at all, and every other activation path is unchanged. "The window no longer takes a
false yes" is the claim; "the card is fixed" is not.

### Not appended, and the rule is the file's own
31530be2 (a harness step-key guard), b271d929 and 749b1679 (README and NOTES), ad313b32 (a test fixture) and
0d572cc7 (a relay test) are harness, docs or tests. They change nothing the APK is built from and will never be
in one. A docs commit is not an unshipped fix, and listing them here would make the game look behind when it is
not.

## 11.133 05:38 pass. Two numbers that had drifted, and the shape of the pre-flight patch now on main.

Three small records. No code, no cell, no fixture; the two README landings they refer to are their own commits.

### 1. The harness line count on main was 19,273, not 19,245
The 05:33 order said main's harness was 19,245 (after `31530be2`'s per-op step-key guard, +64 from 19,181) and that the
pre-flight patch's base was three figures stale. It was one patch staler than that: `37b85df4`, the defpos gate, added
28 more lines, so main sat at **19,273 / md5 `b80072d9`** when the patch arrived. After it, 19,335 / md5
`e16392d71f66b64d15324fe11fdf8ccd`. Neither the patch's stated post-image `8f99d403` nor a 19,243 result was ever
going to appear, and neither was reported as a match.

### 2. `704eac5d` is a pure insertion, so a conflict on it would be a conflict on context
The pre-flight patch adds 62 lines and removes none. The two hunks place three helpers and a `const` immediately before
`func _pf_file`, at class scope, and the pre-flight block directly after `_pf_files_seen += 1` inside `_pf_file`. It
touches no existing line. So when a rebase or a three-way reports a conflict on this patch, the conflict is on the
CONTEXT around the insertion and not on the insertion: **take main's context and keep the insertion.** On this landing
it never came to that - `git apply` matched the context and shifted the offset, so it applied plain, which is worth
knowing before reaching for `-3` on the next one.
Checked after applying, because a blind offset can put a class-level `const` inside a function body: the `const` and the
two helpers sit between functions, and the pre-flight block sits inside `_pf_file` under the counter. The only two
`.def.` strings in the added lines are inside the comment that says not to count them.

### 3. An unmeasured row is worse than no row
The `msg=229/type=3` window row now carries what was measured - a step key on an attack step does NOT reach it - and
marks `ai_battle`/`prot` as a hypothesis other lanes are testing. The row it replaced read as a measurement and was not
one, and the next lane plans around a row like that. Same rule as 11.130: a claim needs a before, and a row needs a run.

## 11.134 05:40 pass. Two of the 10:30 list land, four are LOST, and one note is held for a better recommendation.

### LOST AND TO BE RE-AUTHORED - not pending, and do not go looking for the files
Four patches from the 03:55 list existed only in expired lanes' private filesystems. Every lane that could have held
them has answered, and two hold nothing. They are struck here as lost rather than listed as waiting, because a ledger
that lists them as pending sends the next reader hunting for files that do not exist.
- `fix1-3137-battle-ask.patch`, md5 `1edfce4b4b295690322c4cf805e5d198`. Tree evidence at `2c550ce9`: no
  `dragon_lords_ask` anywhere in `game/`; main carries only the destroy-side `dragon_lords_pick`
  (custom_duel_ops.gd:3706) and `dragon_lords_replace` (:3716), and the spell-side `_dragon_lords_target`
  (custom_effects_spells.gd:184, read at :769).
- `fix2-2514-out-of-by-battle.patch`, md5 `a7781a726bd5376a9389a8e5d351e5c4`. Tree evidence: custom_duel_ops.gd:3780
  still reads `if by_battle and raw_id(duel, idx) in [2513, 2514]: return false` - 2514 is still in the by-battle arm
  and correctly absent from `battle_indestructible`.
- `hero_tempest_battle_prot.patch`, md5 `fd4359bf0641814691ef5d39dfbded02`. Tree evidence: `tempest_protects` is
  defined at custom_duel_ops.gd:3390 and called only at :3781, inside `destroy_zone` (which starts :3754); nothing on
  the battle path.
- `country_3254_gate.patch`, md5 `d546cfd92825ebde0a28e154701bc0aa`. Tree evidence: 3254 is still inside the ~40-id
  arm at custom_effects_spells.gd:800 whose tail is `return true`; the per-id conditions inside that arm cover 2610,
  2679, 2680, 2804, 2810, 2929, 2934 and 3009, and nothing for 3254.
Each was measured in the lane that cut it, with a fixture that went with that lane. Re-authoring them from this prose
at the end of a night is how a reconstruction drifts from the thing it replaces, so they are rebuilt in daylight
against these line references and MEASURED before landing - not applied from a description.

### Landed from that list
`dd-F-after-destroy-asks-tip-f7cce61c.patch`, md5 `6d038a5269c17854a8557dbca845db48`, cut at `9cc2cce8`, applied
clean on main at an offset - commit `1b29af44`. `process_pending_gy_banish` now runs at the top of
`sweep_empty_zone_state` as well as inside `destroy_zone`: the engine lands a destroyed card in the GY after the port
returns, so the sweep is the only reliable drain on the effect route. custom_duel_ops.gd md5 `5074c08b` -> `08111c8f`,
duel_port_e.gd `1b198ca3` -> `8fefec45`.
`flip-allowlist-carddb-2026-12-12-v2-3126bc11.patch`, md5 `88e1ad178c6dfdf330628861152a5a6f`, landed with `git am` as
its own two commits - `47c1e39c` (the code change) and `2c550ce9` (the Joey fixture correction) - because they are two
commits by authorship and squashing them would hide which half was a test fix. `custom_card_effects.gd:799` now reads
`CardDB.is_flip_monster(CardDB.by_id(cid))` instead of membership in the hand list. **The hand list itself is left
behind: `CustomDuelOps.FLIP_EFFECT_IDS` at custom_duel_ops.gd:225 is now referenced only by a comment. Dead, not
harmful, and worth deleting in daylight with the same commit that touches that file next.**

### Held: `readme-per-op-guard-reach.patch`, md5 `8af46e51b8b5e4a518461797918400a4`
Not landed. Its three reach facts and its reachability proof are right and wanted; its closing RECOMMENDATION is
superseded, and the recommendation is the part a reader acts on. It says extend `STEP_OP_KEYS` AND make the silence
loud. The corpus lane has since measured the scale: 473 fixtures carry steps, 59 distinct op names, and 32 of those
ops - 6,764 step declarations across 611 files, `set`, `next_turn`, `expect_fd`, `p_attack`, `st_menu` and
`direct_attack` among them - are outside the table. Extending the table alone changes no verdict, because the 36
declarations measured sit in `st_native` cells and `st_native` never reaches the call site; and letting an unknown op
refuse today would refuse 611 files at once, most of them ordinary steps. The replacement order is: move the check to
the step dispatch every act kind passes through with the unknown-op line print-only, then populate the table for the 32
missing ops from what their handlers actually read, then and only then let an unknown op refuse.

## 11.135 2026-12-12 05:45: the per-op step-key guard checks almost nothing, and extending its table is not the fix

Measured on `749b1679` (harness `b80072d9`, 19,273 lines) and against `31530be2`.

**1. The reach, with the scale attached.** `_check_step_op_keys` is called from exactly one place,
`duel_harness.gd:9680`, inside the `p16_steps` branch of the act dispatcher, so a step in any other act kind never
sees it whatever it declares. And the table it checks against, `STEP_OP_KEYS`, is frozen at `fba7ac15`'s 33 ops
while the corpus uses 59: of the 473 fixtures that carry steps, 32 op names are outside the table, which is **6,764
step declarations across 611 files** (`next_turn` 1,398, `set` 1,061, `expect_fd` 907, `p_attack` 93, `st_menu` 60,
`direct_attack` 12, and 25 more). The guard therefore checks almost nothing today, and a silent guard means the
step was never looked at, not that the key is read.

**2. Extending the table alone buys nothing.** The 40 `bp_ans` declarations that started this (10 fixtures: 33 on
`p_attack`, 3 on `direct_attack`, 4 on `attack`) sit in `st_native` cells, and `st_native` never reaches the call
site, so rows added for `p_attack` and `direct_attack` would print nothing and change no verdict for them. The one
row that does exist, `attack`, lists `bp_ans` while the run says the op never consumes it (`windows=0`, the credit
landing on `msg=229/type=3`). The table answers "does this op name the key", never "was the key read".

**3. Refusing on an unknown op today is not the answer either.** 611 of the corpus's files carry a step whose op is
not in the table, and most of those steps are ordinary ones (`set` 1,061, `next_turn` 1,398, `expect_fd` 907).
Turning "op not in the table" into a refusal at the current reach would refuse those 611 files in one run, and it
would refuse them for a table gap rather than for anything a fixture did.

**4. The order, not options.** (1) Move `_check_step_op_keys` to the step dispatch that every act kind passes
through, leaving the unknown-op line print-only. (2) Populate the table for the 32 missing ops from what their
handlers actually read, which is measurement and not a guess. (3) Only then let an unknown op refuse.
Step (1) is the only one of the three that changes anything today: it is one pre-flight away from naming the true
unchecked population, and it costs one line of movement. Steps (2) and (3) are worthless before it, and (3) is
unsafe after it without (2).

## 11.136 05:40 pass. The seventh phantom, written as a rule.

RULE: a position-related harness cell must carry `"engine": true`.
`can_attack_probe` answers from `CustomCardEffects.can_attack` unless the act carries `"engine": true`, and that
hook never reads position - so without the key EVERY monster in face-up Defence Position reads can_attack = true.

Measured on 31530be2 with this harness, using the cell exactly as it stood:
  scenario 1, 3188, expects true  -> ok       A FALSE GREEN: the gate did not allow that attack at all.
  scenario 2, 3146, expects false -> FAILED   A FALSE RED: the gate was right.
One missing key made the cell certify the bug and blame the gate in the same run. That is the shape of every
phantom in this file: a value that moves for a reason that is not the claim being made.

The cell is fixed in a1219e78 (def_pos and engine on all three scenarios, plus the opponent-monster case the
card's own condition needs). Red-before on 31530be2 + this harness: 3188 -> f571810 = 0. Green-after on 306fd8bf:
3188 -> 1. Both controls refuse on both trees, which is what makes the pair mean something.

Two more instruments that lie for the same reason, recorded together so nobody spends a run on them again:
- `--check-only --script <file>` reports `Identifier not found: Assets` and `Paths` because autoloads are not
  loaded. That is the mode, not the file.
- A headless boot does not load `duel_port_*`; those load when a duel starts. A clean boot is not a compile check,
  and the duel rig that does prove it is the one in this pass.

## 11.137 05:47 pass. A branch deleted and restored, the route that recovered it, and two numbers that looked wrong and were not.

### 1. dd-F's call is above the key collection, not merely "at the top"
`1b29af44`'s body says the call is "at the top of `sweep_empty_zone_state`". Precisely: `process_pending_gy_banish(duel)`
is the FIRST statement in that function, above the key-collection loop and therefore above every `clear_zone_state` it
reaches. That is the whole point of the patch - the drain has to run before the zone's state is cleared, not after -
and the body described the position loosely. This corrects it.

### 2. Two branches were deleted against his rule, and both are back
At 05:45 the ship lane deleted `cell/3188-gate-probe` (tip `476c4142`) and `cell/3188-gate-probe-v2` (tip `69458ca9`),
reading an instruction to tidy a superseded cut as licence to remove it. The user's rule for this job, in his words, is
nothing gets lost, nothing gets deleted, no branch gets removed. Deletion is also the one action here that a later
reader cannot see was taken: a missing branch looks exactly like a branch that never existed.
Restored at 05:46. My own object store did NOT have either commit - those refs had never been fetched here, which is
why the patch route was used for v2 instead of `am` on the branch - so both of the obvious recovery routes were
unavailable. **GitHub still serves a commit by SHA after its ref is deleted**, so `git fetch <url> <sha>` brought both
objects back; the refs were recreated at exactly those SHAs and pushed, and origin was read back twice:
`cell/3188-gate-probe` = `476c4142afb264f0b1fe8a5797c3e83ce3cbd9d2`,
`cell/3188-gate-probe-v2` = `69458ca934aff080cb5e48e3f0fabf200fc0d8dc`, unchanged, with main untouched at `3e7efbac`.
Content checked so this is a restoration and not a rebuild: `476c4142` is the 11.135 NOTES commit, and `69458ca9`'s
parent is `f6d56ae8` "cell: the 3188 gate probe measures the GATE, not the hook".
**The route is the lesson: a deleted ref is not a deleted commit.** Try the local object store first and expect nothing
if the ref was never fetched, then fetch by SHA. Never rebuild a branch from a patch - a rebuilt branch is not the
branch, and a fake restoration is worse than an honest absence.
**The rule the episode produced, in the ship lane's own words:** his words beat anything said in passing, and when what
is said in passing would REMOVE something, that is when to stop and ask rather than tidy. A superseded branch costs
nothing; a deleted one cannot be shown to have existed.
And the divergence, so nobody chases it: `cell/3188-gate-probe-v2`'s tip `69458ca9` is NOT an ancestor of main even
though the tree matches, because the patch route plus an unpushed amend was used (`a1219e78`, `d776184e`). An "is this
branch merged" check will say no, and that is a fact about the record rather than a problem to fix.

### 3. Eight markers, and a trailer that says weak=2
The corpus lane re-ran the four weak_claim files on `3e7efbac`: **PRE-FLIGHT WEAK CLAIMS 8 cell(s)**, all four files
carrying the marker on both scenarios and none inside an `act` dict. That confirms the placement fix from the other
side: the harness reads the marker from the SCENARIO (`sc.has("weak_claim")` at duel_harness.gd:1421 for the pre-flight
count and :2914 for the run-time bucket) and never from `act`, so the two `ss_2505_steps2` markers as the patch cut
them would have been inert - eight cells labelled on paper, six the harness could see.
`weak=2` in the trailer is not a defect and does not touch the patch: `weak=` counts cells BUCKETED weak, so only
greens land there. The two `nohandler_dispatch` cells are green and bucket WEAK; the four net cells produce no CELL
line at all; the two `ss_2505_steps2` cells are not judgeable in a Core sweep. Eight markers, two bucketed, and the gap
is the counting rule rather than a marker that failed to apply.

## 11.138 08:35 pass. THE STRIKE PASS AGAINST 97056034, and four of the five items it was meant to close did not close.

Build 97056034 (sha256 a5bd34fe974d304c4c00234aa32667699e8fdd8be66c08b79335e394d214f72c, 115,898,819 bytes) was cut
from 1440998b = main@7c8405ee merged into the build lane. Every line below was checked against THAT tree, not against
a list of what was supposed to be in it.

SHIPPED IN 97056034
- 3188 Rampart Blaster's Defence Position attack through can_attack_defense, halving in battle_damage_final.
- The seven passive face-up cards (2597, 2604, 2788, 2838, 2845, 2948, 3292) that stopped offering a dead Activate.
- 3254 Ojama Country's own gate: the ~40-id arm no longer swallows it.
- 3901's End Phase shuffle: on_end_phase has the arm and ride_ep_turn is read and cleared there.
- dd-F: sweep_empty_zone_state drains process_pending_gy_banish at :1106.
- 2773 Burst Breath's Pyro gate, and the Android launch question asked on every boot.
- Everything else in the overnight trunk that is game code.

NOT IN IT, and each was named as "inside it" before I opened the tree
- 2567 Tempest's battle protection: one caller, inside destroy_zone, and no duel_port_* mentions tempest.
- 1521's flip negation: 47c1e39c reverted at 7c8405ee, so the hand list is back. Correctly absent - this is the one
  that cost the build an hour.
- 3137's battle ask (fix1): dragon_lords_ask appears nowhere in game/duel/core.
- 2514 out of the by_battle list: destroy_zone still reads raw_id(duel, idx) in [2513, 2514].
- The unlock-revert client half: server side only.
- Patch 0011: docs, ships in nothing.

NOT A BUILD ITEM, not struck: sun_god_3407_clauses, guardian_2588_clauses and god_slime_2554_clauses landed at 08:14,
after the cut. Test cells; no APK is built from them.

LEFT OPEN ON PURPOSE: the version-string entry. The artifact stamps v1.4.9-ʂĦαdow-android, the
launcher stamps 1.4.3, his build says 1.3.5, another tree says 1.3.7. That number is his to pick and this log does
not get to resolve it.

The lesson is 11.128's lesson again: a build closes what the artifact carries, and the only way to know that is to open
the artifact's tree and look. Four of the five items this build was announced to close are still open, and striking
them on the announcement would have told the next lane the work was done.

## 11.139 08:47 pass, re-cut 08:52. Two rules that each cost a lane a red, and the two items that landed after the build.

Both rules are about the gap between what a tool looks like it does and what it does. They belong where the next lane
reads before it is told to "add a mutant" or to apply a patch. (This is the re-cut against 61191ed0, where 11.138 now
sits at EOF; the content is unchanged except where marked.)

### RULE 1: "add a mutant" is two different things in this harness, and only one of them can be declared
The `mutant` key writes emulated MEMORY - addr, width, value. It cannot remove a line of GDScript, so a fixture asked
to "mutate the fix away" cannot do it with that key, and a lane sent to do it will hunt for a key that cannot express
what it was asked for.
- A MEMORY mutant is DECLARED in the fixture.
- A CODE mutant can only be WITNESSED, by an `expect_fail` sibling that asserts the outcome the fix removes.
`dragon_lords_3137_battle.json` carries that witness as its third scenario (landed as a4ed43a2): same board, same
attack, expects `p1.field.0 == 0` and `p1.grave.has:3137`, `expect_fail` true. With the fix it reads green as a
control; with the queue push removed it goes CONTROL BROKEN on its own. That is what a code mutant looks like here, and
it is the only shape that can prove a code fix is load-bearing.

### RULE 2: a patch's header path is not always the same shape, and it bites at apply time, not at review time
Two patches against the same repository needed two different strips on the same night:
- `rtdl3137_battle` is game-dir relative and needs `-p1` from `game/`.
- `dd-G-tempest-live-reader` carries a worktree directory name (`a/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/...`) and
  needs `-p1` from the repository root.
A green apply is not proof the right file was touched - it is proof that SOME file was. So the strip and the directory
go in the commit message beside the md5s, and a reviewer reading the message can see which file was meant.

### Two landings AFTER build 97056034, and they change nothing about what he was told this morning
- `7f4023a5`: 3137 Return of the Dragon Lords answers on the battle route through `CustomDuelOps.after_destroy_asks`,
  and it RETIRES `rtdl3137_replace.json`, the cell that had been asserting the old behaviour. THE DEFERRED GUARD IT
  ADDS IS INERT TODAY and that matters: it exists so that IF a battle ever reaches destroy_zone the ask does not run
  twice, and no route does that today - the tree's own note at custom_duel_ops.gd:3640-3643 says f54cf50 issues 0x7a
  and f4054b0 moves the card, so the battle route never arrives there. Proving the guard would take a unit-shaped
  harness change, not a duel.
- `188a4e1e`: 2567 Tempest's protection is read on the battle route, from the flag its own effect stamps.
  `tempest_protects` now has a caller at custom_duel_ops.gd:3669 beside the destroy_zone one at :3802.
Neither is in 97056034, so 11.138's STATUS blocks stay true of the artifact - which is the point of checking against a
tree rather than against the day's list. These two are the next build's material, and this line exists so the log says
"next build" instead of leaving a reader to infer they shipped.

### AND A THIRD ITEM THAT WAS ALREADY COVERED, so check the list against main before re-authoring from it
`hero_bdf_record`, the harness patch the HERO lane was about to re-author, has been on main since d726cbef
(2026-12-11 16:33). Verified at the tip rather than taken on report: `CustomDuelOps.register_core_battle_destruction`
is called at duel_harness.gd:9482 immediately above `eng.f54cf50` at :9484, the record is fetched at :9491 and handed
to `CustomCardEffects.on_destroyed` at :9493 BEFORE the drain, which is the engine's own order. So the harness hole was
closed before tonight, and the lane was re-authoring something it had already landed.
That is the third item on the re-author list to turn out covered, after 3137 and 2567. The rule: read main first, and
if the work is there, the report is "already landed at <sha>" rather than a new patch.

## 11.140 08:51. WHAT BUILD 97056034 WAS BUILT FROM, and the commit is on origin.

Asked whether 1440998b exists on origin, because a build nobody can rebuild is attested only by itself. Three answers,
each read from the release and from origin rather than from memory:

1. THE WORKFLOW CHECKED OUT 1440998b7e99d84fa164f44769d45c8c498e75c1. Its own checkout step says so:
   `fetch --depth=1 origin +1440998b... -> refs/remotes/origin/tmp-1.4.9-test`, and the run's head_sha is that commit
   on branch tmp-1.4.9-test, event workflow_dispatch. The artifact is named for it:
   `PowerOfChaos-v1.4.9.apk-1440998b`.
2. IT IS REACHABLE ON ORIGIN. `refs/heads/tmp-1.4.9-test` on origin is 1440998b, and a by-SHA fetch of that commit from
   origin succeeds - GitHub serves it because a branch still points at it. The tree that produced the APK is one
   `git fetch origin tmp-1.4.9-test` away for any lane.
3. SO THERE IS NOTHING TO RECONCILE. 1440998b = main@7c8405ee merged into the build lane; main has moved five commits
   since (3137's battle route, 2567's battle read, a witness cell, and two notes passes) and the build branch still
   points at the merge. The gap between the artifact and main is those five commits, not a missing tree.

WHY THE QUESTION AROSE, which is the part worth keeping: a lane that fetches only main does not have the build branch
and cannot see 1440998b, which reads exactly like a commit that was never pushed. Same shape as 11.126's stale-fetch
lesson - verify a ref with `git ls-remote --heads origin <branch>`, never with what one clone happens to hold.
AND THE PRACTICAL CONSEQUENCE, the real reason nothing on origin may be deleted: fetching a commit by SHA works only
while a ref still reaches it. The branch ref IS the provenance. Delete the branch and the APK's source becomes
unrecoverable, even though the object existed a minute earlier.

## 11.141 08:56. 3225 Chaos Neos compiles, its cell is green, and the next build's list is now nine commits.

THE COMPILE QUESTION, which is the only one that mattered: a real headless duel on 08855e87 - rc=0, ZERO parse errors,
duel_port_e loaded and the attack gate reached (3188 offered, 3188 with an opponent monster refused, 3146 refused, 3 of
3). So the seven-line GDScript branch parses and the tree main is on is buildable. The landing lane had said plainly
that it could not compile it because it has no Godot; that gap is now closed by a run, not by a promise.

THE CELL, _cen_3225set_b.json, run on that same tip: GREEN, rc=0, no parse errors, five expectations holding across
three arms - 3225 leaves for the Extra Deck and is not on the field, BOTH sides' monsters go face down, and the face-up
Field Spell in zone 10 is untouched. The last arm is the one that would catch a fix that Sets the whole row.

THE FUNCTION, read top to bottom rather than diffed: _cf_end_phase_return (custom_effects_monsters_2.gd:330) returns
early on the Neo Space waiver, then shuffles the card itself with spin_zone and returns if that fails, and only then
runs the per-card riders - 3264 destroys the opponent's row, 3268 banishes every card on the field face down, 3211
bounces, 3221 spins into the Deck, and 3225 is the new elif that Sets face-up monsters in zones 0-4 on both sides. The
change is purely additive: numstat on that file is 7 insertions, 0 deletions, so nothing else in it moved.

NOT IN BUILD 97056034. THE NEXT BUILD'S MATERIAL, nine commits since main@7c8405ee, the merge base of the artifact:
  121c85a2  four unmeasured God-card verdicts become real, with mutation twins in the files that own them
  7f4023a5  3137 answers on the battle route (its guard inert today), retires rtdl3137_replace.json
  188a4e1e  2567 Tempest's protection read on the battle route
  a4ed43a2  3137's pre-fix outcome becomes a witness in the file
  ccd68292  the 3148 pin reads the clause's shape
  08855e87  3225 Chaos Neos Sets the field when it shuffles itself back
  plus three notes passes (61191ed0, d2d2bdca, 9274a265)
  and 9a83c2a9, which landed AFTER this section was cut: it takes 2514 out of destroy_zone's by-battle protection list.
  The list of what is in the next build is `git log --oneline 7c8405ee..HEAD` at the moment you read it, not a number.
None of it is in the APK he was given, and this line exists so a reader does not have to infer it.

## 11.142 08:57 pass, re-cut 08:58. The tip compiles at 9a83c2a9, both cells are green, and 2514 leaves the battle list.

Ran on the tip rather than on the commit that was named, because main moved one commit while the run was being set up.

- COMPILE: real headless duel on 9a83c2a9, rc=0, ZERO parse errors, duel_port_e loaded, the attack gate reached
  (3188 offered, 3188 with an opponent monster refused, 3146 refused, 3 of 3). Two game-code commits in a row -
  08855e87 and 9a83c2a9 - have now been through Godot, and neither had been before.
- THE 3225 CELL: _cen_3225set_b.json, rc=0, GREEN, five expectations across three arms (3225 in the Extra Deck and not
  on the field; both sides' monsters face down; the face-up Field Spell in zone 10 untouched). Nothing unmeasured, no
  board the harness could not set up.
- 2514: custom_duel_ops.gd:3811 now reads `if by_battle and raw_id(duel, idx) == 2513`, and the note above it names the
  callers that make the branch reachable - on_battle_end for 2956 Continuous Destruction Punch and last_turn_battle for
  2718 Last Turn, both on a real post-battle pass. So 2514 was genuinely indestructible in battle on those two paths
  and is not any more. A cell that battles with 2514 or 2956 should now read differently, and that difference is the
  fix rather than a regression.

WHAT IS IN THE NEXT BUILD is not a number in this file, because a number here goes stale faster than the file can be
written - this section would have said ten, 11.141 said nine, and both were true for under an hour. The list is
`git log --oneline 7c8405ee..HEAD` at the moment it is read, where 7c8405ee is main at the moment build 97056034 was
cut. This section names only what it is about: 3225 and 2514.
A SNAPSHOT, labelled as one and not as a claim about now: as of 9a83c2a9 the list was 121c85a2, 7f4023a5, 188a4e1e,
a4ed43a2, ccd68292, 08855e87 (3225), 9a83c2a9 (2514), plus the notes passes. None of it is in 97056034 - that build is
what he holds and it is fixed.

## 11.143 09:35. `weak=` is a LOWER BOUND, not a count.

Measured on ss_2505_steps2 under `--game=joey`: both cells print WEAK on their CELL lines and the trailer reads
`weak=0`. Both statements are true at once, and the reason is an ordering difference between two chains in the harness:

- the BUCKET chain (duel_harness.gd ~:3697) tests `_cell_weak_reason` AFTER absence, unmeasured and rejected, so a cell
  that trips one of those first is bucketed there;
- the VERDICT chain (~:3731) tests WEAK AFTER the control branches but BEFORE absence and unmeasured, so the same cell
  prints WEAK on its line.

So a cell can print WEAK and be counted in another bucket. Anyone quoting the number must state `weak=` as a FLOOR and
treat the CELL lines as the authority - they are what the run actually said about each cell.

THE EARLIER NOTE NEEDS ITS SCOPE: "weak= counts cells bucketed weak, so only greens land there" is true of the Core runs
it was written from and false as a general rule, because a joey-dialect cell can print WEAK with `weak=0`.

And the pair it rhymes with, kept together because they are one habit: a counter that agrees with the PATCH instead of
the run is the tell, and so is a counter that disagrees with the run's own cell lines. Both mean the number was read
from somewhere other than the run.

## 11.144 09:45. THE VERSION NUMBER IS DECIDED, by him, and it is two different answers.

HIS WORDS, 2026-12-12: "1.4.9 واللي بعده 1.5.1"

1. BUILD 97056034 IS RIGHT AS IT IS. It stamps v1.4.9 and he has accepted that number, so nothing about the artifact in
   his hand changes and nobody re-stamps it. The four numbers that were in play - 1.4.3 on the launcher, 1.3.5 on the
   build he held before, 1.3.7 in another tree, 1.4.9 in the artifact - are settled: 1.4.9 is the one he took.
2. THE NEXT BUILD IS 1.5.1. Not 1.5.0 - he skipped it, deliberately or not, and it is his number.

OPERATIONAL, and this is the part that would go wrong quietly: `game/tools/build_counter.txt` must be set to 17, not 16.
Verified by running the tool rather than by reading it - counter 15 -> 1.4.9, 16 -> 1.4.10, 17 -> 1.5.1, 18 -> 1.5.2. A
single increment produces 1.4.10, which is neither his number nor the next one, so "bump the counter" is not enough
here and the exact value goes in the commit that sets it.

AND THE STAMP IS VERIFIED FROM THE ARTIFACT, not from the tree: CI writes build_version.txt into the APK and the file
does not exist in the repository, so the check is to open the APK and read the bytes - `1.4.9-` CA82 C4A6 CEB1
`dow-android` is what the shipped build's bytes said. If the next artifact's bytes are anything other than 1.5.1, it
does not go to him.

LEFT ALONE: version_code. He answered about the DISPLAY string, and the numeric code stays whatever the build computes,
because comparison must never ride on display text. That rule is older than this conversation and this answer does not
change it.

## 11.145 09:50. ALL WORK LANDS ON MAIN FROM NOW ON.

HIS INSTRUCTION, Telegram 103398103, 2026-12-12 09:50, relayed to me in English: go through every branch, bring everything in them back to main, and all work from now on is on main. On the branches themselves: gather them onto main, and a branch that has no need may be deleted.

THE RULE IT PRODUCES: main is where work lives. A side branch is a place to work, never a place to keep work - nothing sits on a branch waiting to be collected later, and a branch that carries nothing main does not have is a branch that has no need.

WHAT THAT DOES NOT MEAN, written down because it is the part that loses work: "may delete a branch that has no need" is not permission to delete one whose commits main cannot reach. A branch goes only when `git branch --merged main` or an equivalent check proves it, or when the commit that superseded it is named. The inventory behind this pass is measured against main b4045d0c and names, for every branch, its tip, how far ahead and behind it is, and which commit superseded it where one does.

The pre-consolidation branch tips are preserved under `refs/archive/2026-12-12/*`; do not delete or prune these refs.

## 11.146 10:10. 3914 AND 3910 LAND, AND THE PART 3910 DOES NOT DO IS WRITTEN DOWN BESIDE IT.

Two cards he sent personally, one defect each, both from the Valkyrie lane's patches.

3914 WOTAN'S JUDGMENT: clause 2 written - the activation switches the top of the Deck with the Spell in the hand, shuffles, negates the attack and ends the Battle Phase - and the stale sentence claiming the tree had no facility to end a Battle Phase corrected in the same commit, because the facility existed and the sentence was why nobody used it.

3910 MISCHIEF OF THE TIME GODDESS: registered in CustomEffectsSpells.IDS and its trigger written. THE SKIP IS NOT IMPLEMENTED AND CANNOT BE WITHOUT INVENTING A FACILITY: the only phase primitive writes the phase inside the current turn, the turn player and the turn counter belong to the engine's turn loop, the only skip the engine knows is the Standby skip, and the custom net layer carries no turn change (op 17 carries the counter only), so driving it would desync online. The trigger, the GY send and the activation lock are real; the skip is a named hole in the code comment, not a silent one. NOR IS "NEITHER PLAYER CAN RESPOND TO ITS ACTIVATION": the lane refused to write a custom-layer-only gate, because that would cover custom cards and leave every native card free to respond - half a clause reading as a working card. That refusal is right. AND THE f53bb70 LINE (3910 added to the subtype-0/1 stays-on-field list) HAS NO CELL THAT REACHES IT: one line, the tree's own extension pattern, unmeasured.

MEASURED ON THIS BASE (598cbdf7 plus the two commits, pack /tmp/pack, --strict, exit 0): WJ-A GREEN, WJ-A-CONTROL GREEN, WJ-B GREEN asserted+3, WJ-B MUTANT GREEN control-ok; MG-A, MG-B, MG-B-CONTROL, MG-C, MG-C MUTANT, MG-D and MG-D MUTANT all GREEN, 7 of 7. MG-B is green both ways and is only a measurement beside MG-B-CONTROL, which is red unpatched - it is not evidence on its own.

A RUN THAT EXECUTED NOTHING IS NOT A RED. Before the data pack was in place the harness ran WJ-B with no --data and printed `COVERAGE ... declared=3 evaluated=0 NEVER RAN 3 of 3`, `NO EXPECTATION REGISTERED` and `GUARD nothing-asserted-d-scenario-s-executed`, with the cell line reading RED. Reported as "WJ-B RED" that would have been a false alarm of exactly the kind this tree produces most; the harness shouting that it had not run is the only reason it was caught. Always pass --data.

THE PICK-CELL SHAPE, from 3227 and 3203: with ONE legal candidate the engine AUTO-ANSWERS the picker, so a cell that declares a pick on a one-candidate board is a refusal, not a measurement - the harness says so itself ("the dlg window was answered by the ENGINE, so the choice this cell measures is not a player's"). The repair is a SECOND legal candidate on the board, plus a companion cell that picks the OTHER row, which is what proves the declared pick is honoured. For 3203 the companion also rules out the engine's own scoring pick and a self-tribute (a self-tribute would read 5000, and the card's text has no "except this card").

## 11.147 10:13. THREE CARDS ADDED, 3280'S CLAUSE WRITTEN, AND TWO CELLS THAT ARE DELIBERATELY NOT THERE.

Fusion Recovery 3931, Future Fusion Nova 3932 and Horus' Servant 3933 are in the pool with their Arabic entries and their handlers; 3280 Favorite HERO Flame Wingman's attack-declaration clause is written; record_fusion_check now records the materials a Fusion Summon used, which is what 3931 reads.

MEASURED ON THIS BASE (f4bb0eda's parent 1fc1fbbe, pack /tmp/pack, xvfb, --strict, exit 0): six greens with their inner controls reading "expected (CONTROL, must fail) ... got ..." - 3932 activation, 3932 CONTROL, 3933, 3933 CONTROL, 3280, 3280 CONTROL - and two greens in the 3931 fixture, both negatives (no used material; no Polymerization). A cell that prints GREEN without its CONTROL line has not run its control, and none of these were accepted on a bare GREEN.

3931'S POSITIVE CELL IS DELIBERATELY ABSENT: it is REFUSED R-DU, because one of its two windows answers itself when there is a single candidate, and under rule 5 a window the engine answered is not a player's measurement. Both of its refusals are green, which is what makes the absence a decision rather than a gap. 3281 IS ABSENT ENTIRELY - its work was withdrawn, not measured.

THE PF12 LIMIT: these runs print "PF12 id-existence UNVERIFIED" because the box has no common/db/cards.json - the pack branch carries common/bin/card_id.bin but not the base card table - so ids are counted against the 901-row pack rather than certified against the engine's two card tables. It does not weaken the board changes the cells assert; a pack carrying the base table is the re-check. Same limit as the flip cell at 11.146, which is why the flip fix is still unlanded.

## 11.148 10:20. THE FLIP FIX LANDS, AND THE REASON IT TOOK THREE TRIES IS WORTH MORE THAN THE CARD.

1521 Tornado Bird and the other base-pack flip monsters no longer have their flip effects negated by a face-up 2757 Fiend Skull Dragon. The site in custom_card_effects.gd asks the card DB's own flag instead of CustomDuelOps.FLIP_EFFECT_IDS, a 22-id hand copy that matched the DB on all 22 and could never cover a flip card outside extra_cards.json.

A CELL RUN AND A STATIC GATE ARE TWO DIFFERENT INSTRUMENTS, and this tree has now reverted the same change twice for a rule neither the cells nor the harness can see. The rule is tools/tests/test_ygojson_and_extra_effects.py:317-321: no direct CardDB autoload reference inside game/duel. 47c1e39c was reverted for it at 7c8405ee; the re-cut at 564f007e was landed with all three cells green and reverted twenty minutes later for the same line. The fix is a local helper that reaches the DB through the scene root - get_node_or_null("CardDB"), has_method guards, false rather than an error when it is absent - the same pattern custom_duel_ops.gd:1426-1429 already uses. The gate is satisfied by construction, not by argument.

BOTH INSTRUMENTS, ON THE LANDED TREE (81f97983): the Python gate runs 11 tests, OK. Cells on the full pack, xvfb, --strict: yugi GREEN with CONTROL GREEN, kaiba GREEN with CONTROL GREEN, joey GREEN with its JOEY CONTROL GREEN, every run exit 0. Red-before on the same board and pack, only custom_card_effects.gd set back to pristine: RED with expected p0.field.5 == 2729.0 got 0 and expected p0.hand.has:2729 == false got true, control GREEN, exit 1.

THE PACK, END TO END, because the 65MB branch is a dead end every lane will hit: mediafire page for YU_GI_OH_DATA.pck, pull the download*.mediafire.com URL out of the HTML, curl it (307,552,788 bytes, first four bytes GDPC, md5 25c970ccefa30bb49e661e3e05916ecd), then a throwaway project whose SceneTree script calls ProjectSettings.load_resource_pack and walks res://data copying every file out - 8,336 files, 306MB, common/db/cards.json present. The harness names 1521 on that folder and does not on data/harness-data-pack.

FLIP_EFFECT_IDS still exists with no readers. Deleting it is a separate change, not part of this one.

## 11.149 Skill Drain and Spell-owned effects

When a Skill Drain check sits before a Spell's own effect, keep that effect outside the monster-only gate, as with Non-Spellcasting Area (3004), Rod of the Mind's Eye (3079), Baou (3052), Clock Tower Prison (3797), and the Seal of Orichalcos (3915).

## 11.150 05:47. 1.6.5 IS IN HIS HANDS, AND THE FIRST STRIKE OF THE DAY CARRIES A CAVEAT BESIDE IT.

PowerOfChaos-v1.6.5.apk, version code 97114972, sha256 04e3ccd8, stamped 1.6.5-ʂĦαdow-android (read from build_version.txt inside the APK, not from the tree). Delivered on the repo's rolling latest-build tag and verified against the live URL before it was sent.

SHIPPED IN 1.6.5, one line each:
- Cards that Special Summon by id now fire their own "if this Special Summoned" clause (ed851aeb). SHIPPED.
  The class fix is in and the cell that proves it is landing separately - SS-K and SS-L have not arrived. It is shipped, not proven, and the line reads that way on purpose: the sentence he was given says the same thing.
- The duel chat box takes the keyboard on Android. **OPEN AGAIN - in no current build.** It shipped in 1.6.4 (30f4f780, released d0ac61c8) and 1.6.5 carried it forward; **1.6.6 removed it** (revert 150be4bf), because it raised the IME with the panel and in landscape the shipped lift squeezed the panel to its ~125 px content minimum, with the quick messages and the input row outside the usable area - most likely what made him say the chat had stopped opening. The replacement (1.6.4 open path + keyboard on a real tap + a 260 px lift floor) is held for the next periodic build and cannot land as cut: its patch is cut against the 1.6.5 tree, not against the tree 1.6.6 shipped. A reader who finds the 05:53 strike elsewhere will conclude the keyboard works; it does not.

Neither item had a prior entry in this file, so nothing was struck through - the shipped line is the record, and a strike over an entry that never existed would be a false trace of work.

He was told both in his own terms, and nothing else was claimed for the build.

## 11.151 06:55. 1.6.6 GOES OUT WITH THE CHAT REVERT AND THE DECK TAP FIX, AND THE PROOF IS THE BYTES.

Two commits and a release: b5806fe7 the deck editor tap patch (three paths that swallowed a tap whole -
the scroll latch at 16 px while the list moves in 32 px steps, a drift on a deck card starting a card
drag that dropped it back, and handle_mobile_card_tap refusing the tap while _animating), 150be4bf the
revert of 30f4f780, 4a901f2d release 1.6.6. Version code 97137269, sha256 920a2e27, stamp
1.6.6-ʂĦαdow-android read from build_version.txt inside the APK.

THE PROOF THAT THE BUILD CARRIES THE OLD CHAT IS A HASH, NOT A CLAIM: duel_chat_panel.gdc in 1.6.6 is
reported byte-identical to 1.6.3's, and 1.6.5's differs from it. [CORRECTED IN 11.153. The two values quoted
here were fd09c3fe and f981843b. They were a summary passed along from another lane, not a measurement, and
they are wrong. Re-read off the APKs on 13 Dec at the same entry, assets/scenes/duel/duel_chat_panel.gdc:
1.6.3 is 4bdfa7958c92efa9b740f015c16e6efe, 1.6.5 is fce922705bd55573cc1404331ddc0f05. 1.6.6 itself was NOT
re-read, so "byte-identical to 1.6.3" is still the lane's report and needs the same re-read before anyone
quotes it as the code being exactly what it was before the change.] Same method shows the deck fix is in this
build and no earlier one: mobile_pointer.gdc is aa8ea504 in both 1.6.3 and 1.6.5 and f2f9d6d8 in 1.6.6.

THE CHECK THAT DOES NOT WORK, written down so nobody rebuilds it: grepping identifiers out of a .gdc
proves nothing. `_still_on_pressed_card` and the reverted panel's `_keyboard_shown` both came back
zero from the 1.6.5 APK as well, so the method cannot tell the two builds apart. It was abandoned
before it was used as evidence. A check that returns the same answer for both states is not a check.

The deck cell on the built code, --mobile-controls=true: yugi 12 checks 0 failed, yugi online 12/0,
kaiba 12/0, joey 7 checks 0 failed with the remaining arms NOT RUN on an empty main zone. Boot
--quit-after 300 rc=0 with no script or parse errors. The python gate ran 11 tests, OK.

NOT VERIFIED, and the entry says so rather than leaving it implied: the chat panel was not opened in
a running client. The evidence that it opens again is the byte-identical compiled panel, nothing more.
The revert removed tests/chat_cell, which pinned the keyboard hand-off it takes out; it comes back
with the keyboard fix.

## 11.152 07:00. THE 1.6.6 LEDGER: ONE SHIPPED, ONE TAKEN BACK, TWO NEW AND NOTHING HE NEEDS TO READ.

SHIPPED IN 1.6.6: the deck-editor tap fix, b5806fe7 "a tap is a tap until the list moves". Three paths each
swallowed a tap whole - the scroll latch at TAP_SLOP while the list only moves in 32 px steps, a drift on a
deck card starting a card drag that picked it up and dropped it back, and handle_mobile_card_tap refusing the
tap while _animating. Cell tests/deck_detail_tap_cell.tscn, 12 checks, 4 red on 507faca4 before the fix,
green on the built code: yugi 12/12, yugi online 12/12, kaiba 12/12, joey 7 checks 0 failed with the rest NOT
RUN on an empty main zone. 8 controls green in both states. Verified in the APK by hash: mobile_pointer.gdc
f2f9d6d8 in 1.6.6 against aa8ea504 in both 1.6.3 and 1.6.5.

TAKEN BACK, and struck out of the shipped column at 11.150 rather than corrected here: the chat keyboard fix.
1.6.6 reverts it. The rule this file now carries at the top is the reason - a shipped line is only true until
a build can take it back out.

NEW, nothing he needs to read:
- The PC/mouse click branch cannot call _show_detail on a first press. Row todo-01M9PVHWXWX7Y31GRD2EV16C9J.
- tests/hand_tap_neighbour proves only half of itself: every arm prints field_before=[] field_after=[], so no
  field zone was ever occupied, and it throws SCRIPT ERROR on _hit_cards from _hand() at line 47 before the
  duel is up. It is a cell that cannot fail for the reason it claims, which is the same shape as the 3206
  cell that encoded a defect in its board.

## 11.153 10:00. THE 1.6.9 LEDGER: SEVEN SHIPPED, ONE LANDED SINCE, FIVE QUEUED, AND THE FILE NEVER HAD A SECTION FOR 1.6.7 OR 1.6.8.

BUILDS THIS FILE NEVER RECORDED: 1.6.7 (release f880aea3) and 1.6.8 (release c7492dc9) both went to him with no
section here, so a reader scanning for what shipped stopped at 1.6.6. The 1.6.8 item that belongs in this file is
5dc59686: the deck copy limit refuses the duel and names the card instead of pruning the deck. The rest of what
those two builds carried is in git and is not reconstructed here.

SHIPPED IN 1.6.9 (release commit 30e1fe5a), struck out of the open column with the build named. Artifact check,
not the tree: PowerOfChaos-Android.apk, sha256 a4d374e94fcddc7e81693636b3fc761f0592decef7cc276c5fe3ffebe3137425,
md5 c2968f481b7e42e44cf42017525597dd, 116,268,744 bytes, version code 97147663, build_version.txt
1.6.9-ʂĦαdow-android, workflow run 49083003688, delivered on the latest-build tag.
- ONLINE DECLINE, 87f3e92d: answering no to the online question blocks further challenges and turns his lamp red.
  The relay autoDeploy is on, so this is live on the server as well as in the APK.
- ONLINE CHAT PANEL / MOBILE KEYBOARD, a0ea41c7: verified from the artifact, not the tree. duel_chat_panel.gdc
  in the 1.6.9 APK is 4c7671c14254b54d5342183a84c9ccc5, read off the delivered APK; that file is not kept
  locally, so re-reading it means re-downloading 1.6.9. All three values are now measurements at the same
  entry, assets/scenes/duel/duel_chat_panel.gdc: 1.6.3 4bdfa7958c92efa9b740f015c16e6efe, 1.6.5
  fce922705bd55573cc1404331ddc0f05, 1.6.9 4c7671c1. So 1.6.9 IS a third value and the panel changed again
  after 1.6.5. The pair this file carried before, fd09c3fe and f981843b, was a summary rather than a
  measurement and is corrected where it appears in 11.152.
- THE ARRAY FIX, 3cee95b7: the seven hook-only ids registered, so handles() stops denying cards that run.
- IDENTITY PICKS, d0f63559: one owner for pick_ids and pick_names.
- DRIVER LEVEL, cc6b62a4: the scripted attack driver resolves answers and list_picks against the act it drives.
- CONTRACT C2, b212e3f4, and its amendment b861312c: a zone pick's index does not mean the zone, and its meaning
  depends on the window shape it answered.
- WITNESS LEDGER, 0dbc19fb: the batch-1 before-colour census, as two totals and never one.

LANDED ON MAIN SINCE THE BUILD, AND NOT IN 1.6.9 - it needs a build of its own:
- 22c29271, the Extra Deck reach resolver. It REPLACES the 146e1339 op outright, because that op had no click and
  could never reach the pick arm. Measured on that tree: 2A unchanged, 2B flips 0x0/0 to 0x400/11 on the same
  board with one declaration swapped, 3A the browser untouched, 3B the ASK control correctly still closed.
- He will feel one thing from it: on a board where a Fusion can actually be summoned, tapping the Extra Deck now
  offers the summon instead of opening the browser, the same precedence the Graveyard already has. That needs one
  line in the release note of whichever build carries it, or he will read it as the browser having broken.

QUEUED FOR THE NEXT BUILD, kept open:
- cpu-tribute-judgement, landed on main as f8099b1b with its arms e5885a0f and its 1- and 2-Tribute cells
  6cb162f4, and the rig note 40df3f70.
- arabic-placeholder, landed on main as 1b1bb9b2: the deck editor only, the card list was not measured.
- the instrument note, landed on main as b0e7f6c4: rig-notes/2026-12-13-probe-must-subtract-itself.md.
- the card-list prewarm, with its boot measurement before and after.
- the extra-deck pick half, still being filtered.

COUNTS: no harness count is recorded in this file, and none should be. Every aggregate cell count quoted today is
an upper bound, not a count, because a cell count is taken from lines beginning "== CELL" and TWO lines in the
harness carried that prefix without being cells: the per-cell budget announcement at duel_harness.gd:3111 and the
end-of-run trailer at :4496. aa82b32f renames both to "== BUDGET". Measured on one identical file rather than by
reading the code: cpu_tribute_1_2.json has two cells, and it printed 3 lines beginning "== CELL" before the rename
and 2 after. WHAT THAT MEASUREMENT DOES NOT SHOW: whether the :3111 announcement fires once per cell. It did not
fire in that run at all, so "one phantom per cell plus one per file" is not measured here; on this file the
inflation was one line for the whole file. Counts taken before aa82b32f are upper bounds either way. Per-file
assertion counts are unaffected.

## 11.154 13:06. THE 1.7.5 LEDGER: WHAT THE ARTIFACT CARRIES, AND WHY MOST OF THE APPEND LIST COULD NOT GO IN.

1.7.5 went to him at 12:23: sha256 bf84dde4104515985c622130a6ca3dba626b8188965f82d069f10f487982b5fd, 116,285,255
bytes, version code 97156733, on the latest-build tag, and the in-game feed serves that same sha256 (read back
anonymously, 200). Everything below was checked by ancestry against 909957d6, the release commit - not against a
list, and not against a build log.

STRUCK AS SHIPPED IN 1.7.5, one line each, detail dropped:
- the deck-editor one-tap card open (0540fcb2). This is the defect he re-reported; the second tap changed 17,361
  pixels before the fix and 0 after.
- a custom field names itself instead of taking another field's name (b41c6c0f).
- the online activation prompt no longer eats the turn clock (ca446018).
- the drawn card glides instead of jumping (b7789dfb).
- "كل البطاقات" removed from the title screen (1ab99103).
- favourites and the deck-screen card backs (9871b303, 9eb959ee).
- the title-screen change: search button out, the all-cards row moved (de654e9b).
- Pumpking the King of Ghosts 98: the bonus resets when Castle leaves the field (eef2048a).
- online type 8/9: the window is closed through the engine's own routine, not a synthetic 0x200 press (bfcb2c6e).
  Its seat half is UNPROVEN and says so in its own commit - every window on both machines had 0xa161b0 = 0.
- 2514 out of the by_battle id read (6ad9b8fd, 11 Dec). 11.128 item 5 said NOT SHIPPED and is corrected in place
  above, because a reader scanning for what shipped stops at the first hit.
- the union battle substitution over all eleven field unions (d88156b1) and the rule that a union substitutes for
  an effect only when its text says effects (d755b68b).
- HERO C0 legality cells (e12d439c) and the Scapegoat corpus (38bcff4a): fixtures only, nothing he installs.

NOT STRUCK, BECAUSE THE ARTIFACT IS THE AUTHORITY AND IT DOES NOT CARRY THEM:
- the face-hold release rule (71a9206b) and the 3627/3647 Arabic row edit (38b8e641) both landed AFTER the release
  commit. They are on main and in no build. The face-hold one is the answer to the blank card face, so it is the
  first thing the next build should carry.
- the harness-only commits of the day (7fbcf337, da9e82f0, 98436d78, e2c7fd07 and the harness half of c15d6f87,
  27e5578f): instruments, nothing he can see. A build whose only content is an instrument is not a build.

WHY MOST OF THE APPEND LIST IS NOT IN THIS SECTION: five patches named today never arrived as files, so they are
not on the tree and cannot be appended as landed work - 3249 hopt, 3208 Doom Overlord, the Extra Deck pick filter,
static_witness_full_coverage and harness_third_state, plus their witness cells. A copy-label patch was named and
never arrived either. The ledger's own standard is that a note is checked against the tree; a patch that exists in
someone's box is not in the tree, and the same rule that keeps a lane branch out of the strike list keeps an
undelivered patch out of the append list.

WHAT WAS MIS-FILED IN THE INSTRUCTION: the immunity set and the two type 8/9 files were sent as appends, but both
are in the artifact - the immunity clauses landed 11 Dec and the type 8/9 routine this morning, both before the
release commit - so they are strikes, not appends, and they are struck above.

STATE: main 38b8e641, worktree clean of tracked changes. Nothing in this pass was pushed except this section.

## 11.155 14:09. THE 1.7.6 LEDGER: SIX SHIPPED, FIVE NEW, AND ONE CORRECTION THAT KEEPS A NUMBER FROM BEING QUOTED.

1.7.6 went to him at 14:01: sha256 238dd72c5316f999ee5ccced5fe6c8babf6a54c1782c0ac2cfb03497f89a1e37, 127,382,926 bytes,
version code 97162971, version 1.7.6-ʂĦαdow-android, cert 5e1946af, on latest-build, and the in-game feed serves that
same sha256 (read back anonymously at 200). The APK is 11,097,671 bytes bigger than 1.7.5 and the stickers are the
whole reason.

STRUCK AS SHIPPED IN 1.7.6, one shipped line each. البيلد: 1.7.6, code 97162971.
- The duel emote stickers - 31 animated stickers, a button under chat, the existing CHAT packet, a mute switch, and
  both CC BY credits. Proven in the artifact: duel_emotes.gdc does not exist in 1.7.5 and is 32,672 bytes here, and
  the APK carries 65 duel_emotes entries. البيلد: 1.7.6.
- The card face no longer goes blank while it loads - the hold is released after a settled frame. Proven:
  card_db.gdc 124,692 -> 126,352. البيلد: 1.7.6.
- 3707 Masked HERO Fountain can no longer Special Summon a HERO-named Trap - proven: custom_effects_monsters_2.gdc
  626,172 -> 626,244, the +72 the is_monster test adds. البيلد: 1.7.6.
- The Joey 0x1c damage window holds for the question 2660 opens inside it - proven: joey_port_k.gdc
  47,240 -> 47,524. البيلد: 1.7.6.
- The CPU holds a Quick-Play until there is a chain or it is the opponent's turn - proven:
  custom_card_effects.gdc 218,580 -> 219,444. البيلد: 1.7.6.
- 3627 and 3647 lose the wrong Arabic on their own rows - proven: extra_cards.json 2,374,316 -> 2,374,289 packed.
  The player-visible Arabic came from the pack entry since b375dfaa, so this removed a landmine and changed no
  rendered string. البيلد: 1.7.6.
NOT in 1.7.6 and not struck: 3137's native-route fix (d9476f04) landed after the artifact was built, and every
harness commit of the day, which ships nothing he can see.

APPENDED, none of it his to read yet:
- 3137 Return of the Dragon Lords, NATIVE route (d9476f04): the pre-destroy ask is gone and the single ask comes
  from after_destroy_asks. Before: two dialogs for one destruction and a YES that spent 3137 while the Dragon was
  destroyed anyway. The same commit fixed the stale comment at duel_port_e.gd:206, which still named 3137 above
  replace_destruction although 3137 left destruction_replacement_picks in b58de8d1 - the third comment today
  asserting behaviour the code no longer has. The CUSTOM route and the first comment were fixed in b58de8d1 on
  2026-12-11, so this does NOT fix the card from scratch.
- 3137 ON JOEY IS A SEPARATE OPEN DEFECT, measured today and NOT fixed: joey_port_n.gd:448 and joey_port_t.gd:946
  apply the replacement synchronously, no window opens, and a Joey player is never asked. zz_dragon_lords_3137_joey
  .json asserts the CURRENT behaviour and is green on it, so the cell records the defect rather than proving a fix.
  It is a port, not a rerun, and it is in no build.
- 2697 A Legendary Ocean clause 2, PARTIAL and in progress: the level reduction is real on the field, but the
  tribute check reads raw Level, so a Level 5 WATER monster is still offered with a tribute. Not landed.
- 3798 Dark City at Midnight clause 3 is RED and unfixed: the Field Spell destruction hook has no 3798 arm, so the
  printed effect does nothing. Do not let it fall out of a count.
- Field spell census: 38 of 40 added printed clause rows have a falsifiable positive for at least one part of the
  clause. That is NOT 38 cards working, and any line here must say the narrower thing.

A CORRECTION THAT MUST TRAVEL WITH THE CENSUS NUMBERS: the 2537 zone anomaly is OUR PROBE'S stale index, not a
card and not a zone - three copies at 1500 everywhere on a plain board, and the 1800 that was reported is Cyber
Dragon Drei's number. No census number from that file should be quoted until the probe's index handling is fixed.

STATE: main d9476f04, worktree clean of tracked changes.

## 11.156 14:37. ONE CORPUS-WIDE RISK FLAGGED, NOT FIXED, AND THE QUEUE STATE.

A POSITIONAL ANSWER ARRAY IS SPENT ACROSS EVERY WINDOW IN AN ACT, ENGINE DIALOGS INCLUDED. A bounded census
found 146 of 290 fixtures that declare an `answers` list sitting on an act kind that drives engine windows
(st_native 80, core_hand_action 18, native_destroy 13, and nine more kinds). The array is consumed in window
order, so a cell declaring [1,0] for an act that opens two engine dialogs has spent both before its own card's
window opens, and that window then falls to the harness default. SOME OF THOSE 146 MAY BE GREEN FOR THE WRONG
ANSWER. Found while proving 3614 Hero Kid, where exactly that happened: [1,0] went to msg 94 and msg 247, and
the card's own question was answered by the pump. With the declarations put in window order, [1,0,1,0], the
card behaved as printed. This is the same shape as the stale index and the synthetic attack op - invisible, and
green in the direction that matters. NOTHING IS BEING CHANGED OFF THIS: the answers contract is rule 5 and a
corpus-wide change needs its own before/after. Flagged here so the next reader meets it as a known risk rather
than as a surprise.

QUEUE STATE AT 14:37, so a later pass does not have to reconstruct it. Landed on main after 1.7.6 and therefore
NOT in the artifact: 3137 native (d9476f04), the 1.7.6 ledger (7b7aaeb4), ALO 2697 (88f1a4f8), 2798 discard
(e2dc722c), the p0 driver fixture (2f117fd9), 3137 on Joey (176c066a), Wedju 2680 clause 2 (41254dc3).
Held, not landed, with the reason: wk6_2683 Winged Kuriboh LV6 (needs the player-is-asked proof and four Kaiba
chain cells); the preload patch (needs a lane re-cut at title_screen.gd MAIN_ITEMS); the PC/mouse detail-click
guard (the patch file never reached this box, so there is nothing to re-cut from); 3614 Hero Kid (same - the
patch was named but never attached).

## 11.157 15:00. THE FALSE QUIET, MEASURED PROPERLY, AND A CORRECTION TO MY OWN FIRST READING.

A "NOT RUN" VERDICT IS NOT AUTOMATICALLY A FALSE QUIET: WHAT MATTERS IS THE EXIT CODE ON THAT PATH. Five test
scenes in game/tests print a NOT RUN verdict. Reading the exit path of each, instead of grepping for the string:
  favorites_cell.gd        NOT RUN -> get_tree().quit(1) at :126 and :135. CORRECT, already.
  deck_pick_drag_probe.gd  NOT RUN -> get_tree().quit(1) at :40, :49, :56. CORRECT, already.
  card_list_drag_probe.gd  NOT RUN at :90 prints and falls through; the final exit is
                           quit(0 if drag_ok and tap_ok else 1) at :130. UNCHECKED - the not-run path's own exit
                           code was never proven, and this line stays UNCHECKED until someone runs it.
  deck_select_probe.gd     REAL FALSE QUIET. Every arm can print NOT RUN (:129, :152, :177, :194, :209, :212,
                           :235) and the file still prints "DECK_SEL done" and calls quit(0) at :88. A run where
                           the editor appeared and every arm bailed is a green exit with nothing measured.
  deck_detail_tap_cell.gd  REAL FALSE QUIET, arm level. Arm NOT RUNs return instead of failing (:190, :230, :256
                           and others) and the final exit is quit(1 if _fails > 0 else 0) at :147. A run where
                           every arm bailed exits 0.
THE FLAG THAT MAKES EACH OF THEM REAL, where one applies: -- --mobile-controls=true (all five, the common
"no mobile pointer" branch); a display, not --headless, for deck_detail_tap_cell's drawn_face arm; the data pack
for "no cards in the bag"; and a throwaway --save for --fixture-cards=true.

CORRECTION, RECORDED BECAUSE IT WAS REPORTED WRONG FIRST: favourites_cell.tscn was reported up the line as
printing NOT RUN and exiting 0. It exits 1, and the log line in the same report said exit=1. There is no
five-scene family and the duel harness needs no contract change: it already separates the two, and
fs_stop_arm_2697_stats.json demonstrates it ("EXIT 4 NOT MEASURED: failures=0 unmeasured=1 ... something to fix
in the cell"). The open work is TWO files, deck_select_probe.gd:88 and deck_detail_tap_cell.gd:147, and it is a
row of its own rather than a change to fold into a build.

STATE: main c341b7e5, worktree clean of tracked changes. Landed this pass after 1.7.6 and therefore NOT in that
artifact: stop arm (c95da0aa), 2660 End Phase seat (52df04d8), favourites star inside the artwork + the
single-card render tool (11308080), the position mark for 2597/3037/3123 (979db722), and the 2660
reverse-assertion witness (c341b7e5).

## 11.158 15:38. 1.7.7 SHIPPED, AND WHAT IS IN IT.

ARTIFACT: run 49115262971 on 15353acd, success in ~3m20s. Asset 874736158 PowerOfChaos-v1.7.7.apk,
127,391,118 bytes, sha256 d6a7bf0bbbf4ec932fca037d69b8acda47d1fa380dd7f31122d45b98a40b9a2f, version
v1.7.7-shad-android, code 97168413, package com.powerofchaos.arabic.edition, cert
5E:19:46:AF:AF:90:15:7D:B4:32:E0:73:3E:9A:E3:7F:9D:04:24:B1:12:F5:2D:03:DE:66:E8:89:B9:92:EE:60 - the same
key as 1.7.6, checked with keytool against both APKs. assets/build_version.txt inside reads 1.7.7. Feed commit
c3c83068 on update-feed, read back anonymously as 1.7.7 / 97168413 / d6a7bf0b (the raw CDN lagged about five
minutes behind the branch, which is normal and was checked rather than assumed). Versioned assets now
v1.7.3-v1.7.7; v1.7.2 was deleted per the five-build rule.

IN IT, per-item, each with the evidence that put it there: the position mark for 2597/3037/3123 (custom_duel_ops
+9,052 bytes; his_board_probe 100 flips -> 0, both_pos_rules 200 -> 0, all three single-card arms still answer a
real change); 2660 clause 4 in either End Phase (+32); the favourites star inside the artwork (+8 on deck_editor,
star_rect P(31,151) vs P(10,92), 26/26 cell checks); 3249 Dusk Crow's second hopt slot and 3614 Hero Kid
(+216 on monsters_2; 3249 witness 5 assertions green with a display); Tyrant Wing and Blast with Chain
(+11,672 on traps, +864 on custom_card_effects; 3513 5/5 cells, 2787 8/8 from three runs); the Extra Deck pick
window filtered (+1,560 / +612 on duel_port_f/m); the Arabic per-turn prompt table from another lane
(+808, 0f836fdd, their 35 assertions, not re-run here).

NOT IN IT, with the reason: 3208 Doom Overlord (its cells do not declare the answers their prompts need -
'effect-stalled-a-prompt-opened-during' and 'STEP KEY NOT READ BY OP' are the two markers - so the card was
REVERTED in 6159a0b2, not because it is broken); static witness v2 (rejected on harness drift at the time, landed
after the cut as ce0c7701); harness_third_state (held by the parent, changes how failures are counted);
the false-quiet exit-code change (deck_select_probe.gd:88, deck_detail_tap_cell.gd:147 - two files, not five);
and the Banisher-of-the-Light redirected-destruction gap (an engine event-surface gap with its own row).

THE BUILD CARRIES ONE COMPROMISE WORTH NAMING: the signing-pin self-test step was DISABLED (if: false) after run
49115155067 failed at it before any APK existed - the PowerShell was written on a box with no PowerShell. The pin
comparison itself still ran and passed. Re-enabling that step is its own commit, with a real CI green run as the
evidence.

STATE: main ce0c7701, worktree clean of tracked changes. Relay answers 2.3.1 (stats max-merge, e19a10f7, deployed
15:24:43); that is a relay-only commit and is not in the APK.

## 11.159 15:40. A LANE RE-SENT WORK THAT HAD ALREADY LANDED, AND HOW THAT WAS CAUGHT.

joey_0x1c_guard.patch (md5 2d57cfcbf78726e9f69a62fe469f9e94) and its fixture (md5
4bcbb04451072316c58f63180d0b4699) arrived as new work for the next build. They are commit 580d612c, landed
earlier the same day. THE COMMIT TITLE IS NOT THE EVIDENCE - the message could have been reworded and the file
could have drifted. The evidence is that the patch rejects on all four files because every added line is already
in HEAD: 5 + 8 + 12 + 16 added lines across joey_decl.gd, joey_port_k.gd, joey_port_t.gd and duel_harness.gd,
0 missing, and the fixture sitting in the tree at the exact md5. Check that before re-cutting anything a lane
re-sends; a re-cut of landed work is a wasted round trip and a chance to lose the comments that explain it.

TWO SENTENCES FROM THAT INVESTIGATION ARE NOW IN THE CODE (3c8a45df, comment-only): the 0x30 path calls
f5b7c50(0) one line above f5b8210(0) and f5b7c50 is what writes 0xa57848 (joey_port_t.gd:833), while the 0x31
path has no f5b7c50 in front of it - which is why the hold is safe on 0x1c and would not be on 0x31 without a
refresh. And the rule: A ZERO-HIT GREP IS EVIDENCE ABOUT THE FILE, NOT ABOUT THE PATH. "No f5b7c50 anywhere in
joey_port_h.gd" was true and the conclusion was too narrow, because the writer lives in another file.

STATE: main 3c8a45df. 1.7.7 live (see 11.158). The signing-pin self-test is re-enabled in 55269e40 with the real
CI error quoted - the failure was a relative -File path, not the script - and its first evidence will be the
next build's step 9 log.

## 11.160 16:12. THE 1.7.7 STRIKE-OUT. FIRST SWEEP SINCE THE BUILD WENT OUT.

THE BUILD, one line so a later reader does not have to find it: 1.7.7, 127,391,118 bytes, sha256
d6a7bf0bbbf4ec932fca037d69b8acda47d1fa380dd7f31122d45b98a40b9a2f, version code 97168413, published 15:33,
carries main through 15353acd. Feed serves 1.7.7 / 97168413 / d6a7bf0b.

SHIPPED IN 1.7.7 (code 97168413) - each verified as an ancestor of 15353acd before being struck, and REMOVED
from the open list rather than annotated below it:
- THE POSITION MARK: a monster no longer flips forever between two cards that disagree about its position (the
  clip he sent twice). CAVEAT THAT TRAVELS WITH THIS LINE: it is NOT measured on his device. If he still sees the
  flip, this ledger line was wrong, not the fix.
- 2660 clause 4 runs in the opponent's End Phase as printed.
- The favourites star sits inside the card's artwork, per his own 11:43 correction.
- 3249 Dusk Crow clause 2 has its own once-per-turn slot.
- 3208 Doom Overlord's two pickers and its slot split.
- The Extra Deck pick window is filtered to the feasible slots (68e27339, and confirmed IN THE ARTIFACT:
  duel_port_f.gdc 230,116 -> 231,676 and duel_port_m.gdc 202,600 -> 203,212 between the unpacked APKs).
- 3614 Hero Kid asks once per Yes.
- The field banner (b41c6c0f) and the deck-editor flip (0540fcb2).
- Tyrant Wing's boost lasts while equipped, and Blast with Chain destroys on its own destruction - both green on
  the build tree in ship's own runs (3513 5/5 cells, 2787 8/8 from three runs), not inherited from the lane.

IN MAIN AND NOT SHIPPED, so a later reader does not strike them by mistake:
- The Pyramid Turtle online destroy command (63c9cd4f) and its burn-once cell (196c1c49) landed AFTER 1.7.7 was
  cut. They wait on the next build.
- Harness trap-register entries 62-65 (30090bf) are docs and ride a build only if one is already being cut.

STILL OPEN, NOT ON ANY LEDGER LINE AS SHIPPED:
- The shared picker's 11-row cap. Blast's local side-split does not close it.
- The Banisher-of-the-Light destruction-vs-destination gap: measured red, deliberately unshipped, its own row.
- harness_third_state: NOT LANDED. Chunks 1 and 2 of fd_optional_batch1_joey come back UNMEASURED on BOTH the
  patched and the pre-patch tree (stashed and re-run as the control), so those two cells are pre-existing weak
  cells whose claim was already true before the act, not a regression. Chunks 3-5 and brunhilde_cells.json are
  unrun.
- The static-witness cluster1 patch (md5 3ae6f9b7): held, queued behind third_state.
- The st_native net_sink hunk and net_battle_2870_command.json: not on main, being re-cut minimal.
- Two real false-quiet files (deck_select_probe.gd:88, deck_detail_tap_cell.gd:147), the 415-line 2787 fixture
  shape, and the 2979 Rivalry board-wipe cell that cannot yet be staged because the harness will not seed a
  continuous trap face-down.

A RULE FROM THIS SWEEP, for the next reader: a line may only say "shipped in <build>" when the commit is shown to
be an ancestor of that build's tree. In main and unshipped is a different sentence and it is the one that gets
forgotten.

## 11.161 16:12. CORRECTION TO 11.160: 3208 IS NOT IN 1.7.7, AND 3249'S CLAUSE-1 CELL IS REFUSED.

11.160 struck 3208 Doom Overlord as shipped in 1.7.7. IT IS NOT SHIPPED AND IT IS NOT EVEN IN MAIN.
The ancestry check is not enough on its own and this is the case that proves it: the patch commit 570e6100 IS an
ancestor of 15353acd, and so is the REVERT of it, 6159a0b2 - so the net state of the build is that 3208's change is
absent. `git merge-base --is-ancestor 6159a0b2 HEAD` is also true, so main today does not carry it either. 3208 is
reverted, not shipped, and its cells are still the cell-side problem recorded in 11.158 (two cells that do not
declare the answers their prompts need). Strike the 3208 line from 11.160; it was wrong.
THE RULE THIS ADDS TO THE SWEEP: "is the patch commit an ancestor of the build" is necessary and not sufficient.
Check for a REVERT of it on the same path before any line says shipped.

3249 DUSK CROW IS SHIPPED IN 1.7.7 (df94a1fa is an ancestor of 15353acd and is in main), WITH ITS OWN CAVEAT ON THE
SAME LINE, as instructed: "clause 2 slot fixed; clause 1 cell refused on a route question, open". hero19_3249.json's
clause-1 cell is REFUSED on clean HEAD (R-UA, "special_summon returned zone -1 for card 3249 from 11 ... windows=0",
so no window opened and it took the final return -1 path) and the patch does not change it. That -1 is a route
question about that act kind, not about the card, and it is not explained yet.

AND THE FIXTURE IN THE BUILD TREE IS NOT THE RECUT: hero19_3249.json at 15353acd carries four cells with
`list_picks [0]` and NO `answers` array, which is the 2 GREEN + 2 REFUSED version, not the R-DU recut with
answers [1] and list_picks [1,0]. So no line anywhere may say 3249 is proven by that file; what is proven is the
hopt witness, zz_dusk_crow_3249_hopt.json (1 cell, 5 assertions, decl_unused 0, guards 0, green with a display).

A SECOND RULE, the cousin of the md5 rule: a patch file existing on disk is not the patch being in a build, and a
patch commit being an ancestor is not the change being in a build. Check the revert, and check the fixture that is
actually in the tree rather than the one that was sent.

## 11.162 16:37. TWO LANDINGS, BOTH IN MAIN AND NEITHER IN ANY BUILD.

0ca4c191 - st_native takes an optional net_sink, and the 2870 command now has a cell on the BATTLE route. One
engine's own attack declares, destroys, moves the card to the GY and calls on_destroyed; control first reads
"expected (CONTROL, must fail) p0.netreq == 1.0, got 0", battle cell GREEN asserted+4, 2 scenarios 0 failed,
EXIT 0, harness md5 df137aa4 (the post-image hash, so the hunk is where the body says it is). THE ASSERTION WAS
WIDENED from zone 1 to zones 0 and 1 because the control's own board print showed the Zombie landing in the
Turtle's now-empty ZONE 0 - a single-zone assertion passed while a summon would have landed next door. What it
still does not show, in those words: the owner's screen, the pick landing there, the summon replicating back, the
dedupe. One engine can be the resolver or the owner and never both.

3e264cb0 - duel_port_m asks the ACTING SEAT instead of seat 0, in five places, and the fifth (f5712b0, the mask
assembly) is the one that actually zeroed the mask. Four cells, all EXIT 0: Extra Deck offer mask=0x400
cursor_action=11 at seat 0 AND at seat 1 (both GREEN asserted+3), Graveyard menu mask=0x8 cursor_action=4 at seat
0 AND at seat 1 (RECORD asserted+1, 0x0 at seat 1 before the patch). Seat 0 unchanged on both rows.
THE INSTRUMENT LESSON, which outlives the patch: a card effect driven through the engine's own action path
(gy_activate -> f53a400 action 3) does NOT exercise the pile menu's eligibility code, so a cell run that way is
green on a broken tree. Measure the menu row through the menu (pile_menu loc 14). zz_3901_gy_seat1.json is
committed as the useful negative and was not run at landing.

BOTH STAY OFF THE STRUCK LIST: main is 3e264cb0, the newest build is 1.7.7 at base 15353acd, and neither commit
is an ancestor of that tree. When the next build cuts, check for a REVERT on the same path before either line says
shipped - 11.161 is the case where the patch commit and its revert were both ancestors and the build carried
neither.

A BOX NOTE, because it cost three runs and looked exactly like a hanging fixture: the Godot project root is
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`, NOT the repo subdirectory above it. `--path .` from the subdirectory
finds no project, prints the banner and sits there with no cell line and no SCRIPT ERROR until it is killed, which
reads like a hang in the fixture. Run from `game/`.

## 11.163 16:44. THE THIRD_STATE GATE CANNOT CLEAR IT: THE GATE FIXTURES MEASURE NOTHING, ON BOTH TREES.

Chunks 3, 4 and 5 of fd_optional_batch1_joey (cells 5-10, split two per chunk) and brunhilde_cells.json were run
on the third_state tree (duel_harness.gd md5 d95db1db81bda9b59887e3b6c2a5f5a7, 21,360 lines) with the real pack.

CHUNKS 3, 4, 5 - every claim cell REFUSED [R-GA]: "a guard fired and not one assertion was checked, so every guard
in this cell belongs to an arm that never ran" (guards=1 arms=0). Every control cell NOT JUDGEABLE: "wrong dialect
for this sweep". Each chunk: declared=2 executed=2, 0 failed, EXIT 1.
AND THAT IS NOT THE PATCH. The same two chunks were re-run on the PRE-PATCH harness (third_state stashed,
duel_harness.gd md5 df137aa4adb2a129cab680036db075ac) and the output is IDENTICAL - same R-GA refusal, same
"wrong dialect" control, same EXIT 1, cell for cell. So the refusal is a property of the fixtures, not of
third_state, and the gate as constituted cannot decide the patch either way. Chunks 1 and 2 already had this shape
(UNMEASURED claim cell, control as designed, identical on both trees).

BRUNHILDE - 7 cells, 0 failed, 6 GREEN (BH-A, BH-A-CONTROL, BH-B, BH-B-CONTROL, BH-C and the mutant control) and
ONE REFUSED [R-AC]: BH-C-CONTROL "declares no answer anywhere in itself (no answers, list_picks, declare_picks,
pick_ids, pile_picks or prompt_p...)" - a static check on the cell's own text, so the harness cannot be the cause
and no pre-patch comparison is needed to say so. EXIT 1 from the refusal alone, "refused=1, judged claims
failed=0".

SO third_state STAYS UNLANDED. The gate was to be chunks 3-5 and brunhilde clean; three of the four are refusals
and the fourth carries one. What is needed before it can land is a RE-CUT of the gate fixtures - chunks 3-5 with
their guards in an arm that runs and their controls in this sweep's dialect, and BH-C-CONTROL declaring the NO it
is named for - not another run of the same files.

CPU QUICK-PLAY, ANSWERED FROM THE REPO: it LANDED as db1c51e9 ("cpu: a Quick-Play is worth 1 only when there is a
chain or it is the opponent's turn"), 3 files, custom_card_effects.gd +20/-3, duel_port_o.gd 2 lines and the new
cpu_spell_bars.json 193 lines - the same shape as the patch that was forwarded. It is an ancestor of main and of
1.7.7's tree, nothing after it touches those lines in a reverting way, and duel_port_o.gd at 15353acd still reads
`var best_val := 0`. It is ALREADY STRUCK in the ledger at the 1.7.6 line (custom_card_effects.gdc 218,580 ->
219,444), so there is no new row to add: the patch did not go missing, it shipped a build ago.

## 11.164 16:53. CLUSTER1 LANDED, AND TRAP 67 GETS A THIRD FACE: THE SAME CHANGE UNDER TWO SHAS.

7ecc4cd2 - static witness cluster 1, seven hero*_c0_legality twins plus the subset selftest, all eight post-image
md5s matching what was sent (3210 92a39984, 3222 a6fab5b5, 3223 88190ba2, 3224 0f7d4744, 3225 f76e2019, 3264
969d48ef, 3268 79ebfa58, subset 4e1ccf3b). Each of the seven run whole, one process each: TWIN RED, C0 CLAIM
GREEN, and the run printing "NO DELTA ... 2 of 2 asserted key(s) already held their value before the act", EXIT 0.
The subset is the negative and behaved as designed: TWIN GREEN, CLAIM UNMEASURED "no usable witness: the named twin
does not DECLARE the key", EXIT 4. Not in any build: main is 7ecc4cd2, the newest build is 1.7.7 at 15353acd.

3513 AND 2787 ARE BOTH IN THE 1.7.7 TREE, read out of 15353acd rather than inferred from a size delta.
custom_effects_traps.gd:505 is Tyrant Wing's resolution with link_equip + apply_equip_flags + defer_until_grave,
and :1952 `tyrant_wing_equip_bonus` adds 400 only while the link's own source zone still holds 3513 face-up - the
"survives the card leaving" defect is fixed by scoping the buff to the link. :1007 is Blast with Chain's equip and
:1892 is its printed clause 3: it finds the 2787 equip link, bails if the equipped zone is already empty or is the
one being destroyed, and resolves {"equipped_destroyed_by_effect": true} into _blast_with_chain_pick.
`git log a421a695..15353acd -- custom_effects_traps.gd` is EMPTY, so nothing reverted them. AND BLAST'S CELL NEVER
GOT A VERDICT - killed twice, the rest of that family not run - so the card shipped measured by nobody. That is the
sentence the player gets, not "it is fixed".

TRAP 67'S THIRD FACE, added to the register in spirit and written here first: a rule can be IN a tree while the sha
that put it there is NOT an ancestor of that tree, because a lane branch carries its own copy of the same change.
db1c51e9 is an ancestor of main and of 15353acd (checked, twice); the CPU lane's branch 571a5d23 does not contain
it and instead carries 37efc6f8, its own commit of the same patch. Two shas, one change, no divergence and no
cherry-pick. So the fourth check after ancestry, revert and content is: WHEN THE SHAS DIFFER, COMPARE THE CONTENT
BEFORE CALLING IT A DISCREPANCY. Neither "is this commit an ancestor" nor "is this code present" answers "did this
ship" alone; both together, plus a revert check, do.

THIRD_STATE IS STILL UNLANDED and its hunk is still stashed. Its gate fixtures refuse on both trees (11.163), so
the next thing owed there is a fixture re-cut, not a run.

## 11.165 17:12. HOURLY LEDGER: ONE STRUCK, ONE CORRECTION THAT MUST NOT BE READ AS UNLANDED.

STRUCK AS SHIPPED: the click rig, e5c27cef - three new files under game/tests/nv_click/, tests-only, no player
effect. It is struck WITH the honest half kept: the rig is UNEXERCISED on main, no run of it is recorded there, and
its Necrovalley numbers (terrain 0 -> 22, art 0 -> 1, 46.17 mean absolute difference per channel) are the lane's,
not this tree's.

THE SEAT FIX IS THE ONLY PLAYER-FEELABLE THING BETWEEN 1.7.7 AND THE TIP: 3e264cb0, duel_port_m.gd, five sites, one
rule, four cells green on the full pack, seat 0 unchanged on both rows. Everything else since 15353acd is harness,
fixtures, docs or notes. Tonight's build is worth cutting for that one fix and must not be described as carrying
more.

TIMERCLAIM IS NOT UNLANDED - IT IS LANDED AND IT IS IN 1.7.7. bfcb2c6e, "online: close the type 8/9 window through
the engine routine, measured in a duel". Ancestry checked the slow way, twice: an ancestor of main (e5c27cef at the
time of the check) AND an ancestor of 15353acd, the tree 1.7.7 was cut from. Content checked after it, per trap 67:
normal_duel.gd still reads `var who := int(_duel.m.u32(0xa161b0)) & 1` and `_duel.f578be0() if dtype == 8 else
_duel.f56b290()`, and there is no `press := 0x200` in the branch. It shipped with its behavioural two-client cell
type89_autoend_pair.gd and its source gate, and the commit body carries both caveats unsquashed (the 0xa161b0 seat
read is a no-op at owner 0; 2e9983fe is not bundled).
SO THE TWO PATCH FILES ARE REDUNDANT AND NEITHER WAS APPLIED: timerclaim-type89-autoend-rederived (md5 c6e60060)
fails `git apply` because its content is already in - its gate is 72 lines and main's is 74, so main carries the
later version - and land-timerclaim (md5 2170c7e9) is not the fix at all, it is the leftover LAND patch of a
different branch carrying two test files, one of which (online_forfeit_claim_test.gd) is already tracked on main.
THE MEASUREMENT ON THE LANDED TREE, mine: the source gate run at e5c27cef prints "== gate 5 cases, 0 failed", EXIT 0.
The behavioural cell CANNOT run from this box - it needs a local relay at ws://127.0.0.1:8111 with host and guest
roles, and no relay source exists anywhere in the tree, only the deployed service - so the row's behavioural
evidence remains the lane's run on bfcb2c6e, and no relay will be written tonight to manufacture a green.

THE CERT CHECK, PREPARED AND HELD FOR AFTER THE CUT BY ORDER. build-android.yml line 79 pins
5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60; line 83 blanks it inside the `if ($secretB64)`
branch, which disarms the throw at 152. The fix deletes the blanking and leaves a comment saying why it must never
return. Patch /downloads/certcheck-pin-kept.patch, md5 3fac77d3b462ea2e4c551a688cc20b47, one file, +4/-1; reverted
out of the worktree so it cannot ride the cut. Proof, executing the workflow's own guard expression with only the
two PowerShell operators translated: pin==cert NO THROW; pin!=cert THROW "Unexpected APK signing certificate:
b36af0a7... != 5e1946af..."; and with the old blanked pin NO THROW, the hole reproduced. Not a CI run - a CI proof
costs a build and a reverted commit, and it was not spent on cut night.

ALSO LOGGED, not mine to do: the peer series (32 commits, 18 rows, 16 measured) rides tonight's cut only if it is on
main and green by 19:40, with 3952 Red-Eyes Dark Dragoon and 3935 Phantom of Yubel held back; and the census
fixture trap is now register entry 68 - a fixture that embeds what it measures reports the past with full
confidence (zz_all95.json returned the pre-cluster table exactly, 10 twins differing once rebuilt).

## 11.166 17:20. THE FACE-HOLD FIX IS ALREADY IN 1.7.7 AS 71a9206b, AND ITS CELL IS GREEN ON THE LANDED TREE.

face_hold_settled_frame.patch (md5 3757ddd7, from commit f48e6a11 in a sandbox with no push credential) does NOT
APPLY and does not need to: `git apply --check` fails at autoload/card_db.gd:717 and at the test file's first line,
because the change is already on main as 71a9206b "card_db: the anti-blank face hold is released after a settled
frame, not at the top of a call" - 2 files, 247 insertions, 32 deletions, with _face_hold_defer_frame and
face_hold_release_mode = "settled" in the file, and tests/card_db/face_hold_release_test.gd tracked. No hand-merge
was attempted, per the rule that a hand-merge in a file drawn on every card in the collection is a blank face on a
phone.

ANCESTRY, BOTH WAYS: 71a9206b is an ancestor of main AND an ancestor of 15353acd, the tree 1.7.7 was cut from. So
the leak fix SHIPPED IN 1.7.7 and the player already has it. Nothing rides tonight's build from this patch.

THE CELL RUN ON THE LANDED TREE (mine, at e5c27cef, xvfb + opengl3, real pack), RESULT GREEN fails=0, EXIT 0, with
both must-fail arms in the same run:
  HOLD / WINDOW arms pass - 20 holds during the pending window, a spent frame keeps the held face 20 of 20
    (budget=3 reads held_face=19 of 20 on one id, which is the partly-spent case the cell names).
  RESIDENCY armed=200 armed_tex=32.88 -> passes=10 holds_after=0 tex_after=14.49, "the table is empty once a frame
    settles".
  MUST-FAIL, release off: armed=200 armed_tex=33.55 holds_after=200 tex_after=33.55 - every hold still there, and
    MEMORY release_on=14.49 release_off=33.55 baseline=9.40.
  MUST-FAIL, yesterday's per-call shape: budget=0 held_face=0 of 20, holds=0, and every id draws sig 200x290:6c87b400
    - the same fallback signature measured at 12:57 - "the pending window draws the empty frame".
So the fix's own guarantee is witnessed on main, and the shape it replaced is a switch the cell drives, which means
that regression cannot return unnoticed.

TWO SHAS, ONE CHANGE, FOR THE THIRD TIME TONIGHT: f48e6a11 in the lane's sandbox and 71a9206b on main are the same
fix, and the patch was cut from the one that never got a credential. This is trap 67's fourth check doing its job
in the field rather than in the abstract: when the shas differ, compare content before calling it a discrepancy.

## 11.167 17:47. joey_cmd LANDED AS 2b3cf5c4, WITH A CAVEAT IT EXPOSES AND DOES NOT FIX.

2b3cf5c4 - the joey-only `joey_cmd` act: one native command by opcode, records armed with f5b7c50(0) (the same
snapshot the 0x30 command takes), a `pre_pair` for the damage pair the command reads at its top, then the queue it
emits drained. One file, +100, harness-only, post-image md5 7db6ac510c534ac61346849398ebea6d @21,240 lines, and the
trailer of a run on that tree prints HARNESS md5=7db6ac51. Loads and reaches a cell: zz_2554_seat1, 1 executed, 0
failed, EXIT 0. It exists because st_native is a Core-memory act the harness refuses on --game=joey by name (R-EK),
so the Pumpking 98 row could not be measured at all.

THE CAVEAT IT EXPOSES, reported by the lane that wrote it and NOT fixed here: with inject_dialog armed, a cell that
also declares an answer for the card's own question in the same array gets the same window answered twice - the
array credit lands, then the scalar default answers again ("dialog opened with no declared answer left; answered 1
(the scalar) by default") - and the cell is refused R-DU for the unused declaration. It only shows when a synthetic
dialog and a card question share one answers array, which is exactly the shape a deferral cell needs, so the next
person hits it first run. The fix is small (take from the array, do not fall back to the scalar when a declaration
exists for that window) and the lane is cutting it as its own patch; it must NOT be hand-rolled into joey_cmd.
Written up as trap register entry 69 so the next reader does not read the refusal as their own mistake.

ALSO CARRIED, from the same lane and still true: there is no reader in _query for the 0xa57850 / 0xa57860 record
pair, so a 0x31 cell can drive the command but cannot claim what it did. Main has since decided that reader is NOT
to be built until f413ba0 is ported - a number no player can observe and nothing acts on is a decoration with a
green on it.

## 11.168 18:14. LEDGER DELTA: BOTH PLAYER-FEELABLE ITEMS ARE NOW IN MAIN AND IN NO BUILD.

1. JOEY DEFERRAL - LANDED 1efdbe3f, product, in no build. In Joey mode a card asking a yes/no while the engine's own
message was on screen was answered for the player and the effect resolved on the automatic branch. One file,
joey_presentation_adapter.gd +31/-2: open_custom_prompt queues with turn and phase, and answer_dialog's NATIVE branch
drains the queue - the part that mattered, since the custom branch always drained it and the native one never did.
The cell that proves it (zz_2660_prompt_opened_joey cell 1) is GREEN with prompt_opened 1 and the log printing
"ASK DEFERRED (joey) turn=1 phase=2"; the no-dialog control is GREEN both ways. 2 scenarios 0 failed EXIT 0. Its
harness key landed beside it as 47cb50cf (the 135-line cut, superseding the 112-line cut in d84f1ead).
NOT YET MEASURED: four cells in joey_flute4 and leg_joey compared with no change either way because none has a native
message up; seven more joey fixtures with allow_open_prompt/needs_prompt are owed as a before/after diff.

2. 2683 WINGED KURIBOH LV6 SECOND CLAUSE - LANDED a3c5689d, product, in no build. The card was in the game and its
printed Tribute-destroy-burn did nothing: no arm existed. +69 lines in custom_effects_monsters_1.gd, with an ATTACK
ARM and a CHAIN ARM, both gated as printed. Measured here: 8 scenarios 0 failed EXIT 0, two claim cells GREEN and all
six controls GREEN as must-fail arms, including the one that asserts the burn of the ATK ON THE BOARD (3500) instead
of its printed value and must fail - that is the arm that proves the number is the card's. The lane's baseline with
these lines reverted is red on both claims. Its lane note is committed as written, "NOT COMMITTED, NOT PUSHED" and
all, because the commit is the answer to that line rather than a reason to edit it.

3. STATIC WITNESS CENSUS, clusters 1-4 closed: 73 GREEN / 18 UNMEASURED / 4 REFUSED with coverage-subset 17 at
15353acd, now 89 / 2 / 4 with coverage-subset 0 at 4942dae5. QUOTE IT AS 87 OF 89, never 89: two of the greens are
block-skipped (fusion_gate_mask #3, zz_crystal_3924 #2) and one witnessed cell is refused. Patches 7ecc4cd2 (cluster
1) and c3d5f27f (clusters 2-4), fixture-only, in no build and nothing a player feels.

WHAT c3d5f27f's TITLE DOES AND DOES NOT SAY, written beside the sha on 2026-12-15 rather than in rewritten history. The title - "each twin now declares the key its claim actually rests on" - is true of DECLARING and was never true of FAILING. At the census on 4942dae5, 10 of the 89 cells that name a witness left a key the claim rests on that the twin did not go red on. Two of the ten were the DIFFER cells, drain_3243_treated_as #6 TA-D NAME and zz_listreader_ctl #2 LISTREAD, where the twin failed only keys that are not the load-bearing one; both were re-cut and re-run GREEN on 7c4ba097 and are on main in affd3de7, which is the patch that was sitting unlanded in /downloads. The other eight are the PARTIAL cells and are still open: drain_3243 #1, hero97_fountain #4, hero_inert8 #13, pumpking_98_castle #1/#3/#5, yubel_battle #2, zz_hero_poison_rose_3272 #1. So read the sha as "each twin declares the key", and read the per-cell table in witness_residual_89_on_4942dae5.md for what actually went red. 89 is cells-with-a-witness and not a coverage number: quote 87 of 89.

RE-RUN ON TODAY'S TIP, 2026-12-15, on driver 855d599b / 23,051 lines with the pack at 928 rows. zz_listreader_ctl.json 3/3 GREEN and the mutant's five keys all fail (listopen, listcount, listloc, listrow.0, listkind), so the closed-value fix is witnessed on this driver and not only on the one it was cut against. drain_3243_treated_as.json: all ten cells GREEN, but split across two processes - nine in one run that outran my 112 s wall clock before TA-F started, and TA-F on its own with --only=TA-F. So the file has not been run end to end in ONE process since the driver moved; the landing-time 10/10 in one process was on 707eea5c, which is 1,394 lines behind today's driver.

4. CLOUD SAVE: the Google question is answered and needs no work from him - the relay does the OAuth itself and is
live (e19a10f7, health 2.3.1), and the APK never talks to Google, so there is no Cloud project, no Play Console and no
key work. What remains on that row is code: the gist sync comes out in the same change as its replacement and has not
been written.

NOTHING HERE IS STRUCK. Items 1 and 2 are the two a player can feel, and they are the pair a build should carry.

## 11.169 19:10. CORRECTION: THE SEAT FIX IS IN 1.7.8, NOT IN 1.7.7 - AND THE RELEASE COMMIT BODY SAYS OTHERWISE.

`git merge-base --is-ancestor 3e264cb0 7c4ba097` returns true, so the five-site pile-menu seat fix IS an ancestor of the
tree 1.7.8 was cut on and 1.7.8 carries it. `git merge-base --is-ancestor 3e264cb0 15353acd` returns FALSE: 3e264cb0
was committed 16:36:26 and 15353acd at 15:26:11, so 1.7.7 does NOT contain it, and the 1.7.8 tree's copy of
duel_port_m.gd is the only one with `f5710d0(1 - p, 0, index)` at :1033 (the 1.7.7 tree still has the old
`p == 0 and index != 0` gate).

TWO PLACES I SAID THE OPPOSITE, and they are both mine:
- the 1.7.8 release commit body (8390010c) lists the seat fix under "Already in 1.7.7 and NOT in this build's delta".
  That is wrong and it cannot be amended, because amending a pushed commit needs a force-push. This entry is the
  correction of record; the two lines that are right in that body stay right - the type 8/9 auto-end fix (bfcb2c6e)
  and the card-face release (71a9206b) ARE in 1.7.7 and are not in 1.7.8's delta.
- my 18:09 report to main repeated the same error in the same words.

WHAT IS TRUE: 1.7.8 is the FIRST build that carries the seat fix, and it is the third player-feelable item in it,
alongside the Joey deferral (1efdbe3f) and 2683's second clause (a3c5689d). The two symptoms it addresses are his own
reports: the Extra Deck contact offer not appearing when the pile belongs to the player on the far side of the table,
and the Graveyard menu row missing for that same seat. Proven with four cells on the real pack - both rows read
mask=0x400 / 0x8 with cursor_action=11 / 4 at seat 0 AND seat 1, seat 0 unchanged - and NOT measured on his device.

## 11.170 05:20. LEDGER PASS: 1.8.9 STAGED, THE GREEN MARK REVERTED, THE REST HARNESS-ONLY.

1. CUT AND STAGED, NOT YET DELIVERED - 1.8.9, release commit 9454f6c9, code 97213298, sha256 90a18241c1a4d68466c33da1d1dfa9e16dd73fc427d0cbe67115c37b0ad8801f, size 127,649,166, cert 5e1946af
(same cert as 1.8.5 through 1.8.8). Feed commit 596f1387 serves it; versioned assets are 1.8.5 through 1.8.9. Out at 09:00 under anchor 121808284. TWO THINGS A PLAYER FEELS, both proved by hashing the compiled
.gdc out of the APK against 1.8.8:
   - 3159 Stratos, two defects in one card (a8b20e6d). Its search and its destroy cap filtered through ELEMENTAL_HERO_IDS while the card prints "HERO": HERO_IDS holds 121 ids, 44 of them HERO but not Elemental
     HERO (Vision HERO Vyon 3612, Destiny HERO - Plasma, Masked HERO Dian), so those could not be added and did not count toward the cap. And the destroy loop re-read the board after each destroy_zone, so with
     two Elemental HEROs beside him the printed cap of two destroyed ONE. Both measured: 5 cells rc 0, the search cell green with Vyon added and the cap-2 cell green with both set cards gone.
   - The detail panel box height (004a7340). The box reserved LINE (13 px) per wrapped line while the font advances 21 px at FONT_SIZE, so every line was 8 px short and a long Arabic entry ran onto the box's
     bottom border and behind the OK button. Measured on the longest sentence in the table (id 4206, 6 wrapped lines): _text_height 78 -> 126, box 156 -> 195, the last line now reads in full above the button.
2. BUILT, MEASURED, REVERTED - THE EXTRA DECK GREEN MARK (b4fe4e02, second pass 2fe9948c, reverted in def23c0f). DO NOT REBUILD IT WITH THIS IDIOM. It drew the pile's own card back again, ADD-blended and tinted
green, to say "something in here can be summoned". On the frame it is a slightly lighter, slightly warmer card back: measured over the 66x88 crop, ON (0.580, 0.532, 0.329) against OFF (0.559, 0.490, 0.319),
a +0.042 lift in green. Additive green over a bright brown back lifts every channel, so it cannot read as green whatever the alpha - 0.18 to 0.45 was already the second attempt, and z_index 1 and the card
back itself were already in place. It also cost an additive 50x72 redraw every frame on a pile that is on screen in every duel. If an indicator is ever wanted it has to be a discrete element, not a wash over
art, and that is a design question rather than a fix. WHAT DID LAND AND STAYS: Duel.extra_deck_summonable (the state reader, cells 3F and 3G assert it: true with Guardian Slime 2588 out, false on the same turn
2554 leaves, false with nothing to fuse with), the extra_mark op, and the shot op with its crop-origin fix (a centred Sprite2D's get_rect() starts at -size/2; taking only its size put every crop 25x36 px off the
sprite it aimed at). The PICKER half is separate and did land earlier as 68e27339 and shipped in 1.8.7 - the pile menu still offers the summon.
3. HARNESS ONLY, IN NO BUILD, NOTHING A PLAYER FEELS - 3202 Inferno (Damage Step +1000 against WATER, twin against EARTH Clayman) and 3272 Poison Rose (battle-damage ATK/DEF gain, twin with no damage), plus the
rest of tonight's HERO corpus work: 2567 Tempest's card -> stamp link, 3203 Terra Firma's four cells (ATK clause, its twin, and the fusion arrival with its own twin), 3174 Blazeman's once-per-turn mutant/claim/
witness trio, 2556 Bubbleman's one-card Special Summon with a hand-of-two twin, 3166 Captain Gold's discard-to-search with a refusal witness, 3235 Necroid Shaman's two code-chosen picks recorded as declared
findings (the fix is written and deliberately NOT shipped: the summon hook has no local human to ask, so it would change CPU behaviour with nothing able to witness it), and the matrix rows for all of them.

NOTHING IS STRUCK. Nothing has shipped to him since 1.8.8; 1.8.9 is the next thing he receives.

## 11.171 05:43. A STOPPED PATCH IS NOT A LANDED ONE - AND THE TWO ROWS IT LEFT FALSE ARE NOW BACKED.

`hero3205_gate.json` and `hero3228_rider.json` were named TWICE EACH in this matrix on main and existed nowhere: not tracked, not in `git log --all`, not on disk. They came in patches ee3bf80c and a4916bca, each with a doc hunk that failed on the md pre-image; the stop was reported and the CELL HALVES WERE LEFT UNLANDED. The rows then arrived by the combined docs re-cut, so the matrix described two files that were never on the tree. Second time tonight this happened.

THE RULE, for whoever reads this next: when a multi-file patch stops on one hunk, the other halves still have to be landed (`git apply --include='*<file>'`) or the rows they back are false. Reporting the stop does not make the tree consistent with the docs, and a green row is not evidence that its cell exists - only that someone wrote the row.

FIXED IN d70004f6: both cells landed in the order the matrix reads them, gate then rider, md untouched and proved so - blob `bc9d7ae4` byte-identical before and after. Ran on this tree: hero3205_gate 2 scenarios 0 failed EXIT 0, hero3228_rider 2 scenarios 0 failed EXIT 0, refused_by_rule all zero on both. The rows are now backed by cells that exist and pass.

SAME CLASS OF GAP, STILL OPEN: the 3235 fix is written and deliberately not shipped (nothing can witness it), and the 2660 cell was REFUSED by the lane as R-AA rather than left standing - both correct, both recorded so a later reader does not read them as oversight.

## 11.172 05:53. THE LEDGER AND THE TREE DISAGREE IN TWO DIRECTIONS, AND TONIGHT BOTH HAPPENED.

Write these as a pair, because they are one failure with two faces: the docs claiming a measurement the tree does not have. Which way round it happens decides who gets hurt.

FIRST DIRECTION, A CELL THAT DOES NOT EXIST: `hero3205_gate.json` and `hero3228_rider.json` were named twice each in this matrix and existed nowhere - not tracked, not in `git log --all`, not on disk. Both arrived inside patches whose doc hunk failed on the md pre-image, and the stop was reported while the cell halves were left unlanded. FIXED in d70004f6 (landed with `git apply --include`, md blob byte-identical bc9d7ae4 before and after, both files 2 scenarios 0 failed EXIT 0). A STOPPED PATCH IS NOT A LANDED ONE.

SECOND DIRECTION, A CELL THAT EXISTS AND IS RED UNDER A ROW THAT SAYS YES: 3153 Lady Heat, 3264 Cosmo Neos and 3268 Nebula Neos all read "yes" while their cells had been red since af659ac1 - the End Phase act's single 400-frame idle became a per-frame loop, the engine takes two more End Phases inside the window, and `probe_ep_tick.json` reads "EP ENTRIES declared=1 produced=3" with LP 5600 / 7200 / 6800 where the cells assert 7600 / 8000 / 7800. 3206 Neo Bubbleman's NAME clause read like coverage while `hero_3206_skilldrain_name_witness.json` returns REFUSED R-GA (guards=1 arms=0). CORRECTED in a8911a05, and both verdicts re-run on that tip before the commit.

WHY THE SECOND IS WORSE: a missing cell leaves a reader with nothing to check, so he goes looking. A stale yes leaves a cell sitting right there that he trusts without opening, and it is red. The green row is the reason he never opens it.

RULE FOR THE NEXT PERSON: verify the row against the cell, not the cell's existence, and not the row's confidence. A row that reads red is a claim too - run it before writing it down.

## 11.173 07:21. THE 1.8.9 LINE MOVED: THREE PLAYER-FACING CHANGES, FIVE HARNESS ONES, AND A BUILD THAT IS STILL HELD.

Landed on main since the 1.8.9 build line (9454f6c9), in order. Tip is 4d4b4b1a. THREE of these are player-facing and go into the next build. The rest are harness: none of them is something he will feel, and none of them may be described to him as a fix.

PLAYER-FACING.

- 5e01e113 - 3707 Masked HERO Fountain clause 2: Sets a Mask Change from the Deck or GY when the card is sent there by a card effect. One file, +26 lines in custom_effects_monsters_2.gd, on the on_sent_to_gy hook with hopt slot 1 and the pile question when both piles hold one. Its cell, hero_3707_clause2.json (2c11f6cc), is judged green with both keys as deltas, and the static gate passed.

- 518f7167 - the duel dialog box stops repainting itself every display frame when nothing moved: a settled prompt went from 120 redraws over 120 frames to 0, while the open, the press feedback, the pointer glide, the joey icon animation and Kaiba's option rows all still repaint. The witness is a six-arm cell whose IDLE arm goes 120 draws and FAILS with the gate reverted. It runs under xvfb with Godot 4.7.2 and the opengl3 driver.

- fe922176 - the legality gate only tested spell speed when a chain existed, so a speed-1 Spell was legal on the opponent's turn by construction. One guard in f551a40: empty chain, speed <= 1, turn player is not the activator, refuse. This is the root of his "the CPU plays spells and traps wrong". Static gate green, and the formal pair is at 947dd448.

HARNESS, NOT PLAYER-FACING.

- ee084464 - setup_consumes: a fixture declares the ONE card the setup pass is expected to consume, suppressing exactly two setup-integrity guards and printing on the verdict line whenever it fired. Before this, any cell whose setup pass consumed a declared card was refused before its act ran, so a whole class of defect could not be measured. Pair: cpu_evac_pair.json.

- ed1ce003 - PF-STATIC-WITNESS exempts a cell that declares expect_fail, because a control that must fail is its own witness and requiring the witness to name a witness is circular. MEASURED ON THE TIP, not inherited: the preflight walk (`--preflight=res://tests/duel_harness`) validated 1,662 files and 6,198 cells (3 more files skipped as non-fixtures). 454 files and 720 cells are exempted. 84 files and 136 cells still refuse, and every one of those 136 was read back against its own fixture: NONE of them declares expect_fail. The lane's figure was 376 of 5,872, taken on the worktree that is 148 files off main, so the two are not comparable and the numbers here are the figure of record. The walk itself exits rc=2 on two rejects that have nothing to do with this change (sp2_b16.json and sp2_b6.json, a filler-hand key), which is the census refusing rather than a cell verdict.

- 947dd448 - panel_cpu: a step that presses the phase panel the way the client does, because state 5 returns done only on a press and a no-input pump can never leave it. That means every CPU main-phase cell before tonight measured a machine that never reached the main phase. Landed with cpu_legality_pair.json, whose witness asserts the OLD behaviour (the Spell spent) so its failure is the mutation the claim rests on.

- 5801b507 - pick_yes: a row window's Yes gets its own key with a default of 1, read where the row is written, because `answers` is one ordered array spent window by window and cannot carry a row's Yes. Inertness is proven statically: no fixture declared pick_yes before this one. Fixture: hero_3618_zone_pick.json.

- 4d4b4b1a - the harness README section on the rule the above was made under: a declaration key is spent by the window that reads it, so when a window needs a value no key carries, add a key with a default rather than borrow one.

OPEN, AND THE REASON THE BUILD IS STILL HELD - not done, do not read them as oversight.

- The corpus verdict delta for fe922176 has not run. The guard is on main with its static gate green, but no corpus pass has confirmed that no other cell's verdict moved.

- Every census number the CPU lane reported tonight was measured on a worktree 148 files off main (932 insertions, 17,691 deletions). None of it is quoted until it runs on the tip.

- Unaffected by that, and already measured here: the guard itself, the Book of Moon quick-play read and the Lightning Vortex red-before, because those come off the LEGAL print and the board and need no panel_cpu.

## 11.174 07:22. THE OTHER THIRTY-ODD COMMITS SINCE THE 1.8.9 LINE: ALL HARNESS AND DOCS, NONE OF IT PLAYER-FACING.

11.173 lists the three player-facing changes and the five harness changes that were asked for by name. It is not the whole window. `git log 9454f6c9..HEAD` is 65 commits, so a reader comparing this file against the log would find the rest missing and have to guess what they were. They are listed here so nothing has to be guessed.

THOSE COMMITS ARE ON MAIN AND THEY ARE REAL WORK, BUT NONE OF THEM CHANGES WHAT HE FEELS WHEN HE PLAYS. Their absence from 11.173 is not an omission and their presence here is not a promise of a build. That distinction is the reason the two entries are separate.

THE END PHASE ACT AND ITS FAMILY, all harness:
- b1220e3c - the End Phase tick is bounded by the phase it was delivered in rather than by an entry count; probe_ep_guard.json landed with it.
- 7c9f6034 + 7d2e1169 - the first cells written against that act: 3211 Magma Neos and 3261 Air Neos, with rows.
- 1052cfb6 + 2f783ec4 - 3221 Storm Neos' Deck rider and 3226 Flare Neos' missing twins, with rows.
- f8be240c - the 3221 row stops claiming the Deck as the proven destination (the cell rules out field, hand and Graveyard, not the banish pile).
- d5c3aa59 + 69ffc9ca - the last five Neo-Spacian End Phase cells (3210, 3222, 3223, 3224, 3225), with rows.
- 8d35eb25 - the two static End Phase cells get their mutant witness (WITNESS #0 on p1.lp).
- 79c4f1dd - the 3153 row stops calling two of its cells unmeasured.
- 094d6530 - the three End-Phase rows stop claiming RED on the tip (3153, 3264, 3268).

CARD CELLS AND ROWS, harness and docs:
- 5eeb4df6 + 2cf5d7e6 - 3261 Air Neos' contact-fusion recipe, measured for the first time, with its row.
- e308415d + abdbfc90 - 3270 Ice Edge's Set-card claim gets its face-up twin, with its row.
- ce0de608 - the custom_yes branch: a custom yes/no is answered inside the act that opened it.
- 9bfdb849 - the 2660 cells that give that branch its witness (atk_lp 5500 = 8000 - (7000 - 4500); standby 6000).
- 128e2135 - 3225's claim asserts the Set is face-down, not merely out of Attack Position.
- 57e1f5f9 + 05ef4e80 - 3183 Wake Up's burn twin (the burn tracks the ORIGINAL ATK), and the 3269 row pointer.
- ecbbbd97 - the 3263 control in lane_hero2534_i becomes record-only, so a clean file stops exiting 4.
- aa6fd59f - the 3183 POST-FIX cell stops declaring a pick the card never opens (a leftover list_picks was refusing it R-UA).
- 386bbe1a - 2554's clause 3 becomes a predicate claim with a mutant twin; the card is NOT defective.
- 172aec81 + c716c88d + 6d02f174 - 3147 Mariner's static claim fixed the correct way (twin first, named, same keys), its row, and the cross-reference to 3148 as the other remediation route.
- 71de1d4f + 0c31b390 - 3148 Phoenix Enforcer measured with a real attack act, and its row.
- 004bd529 + 59050137 - the 3157 row says NOT A YES, and its code citation is corrected to custom_effects_monsters_2.gd:6198.
- cbd6974e - the 3293 row stops claiming a yes that two wholly refused files never measured.
- daa87a74 + 42a7d443, 2ffb62e3 + 0dea601d, 66fb97c9 + b1d8b446, bdbaf0b8 + 6c65655b - the 3166, 3235, 3174 and 3202/3272 cells and rows.
- 4d609af4 + a8911a05 - 3182 Sunrise, and three rows corrected DOWNWARD.
- 00f3ab1c + bb87d74a - 3149 Bladedge's file stops being refused, and its row.
- d70004f6 - the two cells the matrix already named, landed from the patches that had been stopped.

HARNESS INSTRUMENT WORK AND THE EXTRA DECK MARK CHAIN, all harness:
- 3b0bf8ab - the prot act pumps its own declared answer, and the README records the five traps.
- b4fe4e02, 3505afdb, 8f329b23, 8e7965f0, a30bb943, 2fe9948c, def23c0f - the Extra Deck green mark: built, shot-op'd, cropped, re-counted, redrawn, and REVERTED. It was never published and it must not be rebuilt with that idiom.

LEDGER: 373024b4, 9c89263a, 301d6d80 and 91718910 are the 11.170 to 11.173 entries themselves.

## 11.175 07:42. 1.8.10 IS SHIPPED. THE THREE ITEMS 11.173 LISTED ARE DONE, AND THE SET-PATH ROW IS IN.

THE BUILD. Run 49220415296, head 4523c62e, conclusion success. Read out of the artifact, not off the log: v1.8.10-ʂĦαdow-android, version code 97226508, 127,653,262 bytes, sha256 4e3b9bd0b204d062678ec125ffa3e1041e07e5909f8819e4b1e37afb4bbcd0d8, package com.powerofchaos.arabic.edition, cert 5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60. Counter 55 -> 56, and --write does NOT touch build_counter.txt, so the counter is written by hand and --check is what proves the three copies agree.

THE THREE PLAYER-FACING ITEMS FROM 11.173, NOW SHIPPED IN 1.8.10:
- The CPU no longer plays a speed-1 Spell on the player's turn (fe922176). DONE in 1.8.10.
- The duel dialog box repaints only when something it draws has moved, 120 redraws over 120 frames -> 0 (518f7167). DONE in 1.8.10.
- 3707 Masked HERO Fountain clause 2 Sets a Mask Change from the Deck or GY when it is sent there by a card effect (5e01e113 + 2c11f6cc). DONE in 1.8.10.
NOT in 1.8.10 and still open: the two stability defects from his 06:48 report, the text jitter between turns and the summon-time image glitch. They belong to the duel-stability lane. The build must not be described as a stability fix.

PROOF THE BUILD CARRIES THEM, and this is the shape to use from now on: the compiled .gdc out of each APK, 1.8.9 (sha 90a18241) against 1.8.10. duel_port_h.gdc DIFFERS (147,196 B vs 146,624), duel_dialog_window.gdc DIFFERS (108,408 vs 106,660), custom_effects_monsters_2.gdc DIFFERS (657,016 vs 653,776), and duel_decl.gdc is BYTE-IDENTICAL as the control. Without the control, "differs" only proves it is not the last build.

THE PRE-FLIGHT THAT GOES WITH IT, my own walk on 4523c62e: files=1664 cells=6205 rejects=0, record=327, skipped_files=3, and the walk exits 0 end to end for the first time tonight. CORRECTED 2026-12-14 08:02: those 1,664 files and 6,205 cells were a WORKTREE count, not the tree's - the landing worktree was carrying 39 untracked zz_* probe fixtures that are not in the repo, and the walk reads res:// so it counted them. The same walk on a tree with nothing untracked reports files=1,632 cells=6,124 rejects=0 record=326 skipped_files=3. Same verdicts, wrong denominator: the number above is the worktree's and 1,632/6,124 is the repo's. Getting it there took four fixture fixes, none of which was a card defect:
- PF24 (sp2_b16, sp2_b6): two Spiritualism cells asserted p1.hand.has:2521 and 2521 is a filler the opening draw puts in every hand, so the read was true before the act. b16's cell also had its designate click on pick_loc 0, p0's OWN monster zone, so it never designated the opponent's card at all. Re-pointed at card 300 with pick_p 1 / pick_loc 5, GREEN. b6's hand_activate twin DELETED: sp2_b7's twin on that route is REFUSED R-DU, so re-pointing would only have bought a red that blames the route.
- The finding that goes with it, and it is the strongest instance of why the audit row exists: THERE WAS NO GREEN MEASUREMENT OF SPIRITUALISM'S RETURN ANYWHERE ON THIS TIP BEFORE THAT COMMIT. sp2_b7 refused R-DU, sp2_b17 was red for the same aim bug, and now b16 is the only cell that shows the card works.
- sp2_b17: the same aim bug, fixed the same way, GREEN.
- redeyes.json, three cells REFUSED R-DU: NOT a board that could not activate, whatever the "act REFUSED (can_activate=false)" line said - that line is printed by the file's designed negative controls. All three said can_activate=true, resolved=true, and did what their names say; the only wrong thing was a declared list_picks with no list window to consume it. Removed; the second Black Stone cell also had no expect at all, so it could not have measured anything even had it run, and now asserts the tribute's cost and the Red-Eyes it fetches. 16/16 GREEN, EXIT 0.

THE SET-PATH ROW. A Trap from the CPU's hand is SET at state=8 turn=0 tp=1, bit8=0 (the SET arm of 0xc5), cmd_c=0, zone_b=5, and steps 0..4 agree. Measured, not quoted: setpath_one.json with CPU_DIAG=1 on ef6ca1d5 prints

  C5 p=1 card=2521 zone_b=5 bit8=0 cmd_c=0 state=8 turn=0 tp=1 step=0   (steps 1..4 identical)

and the same fixture without CPU_DIAG prints no C5 line and still exits 0, so the instrument is proven both ways. THE PRINT IS CPU_DIAG-GATED: it lives at the top of f405950 (game/duel/core/duel_cmds.gd), 7 lines, inert unless CPU_DIAG=1. It is the only funnel that can say which window set a card, because the set path never goes through present(). Before ef6ca1d5 the five lines were quoted from a print the lane kept uncommitted in its own worktree; that is why a grep of main found no print site, and the row cites the board until the print existed and the print now.
setpath_six.json is on main as the six-trap version of the same measurement, with setup_consumes naming the Trap each cell's setup pass spends - without it all six refuse R-GA "board-not-loaded-the-fixture-declares", because the setup sets the declared hand card into the S/T zone before the hand check runs.

THE FEED. update-feed head 2d6378d4 carries version 1.8.10-ʂĦαdow-android, version_code 97226508, url .../latest-build/PowerOfChaos-Android.apk, and the three approved note lines. The raw URL the game fetches still served 1.8.9 at 07:43 - the branch-name ref is cached at the edge even though the same file fetched at the commit SHA serves 1.8.10. An install on 1.8.10 is offered nothing wrong (97226508 is newer than the cached 97213298); an install on 1.8.9 does not see the notice until the edge refreshes. Watch the raw URL; do not confirm the flip from the publish script's own read.

## 11.176 08:02. 1.9.1 SHIPPED, THE UPDATE DOWNLOADER IS IN, AND THE WALK CAN NO LONGER COUNT A WORKTREE AS THE TREE.

1.9.1, run 49222669293, head 06112e55, counter 56 -> 57. Read out of the APK: v1.9.1-ʂĦαdow-android, code 97227580, 127,657,358 bytes, sha256 fbec3b20a8b6945c48dbb4f3551939ae058752746b9ea4248e657f07dc583664, cert 5e1946af... Four commits carried it, each its own revert unit: e44ebc5d (the publisher writes sha256 and size and refuses to publish without a size), 985c5572 (the app downloads the update itself, resumes a cut transfer, verifies before handing over, falls back to the browser when the feed has no hash), 8913a5a6 (the cell and its faulty server), 83b88137 (docs).
The in-app download takes effect from the build AFTER 1.9.1, because 1.9.1 is the build that has to carry the downloader before it can download anything. The feed this cut wrote is the first with sha256 and size in it.

THE .gdc PROOF, and the shape to keep: update_feed.gdc DIFFERS (29,412 B) and release_footer.gdc DIFFERS (41,376 B) against 1.8.10, duel_decl.gdc is BYTE-IDENTICAL (never touched in either build), and duel_port_h.gdc is BYTE-IDENTICAL having DIFFERED between 1.8.9 and 1.8.10. Two controls, and the second is the strong one: a file that changed last time and did not change this time reads as unchanged, which "a new build exists" cannot fake.

1.9.2, run 49228532801, head 0e9d7409, counter 57 -> 58: v1.9.2-ʂĦαdow-android, code 97230312, 127,657,358 bytes, sha256 261a519a9cc00b8689cc8d772ccbd2ee96c135ca0372a52b23683dbd66bdd19b. Carries the 2611 fix (c687161d): the arm adds the pack's 500 again, and hero_2611_scorpion_atk.json is GREEN at 2000 -> 2500 and RED at 2300 with 300 put back. .gdc: custom_effects_monsters_1 DIFFERS, and update_feed / release_footer / duel_decl are all byte-identical - the two that moved in 1.9.1 as controls, plus the standing one.
SIZE DID NOT MOVE AND THAT PROVES NOTHING EITHER WAY: 1.9.2 is 127,657,358 bytes, exactly 1.9.1's size, with a different sha256. Every build from 1.8.1 to 1.8.9 was one of two sizes, and now two builds in a row share a size and differ in content. Size is not a signal in either direction; the sha256 and the .gdc list are.

THE UPDATE DOWNLOAD CELL, four scenarios: clean 3 ranges / install=1 / sha_ok=true; cut 4 requests, the second range repeated then continued from 2,097,152 and not 0; poison 6 requests, three then the same three from 0; unverifiable 0 apk_requests, 1 browser hand-off, detail=feed_has_no_sha256. What it does NOT prove: the installer is injected, so it shows only that a verified file is handed over, not that Android opens it on a device.

THREE HARNESS PATCHES, 550c477f, cab254c7, f3c8a0b4, and the walk before/after on a clean tree:
  before (06112e55)  files=1632 cells=6124 rejects=0 record=326 skipped_files=3
  after  (f3c8a0b4)  files=1633 cells=6127 rejects=0 record=326 skipped_files=3
One new file and its three cells; rejects, record and every other count identical; EXIT 0 both times. NO CELL WENT GREEN TO RED. The reasoning, so the next reader does not have to re-derive it: patch 1's assertion expression is unchanged for every existing cell (ca_off if ca_engine else ca_ok), its new step op is a name no existing cell uses, patch 2 is a static census, and patch 3 only ADDS credit to the R-AA ledger - it can turn a refusal into a verdict and cannot turn a pass into a failure. The one verdict that moved is sp2_b35.json's 1421 cell, REFUSED -> GREEN with "CREDIT discard_pick landed on dlg:msg=235/type=8", asserted+2; its file's other two cells (2830 RED, 1157 refused) are unchanged and are not ours.
PF-POSITION-NAME still prints for 67 cells across 56 files (counted from the walk log, not estimated), and that is the ROW LIST, not the fix having failed: those cells name a defence position in their name and set none anywhere in their declaration, which is a real thing to repair one row at a time and is a lane's work. What patch 2 removed is the FALSE POSITIVE - a cell that does set the position, inside a step - and the test of that is peer_gate_hook_pair.json, which printed the line before the patch, prints none after it, and still runs 3/3, so the file is still scanned. A reader who sees the line for those 56 files should read it as 67 cells to fix, not as a census that stopped working.

THE WALK INSTRUMENT, tools/corpus_walk.py. The harness reads res://, so it counts whatever the worktree holds; that is how 1,664/6,205 got quoted as the repo's. The wrapper compares on-disk fixtures against git ls-files and REFUSES (rc=2, naming each file) when any fixture is untracked; --allow-untracked runs anyway and labels the headline WORKTREE so a reader cannot mistake one for the other. Proven both ways: with one probe present it refused and named it, with none it printed "CORPUS WALK TREE files=1633 cells=6127 rejects=0".

TRAP, and it cost a minute: this repo TRACKS 286 zz_* fixture files, so `rm -f game/tests/duel_harness/zz_*.json` deletes 266 tracked fixtures, not the untracked probes it looks like it targets. Nothing landed - git checkout restored them and the tree was verified clean - but a lane that runs that glob and then commits would land a 266-file deletion that reads like a corpus cleanup.

## 11.177 09:22. FOUR THINGS FROM THE HAND ROW THAT ARE NOT FIXES, RECORDED SO THE NEXT LANE STARTS WHERE THIS ONE STOPPED.

1. THE HAND COUNT CAN RUN AHEAD OF THE HAND, MEASURED. 0xce (f54aa50, duel_port_d.gd:689-708) zeroes the hand slot and presents the move in step 1, and compacts in step 2 only when b != 0 (:700-701), with no guard for b == 0 - unlike 0xc1, which returns at the top of the handler when b == 0 (:626-627). So each 0xce with b == 0 removes a card and leaves a hole the count still includes. Measured: hand of four, holes accumulated with no compaction between, count stays 4 while the drawn cards go 3, 2, 1, 0. The presentation follows memory_hand (the cards), not the count, so the row shrinks while the engine still counts a full hand. It is the binary's own behaviour reproduced faithfully - the port's comment says "compacta si b != 0" - so the window is inherited, not introduced. Whether the engine's stream sends 0xce with b == 0 repeatedly is still unproven and needs a log from his device.

2. THE SETTINGS DIAGNOSTICS ROW IS THE FIRST ROUTE FROM HIS DEVICE TO US. project.godot:59 sets file_logging on for Android (the .pc override is false), print() lands in user://logs/godot.log, and core/diagnostics_report.gd already builds a bounded report from it that the settings row «تقرير اللعبة» puts on the clipboard with a «نسخ التقرير» button (launcher_controls.gd:1451). Two limits worth knowing before anyone relies on it: it keeps only 60 lines and trims to 3500 characters, so anything printed early in a duel can be cut before he copies.

3. A STATE FUNCTION NAMED FOR A MARK THAT NO SCENE CALLS IS A WITNESS THE PLAYER CANNOT SEE. extra_deck_summonable exists at duel_port_f.gd:120-121 (landed b4fe4e0, an ancestor of 1.9.1) and the only caller in the whole tree was the harness's extra_mark op at duel_harness.gd:12479. No scene read it, so the green mark he asked for twice had never been drawn. Same family as the rule about a witness that cannot move in either arm, one step further out: the state was measured and nothing drew it. Closed in 1.9.3 by e0dc3aa0 (scenes/duel/extra_mark.gd, the pile dot and the row dot, gated on the Main phases exactly as the pile's own offer is).

4. AT NATIVE SEAT 1 WITHOUT hot_seat, A LEGAL EXTRA DECK SUMMON PRODUCES NOTHING AT ALL. f571330 has its own seat test (loc in [12,13] and p != 0 and f583e00(index) == 0 -> return 0) and refuses before it draws, so the tap neither offers nor falls back to the browser. With hot_seat on, the same board summons. local_native_player = is_host means the online guest is native seat 1, so this may be a guest who cannot special summon from the Extra Deck online - unproven, and the lane is checking it on the real two-process rig rather than the simulated seat.

1 and 4 are open; 4 may be a harness artifact. Neither belongs in a note to the player until it is measured.

## 11.178 10:30. THE 1.9.3 AND 1.9.4 STRIKE-OUT, AND THREE OPEN LINES FOR THE NEXT READER.

Two builds went out this morning and nothing was struck for either of them. This entry is that pass. It is also the first time these eight commits appear in this file at all: grepping NOTES.md for their shas and for `3219` returns nothing, so there was no open line here to strike in place - the rows they close live in the corpus and in the todo list, not in this log. Said plainly so nobody reads this entry as a correction of an earlier one.

Each was checked as an ancestor before being struck, not taken from a report: the five 1.9.3 commits are ancestors of `26844fff`, and the three 1.9.4 commits are ancestors of `21e02668` and NOT of `26844fff`, so each one is in exactly the build named beside it.

**STRUCK AS SHIPPED IN 1.9.3** (run `49237298486`, head `26844fff`, counter 59, code `97234112`):

- `15bf258f` + `61c0e335` + `e903f43d` - the hand repair, three commits and one fix: the hand insert cannot overcount, the row reads memory's own count, and `take()` returns {} when the card is absent.
- `e0dc3aa0` - the green mark on the summon pile and on the card row.
- `425bb418` - 3218 can add 3219. The cell is the RED-to-GREEN pair; 3219 was missing from DARK_FUSION_LISTERS_M1, which is the filter the search runs through, so the card was unreachable.

**STRUCK AS SHIPPED IN 1.9.4** (run `49241649623`, head `21e02668`, counter 60, code `97235885`):

- `f015fd11` - 2588 Guardian Slime's DEF gain lands before the damage comparison, not after it.
- `da3899cd` - a card leaving the hand takes its face from memory instead of from the table's hand slot.
- `ef859804` - the hand DRAW loop is bounded by the table's hand, so `_redraw` stops throwing on the hand path. Measured before the fix: 7 index errors per run, 0 after.

**NOT STRUCK, and the reason is the kind of commit each one is.** `d10d5572`, `6cb42f24` and `1d2dd934` are records - message-only, or this file's own text - and a record is not a change a build can carry. `a9325902` (the SPECIALFACE arm) and `21e02668` (the release commit itself) are cell arms and build machinery: they ride builds, they are not things a player receives.

**LANDED SINCE 1.9.4, IN NO BUILD.** `0a2349e3` the TURNFRAMES arm, `91499dcb` the stuck-flight cleaner widened to every pile, `baef3a3a` the STUCKFLIGHT arm that measures it, `dca46515` the spd1_coverage re-cut. None of it is in a build and none of it may be described to him as shipped. On the fix, the standing statement is the lane's own: it is a mechanism that produces a permanent stale image, measured and fixed, with NO route found from a player action to it - his Guardian Slime and his blank panels remain unexplained by it.

**NEW OPEN LINES.**

1. THE TURN TRANSITION, MEASURED, AND THE JITTER STILL UNMEASURED. From the TURNFRAMES arm on `0a2349e3`: a phase change by the other player queues `next_turn` for 95 steps against a declared 48, then a wait of 32 against 16, then the phase plate 30 against 16 - 190 steps and 3.17 s end to end at 60 fps. The banner lands on 95 steps against an expected 96, so the counters are not stretching. The plate declares 16 frames while `duel_portrait_effects.gd:147` derives 32, so it runs at HALF the length its own code claims: the transition is shorter than its derivation, not longer. THERE IS NO BASELINE ANYWHERE IN THIS REPO for what this used to take, so 3.17 s is a number, not a complaint, and it cannot be called slow or correct from inside the harness. The jitter half is not measured at all: `banner_art_present=false`, `_turn_banner` returns early at `duel_portrait_effects.gd:515`, and the banner and phase-name art live outside `res://` by design (`autoload/assets.gd:2`), so there are no glyphs on screen for the harness to measure. Measuring it needs a data root carrying the bust_up banner art, or a capture from his device.
2. ONE FIELD CARRIES TWO DURATIONS. `duel_presentation.gd:700` sets `native_lifetime = frames` while `frames` is still the 32 (40 in battle) from `duel_portrait_effects.gd:147`, and `:703` then sets `frames = 24/16` (with a -1 for joey and kaiba). The 16 is the wait that blocks the queue; the 32 is how long the plate keeps drawing after it. This is a NAMING row, not a defect - recorded so the next reader does not delete the 32 as dead code.
3. "THE SHIPPING HARNESS" MUST NAME ITS REF. The figure `076656a6` / 14,336 lines appears in these notes and matches no live ref - it is not an object in the repo at all. Today `tests/duel_harness/duel_harness.gd` is `519868af4de3d9a31b477901a9b81cce` / 21,628 lines at main, and `3f29005bb0963558b7c32c1699f9b813` / 15,614 lines at `origin/build-135` (`ba3f02e09d074df990025bf7ebd1ac3b4c32c30e`). Two different programs with two different line counts, both real, and any sentence that says "the harness" without a ref can be read as either.

## 11.179 11:00. THREE RUN TRAPS THAT COST REAL TIME TODAY, WRITTEN DOWN SO THEY COST IT ONCE.

None of these is a product fact and none of them is a measurement. They are the three ways a run in this tree lies about itself, each of which cost a lane a cycle today.

1. **A harness run needs xvfb, NOT `--headless`.** Under `--headless` the dummy renderer fails every parse-time texture preload (`duel_emotes.gd`'s THUMBNAILS, `cursor_wave.gdshader`), the failure cascades `duel_chat_panel` -> `normal_duel` -> `deck_editor`, and the harness exits rc=2 before printing a single line. That reads exactly like a missing asset in the data root and is not one - both files are in the tree and imported. `xvfb-run -a -s "-screen 0 800x600x24" godot --path . --audio-driver Dummy res://tests/duel_harness/duel_harness.tscn -- --data=<root>` runs to completion.
2. **Godot block-buffers stdout when it is a pipe**, so a run killed by a wrapper timeout can lose its buffered tail - including the lines that say what it got through. Wrap it in `stdbuf -o0 -e0`, or a killed run's log lies about whether it was killed or simply did nothing.
3. **A fresh worktree needs one `--headless --import` before anything renders, and again after any patch that ADDS a `class_name` file.** Without the first, every `class_name` fails to resolve: 141 parse errors plus a per-frame `_screen_host` error on a Nil base, none of which has anything to do with the patch under test. Without the second, every reference to the new class is a parse error and the cell exits before its first check - which is not a red verdict, it is no verdict at all.

## 11.180 11:29. THE 1.9.5 STRIKE-OUT, A FALSE LINE REPLACED, AND THE FIGURES WITH THEIR REFS.

**1.9.5 SHIPPED AT 11:07, FROM `cb9d7077`** - run 49249686896, versionName 1.9.5, versionCode 97238880 against 1.9.4's 97235885, 127,674,068 bytes, sha256 `9660c6e7b578da6a1dc33fa882f9babe80663e74440be71afa0e8a9f8d9ce5bd`, cert `5E:19:46:AF...`. Its own commit range is `21698f3a..cb9d7077`, fifteen commits. Read from that range rather than from a list, it carries eight player-facing changes and four harness commits.

**Struck out - shipped in 1.9.5, one line each:**
- `73093d9a` - a paused offline duel survives the clears that run when another match ends.
- `47c7aa1e` - a challenge reaches him inside an offline duel, and Accept pauses it.
- `6c4e277c` - the decline ladder, gated so a decline only counts when the prompt was really shown.
- `9b34b738` - the appear-online row in the hub's own settings tab.
- `2a1059e8` - the challenge ban lives on the player row, and a decline only counts for a delivered invite.
- `8d312068` - the client can read and write the relay's record, behind a seam that stays on local.
- `5457240b` - the Joey damage window is reset at the declaration, so 2660 asks on the second battle too.
- `5339f5ef` - an overlay's expiry is total, so a missing `native_lifetime` cannot strand it. **This one was not on the relayed list; it is in the build and it is player-facing.**

**In the same build and still HARNESS-ONLY, not something he can feel:** `6ab6588c` (a declaration the guard skipped is RECORD, not a pass), `1b091c95` (the 2660 gate-claim pair and the 3215 design section), `0e523898` (three KNOWN-RED cells), `3a786660` (the OVERLAYSURVIVE arm).

**NOT STRUCK, the same rule as 11.178:** `1931300d` and `03ad9397` touch only this file, so they are records and a build cannot carry them; `cb9d7077` is the release commit itself.

**ONE FALSE LINE REPLACED.** An earlier pass recorded the text jitter as unmeasurable because the banner art sits outside `res://` by design. That was a probe defect, not a fact about the client, and left standing it would send the next reader hunting a design constraint that does not exist. The art is in the pack: `yugi/duel/phase_name/nex_{e,s,i,f,g}_b1.webp`, with 62 files under `yugi/duel/exodia/` beside it, and the whole 8,336-file pack comes off the launcher's MediaFire page in about forty seconds. The probe was wrong twice: it asked `yugi/bust_up/` where production builds `yugi/duel/phase_name/`, and a bare stem can never match a `.webp` because `_lookup` only swaps the extension on a path that already ends in one. With both fixed the same run reads `banner_art_present=true`. THE JITTER ITSELF IS STILL UNMEASURED.

**NEW, HARNESS ONLY, NO BUILD.** The Blast with Chain fixture was split from 415 lines into four files and landed as `38743b3a`, the original retired in the same commit behind a grep. Six cells, all run, 47 assertions, zero refusals: a_activate 1/1, b_heavy_storm 1/1, c_negatives 3/3, d_fourteen_targets 1/1. Clause 3 measured GREEN on 1.9.5 code, which closes the 10 Dec report by measurement. One difference kept in view: `d_fourteen_targets` printed no `pump_at_end` marker here where the bwc lane saw one on the same code, so a `pump_at_end` marker is softer evidence than it has been treated as until the two rigs are compared.

**NEW, HARNESS ONLY, NO BUILD.** The cluster-234 static witnesses and `check_run_complete.py` landed with the banner probe fix: `drain_3243_treated_as.json` re-run on the tip driver 10/10 GREEN, `zz_listreader_ctl.json` 3/3 GREEN, `board_vs_state_cell.gd` cell md5 `f761d12f` -> `051e42cc`, harness driver unchanged at `707eea5c` / 21,657 lines.

**QUEUED, NOT LANDED.** The plan-queue re-cut, `plan-queue-recut-0e523898.patch` md5 `c15d1b94ea714975eb739c7f6ff2f84d`, base `0e523898`, 43 hunks across 5 files. On landing the harness driver becomes `a69dc6e2be5907619f8b7fa887782551` at 22,097 lines, replacing `707eea5c` / 21,657. Written with its ref, because a bare figure is what burned this log before.

**TWO FIGURES, EACH WITH ITS REF, AT THE TIP `cb9d7077`.** `tests/duel_harness/duel_harness.gd` is `707eea5c87933dc2c8d65b0284f5a55d` / 21,657 lines. `game/assets/cards/extra_cards.json` is 917 rows, sha256 `a6028b46cceb518d` - not the 901 quoted earlier today, so any cell run against a 901-row pool measured a different card set.

## 11.181 12:25. THE BELL, THE TWELVE TRAPS, AND FOUR HARNESS LANDINGS - WITH THE TWO THAT COULD NOT GO AND WHY.

**THE BELL SHIPPED TO MAIN, `806e7748`.** The notification bell he asked for at 10:19: the disc with its red dot in the launcher's top-left slot, the messages panel behind it, per-language text, and a password-gated admin screen. The gate is `sha256(ADMIN_SALT + passcode)` held as a constant, so the passcode is not in the APK - and it is still a LOCAL gate a patched APK can pass, which is acceptable only because the screen composes and exports and never transmits. `653966a9` was the earlier copy of the same feature; it was reverted by `3fc01190` rather than edited, so both states stay in the history. Only the Android launcher carries a bell; the desktop launcher does not, which is why every capture of the bell on this rig placed the widget at `launcher_android.gd`'s own coordinates rather than being placed by the launcher.

**THE TWELVE CONTINUOUS TRAPS NO LONGER ANSWER THE EFFECT-DAMAGE WINDOW, `806f82f3`.** A false yes there ACTIVATED the trap and then sent it to the GY for no reason, and on the CPU seat `_cpu_answers_effect_damage_window` returns true, so a CPU face-down copy was activated and binned with no question at all. Measured on the full pack: 16 cells in ONE pass, 16 executed, 16 judged passed, 25 assertions, 0 refused, `decl_unused+0` on all sixteen, burn still 7200. All twelve had been read against their printed text first and every one belongs in the same bucket - none answers incoming effect damage, and 3103 reacts to BATTLE damage, a trigger the controller never activates.

**FOUR HARNESS LANDINGS, EACH WITH A VERIFICATION RUN RATHER THAN AN APPLY.**
- `7fbaffce` - bp_ans counts as a declaration and the marker reads the credit ledger by key. Driver `9d01e016` / 22,407. Verdicts unchanged on `hero97_attack_gate` (5 executed, 2 passed, 3 RECORD, 0 refused), `undecl_credit=0`, and the PF21 line now reads `pf21_compared=3 pf21_unattributable=3` - a vacuous zero stated out loud instead of a bare 0. Two numbers corrected with it: executed=95 IS the population of the 28 bp_ans fixtures (the 99 came off a stale per-file list), and the refused-twin count in that population is ZERO.
- `0045bb87` - the banner arm measures height and the plate on a 262-frame walk: `height_min=height_max=65`, `plates=12`, plate frames 64 with `biggest_step=0.6706`, digit cadence unchanged, `unfold_frames_rendered=0` still named as the gap. 52 PASS / 1 FAIL where the FAIL is the file's own shipped must-fail witness.
- `f8318ca8` - `expect_prompt_rows` registered in all three lists (KNOWN_KEYS, the PF27 claim list, the unread-key whitelist). One list and not the others reads as an unknown key or as no claim at all.
- `403f24cd` - the third state (SETUP / COVERAGE / INSTRUMENT) plus the answer accounting, verified on `zweite_cells --only=ZW-B-CONTROL` with `setup=0 coverage=0 instrument=0` on FILE END.

**TWO THAT COULD NOT GO, AND NEITHER IS A QUEUE PROBLEM.** The picker cap (`a5e8e7a1`) applies clean and did NOT land, because its two proof cells are not on disk anywhere - `grep -rl expect_prompt_rows` across /downloads and the fixture directory returns only the instrument patch itself. An unproven cap raise is worse than the cap for one more build. The armed-bit reader (`d0e2d16d`) conflicts at `duel_harness.gd:516`, the KNOWN_KEYS region, because the instrument landed ten minutes earlier rewrote the list it adds `zone_state` to; its `custom_duel_ops.gd` half is untouched and needs a re-cut of the harness half only.

**THE PATTERN WORTH FIXING RATHER THAN RE-DISCOVERING.** Every harness patch lands on the driver the previous one produced, so a batch cut in parallel collides by construction: three of today's five harness patches needed a re-cut, and each collision was caught by the same one-at-a-time rule. A lane told the current driver hash at CUT time rather than at relay time would not have cut them.

**AND THREE MORE BEFORE THE HOUR WAS OUT, ALL WITH BOTH DIRECTIONS MEASURED.** `f05762e4` the picker cap: the two payload cells read RED/GREEN before it and GREEN/RED after it on the same board - "count 14, offered 11, MISSING 'Heavy Storm (yours)', MISSING 'Gradius (yours)'" then "PROMPT ROWS OK: 14 row(s)", with the cap-11 control doing the exact opposite - so neither cell can be green on the wrong tree. The scroll half and the small-board ordering re-runs are still OUTSTANDING and the commit says so. `68de7bef` the S/T armed-state reader: three answers (EMPTY / SET_BUT_UNARMED / ARMED), of which only two have ever been observed, and ARMED is not evidence the engine offered the card because the fixture's own face-down placement sets the bit. `b8fad3da` the boot-duel ratchet: `BOOTDUELREACH OK reachable=95 baseline=95 latent=147`, and one added line in `autoload/debug.gd` turned it into `FAIL new=1 reachable=96` naming `res://duel/core/public_view.gd via res://autoload/debug.gd:419`, then OK again when the line came out.

**STRUCK AS SHIPPED OR LANDED, one line each, for the record:** `403f24cd` the third state, `7fbaffce` bp_ans re-cut3, `f8318ca8` the picker payload instrument, `806f82f3` the twelve traps, `653966a9` then `3fc01190` then `806e7748` the bell, `e55ccddb` banner arm v1, `0045bb87` its v2 delta, `01b30fd9` hero97_attack_gate record-only with three corrected notes, `21eb3292` the 3213 conversion, `6c67695a` the 2660 twin, `727bd68e` the static-witness twins, `f05762e4` the cap, `68de7bef` the armed-state reader, `b8fad3da` the boot ratchet. Already recorded earlier: `4ffea83d`, `f0dcaafb`, `38743b3a`, `df94a1fa`, `5e01e113`, `2c11f6cc`, `c6c932ed`.

**ONE CORRECTION TO A SENTENCE OF MINE.** I told him the bell was waiting on captures for three runs. The captures were the blocker on this rig, but the feature's own patch was also waiting on the wrong COPY of itself for part of that time - `653966a9` was superseded by the rebased `806e7748` and both are now in the history. The lesson is the same one as the fixtures: a patch named in prose is not a patch, and the copy that lands must be the copy that was verified.

## 11.182 12:45. 1.9.6 IS OUT, AND THE BUILD'S FIRST ATTEMPT FAILED ON THE BELL'S OWN PAYLOAD.

**1.9.6 SHIPPED at 12:38, run 49266199151, head `be1a74c3`.** versionCode **97244457** against 1.9.5's 97238880, 127,711,549 bytes, sha256 `419bdcced7a80876685c123a125652ee1ecce515c7f78a80d6f141a64b8aac86`, cert `5E:19:46:AF...` - the same cert as 1.9.5. Three things he will feel: the notification bell (`806e7748`), the twelve continuous traps that no longer fire themselves on effect damage (`806f82f3`), and the picker cap that stopped at eleven candidates (`f05762e4`). The feed flipped **7 seconds** after the push, against 4 m 00 s for 1.9.5 the same morning - the CDN was warm, the mechanism was not different.

**THE FIRST 1.9.6 BUILD FAILED AND THE SHIP CHECK WAS RIGHT.** `game/notifications/messages.json` is read by shipping code (`autoload/notifications.gd:30`) and `prepare_public.allowed()` admits only `.gd/.tscn/.godot/.gdshader` under `game/`, so the bell's payload would have been on the device's reference path and absent from it - a bell with no messages that looks perfect in the repo. Fixed in `be1a74c3` with a rule for that directory and `.json` only, and the evidence is the check itself going from "FAIL referenced by shipping code but NOT allowed: 1" to exit 0. The artifact was then verified by LISTING the APK: `assets/notifications/messages.json` and both `.gdc` files are in it.

**dw_reset WAS A NO-OP RELAY AND THE FIX IS IN 1.9.6 ALREADY.** `damage_window_begin` is at `custom_duel_ops.gd:877` at `be1a74c3`, called from `game/duel/joey/joey_port_t.gd:304`, with all four `dw_reset_*` cells in the tree, and the file hashes to `ab714c7d`. So `git apply` refusing it was saying "already applied" in the only language it has, and his "sometimes the effect is not offered" is fixed in the build he installed. Arm B re-run here on the landed tree: `dw_reset_joey_j2` GREEN, exit 0, zero "DAMAGE WINDOW timed out" lines.

**ALSO LANDED IN THE SAME HOUR.** `35a55bd0` the delta-guard pair: a refused twin no longer witnesses a static claim - the refused-twin file reads UNMEASURED with the twin named, and the ran-twin file is 2/2 GREEN, so the fix does not buy safety by refusing every pair. `6dcea961` two known-red cells for the native burn a SET trap never sees (2875 and 2798, both `expect_fail`, `excluded=3 broken=0`). `b8fad3da` the boot-duel ratchet. `a6c69093` the trap register to 80 entries.

**THE RELAY LESSON, AGAIN, AND IT IS NOW THREE TIMES TODAY:** a patch relayed for something already on main, a patch cut against a driver the previous patch moved, and a fixture named in prose but never attached. Each one cost a run. The counter-measure that works is the one that caught this: diff the target file against the lane's tree before cutting, and grep the symbol on the sha that will build.

**3614 HERO KID: THE CELL NOW HAS BOTH READINGS, AND THE RED IS MINE, NOT A QUOTE.** `zz_3614_green.json`
landed at `3f1a0c4a` against the fixed arm (`custom_effects_monsters_2.gd:3698-3712`, one ask per Yes) reads
`executed=1 judged_passed=1` - GREEN. The lane's temporary-revert patch (md5 `dac30543b66731a861eb9990ad30a280`)
applied to a scratch worktree at `3f1a0c4a` - the pre-fix while-loop, nothing else moved - reads
`executed=1 judged_passed=0` with `!! expected p0.field.2 == 0.0, got 3614` - RED, the fourth Hero Kid from two
Deck copies. Same cell, same data pack, same driver, one variable. The scratch worktree was removed and the
revert never touched main; main's tip carries the fixed arm.

**AND A RUNNER CONSTRAINT THAT COST A DISPATCH, WORTH KNOWING BEFORE THE NEXT ONE.** The harness-delta
workflow's two-trees step requires `diff -rq` to print exactly one `Files ... differ` line, so a payload patch
that ADDS a file fails that step before any sweep - a new file prints `Only in /tmp/patched/...`. A payload has
to MODIFY exactly one existing file. The first sweep therefore runs a comment-only probe on the driver
(`tools/harness_delta/payload-probe-comment.patch`, `3aff81da`), which cannot move a verdict and leaves the cell
population identical on both sides.

## 14:26 pass: 1.9.9 struck out, and the hour's findings

**1.9.9 SHIPPED AND VERIFIED FROM THE ARTIFACT.** Release `1d898a81`, versionCode **97252118**, 127,723,994 bytes,
sha256 `8c86a11a248f91b9500458ddf156e8ec2db31fe624c289136d379c8ce6d439da`, cert `5E:19:46:...:EE:60` - the same
key as 1.9.6 through 1.9.8. The content control that makes it a verification and not a download:
`custom_effects_monsters_1.gdc` is `656792ae` in 1.9.8 and `955a7474` in 1.9.9, so the fix below is compiled into
the APK, while `custom_effects_traps.gdc` is `371d92bc` in both because that file did not change.

- `6dca17ed` **Silent Swordsman and Silent Magician now summon after the Tribute is picked.** His own reported
  bug: he Tributes a Warrior or Spellcaster, the Tribute is taken, the card leaves his hand and the monster never
  arrives. It fires only when the pick window opens - two or more legal Tributes - which is why every
  one-candidate cell in the corpus missed it. Proven by two regression cells that are RED on the unfixed arm.
- `31ff047b` **PatchBoot**, the patch pipeline's autoload. Carries an UNTESTED first device boot: the base boot
  measured rc=0 headless on desktop only. If 1.9.9 does not boot, this commit is the revert and the pipeline
  waits. The update feed stays at 1.9.8 until the user confirms 1.9.9 boots.

**HARNESS-ONLY, not things he can feel:** the six HERO twin patches (`2a8435cc`, `75c1c1be`, `336cccc0`,
`d207ff55`, `1ee5514b`, `4368a1f1`), the R-KC guard (`52be0f8c`), the zone-pick refusal (`ab26955d`), hero 3293 A
(`e7d87ee0`), the 3154/3158 fix with its duplicate witness file deleted (`31be3a89`), RIG-NOTES 58-59
(`31039dd2`), the PUMP GAP section (`dd2a7220`), the README speed fix (`d95cf8bf`), and the eight CELL_TEMPLATE
rules.

**LANDED AFTER 1.9.9, GOING IN THE NEXT BUILD, both player-facing:**
- `8eec408e` his five launcher UI changes - the online toggle, the notifications row, the two YDB buttons gone,
  two backup pills, and real avatars on the players list. Every row used to read avatar 0 because the list drew
  a preset index that lives on the OWNER's device and the relay never carries it; it now uses avatarUrl, so a
  locally picked picture still never travels and only a Google picture shows.
- `3bd84dfd` the tribute mark resolves its location. Hand marks were drawn in the top-left corner because
  `_new_sacrifice` called `zone(p, z)`, the FIELD-slot function: 11+ is the hand, column 6 is out of range, the
  vector comes back zero. Field zone 2 is unchanged at (525,352); hand zone 11 goes from (0,0) to (319,584).
  The type-2 FUSION MATERIAL mark has a different key and centre path and is NOT covered - unmeasured, not fixed.

**THE HOUR'S FINDINGS, results only.**
- **175 of 263 static claims are unwitnessed**: 64 single-key with no mutant at all, 80 multi-key with none, 26
  with a mutant that witnesses only some keys, 5 with a mutant naming no key. Only 13 of 44 multi-key mutants
  cover what they assert. The earlier figure of 169 was WRONG - derived from buckets, not counted from rows.
- **Three EXIT-4 false-green triggers**, one silent failure mode: a witness LATER in the file than its claim, a
  witness naming the wrong key, a witness covering only some keys. Each returns "NOT MEASURED", never red.
- **The under-declared-claim class**: a cell that declares fewer answers than the engine opens windows is not a
  card finding and not a gap - the cell is describing a board the engine did not build. 3158 was a missing PICK,
  not a missing answer: the second window was a picker answering itself 0.
- **47 "deleted" fixtures were a backwards git range.** A lane diffed `af8d83ec..0c31b39` where `0c31b39` is 134
  commits EARLIER, so today's commits read as deletions. Nothing is missing: 1,896 harness files at `af8d83ec`,
  1,905 now, set difference empty.
- **The merged `--scenarios` form is all-or-nothing** and every entry needs a full `res://` path; one bare name
  refuses the whole batch (264 files, zero cells) and reads like a crash.
- **100 cells have no twin at all** after the batching artefacts were removed - the number the census section
  and this pass agree on.

**WITHDRAWN AND NOT TO BE QUOTED AS CURRENT:** the counts 812, 169 and 77% are withdrawn - the first two were
derived from buckets or from a moving tree, and the third was never a measured population. Every count in this
entry comes from a named commit.

## Four figures withdrawn on 2026-12-14, together

**THE PATTERN IS THE FINDING: four numbers were published as measured today and none of them survived being
measured properly.** They are collected here rather than scattered, because a log that quietly drops a correction
teaches nobody, and a log that leaves them in four different places lets one be quoted again.

1. **812** - a harness file count. Withdrawn: it was taken on a moving tree while fixtures were landing, and the
   same lane then read 768 and 755 on three different trees.
2. **169** - the unwitnessed static-claim count. Withdrawn: derived from BUCKETS instead of counted from rows.
   The counted figure is 175 of 263, in the census section and in the 14:26 pass above.
3. **77%** - a coverage percentage. Withdrawn: it was never a measured population, and the honest coverage line
   is 26 of 113 measured, 26 working, 1 genuinely broken and repaired, 84 not yet measured and counted as
   nothing.
4. **2.1 s/cell against 14.8 s/cell** (harness `4e9a0224` vs `ee1d9a3b`) - does not reproduce. Measured on the
   same box, same engine (4.7.2 stable) and same data pack (both trees print `card_id.bin` md5
   `00129527721aa4f71e1d8e5e519029f9`) across THREE populations: two ordinary fixtures (+2.7%), a list-cancel
   fixture (+4.2%), and `batch_000` of the declaring-cell batches the original figure came from (+4.2%). Both
   trees run 5-9 s per cell. The difference between the two harness versions is a few per cent concentrated in
   `proc_boot` and `setup_idle`, not a factor. No function or pass grew, because none did.

**Anyone who needs the real per-cell cost should measure the cells they care about and say which pool they ran.**

**AND THE ONE REAL DIFFERENCE between those two trees:** `extra_cards.json` is 883 rows / 2,343,925 bytes /
sha256 `1a39a2ad` on `e33f2127` and 917 rows / 2,407,029 bytes / sha256 `a6028b46` on `0e523898` - 34 more cards in
five days. Any per-cell timing comparison must hold the pool fixed or name the pool it measured.

**PLAN-QUEUE LANE CLOSED:** its census is complete with zero truncated batches, and its cost attribution ends
here.

## A BUILD CUT IS TWO STEPS: the APK and the feed entry, together

The in-app download/verify/install path is landed, and it DEGRADES TO THE BROWSER whenever the feed has no `sha256`
and `size` for the asset. So a build cut from this tip ships the capability and does not use it - and nobody
notices, because the browser fallback looks like normal behaviour.

**So the cut is two steps, in this order, every time:**
1. the APK from the release commit, verified from the artifact as usual;
2. `tools/publish_update_feed.py` run against the `update-feed` branch with that APK's `version_code`, `sha256` and
   `size` in the entry.

`publish_update_feed.py` already refuses an entry that lacks `version`, `version_code` or `sha256`, and it writes
the Arabic note that tells the reader those two fields are what the app reads on every open. The trap is not the
script - it is cutting without running it.

Same class as holding the feed at 1.9.8 while 1.9.9 is unconfirmed: an artifact and its metadata have to move
together or the feature is silently off. Recorded here rather than carried in anyone's head.

## A DIFF SHOWS WHAT CHANGED, NOT WHICH SIDE IS RIGHT (2026-12-14)

A branch auditor reported that main was wrong about 31 field-spell cells: main had `z: 5` where the branch had
`z: 10`, so the branch looked like a fix main had lost. Main was right and the audit was backwards. Of the cells
it named, 2755 is an EQUIP and 2977 and 2507 are NORMAL - zone 5 is the correct zone for all three - and across
the whole corpus there are ZERO `expect_fd` steps at `z: 5` naming any of the 17 Field Spells, because every one
of them (2576, 2760, 2846, 3078 and the rest) is already at 10 on main. The patch's own reporter, run against
main, printed `TOTAL 0 dry run`.

**A DIFF SHOWS WHAT CHANGED, NOT WHICH SIDE IS RIGHT.** A week-old branch can be the wrong one, and the only way
to tell is to check the claim against the thing itself - here, the card's own kind against the zone it is put in -
which is what the auditor did not do. Two more traps sit in that same patch and are worth naming: five of its six
files reject, and three of them were cut against one-line minified copies, so landing it would have reformatted
them as a side effect nobody asked for.

Same family as the `ret=0` dead-act claim: a comparison is evidence of a difference, never of a direction.

## HELD, NOT LOST: four changes in one envelope (2026-12-14)

`attack_legality_void-6081352e.patch` (md5 24fd627589a000524f472c015f81e23c) carried four unrelated changes.
Only `vilepawn.json` landed, because it is the patch's actual purpose: two 3058 cells asserted attack legality
through `CustomCardEffects.can_attack_target`, which answers true for every face-up Defense Position monster with
no clause, so a green or a red there could not move if the engine's gate disagreed. They are `record_only` now,
`CENSUS executed=2 record=2 judged_passed=0`.

Held, each with its own reason:
- `dark_sanctuary.json` - main already voided those two cells with a better reason that names the replacement
  cells; the patch's version is the generic one.
- `ss_mrs_joey.json` - its post-image differs in substance (claims move `p0.*` to `p1.*`, `canatk` dropped); it
  needs a re-cut against today's file, not a force.
- `ss_mrs.json` - three cells change `act`/`expect`/`note` with no stated reason.
- `dr_summon.json` - `p0.field.1` 47 -> 1, unrelated to attack legality.
- `fd_optional_batch1.json` - adds a field to an `expect_fail` cell with no stated reason.

A patch that bundles four changes cannot be reviewed as one thing, and this is what that costs: the one part
worth landing had to be lifted out by hand while the rest waits for reasons that were never written down.

## THE PATCH PIPELINE IS ON ORIGIN, AS A REF (2026-12-14)

Five commits that existed in one sandbox and nowhere else are now durable: `refs/heads/patch-pipeline` on origin,
tip `cbee74da`, base `90795a0`, order `11658781`, `f44d06c0`, `72555aa7`, `fb038d4a`, `cbee74da`. They were carried
here as a 39,996-byte bundle (md5 2e767eae27c0b694135ec0730be5742e) and pushed as a ref rather than landed, because
their shape is not a rebase: phase 1 (`31ff047b`) is already on main and the branch carries a fuller version of the
same files.

What the branch holds that main does NOT have, checked file by file: `autoload/patch_fetch.gd` (256 lines, the
chunked fetch with per-chunk hash, resume and the Range-ignored fallback), `core/patch_public_key.gd` (18 lines),
`scenes/launcher/update_dialog.gd` (151), the `fetch_probe` and `update_dialog_shot` probes, and longer versions of
`patch_boot.gd` (265 vs main's 190 - the signature verification), `tools/patch/make_patch.py` (274 vs 189 - the
signed line-list manifest) and `docs/patch-pipeline.md` (382 vs 109 - the runbook). Already identical on main:
`patch_probe.gd`/`.tscn`, `build_export.sh`, `pack_dir.gd`, `pck.py`.

The wiring is the reason it is a ref and not a landing: the branch's `patch_boot.gd` is the one that calls
`PatchPublicKey`, and `patch_fetch.gd` delivers to `PatchBoot`, so the new files are inert-to-broken under main's
phase-1 boot script. Landing them means choosing between two implementations of the same file, which is a
decision, not a merge.

## A CELL THAT SAYS IT IS NOT TESTING THE CARD IS NOT COVERAGE (2026-12-14)

Third instance today of one pattern, and it needs no code to catch: an announcement made on a cell whose own name
or own metadata says it is not measuring the card.

- The sweep cells: 103 of them carry `weak_claim`, and the field's own text reads "this passes for any card that
  can be set and says nothing about its effect".
- `zz_designation_2839_row.json` and `zz_designation_2689_discard.json`: the cells are named "2839 WEAKER CLAIM
  (row, not card id)" and "2689 PICK IS THE DISCARD COST", and all ten cells across the two files came back
  REFUSED R-UA on today's driver - the engine opens no window, so the declaration describes a board the engine
  never builds. Nothing in either file measures anything. (Measured by the lane, reported to me; I did not re-run
  them here.)
- The row-claim files generally, which admit in their names what the sweep cells admit in their metadata.

**A CELL THAT SAYS IN ITS OWN NAME OR ITS OWN METADATA THAT IT IS NOT TESTING THE CARD IS NOT COVERAGE, AND AN
ANNOUNCEMENT THAT RESTS ON ONE IS AN ANNOUNCEMENT ABOUT A FILE THAT ARGUES AGAINST ITSELF.** When a card is
reported as measured, the claim it rests on has to be one whose name does not contain a disclaimer.

Worth a line and not a row because it is a READING rule, and it would have caught both of today's instances before
anyone measured them. What good looks like, in the same paragraph: `hero_audit_3260_absolutezero.json` came back
4 of 4 GREEN with a claim, a CONTROL and two contrast WITNESS cells. The difference between that file and the two
refused ones is not luck - its cells name what they test.

## `undecl_credit=1` CAN MEAN "THE COUNTER CANNOT SEE THE DECLARATION" (2026-12-14)

Twenty minutes went into this tonight on the two God stand-in controls, and the next reader should not pay it again.

`undecl_credit` counts a cell with `declared_any_key=0` and `credited_any_key>0` (duel_harness.gd:4399). The two
populations are counted by two different rules inside `_declared_any_key` (:15127):

- `answers`, `list_picks`, `declare_picks`, `pick_ids` - counted at scenario, act AND step level;
- the ten dialog keys (`dlg_ans`, `dlg_answer`, `list_ans`, `answer`, `confirm_answers`, `prompt_pick`,
  `prompt_picks`, `pile_picks`, `net_picks`, `bp_ans`, :15162) - counted only with `if sc.has(k) or a.has(k)`.

So a cell that declares its dialog answers on its STEPS reads `declared_any_key=0` while `_credit_declared` credits
it, and the trailer calls that undeclared credit. Measured on `zz_god_standin_dragon.json` and
`zz_god_standin_spellcaster.json`: both controls carry `"dlg_ans": 1, "list_ans": 0` on `act.steps[0]`, the credits
land as `dlg_ans->dlg:msg=91/type=0#1` and siblings, and the trailer still prints `undecl_credit=1` for each file.
Nothing was wrong with the cells.

It is the same defect the comment above that loop already describes fixing once - "STEPS DECLARE TOO ... read a cell
that declares every answer on its steps as 0 declared" - fixed for four families and not for the ten.

**SO READ THE ANSWERS LINE AND THE ACT'S STEPS BEFORE BELIEVING `undecl_credit=1`.** The fix, not yet made, is to
check each `steps` entry for those ten keys in the second loop too; it moves a corpus-wide number, so it needs a
full-corpus run before and after, not a quiet edit. A counter that cannot see a declaration it consumed makes
honest cells read as dishonest, and the figure it prints has been in trailers all day as noise.

## THE LAN RIG RUNS ON THIS BOX AT 320x240 (2026-12-14)

Two live duels, clock running on both, presentation advancing, exec counters moving - measured on this box at
320x240 with `--max-fps 20` and the guest started 8 s before the host. Prewarm cost 2.3 s and 1.8 s against 18.9 s
and 30 s at 800x600: two llvmpipe clients at 480,000 pixels each were starving each other, and at 76,800 each they
do not.

**THE LAN RIG DOES NOT NEED THE 800x600 IDENTITY TRANSFORM.** It presses through `_pointer_pos` and never sends a
real mouse event, so RIG-NOTES #1 does not apply to it. A MOUSE-driven probe at 320x240 will get wrong
coordinates - the exemption belongs to the rig's input path, not to the rig.

Call of the Haunted is internal id 1095 (base table, index 1061, password 97077563) and is the card the online
chain rig already plays by default, 43 copies.

## THE PUMP IS NOT THE ONLY INSTRUMENT: `plan` is stricter (2026-12-14)

`plan` matches windows in order, refuses on the first one it cannot name ("WRONG WIN"), and reports the
declarations it never spent. The pump answers 0 by default and carries on. So a cell driven by the pump can pass
having answered the wrong window, and the same cell under `plan` goes red and names it. Proven by
`probe_3293_plan.json`.

## 3293's LOCAL FIXTURE: four windows, not ten (2026-12-14)

The local route opens FOUR windows. The ten that were being counted were the loop re-entering because the answers
landed on the wrong ones. The declaration that works is `answers [1,1]` with `list_picks [0,1]` in window order.
`declare_picks` was the wrong channel for a list-mode declare window - CELL_TEMPLATE already says so; the fixture
predated the rule.

## THE UNDECLARED-WINDOW PUMP GAP IS A PAIR, NOT A CLASS (2026-12-14)

Two real cells in the 90 fixture files executed today, both now closed clean. A pair is the right size for a class
this narrow: name it, fix both, and do not invent a sixth outcome class for it.

## CAPABILITY GAP: there is a `net_spell` act kind and NO `net_trap` (2026-12-14)

Checked in the harness: `net_spell` appears twice, `net_trap` not at all. So every TRAP effect is unmeasurable
online through the recording-transport route - not "not yet measured", unmeasurable, because no act kind can drive
one. Any online claim about a Trap is a claim about something else.

## CALL OF THE HAUNTED 1095: the revive is the ENGINE's, not the custom layer (2026-12-14)

No revive logic in `custom_effects_traps.gd` - 1095 appears there only as a comment (:25), a description string
(:81) and as the name of a DIFFERENT card (2658 "The Revived Sky God", :290 and :883). So there is no custom send
site to fix; the question is whether the engine's own write crosses the wire through the port. Read the port, not
the custom layer.

## THE NET HOOK ANSWERS ARE NOT COUNTED YET, and the patch that counts them does not compile here (2026-12-14)

The lane's `harness_hook2` adds `hook_answered` per cell, so a net cell stops reading `consumed=0` when the engine
asked and the cell answered, and splits HOOK-ANSWERED from SYNTHETIC QUESTION in the trailer. Reported numbers on
the lane's base: `nsc3293_net` hook_answered=4/2/7/3 per cell, verdicts unchanged.

**IT DOES NOT LOAD ON MAIN.** Applied clean to fbf561e3, then: `SCRIPT ERROR: Parse Error: Identifier "_syn_left"
not declared in the current scope. at duel_harness.gd:5015`. The second commit slices `_syn_left` at :5015 while
`var _syn_left: Array = []` is declared at :5017 - three lines below the use. A re-cut that moves the declaration
above the use is owed; until then those numbers are the lane's, measured on a tree that is not this one, and the
harness cannot parse.

## THE HAND ROW IS A REGRESSION WE SHIPPED, AND THE COMMENT IT DELETED SAID SO (2026-12-14)

**`0bf48862` ("hand row: one count, the table's") is in 1.9.8 and in every build since.** It replaced the layout
count - which was the MEMORY hand, precisely because counting the TABLE made the row re-shuffle on every flight -
with the table's count. The comment it removed documented that measured earlier fix, and the presentation lane found
the regression by reading that comment back. This supersedes any reading of 11.177 that assumed the row was fixed.

All three of his 1.10.1 reports are that one change, one for one:
- **five overlapping card backs on an effect draw.** A draw leaves the table momentarily short, count is 1 or 2,
  `DuelGeometry.hand(p, i, 1)` returns the same x for every i, so freshly built sprites land on one spot;
- **cards vanishing from the hand.** The re-key block frees sprites when the table's hand is short
  (`replay_viewer.gd:818-825`), so live cards' sprites are freed and come back only on a later full redraw;
- **the row never re-spaces in Yugi and Kaiba.** The table does not shrink during a flight there, so nothing triggers
  a re-layout.

**THE CORRECTION, approved and measured on one board before it is cut:** memory is the count for layout AND for what
is drawn when the two disagree; the table is used when they agree; the hit rect follows the sprite; nothing is ever
freed because a count went down. `_sync_hit_rect` stays - it is orthogonal, and it is what made the press land on
the right card.

The lesson is not "counts are hard", it is that **a comment recording WHY a count was chosen is part of the fix**,
and deleting it in a simplification removes the only thing that would have stopped the next lane.

## A SET SPELL OR TRAP COULD NOT BE DECLARED AT ALL, AND NOW CAN (2026-12-14)

The engine's own opening logic issues `0x7f` on the zone (`duel_port_a.gd` `f4062b0`, "if b != 0 leave it face-up"),
so every fixture that declared a set S/T loaded a board it did not declare: at zone+6, face-down (0) about 20 frames
after the placement gate opened and face-up (2) by frame 50. The face guard then refused the cell for the harness's
reason, not the card's.

Fixed at 7eab1ea1 (harness md5 9d064dcd2d8122a4a0c775d437fb60a9) by holding zones 5-9 out of the first
`apply_scenario` and re-applying them through the same engine command once the opening has settled - nothing written
into memory, the engine still places the card, and the guard is untouched. `probe_face_kind.json` is 2 of 2 GREEN
with `p1 z5 declared=1045 got=1045 up=false (c=1)` and the monster control `p1 z1 up=false (c=11)` unchanged.
`probe_face_state.json` is still refused, on the ANSWER channel (R-AA / R-UA), which is the next question and not
this one.

## THE 3293 METHOD, WHICH IS REUSABLE (2026-12-14)

Print the windows the act opens, match the declaration to them IN ORDER, `answers` for opt windows and `list_picks`
for list-mode declare windows, re-run. It turned nsc3293's local cell GREEN with `answers [1,1]` + `list_picks
[0,1]`. The ten-window reading was the loop re-entering because answers landed on the wrong windows.

## 2877 KRYUEL IS A CARD DEFECT (2026-12-14)

The coin-toss call prompt is re-asked once per answer, forever: dialog #N+1 for N declared answers, checked at
N=2,3,4,5,6, and 246 copies with the step's `dlg_ans`. No declaration closes it, so the effect never resolves and
the "call it right -> destroy" branch never runs.

## JOEY CENSUS: SIX OF SIX MEASURABLE CARDS FIRE (2026-12-14)

2627, 3061, 3054 (equip link asserted, atk 2600, link target 10), 2787 (pre-existing cells re-run) and 2971 - and
2971 was first reported as a joey-side defect and RETRACTED within twenty minutes by its own lane. 3141 fires but
its cell is refused for a named fixture reason. 2968 and 3049 remain unmeasured.

**THE RETRACTION LEFT A REAL HAZARD, and it is in CELL_TEMPLATE now:** on the joey route a `ctx` that names a
monster must carry the ENGINE player number, because `_chain_targets_archetype` reads `ctx.target_p`/`target_z` and
calls `zone_id` directly with no adapter flip. Every ctx-carrying trap cell written against joey refuses
`can_activate` the first time, and the refusal reads exactly like a dead card.

## latest-build IS NOT ONE BUILD: the PC artifacts are a day behind the APK (2026-12-15)

اللينك مش بيلد واحد: ملفات الـPC (Runner.exe و Runner.pck والـsha256 بتوعهم) من 20:10 يوم 14 ديسمبر، والـAPK من 07:11 يوم 15 ديسمبر — يعني نسخة الـPC أقدم من نص الإشعارات ومش فيها. وملف BUILD_MANIFEST.json اللي كان على الريل كان بيوصف نسخة 1.10.4 وكوميت 6598a875، واتشال النهاردة لأن مفيش حاجة بتقراه وكان قاعد جنب APK مش بيوصفه.

**MEASURED from the release's own asset list** (release 459813732, tag `latest-build`): `PowerOfChaos-Runner.exe` 109,380,608 B, `PowerOfChaos-Runner.pck` 92,294,088 B and both `.sha256` files all created **2026-12-14T20:10Z**; `PowerOfChaos-Android.apk` 129,979,596 B created **2026-12-15T07:11Z**, its published `.sha256` `2313f182…` = 1.10.7. So anyone who downloads Runner.exe from `latest-build` today gets a build from before the notification text, and the PC build does not carry it. Android does. "The PC build" and "the Android build" are not the same build and must not be described as if they are.

**THE STALE ASSET, and what it actually said** (downloaded, not read off the asset list): `BUILD_MANIFEST.json`, 338,165 B, version `v1.10.4-ʂĦαdow-android`, commit `6598a875`, `android_apk_sha256` `ec9d020b…`, and `game/notifications/messages.json` at `95ecdd82…` — the empty file. It described a commit and an APK that were no longer on the release, so it did not merely lag by one hash. It is written by `tools/build_windows.py` and staged by the Windows workflow, and a grep of the whole tree (`.gd`, `.js`, `.py`, `.sh`, `.yml`, `.json`, `.md`) finds no reader: no game code, no relay, no update feed, no gate. REMOVED from the release on 2026-12-15 (asset id 881521681, HTTP 204); the bytes are kept at `/downloads/BUILD_MANIFEST-stale-2026-12-14T2010Z.json`, md5 `b0f0d979efab5ed0de23a04390b7ace1`.

**THE FIX** `711ce64c`: filename only — `build_windows.py` writes `WINDOWS_BUILD_MANIFEST.json` and both `Copy-Item` lines stage that name. Nothing else in the workflow moved. The next Windows build publishes `WINDOWS_BUILD_MANIFEST.json` and nothing else new. The two comments in `build-windows.yml` that still say `BUILD_MANIFEST.json` were deliberately left alone in that commit.

## TWELVE CARDS PRINT THE WRONG NAME — OWED, NOT SHIPPED (2026-12-15 13:00)

Twelve cards print the wrong name. The fix is cut as a bundle plus a relay patch and has NOT landed on main, so the twelve wrong names are what he sees in 1.10.7 today. He has been told they are being fixed.

**WHY THIS IS IN THE LOG AND NOT ONLY ON ITS ROW:** the fix exists as a bundle in a filesystem, not as a commit on main, and a bundle nobody applies is indistinguishable from no fix at all. The ledger is the thing the hourly walk reads, so an item that only lives on a row is an item that can be lost.

**THE ARTIFACTS, so the next reader can apply them without the row:** cardnames-fix12.bundle, 867,868 B, md5 d62672294a9ed43017d9145bae9f6b67, ref fix12 = 5c52eae3 (the 12 faces and their names, on top of 1eff11fb) with prerequisite 8702a58f; and the relay commit alone as 0001-relay-444-card_index-rows-take-the-name-the-card-fac-708ab630.patch, 187,533 B, md5 3bc9f1c764e4c2997e9e01ad471eb544, for the reports deploy window.

**WHAT WENT WRONG, in one sentence, because the rule outlives the twelve cards:** in the 26-card repaint pass the lane replaced each illustration AND repainted each title bar with the name its table carried at that moment, and for 12 of the 14 cards A reverted that table was stale — so the bar prints the lane's own font with the wrong wording while the site's own face prints the right one. The pixel gate then compared the shipped face to the site's image and read the lane's own paint back. A FACE THAT HAS BEEN TOUCHED IS NOT EVIDENCE ABOUT THE SITE.

**THE FIX, as measured rather than as intended:** each of the 12 faces is the pre-repaint original with only the illustration window taken from the repaint — 0 pixels differ outside (22,51)-(175,203) and 0 differ inside it from the repaint, so the title bars are the site's own glyphs. The zip keeps 2,016 entries in order, 2,004 untouched entries byte-identical, 12 replaced. The relay file takes those names too: 444 of 1,453 rows, only index 1 of each changed.

**TWO OF THE 14 STAY, and neither is a defect:** 95956346 keeps the name he asked for when he ordered the card redrawn, because his instruction outranks the site there and face and row agree; 74848038 keeps its current name because its pre-repaint original was not kept, so there is nothing to restore and face and row agree today.

**NOT STRUCK: nothing shipped.** No build since 1.10.7 and patch 2, so no line in this ledger moves to a build today.

## FOUR LANDINGS AFTER THE 1.10.9 CUT, AND ONE FINDING CORRECTED (2026-12-15 15:00)

**HARNESS AND FIXTURES ONLY, IN NO BUILD.** Four commits, all pushed and ls-remote verified: `1a5054a4`
(hand_activate's per-op key table names the four keys its branch already reads), `038fb6c7` (the 2760 mask
control, which CREATES the fixture on main - it was relayed as a note edit and it was a new file), `2cafaaa6`
then `11501210` (the eight static-witness cells: two extended with a board-swap twin, pumpking #1 and #5
extended after the FW-A probe, four narrowed with reasons), and `554db404` (the attack op answers a custom
yes/no through `_answer` instead of `answer_dialog`).

**THE ONE THAT CHANGES WHAT A CELL CAN MEASURE, with both arms:** `coin_call_2877_kryuel.json` prints the
coin-toss question 732 times on the pre-patch driver and 3 times after it, and the declare row lands
(`CREDIT declare_picks landed on dlg:msg=-1/type=1/q=23.1853883268#0#2`). THE CELLS STILL GET NO VERDICT: they
refuse R-AA, and the refusal names a DIFFERENT window - `dlg:msg=229/type=3#1`, the Battle Phase menu,
answered by the engine after the step loop. So 2877's destroy branch is UNMEASURED, and the sentence "the call
completes and 81 is destroyed" is not true on this driver.

**CORRECTION, and it replaces a sentence that was wrong when it was written:** `zz_hero_poison_rose_3272.json`
is NOT nondeterministic. That reading came from a grep that cut each cell line at 140 characters and hid the
status column. Run in full on `11501210`, all FIVE cells refuse R-AA (`R-AA:5`), cells nobody touched
included, every time - the same driver-side window as above. The file cannot produce a verdict on this driver
at all, which makes its #1 UNMEASURED rather than partial, and no lane should go looking for an instability
that does not exist.

**THE PIN FOR EVERY NUMBER ABOVE:** harness `a35f8814` / 23,064 lines, `extra_cards.json` 928 rows sha256
`91df6c0ca219939a`. The census quoted elsewhere in this log ran 917 rows on harness `34c390e8`, so a green
here is a 928-row green on this driver and not the census's.

**THE HARNESS PIN CHAIN, because three numbers were in play today and two lanes measured on different ones:** `855d599b` / 23,051 lines is the harness at `e76da9e0` (14:28) - ON main, an ancestor of the tip, and the driver the static-witnesses lane measured its sixteen refusals on. `419437dd` / 23,056 is the next version, made by `1a5054a4` (14:49, the hand_activate key table). `a35f8814` / 23,064 is today's tip harness, made by `554db404` (15:03, the attack op answering through `_answer`). So the refusals were measured on a driver that IS in main's history, three commits back, not on a tree nobody carries - but the two commits since are exactly the ones that could move a refusal on the attack branch, so those sixteen cells get re-run on `a35f8814` before the R-AA fix is judged by them.

**AND THE MECHANISM THAT COST A COMMIT, written down because it will happen again:** `git commit` without paths takes the WHOLE index. Staging five files at an old base (to re-apply a superseding patch to a sixth) and then committing leaves those five reverted in the commit, silently, while the body still says they are unchanged. The control is hashing HEAD's blobs against the worktree right after the commit - not care, and not the diff stat, which shows the five as changed and looks exactly like the intended delta.

## THE ATTACK-BRANCH REFUSAL: WHAT LANDED, WHAT IS STILL OUTSTANDING (2026-12-15 15:17)

**`2ab5cd00` IS THE ONLY THING THAT LANDED FROM THE main_35/36/37 SERIES.** It carries the setup read-backs and an R-AA half that is PARTIAL and superseded. The read-backs are proven on this tree: `lane_bucket2_g.json --only=2965` prints "CHAIN_ENTRY read-back entry+2=0x1 count=1 (matches what was written)" and "read-back after the link hook entry+2=0x1 count=1 (still live)", with the cell RED on `chainneg.0` - so the chain link was real and the negation did not happen, which is a card finding rather than an instrument one. Harness after it: `6afdf78e` / 23,186 lines, pack 928 rows sha256 `91df6c0c`.

**main_36 IS CLOSED AS ALREADY-IN AND GETS NO COMMIT.** Measured rather than assumed: 23 of its 30 added lines are on main verbatim inside `2ab5cd00`, and the 7 that are missing are all COMMENT lines above `battle_rec` and above the `chain_entry` read-back. The behaviour is identical, so the patch is a comment re-wording that cannot apply (cut on blob 7196761, which predates `554db404`). No action, and nobody hand-edits seven comments to make a patch apply.

**main_37 IS OUTSTANDING AND THE ATTACK BRANCH DOES NOT PRODUCE VERDICTS ON MAIN.** It is the rule that was ruled on - the charge keyed on whether a STEP was running when the window opened, observed at the step boundary, every exempted window printed with its count on the cell's line. It could not apply: its chain is 7196761 -> 6856d4e -> 9ed4b85 and main's harness blob is `0f441c8c`. It is being re-cut against `0f441c8c` / `6afdf78e` / 23,186 lines. Until it lands, no sentence anywhere may say the branch produces verdicts, and the yubel_3230 result (Y-R1/R1M/R2/R3 GREEN, three windows exempted, option 0 on msg 229) belongs to the lane's pin `ca60b47b` and no other.

**WHEN IT LANDS, IN THIS ORDER:** `yubel_3230_battle_cells_v2` run here on the new harness first, and only then the eleven refused cells from the other lane, with REFUSED -> VERDICTS as the only number allowed to move. A RED or an UNMEASURED is a result and does not get softened.

## THE THREE CARD CLAIMS IN 1.10.9 DO HAVE PROOFS - THEY WERE JUST NEVER WRITTEN HERE (2026-12-15 15:20)

**PIN FOR ALL THREE:** HEAD `2ab5cd00`, harness `6afdf78e` / 23,186 lines, `extra_cards.json` 928 rows sha256 `91df6c0ca219939a`, `card_id.bin` `00129527721aa4f71e1d8e5e519029f9`, Godot 4.7.2, xvfb under the flock, `--data=/tmp/data`.

**1. 2608 MILLENNIUM ANKH SHUFFLES ITSELF INTO THE DECK (`51955320`) - GREEN, and the proof is a STANDALONE RIG, not a harness cell, which is exactly why this file showed nothing:** `game/tests/ankh_deck/ankh_deck.tscn`, run with `--path game res://tests/ankh_deck/ankh_deck.tscn`, `RESULT GREEN fails=0 checks=4` - A 2608 ends in the DECK; B 2608 is NOT in the Graveyard; C the Deck was SHUFFLED and not merely given the card on top (two RNG seeds give different deck orders); D a normal Spell on the same board still goes to the Graveyard.
**THE NEGATIVE, written beside it because it is the trap the next reader falls into:** `mil2608_ankh_keeps_2632.json` is UNMEASURED, rc=4, "every asserted key already held its expected value before the act", and it asserts a DIFFERENT claim (that 2632 Sengenjin must not spin). It was never the proof of this one and must not be adopted as it later.

**2. A DESTRUCTION REDIRECTED TO THE BANISH PILE STILL ANNOUNCES IT (`9e43512b`) - GREEN** on `bwc_2787_banisher_positive.json`, the one-cell file that same commit added: asserted+11, unmeasured=0, no refusals, `FILE END declared=1 executed=1 failed=0`. Its keys are the claim - `p0.banish.has:2787` true, `p0.field.5` = 0, `p1.banish.has:81` true, `p1.field.0` = 0 - so the trigger fired and destroyed a monster although the destruction went to the banish pile.

**3. A HAND-MATERIAL FUSION SEND NAMES ITS ROUTE (`bfb2fca6`) - GREEN** on `hero_sent_gy_routes.json` cell #1: asserted+5, hand 4 / deck 37 (not 5 / 36, so the exactly-once claim holds), and its must-fail twin #0 on a Deck with no legal HERO left is GREEN-as-control with its three control keys failing as designed.
**THE CAVEAT TRAVELS WITH THE LINE OR THE LINE BURNS SOMEONE:** that file exits with 2 failed because its other two cells are the known-RED rows (3255 Ojama, 3002 Zolga). The claim cell is green; the file is not.

**SO THE HONEST SENTENCE ABOUT THE BUILD IS:** the claims were measured, and the measurements were not written down where the hourly walk reads. Nothing in the 1.10.9 delivery to him needs correcting.

## R-AA IS FIXED FOR THE ATTACK BRANCH, AND 2877 WAS NEVER BROKEN (2026-12-15 15:24)

**`867f260b` LANDS main_38: harness `6afdf78e` -> `e19a239d` / 23,212 lines.** The charge is now keyed on whether a STEP was running when the window opened, added IN FRONT OF the assertion-keyed rule from `2ab5cd00` rather than replacing it, because both orders are real in the corpus and either observation exempts. Every exempted window prints its kind, signature and the option the engine took, the count goes on the cell's own line, and R-DU still refuses any declared answer that went unconsumed.

**MEASURED ON THIS COMMIT, not taken from a lane:** `zz_2760_mask_control.json` GREEN, asserted+1, refused_by_rule all zero, printing "CELL WINDOWS INSIDE A RUNNING STEP: 1 auto-answered by the engine (option 0) and NOT charged" - the control has a verdict for the first time in its life and its note is amended to say the documented refusal is gone. `coin_call_2877_kryuel.json` 3 scenarios 0 failed EXIT 0: THE DESTROY BRANCH IS MEASURED AND GREEN - the control that expects the pre-fix outcome fails on exactly "p1.field.0 == 81 got 0" and "p1.grave.has:81 == false got true", which is 81 destroyed and in the Graveyard. The card was never broken; the route was.

**STILL OWED AND NAMED, not skipped:** `yubel_3230_battle_cells_v2.json` is NOT in this repo (only `yubel_3230_ep.json` is), so the lane's four-arm result has to be reproduced here once the fixture is handed over as an attachment; and the eleven refused cells from the other lane still owe their re-run with REFUSED -> VERDICTS as the only number allowed to move.

**PIN FROM HERE:** harness `e19a239d` / 23,212 lines. Everything measured earlier today carries `855d599b`, `419437dd`, `a35f8814`, `6afdf78e` or `ca60b47b` and must be quoted with that pin or not at all.

**THE ELEVEN, PART ONE (2026-12-15 15:27, pin e19a239d / 23,212):** `yubel_3230_battle_cells_v2.json` REPRODUCED ON MAIN, 4/4 GREEN, exit 0, every refused_by_rule zero, three windows exempted - the lane's four-arm result now has a main-pin witness. The file now LANDS as a tracked fixture, so the four-arm result is reproducible here (md5 407f05a5b7fb46ae2ff11be4528f36f4). `zz_hero_poison_rose_3272.json` is STILL FIVE REFUSALS BUT ON A DIFFERENT RULE: R-AA:0 and R-AC:5, "the cell declares no answer anywhere in itself" - a missing declaration, which is a fixture question, not a route question, and main_38 does not touch it. One window WAS exempted and counted inside that file, so the new rule is firing there while R-AC refuses it for its own reason. `bdf_2883_falcos_deck.json`, `bucket3_2733_susa.json` and `bucket3_2744_hades.json` are all in the tree and are NOT RUN - not refused, not green.

**A PATCH THAT NEVER LANDS IS INDISTINGUISHABLE FROM WORK THAT NEVER HAPPENED (2026-12-15 15:35).** `hero_online_variants` was delivered 14 Dec and never applied; a row's online evidence was recorded as missing for a day while the four fixtures sat in a downloads folder. From now on the ledger carries TWO states for every delivered patch, not one: PATCH DELIVERED, then PATCH LANDED or PATCH NOT APPLIED with the reason. "Delivered" alone is not a state and must never be written as though it were.
AND WHAT LANDING IT SHOWED: on `e19a239d`, `hero_net_3185_gy_refusal.json` runs 3 declared / 2 executed / 1 REJECTED by PF-STATIC-WITNESS on BOTH games - the GY cell, the one that carries the row's evidence, names a twin that exists but cannot witness it. The MUTANT and the POSITIVE ARM are GREEN on both. So 3185's online red is neither reproduced nor killed: the cell does not run, and the twin has to go red on the claim's keys before it can.

## A REFUSAL MUST NAME THE CAUSE, NOT THE CELL (2026-12-15 15:42)

**`hero_net_3185_gy_refusal.json` was refused for a day with the wrong sentence.** PF-STATIC-WITNESS printed "1 cell(s) NAME a twin that exists but cannot witness them" when the actual condition was that the named twin was NOT IN THE FILE AT ALL: the GY cell named its twin without the `[NET]` suffix the net variants were cut with, and the harness printed the true sentence only on a different line ("no usable witness: the named twin 'MUTANT 3185: ...' is not in this file"). One string in the fixture, one day lost, and the sentence that reached the reader pointed at a witness problem that did not exist.

**THE RULE, and it is the same one as the picks warning and the next_turn default:** an instrument that describes the SYMPTOM sends the next reader to the wrong file. A refusal must name the CAUSE. "The named twin is not in this file" and "the twin exists but cannot witness the claim" are two different problems with two different fixes, and a message that merges them is worse than no message.

**WHAT LANDED AFTER IT (pin: main `8537352b`, harness `1e5aab80` / 23,237 lines):** `5fca4d45` net_picks is a credited declaration, so the net column can measure - nsc3293_net 4/4 REFUSED -> 3 GREEN + 1 UNMEASURED with R-DU:0, the fourth cell UNMEASURED because its claim is an ABSENCE and a before/after board cannot measure one; guards unmoved (2760 GREEN asserted+1, falcos 2/2 GREEN with 3 exempted windows, which is the drain baseline). `b96715c9` Shadow Mist's send record commits on the net route - PRODUCT CODE, next-build material, NOT in 1.10.9 - with the 3187 net cell GREEN, both NET HOOKs firing, and the offline controls unchanged. `8537352b` the two fixture fixes, after which 3185 runs 3/3 GREEN on yugi AND 3/3 on kaiba, so its online red does not reproduce and the row closes as OVERTAKEN, not refuted.

## R-AC WAS ACCUSING THE HARNESS'S OWN ANSWERS, AND THE ELEVEN NOW READ 8 VERDICTS / 3 REFUSALS (2026-12-15 15:52)

**`97c1f097` LANDS main_41: harness `98675ce` -> `971a3af` / 23,254 lines.** `_answer(target, v, src, drive)` takes a drive flag WITH NO DEFAULTS, so every call site had to choose and a new one cannot inherit the wrong choice: **55 call sites had to choose, four of them drive** (:13709, :13914 the "to Battle Phase?" window, :13908 end_ans, :13903 win_kinds), each passing `not stp.has(...)` because the same line IS a declared answer when the step declares one. `_dlg_seen` increments only when drive is false.

**WHY IT MATTERED:** `_dlg_seen` counts windows the HARNESS answered, never a window the port auto-answered - the increments live in `_answer` and its siblings and `duel_port_b.gd` never references it - so R-AC's printed sentence named the port it never checked and charged cells for the harness driving the engine through a phase transition. The sentence now reads "its run had N question(s) ANSWERED BY THE HARNESS ITSELF ... windows this cell declared no answer for".

**R-AA WAS CHECKED, NOT ASSUMED:** `_resolve_accusations` walks `_accuse_pending`, reads `step_running` and `after_assert`, then consults `_credit_log` for a credit on that signature. It does not read `_dlg_seen`, so its sentence is true and its exemptions were not compensating for anything.

**THE ELEVEN, MEASURED HERE ON THE LANDING TREE:** bucket3_2733_susa 2/2 REFUSED (R-AC:2) -> 2/2 GREEN; zz_hero_poison_rose_3272 5/5 REFUSED (R-AC:5) -> FOUR GREEN plus one named survivor (the DIRECT ATTACK control, R-AC:1); bucket3_2744_hades 2/2 REFUSED R-DU:2 UNCHANGED (its declaration still never reaches the menu - the other question); bdf_2883_falcos_deck 2/2 GREEN with 3 windows exempted, THE GUARD UNMOVED.

**AND A NUMBER NOBODY HAS HAD BEFORE:** the corpus carries **770 cells with `expect_fail: true` in 486 files**, against **53 cells with `role: "control"`**. `expect_fail` absorbs the failure and prints the verdict word GREEN, so a false claim reads GREEN in the corpus; `role: control` prints CONTROL (goes RED as designed), counts in census role_control, and flips to CONTROL BROKEN when the claim becomes true. 770 is not a defect count - most are legitimate must-fail twins - but it is the population where the two mechanisms are confused, and it deserves a proper read rather than a sweep.

## THE FOUR SENTENCES THE INSTRUMENT USED TO PRINT, AND WHAT EACH SHOULD HAVE SAID (2026-12-15 15:59)

**THE LANE'S OWN SENTENCE, and the reason this entry exists: each one named a party or a fact that the code below it never checked - a key table that was incomplete, a key nobody read, a pick list that was read, a port that was never consulted. Three printed a false sentence and one printed nothing.** The ledger records what the instrument USED TO CLAIM, not only what it says now, because a sentence that reaches a reader is the instrument's output whether or not it is true.

**(a) THE PF13 KEY TABLE (`1a5054a4`).** WRONG: "STEP KEY NOT READ BY OP 'hand_activate': dlg_ans, list_ans, ui_ans, max_reenter - this op never reads them". RIGHT: the op reads all four through its smulti loop; the per-op row was missing them. **486 steps across 192 files printed the false sentence.**

**(b) THE NEVER-CONSULTED KEY (`e76da9e0`).** It printed NOTHING, which is the defect: the corpus wrote `allow_static_expect` and the tool's table said it was unread, so a cell could believe it had opted out of a static check it had never opted out of. RIGHT: it refuses and names the key.

**(c) PICKS (`dbd4d5f4`).** WRONG: "STEP KEY NOT READ BY OP 'hand_activate' ... picks - this op never reads it". RIGHT: `hand_activate` reaches the shared pick loop at the end of the st_native frame loop; the row omitted the key. **213 steps carry the key, 209 non-empty.**

**(d) R-AC (`97c1f097`).** WRONG: "its run opened N question(s) that the PORT answered itself ... the cell measured the port's choice, not a player's". RIGHT: "its run had N question(s) ANSWERED BY THE HARNESS ITSELF - windows this cell declared no answer for ... the cell measured answers it never declared". **The port holds no reference to `_dlg_seen` and never could.**

**PIN FROM HERE:** harness `2cd076f` / 23,254 lines, main `155ee881`; the census that makes the last two countable is committed as `game/tests/duel_harness/answer_census_2cd076f.md` (14 drive, 41 answer, every site with its line).

## 34c73348 - SHIELD OF THE MILLENNIUM DYNASTY (2634) NOW SURVIVES A SPELL/TRAP, AND IT IS NOT IN A BUILD (2026-12-15 16:05)

**THE CARD, by name and id:** Shield of the Millennium Dynasty, **2634**. Its printed clause is that it cannot be destroyed by Spell/Trap effects, and it died to a native Spell.

**THE CAUSE, in one sentence a later reader can act on:** the flag the gate read, `indest_st_effect`, is written only by the continuous-enforcement pass, which the engine's own resolution does not run - so the gate was asked, entered with the right source type (0x16), and answered false because the flag was not there. The fix reads the card standing in the zone, the way the sibling protection `spell_immune_from_card` already did.

**THE MEASUREMENT, BOTH WAYS (pin: harness `971a3af` / 23,254 lines, `native_st_overblock.json` DH335):** RED before, `p0.field.0 == 2634` got 0. **4/4 GREEN after, with `p0.field.0 == 2634` and `p1.field.0 == 0` in the same step**, so the Dark Hole demonstrably resolved and destroyed the filler on the same board - the survival is a BLOCK, not an activation that never happened. The twin fails on the same key. Arms A and B are still GREEN, so a native monster effect still destroys it and the fix does not over-block the class the file exists to catch.

**THE THREE LINE NUMBERS, FROM MAIN AND NOT FROM THE LANE:** helper defined at `custom_duel_ops.gd:8607`, the gate calls it at `:3819`, sibling `spell_immune_from_card` at `:8581`. The lane's 8585 and 8553 are its own tree's and are wrong on main by 22 and 28.

**THE SCOPE, because a one-card fix gets over-claimed later:** exactly two ids carry the flag, **2634 and 2573**. **2573 is UNWITNESSED** - the fixture refuses to place it. The custom `destroy_zone` path still reads only the flag. **None of that is covered by this commit.**

**NOT IN A BUILD.** main is not what he holds; **1.10.9** is. The feed and the patch still hold his word.

**AND NOT APPENDED AS LOG ENTRIES, deliberately:** `155ee881`, `c5426738` and `ab4dbfe7` are instrument and census work, and `c9bd62e8` is this repo's harness NOTES and README carrying the four sentences. None of them changes what a card does in his hand; the README section is where the four sentences belong and that is where they are.

**ONE CORRECTION ON THE RECORD, one sentence as ordered:** the census line numbers are pinned at harness `2cd076f`, and the landing message for `155ee881` quoted `:9691` for the second `answer` site where the CALL is at `:9692` - `:9691` is the enclosing `if`, read off a hunk header instead of the applied file. The census file itself is right as committed; the +12 offset at `c5426738` is main_43's own four hunks.

## 2026-12-15 — the per-op key table measured against the corpus (main 0589f3d8, harness 55ed7ca2)

MEASURED, print only, by `game/tests/duel_harness/scan_step_op_corpus.py` (committed bb40e3d8): 1,731 fixture files,
1,728 of them carrying a `scenarios` list; table 70 rows, 9 universal keys.

- 62 of 70 rows exercised: 7,160 cells, 8,287 steps.
- 3 ops the corpus uses with NO row, so every step of theirs prints STEP OP NOT IN THE PER-OP KEY TABLE: `banish`,
  `cname`, `setlang`, 2 cells each, 6 steps. They are not ops - they are the three names the phantom cells used - and
  they are counted now rather than listed.
- 8 rows no fixture exercises: `chain_entry`, `dbgstat`, `engine_draw`, `probe`, `resolve`, `send_zone`, `spell`,
  `trim`. A row without a witness is not a defect; it is a row nobody has ever exercised.
- 24 key/op pairs where the corpus writes a key the row does not list, 97 steps. Measured at runtime rather than
  inferred: `hero_3187_shadowmist.json` printed exactly two `STEP KEY NOT READ BY OP 'destroy' ... dlg_ans` warnings,
  on the two cells the scan predicted, all four cells GREEN, rc=0.
- 44 of 70 ops fall through to a chain tail (source: `gen_step_op_keys.py` at 97c190e3), so for most ops the shared
  code is effectively part of the op and the per-op rows are thinner than their length suggests.

RULE (ledger): one number for "the table disagrees with the corpus" reports two defects and a coverage hole as one.
Covered-but-thin, used-but-unlisted and never-exercised are three lists needing three fixes; adding them up is how a
reader concludes the table is 30% wrong.

## 2026-12-15 — the generator landed as a 223-line prefix, and the patch was never the problem

`97c190e3` landed `gen_step_op_keys.py` as the patch's post-image only: 223 lines, md5 3e4571cc. The real file is 228
lines, md5 119885f0, because its last five lines were unchanged and sat outside the hunk - `out.append("}")`,
`print("\n".join(out))`, `else:`, and the two-line else branch under it. So main's copy prints its diagnostics and
emits nothing until the lane restores the emit path. Proven by appending the pre-image's own tail (at 685752d4 the
file is 87 lines, md5 848b6fc8, and the hunk covers lines 1-82) to the post-image: md5 119885f0 exactly.

RULE (ledger): a hunk's `+1,N` is the length of the changed region, not the length of the file. Rebuilding a file from
a post-image and stopping at the last hunk line produces a plausible file that is short by its unchanged tail - and a
Python file that ends inside a block still parses and still exits 0.

## 2026-12-15 — the eight rows no fixture exercises: all eight are reachable, and "phantom" was my own bad read (harness 50e15266)

MEASURED by reading each op's dispatch arm in `game/tests/duel_harness/duel_harness.gd`, after the corpus scan at
50e15266 reported eight `STEP_OP_KEYS` rows with no step anywhere in the corpus. The scan can only say "no fixture uses
this"; this read says whether a cell COULD.

- `spell` - :12060 `elif typ == "spell":` - p16_steps chain (`for step in act.get("steps")`, dispatched on `typ`) -
  reachable, unexercised.
- `trim` - :12241 - p16_steps - reachable, unexercised.
- `send_zone` - :12264 - p16_steps - reachable, unexercised.
- `engine_draw` - :12268 - p16_steps - reachable, unexercised.
- `dbgstat` - :12345 - p16_steps - reachable, unexercised.
- `probe` - :12349 - p16_steps - reachable, unexercised.
- `chain_entry` - :13708 `elif sop == "chain_entry":` - st_native chain (`for stp in ...`, dispatched on `sop`) -
  reachable, unexercised.
- `resolve` - :14833 `if s_op == "resolve":`, with `s_op` assigned at :14818 as `str(stp.get("op", "activate"))` -
  reachable, unexercised, and NOT a phantom. It calls `CustomCardEffects.resolve_chain_link` without the `can_activate`
  gate. This entry first called it a phantom by reading the `cdo == "resolve"` site at :8436 and stopping there; `cdo`
  does come from `stp["do"]`, but that was one site out of four dispatch variables. Corrected the same hour it landed.

SO THE DISPOSITION IS NOT "not reachable from a cell" FOR ANY OF THE EIGHT. Each is one step dict away: `{"op": "trim",
"n": 30}` inside a `seq` act's steps, and the same shape for the other six. The seven rows describe ops a cell can drive
and no fixture drives, which is fixture debt rather than a dead row. `resolve` is the only one of the eight that should
leave the table, and that is the harness lane's edit, not this lane's.

RULE (ledger): "no fixture exercises this row" and "no cell can reach this row" are different findings with different
fixes, and only the second justifies deleting a row. The scan reports the first; this read reports the second.

RULE (ledger): a negative claim about a dispatch needs a grep on EVERY dispatch variable (sop, s_op, s_op0, typ, and any
other assigned from the step's own keys), not a read of the first site that matches the name. "resolve is not a step op"
survived an hour and reached a commit and a README section because one site was read and three variables were not.

## 2026-12-15 — the chain-link entry IS removed, by the frame step and not by the activation path

CODE-READ at main 9d2d1c25, no run, no fix. The row's premise ("the chain-link entry is never removed") is true only for
one shape and false for the normal one.

CREATED in two places, both writing the active list at 0xa15e80 + counter*0x14 and incrementing the u16 at 0xa15fc0:
- `duel_port_b.gd:206-218` - the engine's own activation route (`f53b960`), which also notes the card
  (`note_native_chain_card`) and fires `CustomCardEffects.on_chain_link_added`.
- `duel_port_f.gd:1163-1171` - the network route, which copies an entry in and increments the same counter.

REMOVED in two places, neither of them on the activation path:
- `duel_port_f.gd:1105` in `f53d550` (the chain transfer): `m.set_u16(0xa15fc0, 0)` and then the pending list is copied
  over. IT EARLY-RETURNS at :1099-1101 WHEN THE PENDING COUNTER 0xa15fc2 IS ZERO, before that clear.
- `duel_port_f.gd:1941` in the resolve state machine: `m.set_u16(0xa15fc0, count - 1)` per resolved link, with
  `_f_resolve_remove(entry, ...)` (`:1714`) clearing the entry's slot bit at `:1930`.

REACHED EVERY FRAME, not from the activation: `duel.gd:373` calls `f53dbf0()`, whose stage 5 calls `f53d550()`
(`duel_port_f.gd:1049`), which calls `f53ca00()`.

SO: a custom card's activation path does NOT itself reach a removal - and it does not need to. The engine's own chain step
drains the list every frame whenever a pending link exists. The one shape that survives is an entry written straight into
the ACTIVE list while the pending counter is 0, because `f53d550` returns before the clear; that is the shape the row was
written about, and it is also why nothing shows in play - the ordinary case always has a pending link behind it.

RULE (ledger): "created here, never removed" needs the removal sites read to their early returns. A clear that sits
behind an early return is not a clear for every caller, and the difference is the whole finding.


## 2026-12-15 — a patch that did not arrive: three ways the client can say nothing

CODE-READ plus runs on the landing tree, no build. Patch 5 was published and verified from the bytes
the CDN actually served (1,055,488 B, sha256 aaf24b3e...), and the player opened the game and saw
nothing change. Neither cause was the patch.

THE PATCH IS FINE, MEASURED END TO END. With the client's own state simulated (user://patch holding
patch 4's manifest and its 897,896-byte pck) and res://build_info.json present with
android_version_code 97348382, the first launch printed `PATCHBOOT mounted=1 base=97348382
patch_version=4 files=20` and then `PATCHFETCH state=ready reason=installed patch_version=5
bytes=1055488`; the second printed `PATCHBOOT mounted=1 base=97348382 patch_version=5 files=19
sha256=aaf24b3e...` and `PATCHFETCH ... already_current installed=5 feed=5`, with state.json reading
{"mounted": true, "reason": "ok", "patch_version": 5}. The signature verifies as well: openssl
against core/patch_public_key.gd says "Verified OK" for the published patch 5 manifest, and for
patch 4's as a control. The signed payload is six lines (domain, patch_version, base, target, size,
sha256, sha256(notes)) and does NOT cover the file list, so a 19-file patch under a 20-file patch's
scheme is structurally the same thing - the file count cannot fail a mount.

ONE: THE MANIFEST REQUEST COULD BE SERVED STALE. `update_feed.check()` sends `?t=<unix>` and
`Cache-Control: no-cache`; `patch_fetch._load_manifest()` sent neither, so a launch that landed on a
CDN edge still holding the previous manifest read want=4, installed=4 and finished
`already_current` - no dialog, no download, nothing to see. Fixed: the manifest fetch now carries
both, measured against a local server that logs what it receives (`PATH
/patch_manifest.json?t=1797356384`, `Cache-Control='no-cache'`). The patch-bytes request stays bare
on purpose: a .pck is immutable per version and a Range request must not be cache-busted. Live-feed
re-run after the fix: a patch-4 client takes patch 5, 1,055,488 bytes, sha verified.

TWO: A REFUSED MOUNT IS INVISIBLE. `patch_boot._refuse()` writes user://patch/state.json
{"mounted": false, "reason": ...} and prints `PATCHBOOT mounted=0 reason=...`; the player sees
nothing, the old patch is not removed, and the same refusal repeats every launch until a new
manifest lands. state.json lives in app-private storage, so it cannot be read without adb. The game
knows and the person does not.

THREE, AND IT IS THE COST OF TONIGHT'S OWN FIX: build_version.txt and build_info.json are
NEVER_PATCHABLE, so a mounted patch no longer changes the footer. Base and patched read the same
string, and the only visible evidence that a patch took effect is the feature it carries (patch 5:
the seventh dock button). Worth it - a patched install reporting a version its APK is not would be a
lie in the one place a player looks when reporting a bug - but it has to be known, and the next
person to ask "why does the footer not show the patch" gets this paragraph.

RULE (ledger): "the player sees nothing" is not one failure mode, it is at least three - the client
never asked, the client asked and was refused, the client asked, was refused, and told nobody. Say
which one you measured before calling a publish broken.


## 2026-12-15 — WHAT SHIPPED TONIGHT (2.1.3 and patch 5) AND WHAT IS OPEN

**Artifacts, both read off disk rather than off a build log.** `PowerOfChaos-v2.1.3.apk`: 130,996,582
bytes, sha256 `5f36b4686adf5b1e88301e5ce03ba8d434eb97940acd76c193c7fd43c4a0fcde`, version
`v2.1.3-ʂĦαdow-android`, version_code 97355590, cert `5e1946af...`, built from main `5a252e55` - and
NOT distributed: the feed stays at 1.10.10 / 97348382 by his word, and he hands out APKs himself.
`patch-5.pck`: 1,055,488 bytes, sha256 `aaf24b3ef71c3eda8363087173e847e6a957dfac964a303afdc0774c8319a9e6`,
base and target 97348382, 19 files, 5 chunks, published to `update-feed` at `92549756` and verified
from the bytes the CDN served, then confirmed mounted on his own phone (seven dock buttons).

**STRUCK AS SHIPPED:**

- ~~The reports button on the Android launcher~~ - **SHIPPED in 2.1.3 and patch 5.** It was never in
  `launcher_android.gd`: the dock every phone runs declared six buttons and no way into the panel,
  because the button was added to the desktop dock and forgotten in the Android one
  (`autoload/game.gd:786` picks `launcher_android.gd` on a phone). His device now shows seven, which
  is the first confirmation of this feature from a phone rather than from a capture.
- ~~The version string being shadowed by a patch~~ - **SHIPPED in patch 5.** A patch carrying
  `build_version.txt` and `build_info.json` turned the footer into «v4-patch» and made the
  check-for-updates dialog name the wrong version; both files are in `NEVER_PATCHABLE` now and drop
  out of the diff. Consequence, deliberate and written into `patch-release.yml`'s header: a mounted
  patch no longer changes the footer, so the feature it carries is the visible evidence.
- ~~The cache-buster on the patch manifest fetch~~ - **LANDED on main `24014f98` as client code;
  ships in the next build, not in a patch.** `patch_fetch._load_manifest()` sent neither `?t=` nor a
  cache header while `update_feed.check()` sent both, so the one request that decides whether a patch
  is offered could be served a stale edge copy. Measured before and after against a local server that
  logs what it receives.
- ~~The workflow artifact deletion that made a built patch unfetchable two minutes after its run~~ -
  **LANDED on main `7d169a3f`.** The clean step deleted every artifact by id; it is now a deny-list on
  `patch-*`, so it keeps deleting 799 MB APKs and leaves the ~340 KB patch artifacts alone.

**APPENDED AS NEW - not shipped and not done:**

- **The update bar:** the patch download presented as an update, with its size and how much has
  downloaded, inside the panel he presses. His own words define it now: «المفروض يكون موجود في خانة
  التحقق من وجود التحديثات».
- **A refused mount is invisible:** `patch_boot._refuse()` writes the reason to `user://patch/state.json`
  and the player sees nothing, on every launch, until a new manifest lands. Same class as the bar:
  the system knows and the person does not.
- ~~**The summon entrance:** a narrowed `by_id` patch measures empty=0 both ways with the control
  unmoved, waiting on a picture and on the three flight sites at `:4906` / `:5180` / `:5273` being
  driven. Unmoved control means this is not yet evidence.~~ - **SHIPPED IN PATCH 10** (`305e796e`); see
  2026-12-16 06:15.
- **Three staples are written and statically gated but NOT RUN - 3979, 3980, 3981** - and four are
  named blockers.

**AND THE LINE THAT CHANGES HOW ALL OF THE ABOVE GETS DELIVERED (his standing rule, 19:43):** every
update gets a build and the patch goes out, with no question in between. The feed APK is excluded
until the update bar ships.

## 2026-12-15 late — 2.1.6 AND PATCH 8: the update notice speaks, both faces, and the failure has a sentence

**Artifact:** `PowerOfChaos-v2.1.6.apk` (also `PowerOfChaos-Android.apk`), **131,033,783 bytes**, version
`v2.1.6-ʂĦαdow-android`, version_code **97361034**, sha256
`aaebbb63db688358893d4db14e61b775676f899ea110de2586d01ee09a80800e`, signing cert `5e1946af...` (the pinned
key). Built by run `49621056656` from main `37fbd9ee`.

**Checked off the artifact, not off the log:** the sha256 was recomputed from the downloaded APK and matches
both the published `.sha256` asset and `ANDROID_RELEASE.json`; `assets/build_info.json` inside the APK reads
version `v2.1.6-ʂĦαdow-android`, code 97361034; and `assets/scenes/launcher/update_dialog.gdc` inside the APK
carries all four strings - «خلص التنزيل. هيتفعّل لما تقفل اللعبة وتفتحها تاني.», «التنزيل ما كملش. هحاول تاني
لما تفتح اللعبة.», «تمام», «تخطي».

**WHAT IS IN IT** - one component, four fixes and two faces:
- the notice draws above every launcher layer (the online prompt used to cover it at layer 110 while the code
  reported it visible);
- it stays up until the player dismisses it instead of vanishing when the bytes stop;
- the button reads «تخطي» alone while bytes move, and «تمام» when the download has finished;
- the footer status line opens the notice instead of swallowing the press;
- a FAILED download now says «التنزيل ما كملش. هحاول تاني لما تفتح اللعبة.» instead of going blank with the
  button still reading «تخطي».

**MEASURED HOW:** source runs under xvfb, both faces photographed - `/downloads/patch_finished_line.png`
(100%, «3.2 ميجا من 3.2 ميجا», finished line, «تمام») and `/downloads/patch_failed_line.png` (37.4%,
«1.2 ميجا من 3.2 ميجا», failed line, «تخطي»). The failed picture came from an instrument that drove the
dialog's failed branch itself because the run had no feed; the same run also hit a real `finish(false)` from
the boot gate, so the branch is reachable and not only wired.

**NOT MEASURED: ANY OF IT ON A PHONE.** Every line above is a source run on a desktop tree. Nothing here
proves the notice draws on his device, and the reason that matters is the whole evening: the source run drew
the notice while his install did not.

**A BUILD WAS CANCELLED ON PURPOSE.** Run `49620670344` started before the failed-download sentence arrived
and would have shipped without it; it was cancelled (completed/cancelled, nothing published) and the build
above carries both faces. A cancelled run does not publish, so no artifact was ever overwritten.

**Patch 8, published to `update-feed` (`e8f22a99`):** 3,400,476 bytes, sha256
`d062f7c08b56c2dce22409e3d27afa80258a076c650d825b774724a9a90bf1c4`, base and target version_code 97358856
(cut against `PowerOfChaos-v2.1.4.apk`, the build on his phone), 21 files, notes line the owner wrote:
«شريط التحديث بقى بيظهر فوق أي حاجة وبيفضل لحد ما تقفله، وخانة التحديثات بقت تقولك فيه إيه.» The patch file was
downloaded from raw and its sha256 recomputed to match the manifest.

**AND THE LIMIT THAT IS NOT A FOOTNOTE: patch 8 carries client code.** It can only be used by a client that
already has the notice. It cannot fix a client that cannot see patches. The APK is the carrier.

### THE FEED'S EDGE CACHE IS FIVE MINUTES, AND A CACHE-BUSTER DOES NOT BEAT IT (measured 2026-12-15, two readers)

A publish to `update-feed` is at the origin immediately and is NOT on `raw.githubusercontent.com` for
about five minutes. Patch 8 was published at 21:09:30 and the raw URL answered patch 7 at 21:09:45,
21:11:55 and 21:13:40, then patch 8 at 21:14:41-21:14:51. Both readers measured the same window from
different machines.

**AND THE BUSTER WE ADDED BUYS NOTHING.** `?t=<nanoseconds>`, `Cache-Control: no-cache`, and both
together each returned the same stale body for the whole window. raw ignores the query string and the
request header for this cache; the response carries `cache-control: max-age=300`. The only thing that
works is waiting out the edge.

**What follows, and it is a design consequence rather than a bug to patch:** every publish has a
five-minute window in which a client asking correctly gets the old manifest, and no client-side
cleverness closes it. If a publish has to be visible immediately, the feed must not be served from
`raw.githubusercontent.com`. The `?t=` cache-buster in `patch_fetch` stays because it is harmless, but
it must not be read as protection.

## 2026-12-15 late — 2.1.7 AND PATCH 9: nine cards, their faces, and the emote in the left column

**Artifact:** `PowerOfChaos-v2.1.7.apk` (also `PowerOfChaos-Android.apk`), **131,149,290 bytes**, version
`v2.1.7-ʂĦαdow-android`, version_code **97363678**, sha256
`5ea04c8c80bcf69b5c7675424c3761f74dc756579089f3a62c2e8820c1dfdb97`, signing cert `5e1946af...` (the pinned
key). Built by run `49630012887` from main `c26eab89` (release commit, counter 83).

**Read off the artifact, not off the log:** the sha256 was recomputed from the downloaded APK and matches
the published `.sha256` asset and `ANDROID_RELEASE.json`; `assets/build_info.json` inside reads v2.1.7 and
code 97363678; all nine new faces are inside as loose `assets/assets/cards/faces/ad_<passcode>.webpbin`
with byte sizes identical to the sources; `assets/scenes/duel/duel_emotes.gdc` (the emote placement fix)
and `assets/duel/core/extra_card_effects.gdc` (the two fusion recipes) are both in it.

**WHAT IS IN IT** - two changes, one build:
- **the emote placement fix** (`02ded842`): a playing expression draws in the left column, right edge at
  the card preview's 205, bottom 6 px above the instructions box, lifted above the open picker. Measured
  at the landing tree with the failing arm as its control: unfixed `(304,168)-(496,360)` 16 checks 8
  failed; fixed `(10,167)-(202,359)` 16/0; picker open `(10,109)-(202,301)`; the 22-check regression 22/0
  on both trees.
- **nine cards** (`b8180d7a`): internal_id 3981-3989, index 2094-2102, pack 7, faces packed with
  `pack_art.py` (2018 -> 2027, added 9, skipped 0, replaced 0, all ZIP_STORED). Geo Gremlina and Geo
  Kraken are fusable and that is measured (`probe_earthbound_fusions`: 3 scenarios, 0 failed, the
  must-fail control stopped at its first failure). **None of the nine has an effect arm** - they are
  rows and art that do nothing when activated, and the user was told so before it shipped.

**NOT IN IT:** Unchained Soul Lord of Yama (a LINK-2, and this engine has no Link Summoning at all), and
the One Day of Peace arm, which is WIP and measured red on its damage half - a card that draws two cards
and then lets damage through looks like it half-works, which is worse than one that does nothing.

**Patch 9, published to `update-feed` (`b9d3b3a3`):** 2,782,792 bytes, sha256
`a1b2776be7ecbdce4f077810a807c03a9308d3eacfb8a9c954fdcd8627f31c21`, base and target version_code
**97361034** (2.1.6, the build the user confirmed he is on), 25 files. Raw answered patch 9 at 21:46:53,
eleven seconds after the publish - the edge was already fresh on that path, so the five-minute window
did not apply this time. Do not read that as the window being gone.

### THE DELIVERY RULE, written here because a message between two agents is not a place the next person reads (2026-12-15, from the owner)

**A change to how updates are delivered has to arrive in an APK, never in an update. A patch cannot
fix the client that cannot see patches.**

Why it is a rule and not a note: the update notice spent an evening invisible on a phone while the
source run drew it, and every fix for it - the dialog's layer, staying up until dismissed, the wording
of its button, its failed face - lives in the launcher, which is client code. A patch is mounted by the
client that already runs. So the order is fixed: the APK carries the notice, the patch rides on a
client that can see it. Anyone reading this before cutting a "fix" for the updater should read the
first line again.

## 2026-12-15 late — FIVE ROWS FROM THE LAST HOUR, APPENDED AND NOT ACTED ON

Recorded as they were given, with what is measured and what is only reported kept apart. Nothing here
has been acted on in this tree.

1. **A card arriving has no transition, and it is one cause for all three routes** - a card is drawn in
   its zone from frame 0 while the summon effect plays over it, so a normal summon, an effect's special
   summon and a Spell all look like a pop. He reported it as "the animations got worse in the update";
   the animation code did not change in that update, so this predates it. *Status: reported by the user,
   diagnosed by the animation lane, fix ordered on that lane, patch to be cut on top of 2.1.7.* Not
   measured here.
2. **A destroyed card teleports to the Graveyard** - both destruction routes pass instant and the
   presentation turns that into one frame. A separate defect from 1, ordered second and only after 1 is
   measured. *Status: reported, not measured here.*
3. **Online, a non-continuous Spell stays on the opponent's field.** Reported by him tonight, code-read
   to the ghost-card family rather than to presentation, repro ordered before any fix. *Status:
   code-read only; there is no repro yet, so there is no verdict.*
4. **PC build: no in-game patches, and the update line advertises an Android APK it cannot use.** Found
   while building the PC package he asked for. The Windows build writes `build_info.json` with a version
   and no `android_version_code` (`tools/build_windows.py:190`), so `patch_fetch` refuses every patch on
   its base check and every PC update is a full download of the exe and pck; and because
   `patch_pending()` compares versions without reading why a fetch failed, the footer can still claim an
   update is available, behind which sits the Android APK. *Status: code-read, not measured on the
   shipped pack - **NOW MEASURED on the shipped pack itself**: the Windows build's own PC-arm screenshot
   (run 49645690504, artifact pc-arm-c993bd67) boots the launcher and shows `v2.1.7-ʂĦαdow-android` in the
   footer beside "A new update is available · Press to update" on a build that IS the latest. So the PC
   client advertises an update on first launch and the only thing behind that line is the Android APK.
   Same family as the Android silent refusal, on the platform nobody had looked at.*
5. **The report system is proven end to end on the live relay** - a real client filed a report from the
   duel chat and the panel read it back from Postgres, nine steps green, and a genuine player report at
   19:40 was removed from the panel 18 seconds later. The announcement copy is written and waiting on
   the owner's word. *Status: measured by the lane that owns it, on the live relay; nothing to do here.*

## 2026-12-15 late — THE PC UPDATE LINE: what landed, and what the PC patch system still needs

**The defect, measured.** The shipped PC build advertised "A new update is available · Press to update"
on a build that was the latest, and the only thing behind that line was the Android APK. Two causes in
`patch_fetch`: `manifest = parsed` was assigned BEFORE the platform and base checks, and
`patch_pending()` never reads `state`, so a refused manifest stayed in memory and kept the menu line lit
forever; and one manifest served two platforms whose version codes are two different number spaces.

**Landed (main 454fc331, 10625b36):**
- the manifest is assigned only after every check passes, so a manifest the client cannot apply is not a
  pending update;
- every manifest declares `platform`, the client refuses a mismatch, and a PC build reads
  `pc_version_code` from its own `build_info.json` while Android reads `android_version_code`;
- `build_windows.py` stamps `platform: "pc"` and `pc_version_code` (the tree's build counter) into
  `build_info.json`, and the same two fields into `WINDOWS_BUILD_MANIFEST.json` so a patch workflow can
  read the base code from the published release instead of being told it;
- `patch_fetch` takes a test seam `--patch-platform=android|pc`, because a desktop binary cannot report
  itself as Android and the two platform branches are otherwise unmeasurable on one machine. A real
  build never passes it.

**Measured both arms against the real feed:** PC - fetch refused (no PC manifest exists yet), footer line
EMPTY; Android - patch 9 offered, 2,782,792 bytes downloaded and installed, footer then read
«أنت على أحدث نسخة».

**What the PC patch system still needs, and it is its own job:**
1. a PC export path for `tools/patch` - `build_export.sh` exports the ANDROID preset and writes
   `android_version_code`, and `base_from_apk.py` takes an APK; a PC patch needs the Windows Launcher
   preset, a PC `build_info.json`, a base `.pck` instead of an APK, and the Windows export templates
   installed in the patch workflow (it installs `android_release.apk` and `linux_release.x86_64` only);
2. a `patch-release.yml` branch with a platform input, publishing `patch_manifest_pc.json` and
   `patch_pc_<n>.pck` beside the Android ones so a Windows client can never be offered an Android APK;
3. two PC builds - one as the base, one to cut the patch against - before anything can be mounted.

**Done means: a PC client on an older build downloads and mounts a PC patch and the footer is true
afterwards, and an Android client is still offered only Android patches. Not reported until measured.**

**AND THE CONDITION ON THE NEXT PC BUILD, in the owner's words:** it must carry the silenced line, so
nobody downloads a PC build that still claims an update it cannot install. The PC build published
tonight (the mirror the owner asked for; the link lives in the message thread, not here) predates
454fc331 and still shows the false line - it is the right thing to hand over for the nine cards and the
emote fix, and the line in it is a known lie.

### The same three, in the owner's order of record (2026-12-16 00:08) — full detail above in the 771c5371 section

1. **The PC build's false update line is gone** (`454fc331`): a manifest the client cannot apply is no
   longer a pending update, each manifest declares its platform, and a PC build reads `pc_version_code`
   while Android reads `android_version_code`. Measured both arms - PC line empty; Android still offered
   and installed patch 9 and then read "up to date".
2. **The PC in-game update system is an ordered job, not a question:** he wants patches on PC the way they
   work on Android. It needs two PC builds, the Windows preset in the patch workflow, and
   `patch_manifest_pc.json` beside the Android one. Not started before tonight's end, and **not to be
   called done until a PC client mounts a PC patch**.
3. **The Windows build manifest now records `platform` and `pc_version_code`** (`10625b36`), so the patch
   workflow can read its base from the published release instead of being told it.

## 2026-12-16 00:16 — THE THREE FAN GOD CARDS: source text recorded, and the three things that block the rows

**Owner's decision:** names use زعيم, never إله. Available offline and in local versus like any other
card, refused in online duels by the gate built at `4168c9ae` (both sides of the wire). No earning gate.

**The refusal sentence, his, verbatim:** «ديك الأونلاين فيه كارت من كروت الزعماء — الكروت دي للأوفلاين
واللعب المحلي بس.» It replaces the generic sentence for the `offline_only` reason.

**Passcodes:** fan cards with no official passcode, so ids in the free range, and the row must say so so
nobody later mistakes them for Konami cards.

**The source text, transcribed by the owner from the fan cards (recorded here so it cannot be lost; the
Arabic descriptions are NOT written and must not be invented):**

1. **زعيم الرياح — THE WINGED DRAGON OF RA** — DIVINE-BEAST — ATK ? / DEF ? — 3 tributes, cannot be
   Normal Set; its Normal Summon cannot be negated; when it is Normal Summoned, card effects cannot be
   activated; unaffected by other card effects; original ATK/DEF equals the combined original ATK/DEF
   of the monsters Tributed for its Summon; you can Tribute any number of monsters you control to
   increase its ATK by their ATK; when Normal Summoned you can pay LP down to 100 and it gains ATK/DEF
   equal to the LP paid; you can pay 1000 LP, then target 1 monster on the field and destroy it; once
   per turn, during the End Phase, if it was Special Summoned, send it to the GY.
2. **زعيم العذاب — OBELISK THE TORMENTOR** — DIVINE-BEAST — ATK 4000 / DEF 4000 — 3 tributes, cannot be
   Normal Set; Normal Summon cannot be negated; when Normal Summoned, card effects cannot be activated;
   unaffected by other card effects except originally Divine-Beast monsters; you can Tribute 2 monsters
   and choose one: destroy all monsters your opponent controls, or this card's ATK becomes 99999 for one
   attack; once per turn, during the End Phase, if it was Special Summoned, send it to the GY.
3. **زعيم السماء — SLIFER THE SKY DRAGON** — DIVINE-BEAST — ATK X000 / DEF X000 — 3 tributes, cannot be
   Normal Set; Normal Summon cannot be negated; when Normal Summoned, card effects cannot be activated;
   unaffected by other card effects except originally Divine-Beast monsters; gains 1000 ATK/DEF for each
   card in your hand; if a monster(s) is Normal, Special or Flip Summoned to your opponent's field, that
   monster loses 2000 ATK and is destroyed if its ATK becomes 0; once per turn, during the End Phase, if
   it was Special Summoned, send it to the GY.

**THE THREE THINGS THAT BLOCK THE ROWS, none of them mine to decide:**
1. **The Arabic descriptions.** Player-facing Arabic is the owner's to write. The English above is the
   source; the Arabic must come from him, or he gives permission to draft it for his correction.
2. **The faces.** The deck builder lists a card only when `CardDB.has_card_art(card)` AND the player owns
   at least one copy (`deck_editor.gd:503`). A row with no art is invisible to a player no matter what
   else is right, so the three need faces before they can be "available like any other card".
3. **Ownership.** Cards are not granted automatically - the one-time extra-card grant was reverted and
   both save keys remain. "Available offline" therefore needs a decision: a one-time grant of 3 copies
   for these ids (a save migration), or placing them in the reward pool. Not chosen here.

**AND THE EFFECTS ARE A SEPARATE JOB, said so it is not read as done:** the three carry long anime
clauses and each needs its own measured cell with a control, the way every other card does. A
4000/4000 Divine-Beast that does nothing is worse for the player than no card, so the rows do not ship
as silent bodies without the owner knowing that is what they are.

### The owner's Arabic card text, verbatim, for the three fan God cards (2026-12-16 00:16)

Recorded here as the source of the rows. NOT to be reworded, and not to be replaced by the official text.

**زعيم الرياح** (face: reuse 2501 `ad_10000010.webp`, the existing Ra row - same monster, already 200x290):
يتطلب ٣ تضحيات للاستدعاء العادي (لا يمكن وضعه على الملعب وجهًا لأسفل). لا يمكن إلغاء استدعائه العادي، ولا يمكن تفعيل تأثيرات الكروت عند استدعائه. لا يتأثر بتأثيرات الكروت الأخرى. هجومه ودفاعه الأصليان يساويان مجموع الهجوم والدفاع الأصليين للوحوش التي ضُحّي بها لاستدعائه. يمكنك التضحية بأي عدد من الوحوش التي تتحكم فيها لزيادة هجوم هذا الكارت بمقدار هجوم الوحوش المُضحّى بها. عند الاستدعاء العادي: يمكنك أن تدفع نقاط حياتك حتى يتبقى لك ١٠٠ فقط، ويكسب هذا الكارت هجومًا ودفاعًا بمقدار ما دفعته. يمكنك دفع ١٠٠٠ نقطة حياة لاستهداف وحش على الملعب وتدميره. مرة واحدة في الدور، أثناء الطور، إذا استُدعي هذا الكارت استدعاءً خاصًا: أرسله إلى المقبرة.

**زعيم العذاب** (face: reuse 2500 `ad_10000000.webp`, the existing Obelisk row):
يتطلب ٣ تضحيات للاستدعاء العادي (لا يمكن وضعه على الملعب وجهًا لأسفل). لا يمكن إلغاء استدعائه العادي، ولا يمكن تفعيل تأثيرات الكروت عند استدعائه. لا يتأثر بتأثيرات الكروت الأخرى إلا وحوش نوعه الأصلي. يمكنك التضحية بوحشين واختيار واحد من تأثيرين: تدمير كل وحوش خصمك، أو أن يصبح هجوم هذا الكارت ٩٩٩٩٩ لهجمة واحدة فقط. مرة واحدة في الدور، أثناء طور النهاية، إذا استُدعي هذا الكارت استدعاءً خاصًا: أرسله إلى المقبرة.

**زعيم السماء** (face: reuse 2502 `ad_10000020.webp`, the existing Slifer row):
يتطلب ٣ تضحيات للاستدعاء العادي (لا يمكن وضعه على الملعب وجهًا لأسفل). لا يمكن إلغاء استدعائه العادي، ولا يمكن تفعيل تأثيرات الكروت عند استدعائه. لا يتأثر بتأثيرات الكروت الأخرى إلا وحوش نوعه الأصلي. يكسب ١٠٠٠ هجوم ودفاع لكل كارت في يدك. إذا استُدعي وحش إلى ملعب خصمك في وضع الهجوم أو الدفاع، يخسر ذلك الوحش ٢٠٠٠ هجوم، وإذا وصل هجومه إلى ٠ بذلك يُدمَّر. مرة واحدة في الدور، أثناء طور النهاية، إذا استُدعي هذا الكارت استدعاءً خاصًا: أرسله إلى المقبرة.

**Type:** Divine-Beast is type 24, and the pack's own Arabic label for it is «زعيم» (CardDB.TYPE_NAMES_AR:24) -
so his naming choice matches the type name the game already prints, and no new label is invented.

**Order the owner set:** effects first, each with its own measured cell and a control, and the three rows
land together when all three are measured. Not rows first.

## 2026-12-16 01:09 — TWO ROWS FROM THE OWNER'S LOG: the زعيم cards are live work, and the harness guard floor is closed

1. **The three زعيم cards are a live job, not a question.** The online gate is built and measured
   (`4168c9ae`): a marked card is refused on both sides of the wire, the online deck editor no longer
   offers it, and with no marks configured the rule is INERT rather than a blanket refusal. The rows
   wait on the three effects - each with its own cell and a control - and then on the one-time grant of
   three copies, measured on a real save. The Arabic texts are the owner's and are in the ledger above;
   nothing in them is to be reworded, and none of it is to be replaced by the official wording.
2. **The harness guard floor is closed and pushed**, `e9945e0a` then `28bcf65b`: an unread scenario key
   or an unread act/step key is now charged as an INSTRUMENT guard at both levels and **cannot be
   absorbed by a cell's own `expect_guards`**. Measured before landing: 0 cells change verdict - 31 cells
   carry an unread key and none declares `expect_guards`; 44 declare `expect_guards` and none carries an
   unread key. A cell's OWN declared guard is still absorbable, which is what an allowance is for.
   Re-measured on the landing tree after the push: `zz_ukey_charge_arms.json` RED with
   "INSTRUMENT GUARD ... cannot cover them (absorbed 0)" beside its GREEN clean twin,
   `probe_guard_decl.json` unchanged (2 failed, guards 2, absorbed 1), and an ordinary fixture
   (`probe_earthbound_fusions.json`) 3 scenarios 0 failed. Post-apply md5s match the lane's claim byte
   for byte: harness `b96c3bce…`, README `b2486c4a…`.

## 2026-12-16 02:11 — THREE ROWS FROM THE OWNER'S LOG, and the attribution of the one red cell

1. **The ten hook-only cards: the premise was wrong and the real defect was two cards.** Landed `524e1ccd`
   then `d74b9ea2`. Eight of the ten always dispatched by event; two were genuinely dead on the
   card-effect flip route - 729 Dark-Eyes Illusionist and 1337 Bombardment Beetle had a custom arm and no
   `NATIVE_OVERRIDES` entry. Both RED before, GREEN after, RED again with the arm disabled. Plus 954 Toon
   World's only arm had no cell and now has one with a control. Audit reads zero on all four counters:
   unroutable 0, hook-only with no route 0, helper-only 0, HOOK_ONLY_IDS drift 0.
2. **The review pass caught the lane's own 585 cell staying GREEN with its arm disabled** - it was a
   witness for the engine's own row, not a claim about the custom arm. Re-cut in `d74b9ea2`: the old cell
   now says what it is, and a new cell names the arm on the flip-summon route, where with the arm off the
   run is REFUSED rather than red. Measured after the re-cut: 7 scenarios, 0 failed.
3. **Review-pass results worth keeping:** three green-without-testing routes closed by order
   (`expect_guards` absorbing any non-instrument guard; `expect_fail` controls that do not name the failing
   key; the absence bucket counted but never counted as unmeasured); five that are not closable, named in
   the pass file.

**THE ONE RED CELL, ATTRIBUTED, and it was not caused by the change.** `zz_ten_claims.json` cell "1048 The
Stern Mystic FLIP..." (`expected p0.events.flip.0 == 2.0, got 1`). Same fixture, properly imported
worktree at the PARENT commit `aa2b4a5e`: **10 scenarios, 3 failed** - 729, 1337 and 1048 all RED. On the
landing tree after the change: **10 scenarios, 1 failed** - only 1048. So the change turned two of those
three green and 1048 predates it. 1048 is therefore a pre-existing red in another lane's cell: the
expectation needs re-cutting by the lane that wrote it, and it is not mine to edit.

## 2026-12-16 02:15 — THE THREE زعيم CARDS: the implementation map, so the next pass is mechanical

**Ids, chosen and checked free:** 3990, 3991, 3992 at index 2103, 2104, 2105 (the pool's last row is
3989/2102). Type 24 (Divine-Beast, printed «زعيم»). Pack 7. Faces by reference, no new art:
3990 زعيم الرياح -> `ad_10000010.webp` (the existing Ra row 2501); 3991 زعيم العذاب -> `ad_10000000.webp`
(2500 Obelisk); 3992 زعيم السماء -> `ad_10000020.webp` (2502 Slifer). Each row carries
`"online": "offline_only"` so the gate built at `4168c9ae` refuses it online.

**Where each shared clause already lives, so nothing is rewritten:**
- "cannot be Normal Set" and the closed summon/response window: `custom_effects_monsters_1.gd:184-191`
  (`cid in CustomDuelOps.EGYPTIAN_GOD_IDS and is_set`) and `custom_duel_ops.gd:8834 summon_window_closed_for_god`.
  Adding the three ids to `EGYPTIAN_GOD_IDS` (`custom_duel_ops.gd:78`) gives both, plus
  `is_divine_beast_cid` (`:8845`).
- **AND ONE THING THEY MUST NOT JOIN:** `SS_FORBIDDEN_IDS` (`custom_duel_ops.gd:4678`) contains 2501 Ra,
  because official Ra cannot be Special Summoned. Every one of the three fan cards has an End-Phase
  clause "if this card was Special Summoned, send it to the GY", which only makes sense if it CAN be
  Special Summoned. So the fan ids stay out of that list, and that is a deliberate difference from 2501.
- protection: zone flag `effect_immune` (`custom_duel_ops.gd:301` documents the flag set); the fan
  wording "except originally Divine-Beast monsters" needs the flag to be conditional, which is the one
  piece with no existing shape.
- End Phase: `custom_duel_ops.gd:3098 on_end_phase`.
- the two fusions and 3310 are untouched by any of this.

**Per card, what is new work:**
- 3991 زعيم العذاب (Obelisk fan): the Tribute-2 CHOICE - "destroy all monsters your opponent controls"
  OR "ATK becomes 99999 for one attack". 2500's arm at `custom_effects_monsters_1.gd:864` only knows the
  first; the second needs an ATK override that expires after one attack.
- 3990 زعيم الرياح (Ra fan): original ATK/DEF = combined original ATK/DEF of the tributed monsters; pay LP
  down to 100 on Normal Summon for an equal ATK/DEF gain; pay 1000 LP to destroy a monster; and the
  tribute-any-number ATK gain. 2501's arm knows only the 1000-LP destruction.
- 3992 زعيم السماء (Slifer fan): +1000 ATK/DEF per card in hand, and the -2000-and-destroy clause on any
  monster summoned to the opponent's field. 2502 is the closest existing shape.

**Cells:** one per card with a control that fails, and the control must be the same board with the arm
disabled - the 585 lesson from tonight: a cell that stays green with its arm off is a witness, not a
claim. Rows land only after all three are measured, then the one-time grant of three copies measured on a
real save.

## 2026-12-16 02:45 - the harness series is landed, and its patch-2 census is VOID

Landed at 61346db7 on top of 974dff13: the four harness patches (186c968b guard names, 7baf8a94
control must name its claim, 623af0cc absence witness must be red, 5db1f3a7 README), duel_harness.gd
e165fcea, README 2fd2bec5. Verified off disk patch by patch; the five updated fixtures ran 11 cells
with the six absorbing controls GREEN at guards_absorbed+1, and the same 44 expect_guards=1 cells
copied with their names stripped went RED with guards_absorbed+0, so the rule bites both ways.

**The patch-2 census in 61346db7's commit body (7 read CONTROL NAMES NO CLAIM, 6 keep their refusal,
3 SETUP) is VOID and must not be quoted.** It was produced with a broken helper. `_truthy_decl`
compared a value to `false`, and comparing a Dictionary to a bool raises "Invalid operands
'Dictionary' and 'bool' in operator '=='", so `_declares_expect_key` said "no claim" for cells whose
expect is a dictionary - nearly all of them. Any number in that body about controls naming nothing,
including the 16 and the 10 that came from the lane, was measured with that helper.

Corrected by 7002ce49 at duel_harness.gd f885a3f1. Measured here, one file, before and after:
st_native.json "1306 CONTROL false-expect: discard while still face-down must NOT cost 300, but
expects 7700" and its sibling "1306 CONTROL false-expect: activated trap expects card face-down"
both read CONTROL NAMES NO CLAIM at e165fcea with the script-error line (rc=1); both read GREEN
"CONTROL OK: false expectation failed as intended" at f885a3f1 with the line gone (rc=0). A false
red on a control doing exactly what a control should do. The corrected census itself comes from the
harness lane in its own commit.

## 2026-12-16 02:47 — THE CONTROL-NAMES-NO-CLAIM CENSUS, CORRECTED, AND THE SEVEN MINUTES IT LIVED BROKEN

The commit `61346db7` carried a census measured with a helper that compared a Dictionary to `false`, which
raises "Invalid operands" and made every control whose expect is a dict read as declaring no claim. Its
numbers are VOID and replaced here, not reconciled. `7002ce49` then `c7e01c13` fixed the helper.

**The exposure window was seven minutes** (`61346db7` 02:38 to `7002ce49` 02:45). The false red was real,
and it was caught by running three cells AT THEIR OWN FILE instead of in a copied fixture - which is the
argument for the copied-fixture caveat being loud in every commit body.

**Corrected census, all 16 controls that declare no expect key anywhere, run at harness `f885a3f1`:**
- 7 charged CONTROL NAMES NO CLAIM: dark factory 3143, "CONTROL expects offered", 2773 Burst Breath Pyro,
  2773 Dragon refused, 2773 Dragon legal, 2646 empty GY, DS6 Skill Drain
- 6 REFUSED (no verdict to close): Bead face-up, CORE leak-check, CORE Cancel-2585, JOEY leak-check,
  JOEY Cancel-2585, "god in hand ... NOT activatable" (R-UW)
- 3 SETUP: the three `st_native` RECORD controls - SETUP at their own file BOTH before and after the fix,
  so the charge printed above them but never moved their verdict; they were never false reds there.

**Blast radius, not damage:** 593 cells carry `expect_fail` and a non-empty dict at top level, in 380
files, so all 593 were EXPOSED to the false red. The number actually misread is the number that RAN while
the broken helper was loaded, and every one of those is already named above or covered by the series
re-run at `f885a3f1`. 593 is the population to sample if that re-run moves anything we do not expect, not
a list to run end to end.

**Measured pair, for the record:** `st_native` "1306 CONTROL false-expect: discard while still face-down
... expects 7700" (its expect sits in `act.steps[1]`) was charged CONTROL NAMES NO CLAIM at `e165fcea`
and reads "CONTROL OK: false expectation failed as intended", GREEN, at `f885a3f1`.

## 2026-12-16 04:10 - TWO PLAYER-VISIBLE ITEMS ON MAIN, and neither closes his report

Both landed tonight and both change what a player sees. Struck against a build, not against a commit message.

1. **`305e796e` - a by-id Special Summon arrives out of its effect instead of under it.** Every summon that
   places a card directly (tokens, and any effect that summons by id with no pile entry to fly from) used to
   draw the resting card in its zone from the first frame while the summon effect played over it. The card now
   materialises out of the flash: seven frames of summon effect, the card at frame 7, the row shimmer from 17.
   The lane's measurement on its own rig, product renderer: before first_visible_frame=0 and hidden_frames=0,
   after 7 and 7. On this tree the apply was checked with `git apply --check` (its header named a stale base,
   c993bd67, and the hunk pre-images matched anyway) and probe_placement_615.json read the same six verdicts
   before and after. Presentation-only: the four other sites that pass `native_base_visible` are untouched.

2. **`4fb701f8` - a destroyed card's pieces leave the zone and travel.** The shatter used to finish inside the
   zone the card had already left, so the destruction read as a card breaking in place. Measured on the lane's
   rig at destroy_zone frame 40: before, pieces stayed in the zone (ink 4391, 4008, 3781 at f=46/47/48); after,
   ink 2775, 487, 0. **Timing is unchanged** - the card leaves the zone at f=47 and the pile gains it at f=48
   (PILEINK 0 -> 206) either way - because the effect's overlay does not hold the engine, so the travel runs
   after the command has moved on. Two limits land with it: the pile still takes the card while fragments fly,
   so both are on screen for a few frames, and four frames plus the overlay tail is deliberately a short travel.
   On this tree: hero_defpos_gate_hook.json read 3 GREEN with identical verdicts before and after.

**NEITHER ITEM CLOSES HIS REPORT.** Guardian Slime 2588 (his card, «هلاميّ الحارس») was measured three ways -
alone from the hand, into a zone a monster had just left, and with the optional-effect question open and answered
- and it animates correctly in all three. So his case is still open and still needs the five-second recording he
is being asked for in the morning. A fix that looks like it answers his complaint and does not is worse than no
fix, so these two lines say what they fix and nothing more.

**Not items, and they ship nothing to a player:** the harness series (`61346db7`, `7002ce49`, `52f2112b`, and the
NOTES corrections in `c7e01c13` and `f85eab86`), the README rule paragraph, and every notes commit tonight.

## 2026-12-16 04:26 - QUEUED, not started: the relay has no way to retract a published deck code

Found while checking the throwaway test residue against the live relay. `relay-server/server.js` has exactly two
deck-code routes, `POST /api/deck-codes/publish` (:2287) and `GET /api/deck-codes/get` (:2317). The only DELETE in
the file is for gift codes (:2046) and the other is a friend removal. So a published share code cannot be
unpublished through the API at all - not by its author, not by the admin.

**The residue it leaves live:** `TESTZERO2466` still answers 200 with {"name":"id-0 proof", deck main
[0,1,2,3,0,4,5,6,7,8,9,10]}. `TESTZ249747` is already gone (404). The five test accounts (TESTCPY, TESTID0,
TESTZERO, TESTREP, TESTTGT) are unverified - /api/players is 401 and /api/reports/list needs the admin passcode -
and stay as they are, because an inert account is better than a botched store edit.

**The item, in Main's shape:** an admin-only unpublish route on the same passcode gate the reports panel uses
(`POST` or `DELETE /api/deck-codes/unpublish` with the code), then use it on TESTZERO2466. It is not only about
our residue: a relay that cannot retract a code will matter the first time a player publishes something they
should not.

**Why it is queued and not done:** it is a relay deploy, and a relay deploy is a restart, not a seamless swap - the
18:55 restart took onlinePlayers 27 -> 19. So it needs a window where dropping players is acceptable, and it sits
after the cards on that lane's list.

## 2026-12-16 04:27 - GATE: a زعيم card enters a build when its printed clauses are measured, not when its first arm is green

3992 is on main (`2f5d0e9b`) with ONE clause measured - the +1000 per card in hand - and it must not ride a build
until the -2000-and-destroy, the protection clause ("except originally Divine-Beast") and the End Phase
send-to-GY are measured too. A half-working card is worse than an absent one: he will pull it in a duel, see the
missing half and report it as a bug, and he would be right. These three are his cards and the first thing he will
do with one is play it.

Same rule for 3990 and 3991: a card enters a build when its printed clauses are measured, not when its first arm
is green. If a build ever must carry one early, the condition is that he is told in the same message which parts
work and which do not.

## 2026-12-16 05:10 - ONE DAY OF PEACE IS A CARD, AND 3992 IS IN THE TREE BUT NOT A CARD YET

Two entries this hour, and they are not the same kind of thing.

**1. `c48d38c5` - One Day of Peace (3983) has code and cells.** Neither player takes damage until the end of the
opponent's next turn, implemented as a TURN NUMBER rather than a phase callback, so there is no scheduling across
a turn boundary and the open next-turn-Battle-Phase row is untouched. Which gate a direct attack reaches was
measured, not assumed: the engine's damage step calls battle_damage_final and applies each half only when non-zero,
so returning (0,0) suppresses the battle with no LP command issued. Four runs, all measured: the claim (GREEN, the
card resolves and the attack deals nothing), a must-fail control (the same attack with no card takes 2300 and lands
p1 at 5700), the window ending (two turns later the same attack takes its 2300 again, so it is not "forever"), and
a reverted run that goes RED on exactly one key, `p1.lp == 5700` instead of 8000 - which I ran myself rather than
taking on trust.
**Gaps, stated with it:** the effect-damage half (a burn card inside the window) is gated in code but has no cell,
and the draw half is NOT asserted because the harness pads every hand to six, so a hand-count key would be
decoration. What the cells do assert is that the card resolved and that the same attack which takes 2300 in the
control takes nothing here.

**2. `2f5d0e9b`, `ea1e889c`, `d6dbae2f` - 3992 زعيم السماء is IN THE TREE, and it is NOT a finished card.** Two of its
clauses are measured, each with a control that fails for the right reason: +1000 ATK/DEF per card in hand (the
reading falls 5000 -> 4000 when a summon spends a card), and the -2000 on a monster summoned to the opponent's
field, both halves - the loss (2400 -> 400) and the destroy when it reaches zero (a 1000-ATK monster leaves the
field and arrives in its own grave). Its row is in `extra_cards.json` at index 2105 with his Arabic name and text
copied verbatim from the ledger, and its face is the existing Slifer art by reference.
**OWED BEFORE IT IS A CARD:** the protection clause ("unaffected by other card effects except originally
Divine-Beast"), the End Phase send-to-GY after a Special Summon, and the three-tribute Normal Summon wiring. The
build gate above holds it out until those are measured. **It must not be read as "a new card shipped": a card that
half-works is worse than an absent one, because he will pull it in a duel, see the missing half and report it as a
bug - and he would be right.** The three زعيم cards are his, so this is the first entry in a while he will care
about by name, but only when they are whole.

**Also found and fixed on the way, because it reaches past these three:** `base_atk`/`base_def` return 4000 for
ctype 0x18 (Divine-Beast) before any row is read, so every type-24 card reads 4000/4000 whatever it prints; and
`prop` carries the printed stats in bits 9..17 (ATK/10) and 0..8 (DEF/10). A fan god row that prints X000 or ?/?
would read a god's stats before its own clause ran. The carve-out is `FAN_GOD_IDS` in `custom_duel_ops.gd`, with a
comment saying it is load-bearing and that 3991 agrees with 4000 by coincidence rather than correctness.

## 2026-12-16 06:15 - PATCH 10 IS LIVE: what a player now has, and the row it closes

**Artifact:** `patch-10.pck`, **6,278,156 bytes**, sha256 `213dab228ed897fcff2bdbaeb2c3b525e68a70fa4ba1305d5e12aa728425492a`,
patch_version **10**, base and target version_code **97361034**, 38 files, published to `update-feed` at
`fce2d6d6`. Verified off the bytes raw served: sha256 and size match the manifest, and the pack mounts with
`ProjectSettings.load_resource_pack`, after which `build_version.txt`, `build_info.json` and `project.binary` are
still absent. Bare raw answered patch 10 at 03:37:00Z, 3 min 8 s after the publish commit.

**STRUCK AS SHIPPED IN PATCH 10:**

- ~~`305e796e` a by-id Special Summon arrives out of its effect~~ - **SHIPPED IN PATCH 10**, `scenes/duel/duel_presentation.gdc`.
- ~~`4fb701f8` a destroyed card's shatter travels~~ - **SHIPPED IN PATCH 10**, `scenes/duel/duel_presentation.gdc`.
- ~~`c48d38c5` One Day of Peace 3983~~ - **SHIPPED IN PATCH 10**, `duel/core/custom_effects_spells.gdc` and
  `assets/cards/extra_cards.json`. Its two stated gaps travel with it: no cell for the effect-damage half, and the
  draw half is not assertable because the harness pads hands to six.
- ~~`524e1ccd` the two flip arms and the ten hook ids~~ - **SHIPPED IN PATCH 10**, `duel/core/custom_card_effects.gdc`
  and `duel/core/custom_duel_ops.gdc`.
- ~~`4168c9ae` online decks refuse offline-only cards~~ - **SHIPPED IN PATCH 10**, `core/online_deck_gate.gdc`.
- ~~`454fc331` a manifest the client cannot apply is not a pending update~~ - **SHIPPED IN PATCH 10**,
  `autoload/patch_fetch.gdc`. Android only: the PC side still needs `patch_manifest_pc.json`, which does not exist.
- ~~`56a5b253` an incomplete card cannot be won, owned or decked~~ - **SHIPPED IN PATCH 10**, `autoload/card_db.gdc`,
  `autoload/save_data.gdc`, `scenes/deck_editor/deck_editor.gdc`, `scenes/launcher/reward_modals.gdc` and
  `assets/cards/extra_cards.json` (row flag `"release": "incomplete"` on 3992).

**APPENDED, shipped tonight and not in this file before now:**

- **`56a5b253` the gate itself.** Measured at `7b48ded6`: the lucky-wheel pool is every row with a face and
  `pack != 0`, so 3992 was winnable, ownable and deckable with two of its three clauses unmeasured. The gate is the
  row flag plus five call sites, and nothing about what the card does changed.
- **`1ffa2d65` the gate probe, rewritten** - instrument, ships nothing. Three arms in one process, a fresh modal and
  a fresh deck editor per arm, the same card on both sides of the flip: pool 2041 / 2042 / 2041, `resolve('3992')`
  -1 / 3992 / -1, `PROBE RESULT PASS`. Replaces the two-process table, which could not attribute the absence to the
  flag.

**STILL OWED, updated 09:15:** ~~its End Phase send-to-GY after a Special Summon~~ (`c34a096a`, measured at
`31a17077`) and ~~the three-tribute Normal Summon wiring~~ (`c2181831`) are in the tree and in 2.1.8 - see the 09:15
section below. What is still owed on the card is **3992's protection clause**, and it is parked: to be sized, not
built. The gate holds the card out of play, not out of the tree.

## 2026-12-16 09:15 - 2.1.8 IS LIVE: the build carries patch 10, and the entrance fix is not in it

**Artifact:** `PowerOfChaos-v2.1.8.apk`, **131,153,386 bytes**, sha256
`f6bb2afe8fa74f83d1b1e3590ca67c10789d92ea6765e420aced963541de4bb8`, release commit `3ab237f6`, run **49738511355**
(success 06:55:19Z). Read out of the published bytes rather than the release metadata: the compiled
AndroidManifest carries `versionName` **2.1.8** and `versionCode` **97403932**, package
`com.powerofchaos.arabic.edition`, and the signing certificate's DER SHA-256 is
`5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60` - the same key 2.1.6 and 2.1.7 were signed with,
so the cert did not change. The code is not a counter: `build-android.yml` sets it to
`max(1000 + run_number, unix_seconds - 1700000000)`, which decodes to 06:52:12Z, and 97361034 (2.1.6) -> 97363678
(2.1.7) -> 97403932 (2.1.8) has no gap.

**PATCH 10 IS NOW IN THE BUILD, AND THE CLIENT REFUSES IT.** `patch_fetch.gd` rejects a manifest whose
`base_apk_version` is not the running build's code, and patch 10 declares 97361034 against a build that is 97403932,
so an install of 2.1.8 will not take patch 10. That is the correct outcome, because the build already holds it: 24
of patch 10's 38 files are byte-identical inside the APK. The nine that differ are build-regenerated (four
`.godot/exported` scenes, `uid_cache.bin`, two `.import` files) and the two `.gdc` files carrying the 3992 wiring
that landed at 05:20Z and 05:22Z, after the patch was cut - the build is newer there, not older. Five are absent:
the harness scenario JSONs patch 10 added; the export carries no `scenarios/` directory at all.

**STRUCK AS SHIPPED IN 2.1.8:**

- ~~`305e796e` a by-id Special Summon arrives out of its effect~~ and ~~`4fb701f8` a destroyed card's shatter
travels~~ - shipped in patch 10 and now in the APK itself, `scenes/duel/duel_presentation.gdc`.
- ~~3992's three-tribute Normal Summon wiring~~ (`c2181831`) and ~~its End Phase send-to-GY after a Special
Summon~~ (`c34a096a`, measured at `31a17077`) - in the tree and in 2.1.8, `duel/core/custom_card_effects.gdc` and
`duel/core/custom_effects_monsters_1.gdc`. **This does not make 3992 a card a player has:** the row is still gated
(`"release": "incomplete"`), so it is in neither the wheel, the collection nor the deck editor.
- Everything else patch 10 carried - One Day of Peace 3983, the two flip arms and the ten hook ids, the online
offline-only refusal, the manifest rule, the gate - is baked into the APK the same way, with the two gaps stated for
One Day of Peace travelling with it.

**NEW, LANDED AFTER 2.1.8 AND IN NO BUILD YET:**

- **`8a9cf88e` the three flight special summons arrive out of their effect too. Player-visible, and the one Main
reads as most likely matching his own report that cards appear suddenly.** `special_summon_from_pile`,
`activate_trap_as_monster` and `special_summon_from_st` lose the `native_base_visible` flag that the by-id site lost
in `305e796e`; zero code occurrences of the flag are left in `custom_duel_ops.gd`. The lane's rig, three arms (pile,
st, trap), 140 frames each: the move leaves the card in the air (`bd=0` on every frame of it), the handover to mode
"special" is f=19, and BEFORE reads `hides=false bd=1` against AFTER `hides=true bd=0`, with
`hidden_after_the_card_was_drawn=0` on both trees - so no fly-in, no blink, no redraw. Not re-measured on this tree;
landed here and pushed as it was cut.
- **`ef3a4b96` the harness README says the `act{}` and `steps[]` key checks charge** - instrument and documentation,
no player effect.
- **`185dd0d9` four fixture controls stop being charged for an allowance they never used** - instrument, no player
effect, and partial on purpose: 3 of the 13 controls in the family verified, 3911 landed stripped but unverified,
and eleven still to do (2950, 3011, 3016, 3254, 3078 in two cells across two files, 2964, 3311, 3275, 2868,
ctrl_3008).

**THE FEED DID NOT MOVE.** `update-feed` is still `fce2d6d6` and `android_update.json` still reads 1.10.10, code
97348382, 130,971,829 bytes, sha256 `52c8114da1ba75f992f6f641f25cb10323966cbc141f951357e416e6d2f4b712`. So a fresh
install still gets 1.10.10, which is older than 2.1.8, and the in-app check will not offer 2.1.8 to anyone either: it
marks a feed entry available only when its code is greater than the running build's. Pointing that file at this APK
is a separate order, and it has not been given.

## 2026-12-16 10:05 — THE UPDATE BAR, MEASURED AGAINST THE REAL FEED, AND THE APK NOTICE NO LONGER SITS ON TOP OF IT

**What already existed, established before touching it.** The presenter is `patch_boot._begin_update()` (builds
the dialog once per launch, CanvasLayer 200 above every launcher layer), `_present_patch(total, done)` (headline
and size, opens before a byte moves), and `show_patch_dialog()` (the footer line and the corner button re-open the
same notice). The progress value exists: `PatchFetch.progress(done, total)` is emitted once per 256 KB chunk, so
nothing had to be produced by the UI. The fetch also knows `state` and `detail` (the refusal reason), which the
screen deliberately does not print.

**MEASURED, real feed and real manifest.** Patch 10 (`base_apk_version` 97361034, 6,278,156 bytes, 24 chunks)
downloaded by the client's own code with `build_info.json` faked to 97361034, `--patch-platform=android`, and a
`--patch-dir` holding `current.json` with patch_version 9. 24 progress events, whole-file sha256 verified,
installed. What the screen said at each stage: 12.5% «تحديث جاهز للتنزيل — 6.0 ميجا» and «12%   768.0 كيلو من
6.0 ميجا»; 33.4% «2.0 ميجا من 6.0 ميجا»; 54.3%; 75.2%; 96.0%; 100% «6.0 ميجا من 6.0 ميجا» with «خلص التنزيل.
هيتفعّل لما تقفل اللعبة وتفتحها تاني.» and «تمام». Pictures: `update_bar_33.png`, `update_bar_done.png`.

**THE DEFECT THE PICTURE FOUND.** With a feed that also offered a newer APK, the APK notice was already open when
the patch was offered and stayed ON TOP of the bar: the player read "Update now" for a 130 MB APK while a 6 MB
patch downloaded behind it (`update_bar_apk_over_patch_BEFORE.png`). Two causes in `release_footer`:
`_patch_takes_precedence()` covered `idle` but not `manifest` (the window while the manifest request is in
flight), and nothing hid a notice that was already open. Both fixed; re-measured with the same feed: no APK dialog
at any point of the download or at 100% (`dialogs=-` on every event), and the control arm (patch already current,
newer APK feed) still shows the APK notice - the suppression is not a blanket.

**THE REFUSAL NOW SPEAKS, IN ONE DIRECTION ONLY.** `_finish(false, reason)` used to write into a hidden dialog
when the client refused before offering anything. Now `PatchFetch.behind_build` (manifest base NEWER than this
build) opens the notice with one line: «فيه تحديث جديد، بس محتاج نسخة أحدث من اللعبة. نزّل النسخة الجديدة من
التطبيق.» Measured: base 97403932 against a build of 97361034 draws that line, no bar, button «تمام»
(`update_bar_refused.png`). The other direction - manifest base older than the build, which is the stale-edge
case, and `already_current` - stays silent: measured, the dialog is invisible and nothing is drawn. Silence is
correct there because the player is at or ahead of what the feed offers.

**AND A PRESS DURING THE MANIFEST FETCH.** A press that landed while the patch manifest was in flight used to be
answered from the APK feed («أنت على أحدث نسخة») over the patch. Now it is held and answered with the patch.
Measured against a manifest served after 3 s: the press at 1 s drew nothing, the patch notice appeared when the
manifest landed, and no "latest version" dialog was drawn at the end (`dialogs=-`).

**NOT MEASURED: ANY OF IT ON A PHONE.** Every line above is a source run under xvfb on a desktop tree. The mount
refusal (`patch_boot._refuse`, `state.json` only) is still silent and is not this row.

**Instrument:** `game/tests/patch_probe/update_bar_shot.tscn` - drives the real launch, photographs each progress
threshold and prints what the dialog says at each one. The two older probes called `present()` with the
pre-headline signature and were repaired.

RULE (ledger): "the bar exists" is not "the bar is what the player sees". A notice can be drawn, correct, moving,
and completely covered by another dialog - that is what the first picture here showed. Measure what is on top.
## 2026-12-16 10:15 — THE MOUNT REFUSAL NOW SPEAKS: a patch that does not mount is no longer a blank screen

**Where the silence was.** `patch_boot._mount()` runs in `_init` - no tree, no viewport, no screen to write to -
refuses, writes `user://patch/state.json` and prints. Measured with the real patch 10 on disk (6,278,156 bytes,
real signed manifest, `base_apk_version` 97361034) against a build of 97403932, which is exactly the 2.1.8-on-
patch-10 state: `PATCHBOOT mounted=0 reason=base_version_mismatch want=97361034 have=97403932`, state.json says
the same, and the screen is the launcher reading "You are on the latest version" with no mention of the update at
all (`boot_refusal_BEFORE.png`).

**Which reasons had no face: all of them.** `manifest_unreadable`, `base_version_mismatch`, `signature_invalid`,
`patch_missing`, `sha256_mismatch`, `load_resource_pack_false`, and `quarantined_failed_boots`. Every one of them
wrote state.json and a print and drew nothing.

**Now there are two faces, in the same notice the rest of the updates use** (layer 200, one line, button «تمام»,
no bar, no reason code):
- not used: «تحديث مش هيتركّب» / «التحديث اللي نزل مش هيشتغل على النسخة دي، واللعبة شغالة على اللي عندها.»
- removed by the watchdog: «تحديث اتشال» / «التحديث اللي نزل اتشال لأن اللعبة ما فتحتش بيه، وهي شغالة على اللي عندها.»

**Measured, four arms:** `base_version_mismatch` with the real bytes (`boot_refusal_AFTER.png`); `sha256_mismatch`
by flipping one byte at offset 1000, same face; `quarantined_failed_boots` with `boots.json` at 2, the patch moved
into `quarantine/` and the removal line drawn (`boot_quarantine_removed.png`); and a healthy patch for the same
build, which mounts and draws nothing - the face does not cry wolf. The second launch on the same refused patch
is silent: once per patch and reason, marked in `user://patch/refusal_reported.txt`. It is its own file because
`_refuse()` rewrites state.json on every launch, so a marker kept there never survived the next refusal and the
notice came back every time (measured: it did, before the file moved).

**Two defects found while measuring, both in the same file and both fixed.** `finish()` painted over the refusal
face: with `ok=false` it said «التنزيل ما كملش» about a download that never started, and with `ok=true` - which is
what `already_current` emits when the bad patch is already on disk - it said «خلص التنزيل. هيتفعّل لما تقفل اللعبة
وتفتحها تاني» about a patch that will never mount. And the quarantine branch never set `reason`, so the removal
was invisible even to the code that had just performed it.

**Quarantine is the same subsystem and a different branch, and one half of it is still open.** After the removal
the fetch sees no installed patch and offers the same one again in the same second, which would replace the
removal line with a download offer; it now does not run in that session, so the line survives. The cycle ACROSS
launches is still open and belongs to the feed: while the manifest keeps publishing a patch that crashes the boot,
every other launch downloads it and the next removes it. Named, not fixed.

**Not measured: any of it on a phone.**

RULE (ledger): a refusal that only exists in `state.json` is not a refusal the player had - and the branch that
refuses has to set the field its own notice reads, or the notice is silent about the very thing it was built for.

## 2026-12-16 11:26 - the empty duel: refusal, restart, and why patch 11 cannot be cut yet

**What the player saw:** enter a duel, no cards, both players at 8000, "YOU LOSE" over it, and the
loss counted. His own account by voice note: the patch downloads and reports itself downloaded, the
duel after that is empty, and leaving and re-entering fixes it.

**Cause, two halves.** `duel/core/duel.gd _load_deck` cleared the deck area and then RETURNED when
the deck named cards the pack could not resolve, so the duel started with every pile at zero; a deck
that arrives empty from the save path did the same with no error at all. And a downloaded patch only
mounts at the next start (`PatchBoot._init`, measured 2026-12-14: with the mount in `_ready` the game
ran the old script), while the download itself is deliberately non-blocking - so a duel started in
between runs base code with a patch-era deck.

**Landed:** `e2075410` the refusal (a deck that cannot be loaded does not start a duel; the message
names the card, Arabic first), `d11ed1b1` the refusal routed through the deck dialog the copy-limit
refusal already used, with the destination the DECK EDITOR; the footer now prints the patch level
from `PatchBoot.mounted_patch_version()` (same `state.json` the mount wrote), and a refused duel is
recorded in `user://deck_refusal.log`; `b106d0b7` the refusal tells a WAITING PATCH apart from a card
this version never had, reading `PatchFetch.patch_pending()`.

**Measured:** `tests/deck_refusal_cell.gd` OK on the 2.1.10 pack data - an unknown id refused and
named, an empty deck refused, and a legal 40-card deck untouched (deck 40, no refusal). Harness corpus
green with all of it in the tree.

**Facts worth keeping:**
- A patch CAN carry script changes. `NEVER_PATCHABLE` is exactly `project.binary`, `build_version.txt`,
  `build_info.json`. Measured on the PC rig: a one-file patch carrying `content_setup.gdc` mounted and
  the patched code ran. An autoload's early init cannot be patched, because autoloads load before the mount.
- The quarantine is NOT silent: `QUARANTINE_TITLE`/`QUARANTINE_LINE` (patch_boot.gd:237-238) are shown
  once per (reason:patch_version) at the next start. What the player is not told is the consequence -
  their deck may name cards this build does not have - and that is what the refusal now says.
- The restart line already existed: `update_dialog.gd:152` says the download takes effect on the next
  start. It is not read: the player downloaded, read "downloaded", and duelled. A sentence that exists
  and is not noticed is not a fix; the refusal is what stops the duel now.

**Rows closed on a check, not a word:** `d1d016d6` (wrong_player_labels_and_2505) - all eight files are
byte-identical on origin/main, so there is nothing to re-land. `title_screen.gd:383` level strip - on
origin/main, introduced by `02cc6e7e`; the local is `strip_base`, not `base_tex`.

**Other landings this hour:** `bbe80367` the opponent's hand row clears his S/T row (HAND_INSET 48 -> 28,
derived from the row edge, plus a clamp on the rival hover lift; the own hand is untouched) with its
probe `aef42c14`; `bbf47128` three harness patches - the auto_answer charge text, dw_reset's move of
auto_answer to the act (run whole: R-KEY 0, C1 green, C2 red on its own setup), and the OC6c cell using
the offer shape. The seal file run reached 8 of 18 cells, all ok or control-ok, before a 100 s run
budget cut it - a budget, not a verdict.

**PATCH 11 IS BLOCKED, and not on code.** Base `/tmp/base216.pck` is here (2.1.6, 97361034) and a fresh
export of the current tree is ready to diff against it. But the manifest must be signed, the key is a
repo secret held only by `.github/workflows/patch-release.yml`, and that workflow builds its base from
an APK ASSET - and there is no 2.1.6 APK anywhere: every APK on this box was scanned (none is 97361034)
and the releases list has no v2.1.6 tag, `latest-build` holds 2.1.10. Unblock by putting the 2.1.6 APK
back as an asset, or by teaching the workflow to take a base `.pck`. A hand-built manifest the client
refuses to mount is not a delivery.

## 2026-12-16 11:43 - 2.2.1 shipped, and three corrections to things said earlier today

**2.2.1 IS UP.** Built from `79ed7b3d` (run `49765336177`, static suite and Card pool gates green on
that sha), published to `latest-build` as `PowerOfChaos-v2.2.1.apk` and `PowerOfChaos-Android.apk`.
Read out of the APK, not the log: version name `2.2.1-ʂĦαdow-android`, version code **97413721**,
package `com.powerofchaos.arabic.edition`, signing sha256 `5e1946af...` (same cert as 2.1.9/2.1.10),
**131,157,482 bytes**, sha256 `143decd3c85b74c8eee57871aeaa21e35e103ace4aae14ca4d55e6c4fd103ff3`.
Handed out at `https://gofile.io/d/yDprm2w1`.
It is 2.2.1 and not 2.1.11 because the scheme carries: `version_scheme.py` decodes counter 86 to
2.1.10 and counter 87 to 2.2.1, and its own docstring says it is never 1.3.11. The counter is a
small number (86), not a version code - the versionCode comes from the CI formula
`max(1000 + run_number, unix_seconds - 1700000000)`.
Carries: the deck refusal with both messages, the refusal routed to the deck editor, the patch level
in the footer, the deck-refusal log, the opponent hand-row geometry fix and its probe.

**CORRECTION 1 - the 2.1.6 APK never went missing.** `PowerOfChaos-v2.1.6.apk` (131,033,783 bytes) is
an asset on `latest-build` and always was. The "no 2.1.6 APK anywhere" that blocked patch 11 for an
hour came from an API listing truncated at six assets per release - a page read as if it were the
release. The durable base `.pck` is still the better route (a base that only gains files cannot be
truncated away or overwritten by a rolling tag) and `patch-bases/base-97361034.pck` stays, but the
blocker was a reading error, not a fact about the repository.

**CORRECTION 2 - the skip button already says «تخطي».** `update_dialog.gd:94` and `:162` set
`_skip.text = "تخطي"`; the long form «تخطي للعب الأوفلاين» survives only in a comment, and
`910df5dd` removed it from the code path. The measurement that found it was taken on the
**v1.10.10** APK - the old feed build - so it described a build nobody is running.

**CORRECTION 3 - the three god-card images are not on this box.** The 15 Dec 21:25 app-chat message
(«بعتلك صور تضيفها، ظبطها ونعمل تست التحديث») is recorded with an EMPTY `media_urls`, the
attachments table has no rows for that evening, and no image file on the box is newer than 15 Dec
20:00 except the evening's UI screenshots and nine `ad_*.webp`. Telegram is not a connected source,
so 143710630/143716445 are not reachable from here. The rows for 3990/3991/3992 still point at the
existing god art; they change when the real faces exist.

**OBTAINABILITY, for the record:** offline, a card reaches a player only through `SaveData.add_card`,
and offline its callers are the duel result screen (drawing from `CardDB.obtainable_in(game)`) and
the launcher reward modals (a typed code, the prize wheel). That pool is filtered by the row's
`pack` bitfield and then by the copy limit - a row with limit 0 in that game cannot be held at all,
which is the case OLD_FORBIDDEN already makes for the base God rows. So 3990/3991 need their row
marked obtainable for the game plus the owner's Arabic prompt lines; 3992 needs the same and its
gate released on top.

**Also landed:** `d4c369b8` the peer strip (HELLO's fifth field, empty peer_build for a 4-field
peer, per-session reset, "نسختك %s · الخصم %s") WITHOUT the lane's footer half, because
`d11ed1b1` already put that label on main from the same `state.json` - one implementation, not two.

## 2026-12-16 11:44 - the ritual-table repair closes as DORMANT, on a read

**The finding as it arrived:** `sync_ritual_table_core` looks its row up by 0x2d0 (Dark Magic Ritual)
whatever ritual was activated, while both readers pick by the id they were handed - so the repair was
said to write the wrong row for five of the six extra rituals.

**What the code actually does, read at `duel/core/extra_card_effects.gd:506`:**
- it scans for the row whose id field is 0x2d0 and returns at once if there is none - that row is a gate;
- if the activated spell IS 0x2d0 it writes that row, correctly;
- if the spell is NOT in `EXTRA_RITUAL_SPELLS` it calls `_resolve_named_ritual_row`, which finds the row
  by the ACTIVATED SPELL'S OWN id (`_ritual_row_of`) and writes that one, so nothing is clobbered;
- only the six in `EXTRA_RITUAL_SPELLS` (2904, 3018, 3047, 3053, 3083, 3611) write the 0x2d0 row.

**Why it is dormant:** both readers SYNC BEFORE THEY READ - `duel_port_l.gd:640 f56ac20` and `:706
f56b490` both call `sync_ritual_table_core` first - and the sync's first branch rewrites 0x2d0 with 0x2d1
(Magician of Black Chaos) before anything looks at it. The six write a row that is overwritten in the
same call that would have read it. The row is real and unreachable: **dormant, not fixed, and no patch.**

**Why no cell:** the harness already has the instrument - act kind `ritual_row` with `expect_summon`,
which calls exactly `f56ac20` - and that instrument syncs before it reads, so it is green by
construction whatever the six did. A green that cannot go red is the thing this workspace spent the day
deleting, so it was refused rather than landed. Witnessing the dormancy instead would need a read that
does NOT sync (raw `0x5aa9f0 + row*4`), which is a new op and belongs to the harness lane.

**The separate question, recorded rather than folded in:** for those six this path never writes their
own row at all. Whether they need one, and who writes it, is its own row - and the ritual class is
already measured working end to end (all six summon, 669 green), so whatever writes their rows is
elsewhere and it works.

## 2026-12-16 11:55 — THE STATUS PANEL: a press now always gets an answer

**The three silent paths, closed by one component.** `release_footer._on_status_pressed()` only drew when
`UpdateFeed.state == "available"`, `open_update()` returned on `state == "checking"` (where a press in the first
second of a phone launch lands), and neither set the flag the deferred notice waited on. Both press targets now
call `_show_status_panel()`, which builds once and opens with what the client already knows, then asks for a fresh
check in the same gesture and re-fills itself when the answer lands (`UpdateFeed.changed`, `PatchFetch.progress`,
`PatchFetch.finished`).

**What it says, one line per fact, no codes and no paths:** the running version (`BuildInfo.display()`), which
patch is mounted on top of it (`PatchBoot.mounted` + the manifest's `patch_version`), whether a downloaded patch
is waiting for a restart, and what the feed has: downloading with bytes, ready with a size, a patch that needs a
newer app, still checking, unreachable, a newer APK, or nothing waiting. The button follows the answer: «تمام»
when there is nothing to do, «تنزيل التحديث» when a patch is pending (it opens the notice that already exists),
«تحديث الآن» when the feed has a newer APK.

**Measured, three states, all with the real feed and the real patch 10 (6,278,156 bytes):**
- up to date: `PATCHBOOT mounted=1 ... patch_version=10` and `PATCHFETCH already_current installed=10 feed=10` -
  the panel reads «نسختك الحالية: v2.2.1-...», «التحديث المنزّل: رقم 10، وشغال دلوقتي.», «مفيش تحديث جديد مستني.»
  (`panel_up_to_date.png`).
- downloading: an empty patch dir, the real manifest, the press at 9 s - «مفيش تحديث منزّل زيادة على النسخة دي.»,
  «بينزّل التحديث دلوقتي — 6.0 ميجا.», button «تنزيل التحديث» (`panel_downloading.png`).
- during the launch check, the press lands on «بيدوّر على تحديث دلوقتي…» and the panel re-fills itself when the
  check returns (`PROBE panel line=بيدوّر على تحديث دلوقتي…` in the same run before the feed answered).

**The other direction is untouched:** `already_current` and a manifest whose base is older than the build still
draw nothing on their own. The panel is what answers a press; nothing new pops by itself.

**Two wording fixes the pictures produced, and both were the same class of defect - a true line that reads as a
broken screen.** With zero bytes downloaded the panel read «بينزّل التحديث دلوقتي — 0.0 كيلو من 6.0 ميجا», so with
nothing received yet it names the size only. And while a download was running it also asserted «مفيش تحديث منزّل
زيادة على النسخة دي.» directly above it: two facts that are each true and contradict each other to a reader. The
"nothing applied" line is now only said when nothing is downloading, nothing is waiting to apply, and no patch is
pending - one line per fact, and never two that fight. And the button in that state read «تنزيل التحديث» over a
download that was already running: it is «تمام» now, the same word the panel uses when there is nothing to do,
because the state is carried by the line and a third label is a third thing to explain.

**The version string was checked, not assumed.** The panel's first line is `BuildInfo.display()`. The string in
`project.godot` (`config/version`) is `2.2.1-ʂĦαdow-android` with U+0282 U+0126 U+03B1 - the stylised "Shadow" the
versionName has carried since 1.10.x - and the label holds exactly those codepoints, so nothing is mangled between
the source and the dialog. A reader whose font lacks ʂ sees a different glyph; that is the font, not the string.

**The Arabic is a draft for the owner.** Every line above is my wording, not his, and it is marked as a draft in
the handover. Spanish and English are translations of the same lines.

**Not measured: any of it on a phone.**

---

## 2026-12-16 12:10 — THE TOUCH INSTRUMENT WORKS. THE ZEROS WERE MY COORDINATES. (CORRECTED 4 MINUTES AFTER I FIRST WROTE THIS)

Found while trying to measure the online hub's six complaints at runtime. The launcher-composition probe
(`tests/hub_tab_tap_launcher_probe.gd`) reports `fired=0` for all eight hub tabs, and that zero means nothing,
because a control the harness owns does not fire either:

    MOUSE_CONTROL duel_tab_fired_logical=0 fired_physical=0   (mobile_pointer._press, both coordinate spaces)
    MOUSE_CONTROL direct_push_fired=0                          (InputEventMouseButton -> get_viewport().push_input)
    MOUSE_CONTROL parse_input_mouse_fired=0                    (InputEventMouseButton -> Input.parse_input_event)
    MOUSE_CONTROL parse_input_touch_fired=0                    (InputEventScreenTouch -> Input.parse_input_event)
    OWN_BUTTON   parse_input_fired=0                           (a Button this probe creates, in its own tree)

The last line is the one that decides it: a button made by the harness, at a known point in the harness's own
tree, takes none of the four paths. So this rig cannot tell a working button from a dead one, and **no tap result
taken through it is evidence** - not the hub tabs, not the chat tab, not the dead-buttons row, and not the other
touch rows that were measured the same way (the card-list drag, and pressing one card activating another).

What that costs, said plainly: five of the six hub complaints cannot be measured from here (profile scroll,
latest-version dialog on a tab press, the public-chat curtain, resigning and points, and the dead chat/online
buttons). What CAN be said about them is code-level only:

- the profile is built inside a page-level `ScrollContainer` (`_add_page_scroll`, online_hub.gd:1735/2965), so the
  page scrolls rather than the card area - unmeasured on an artifact;
- the "you are on the latest version" dialog cannot be raised by the hub at all (no `open_update`,
  `update_requested` or footer reference anywhere in online_hub.gd) and the footer's version chip does not sit
  under the tab bar - measured by geometry: chip at y=518..541, tab bar at y=68..114, no intersection, chip
  visible. The cause of that complaint is still unnamed;
- deck copying defaults open (`_privacy_get("allow_copy")` returns true, his 18:20 ruling);
- the live-matches watch button is not a client defect: the tab renders a stub saying the watch channel is
  waiting on the server, and there is no watch channel.

**CORRECTION, AND IT REVERSES THE CONCLUSION ABOVE.** The instrument is not broken: my points were. Two things
settled it within the same hour.

`get_viewport().gui_get_hovered_control()` works in this environment, and it says the node under every tab centre I
computed was a `VBoxContainer`, not the tab `Button`. Sweeping a column instead of trusting `get_global_rect()`:

    SWEEP y=40  x=500 under=Label
    SWEEP y=80  x=500 under=Button        <- the tab bar is here
    SWEEP y=120 x=500 under=VBoxContainer

and then pressing at the point the sweep had confirmed was a Button:

    PRESS_AT_BUTTON y=70 fired=1 hub_tab_now=friends

One press, the handler ran, the hub switched tab. So the recipe that works is: move the pointer, ask the viewport
which Control is under it, and only press where the answer is the control you meant. `get_global_rect()` on a
button inside the hub's rebuilt content is not reliable enough to aim with on its own - off by about nine pixels
in y here, which is the difference between a Button and the container above it.

**What that means:** every touch row IS measurable, including the hub's six complaints, the dead-buttons row, the
card-list drag and the one-card-activates-another row. The earlier statement that they were unmeasurable was wrong
and is corrected here rather than left standing. `OWN_BUTTON` never fired because the button this probe creates
sits under the hub's full-screen layer, so it was never a fair control - the hovered-control sweep replaced it.

---

## 2026-12-16 — LEDGER, HOUR OF 12:00

**Shipped in a build, so struck out of the open list.** 2.2.1, code 97413721, published 11:39 - carried the work up to
that point. 2.2.2, code 97415298, 132,197,866 bytes, sha256 60a0b76e7b810128052982d59f12fdb4bceacf0f5103f4651deaa4769ea3a7fc,
published 12:06 and delivered to him - carried the update-bar status panel (one dialog, both press targets, «تمام» while a
download runs), the seq-op refusal, the 3992 reward-draw release check, and 3992's name reading «زعيم السماء» from its own row.

**On main and not yet in a build, so they stay open with the commit named.** 8c1d1efa (3992 release check on the duel-win
draw), c3cb44a3 (seq-op refusal in the harness), ad1c2ebd (the status panel and its correction; 6985a284 is reverted by it),
d987cf39 (the dropped-player notice), 793d5dee (the panel-name fix and its audit of 942 rows), 24700354 (the 3187 and 3208
slot cells - fixtures, no product code).

**New this hour, appended rather than accumulated.**

- **The regression gate exists** (`corpus_gate.sh`) and it already fails on today's tree. A full pass is 11-12 hours, so it is
  a weekend pass plus a per-change smoke subset, not a nightly.
- **2613 Millennium-Eyes Illusionist is the one real shared-slot defect** out of thirteen candidates: its two clauses share
  slot 0, so using the quick effect locks out its mandatory GY recovery for the turn.
- **2664 keeps its Arabic face.** The only clean source is the Japanese print, so an English title over a Japanese text box
  gives a player a card they still cannot read.
- **The hub item-6 label.** A resign in a non-ranked match and a loss at the zero floor both print nothing, so a player cannot
  tell "this did not count" from "it counted and moved nothing". The write itself is real: `settle_forfeit` scores a loss,
  gated by `active()` and `_last_token`.
- **The touch-probe recipe.** Press where `gui_get_hovered_control()` reports the control you meant, never at
  `get_global_rect()`'s centre inside rebuilt content, where it is about nine pixels off. A press whose aim is not asserted
  is not a measurement.

**One result that must stay partial, and is recorded here so it is not summarised as more than it is.** The hub's
latest-version dialog on a tab press: two tabs (live, settings) were provably aimed at, fired, switched, and did not open the
dialog - a real negative for those two. Six tabs could not be aimed at all in that run, so they are unmeasured, and the
earlier eight-press negative is withdrawn.

**Correction, 12:27, and it changes how a witness is read.** A must-fail cell that fails as designed reads **GREEN**,
not RED: the harness prints `PF-STATIC-WITNESS EXEMPT ... a control that must fail is its own witness` and marks the
cell `control-ok`. The evidence that the witness is doing its job is the line `!! expected (CONTROL, must fail) <key>,
got <value>`, not the verdict word. Two lanes were asked for "the twin must read RED" and that request was wrong; a
check written against the verdict word would fail a witness that works.

## 2026-12-16: an unconsulted static-expect declaration raises an INSTRUMENT guard, and the allowance floor never lets `expect_guards` absorb it

This is the mechanical reason the `expect_guards: 1` keys in the lane3 and zz_seal families were stale rather than a judgement call. A cell that declares `allow_static_expect` without a `static_expect_mutant` is witnessed by nothing, and the guard it raises is an INSTRUMENT guard. The allowance floor already says an instrument guard is never absorbable by `expect_guards`, so the key can only ever charge the cell. Delete the key. Do not edit the claim, and do not add an allowance to make the charge go away.

## 2026-12-16: four cells in zz_seal_of_orichalcos_48179391 are UNMEASURED and are not passing

`OC4 [M1]` and `OC4b [M1]` in `zz_seal_of_orichalcos_48179391.json` are UNMEASURED, not green. Both were REFUSED before their stale `expect_guards` was removed, and their own claim cannot be judged on that board. `OC3 [M1]` and `OC3b [M1]` in the same file are in the same state, for the same reason. Nothing downstream may count any of the four as passing: a cell that cannot be judged is not a cell that held.

**Limit on the equip-from-opponent arms, recorded beside the commit because the commit message on main does not carry
it.** Landed as 2666e444 ("arm: both base-id Spells are now MEASURED, and Relinquished's ATK/DEF gain is in"), with the
lane's amended message 026dcbbb superseding the wording. The sentence that matters: **the two Spells are measured when
the Equip Spell is SET first and activated from the S/T zone, which is legal play and the route a player can take;
activated FROM THE HAND they are still unjudgeable because the harness's SPELL->GY placement has no row for a base id.**
"Snatch Steal works from the hand" is not what was measured and must not be written anywhere.

## 2026-12-16: 1512 Summoner of Illusions is a KNOWN DEVIATION, not a bug - the effect starts for player 0 and never for player 1

The handler is f562400 at `game/duel/core/duel_port_k.gd:91-121`, and exactly one card reaches it: effect row 390, column +0x4, key 1512, a base card. Its entry state reads `if p == 0 and f56ba50(p, 0x5e8, 0) != 0 and f543400(p, ...) != 0` (`:119`), where `p` is `_k_player(e) = m.u8(e + 2) & 1`, the controller. So the state machine can only start for player 0.

MEASURED, not inferred: `probe_1512_flip_sides.json` sets the card face down with a second monster beside it on each side in turn and flips it with a real attack. Player 0's copy flips and the engine opens dialog msg 82 and waits (`chain_n=1`, filed PROMPT LEFT OPEN). Player 1's copy flips, is destroyed normally, and never opens a dialog (`chain_n=0`).

WHERE IT CAN BE SEEN: the CPU never holds 1512 in the ten shipped decks (`yugi/file/cpu01-04`, `cpuj`, `cpujj`, `cpuk`, `cpukk`, `rival_deck`, `starter_deck`, all 40-card main lists). But `scenes/duel/rival_deck_choice.gd:166` defines `MY_DECK_PREFIX := "mydeck:"` and `:170` offers `mydeck:active`, the player's own deck, as the rival's deck. Set the rival to your own deck while it holds Summoner of Illusions and the CPU's copy does nothing.

DECIDED 2026-12-16: do not touch `duel_port_k.gd:119`. We cannot read what the original tested - the data image carries the data segment only (0x59a000-0x5af000), so the handler's code is not in the pack - and changing a transcribed state machine on a hunch is a guess in the one place we have no instrument. Revisit the day we obtain the original executable.

UNFINISHED AND NOT TO BE ASSUMED: the player-0 half is not walked through msg 82. Adding `answers: [1, 0]` to the cell refuses R-DU with "1 of 2 declared answers were never used (no window of the kind that reads them opened)", so the tribute prompt needs its own work before the tribute and the summon can be called measured.

## 2026-12-16: which seat is a human in - core says each side is player 0, Joey says the guest is 1

`scenes/duel/normal_duel.gd:404-409` puts the local player's own deck in `decks[0]`, and the LAN block at `:448-456` sets `decks[0]` to the local LAN deck and `decks[1]` to the remote one, with its own comment saying it: "cada lado se ve como jugador 0 y el rival llega por la red". `duel.gd` `start_normal` loads `decks[0]` as p0 and `decks[1]` as p1. So in the core engine a human never sits in the p1 seat in their own view; the guest is p1 only inside the host's instance. That settles "does this work for the guest" questions before they are asked.

THE EXCEPTION: the Joey path sets `local_native_player = int(engine.network_transport.is_host)` at `scenes/duel/joey_presentation_adapter.gd:136`, so there the guest IS p1 locally. Different engine, different rule - do not carry the core rule across.

## 2026-12-16: the card-to-handler table is in the data image, and there is a tool for it

The effect-row table is not a file in the pack's card DB: `common/db/cards.json` is card rows only (1,114 rows, no effect or handler column). The table is 430 rows of 24 bytes at 0x5aaa38 in `common/duel/yugi_image.bin` (BASE 0x59a000, so offset 68152), which `duel.gd` loads and `duel_mem.gd` copies into DuelMem verbatim. Columns: +0 key, +4 resolution handler, +8 target, +0xc condition, +0x10 and +0x14 chain selections - the handler addresses are in +4, not in the columns the caller at `duel_port_l.gd:1961` reads.

`game/tests/duel_harness/effect_row_lookup.py <image.bin> <address>` prints the row count first (430 of 430 keys, 409 with a handler) and then the row, column, effect id and card for each address asked for. Sanity: 0x562400 returns row 390 +0x4 effect id 1512, and 0x565580 returns 49 rows all in +0x14 and all Equip Spells.

## 2026-12-16: the static gate went red on main and the 2.2.3 build refused to ship - that is the gate working

The 2.2.3 build (release commit 6ba88b77, counter 88 -> 89, run 49785467948) failed in 43 seconds at "Run Android toolchain tests", before any export. `tools/tests/test_ygojson_and_extra_effects.py` had three failures: ids [12, 16, 300, 730, 2026] in `NATIVE_OVERRIDES` with no dispatch case in any module, [730, 1046, 1068] in the extra_cards count check, and "Mixed tabs and spaces at custom_effects_spells.gd:25".

Bisected, not guessed: the suite is OK at f17adac7 (the 2.2.2 release commit, which built green at 10:00) and every commit from fbee437b onward fails; `git bisect run` names **fbee437b** the first bad commit - the equip-arms landing whose own message says 730 is in `NATIVE_OVERRIDES` with its arm not written. No artifact was produced and 2.2.3 was never published, so nothing was burned: the counter commit stays on main and a re-dispatch after the fix costs nothing.

Recorded on purpose, because it cost a build: a gate that lets this through is the failure mode to fear, not a gate that stops the build. The fix belongs to the lane that wrote the overrides - a formatting edit from another lane to make the number go green would be the same defect wearing a different hat.

## 2026-12-16: four things landed that the red gate does not touch

- **a52b70fb** - the `summon_shot` case `card_2556`, the case the hand-flight fix was written for and which was missing from main. Re-measured on the landing tree: `CELL card_2556 pass=1 blank=7 blank_frames=[0..6] first_zone_ink=7 identified=63 verdict=identified`, and the arm that already worked `CELL hand pass=1 blank=2 first_zone_ink=2 identified=68`. Before the fix the same case read blank=70, first_zone_ink=-1, verdict=nothing_drawn. The animation fix is now provable on the tree a build is cut from, not only on the lane's own rig.
- **b526e664** - 2563 Neos Kluger's summon arm. Run on main: 3/3, hand claim GREEN, Deck claim GREEN, and the twin control-ok with its must-fail line printed.
- **b4b13962** - the `st_activate` scenario key, its README section, and four record-only probe cells that assert nothing.
- **936695e0** - the fixtures README section on facts that go stale in place: a table filled from a pack scan carries the scan's date and row count, an arm disabled for a missing card carries the name of what it waits for, and a retired stand-in leaves no call site for either instrument to find.

## 2026-12-16: dd71654d was landed with a commit message the file itself argues against - the ledger correction, in a NOTES line because history is not rewritten

The commit dd71654d ("witness ledger: the two DIFFER cells are closed by measurement, the 89 is not coverage, and the zz_hero correction is in place") carries a sentence that is withdrawn: "So the family's residual is zero: no cell is witnessed only on a key its claim does not rest on." The file it committed says the opposite in the paragraph above it.

THE TRUE FRAMING: the DIFFER class is now empty. What remains is 8 PARTIAL cells, each with a named key its claim rests on that its twin cannot move, each narrowed with a measured reason - and narrowed is a finished cell, not a closed one. The 89 is cells-with-a-witness, not a coverage number.

WHY IT HAPPENED, precisely: the patch's md5, the apply and the file it touched were all verified; the commit message was never read against the diff. That is the same failure as the 492 count and the gate's four phantom ids - the artefact was verified and the claim about it was not. The message is what survives a file being rewritten, so it is the part a reader meets first.

PROCESS RULE, from here on: before a commit lands, its message is read against the diff the way a claim is read against its cell. There is a gate for code and none for prose; today prose was wrong three times.

## 2026-12-16: dd71654d addendum - the amended message's own words, kept here because the commit keeps the old ones

The lane re-cut the ledger with a correct message (md5 a8c92e3ee6d6e46eb7107fc33dc1e848, sha 110c2039). It was deliberately NOT landed: its tree content is identical to dd71654d, so it would have produced an empty commit. What it says, in its words: "the DIFFER CLASS IS NOW EMPTY ... the family's residual is NOT zero - it is the 8 PARTIAL cells". That is the sentence that belongs beside dd71654d in git log, and this is the only place it can live without rewriting history.

## 2026-12-16: battle_result's interpolation landed with the lane's numbers, not mine - and the attack effect's 28.1% is a NON-DEFECT

6ec95655 lands the battle_result fix in duel_basic_effects.gd and duel_presentation.gd: the reflection crop, the shake and the damage digits now take the float tick, plus the `_draw_between_ticks` branch for mode battle_result. Deadlines untouched (shake_frame < 16, the reflection branch's frame < 16, end at frames=64), normalize untouched, so the jitter table's rng count is exactly as it was.

ITS NUMBERS ARE THE LANE'S, NOT MEASURED HERE: 128 rendered / 84 advanced / interior 16 = 12.5% RED before, 128 / 100 / interior 0 = 0.0% GREEN after, measured by the duel-stability lane on dc410f13 with its tail-metric rig. The harness cannot produce that number - a harness run against this change would be a number about a different thing.

THE WHOLE TABLE, because a list of REDs with no reasons is how the next person starts fixing what works: summon 40.9% -> 1.5% FIXED and already on main; set 2.3% and activation 6.1% need nothing; attack 28.1% is NOT a defect - it is atk_icon2's full-brightness plateau (clamped alpha, fixed scale and angle, counter 256..384), which is the original's own hold and not a missing interpolation; damage digits converted with this patch, but their own arm (lp_change / lp_total) is still unmeasured and stays a named blank.

THE METRIC CHANGED AND THAT MATTERS: the cell now separates INTERIOR repeats from the presentation's tail, because counting the tail punished every effect for ending - 28 frames of battle_result's 128 repeat by definition. A metric that penalises an effect for finishing would have driven the wrong fix.

AND THE FIXTURE FACT THAT MADE ALL EARLIER READINGS EMPTY: normalize builds a battle_result out of the last attack it saw, so a duel with no attack returns frames=0 and the effect never runs. Every earlier "battle_result is fine" was a cell that never ran the effect. Same class as a cell asserting an activation the board cannot support, and a cell declaring answers to a window that never opens.

## 2026-12-16: the hand-row fix shipped twice before anyone noticed it had shipped - a reporting failure, not an engineering one

He reported the opponent's hand row drawing over his set Traps at 11:11 (Telegram 147553031). It was fixed at 11:26 (bbe80367, "duel: the opponent's hand row clears his Spell/Trap row, measured not chosen"). At 13:50 a patch for the same fix arrived cut on d11ed1b, a tip from before bbe80367 - so it was stale the moment it was made, and its three post-images were byte-identical to main's blobs. Nothing was landed and nothing was resolved by hand; the answer was three blob ids and "already exist in working directory".

WHAT THAT MEANS FOR HIM: the defect was fixed 15 minutes after he reported it, and he was told 2.5 hours later that the fix was coming in a future build. It had already shipped twice - bbe80367 is before f17adac7 (the 2.2.2 release commit), so it is in 2.2.2 and in 2.2.3, both of which he has.

THE RULE THAT FOLLOWS: before any patch is relayed, compare its post-image blobs against main first. If they already match, say so and do not land - one command, and it catches the whole class of "stale the moment it was made".

## 2026-12-16: the hand row at a phone aspect, measured - the probe takes --sizes now

The probe hard-coded 750x562 and 1280x720 in three passes and read no sizes from argv, so the phone aspect could not be answered by running it: --resolution changed nothing and the Xvfb screen size never reached it. It now takes `--sizes=WxH[,WxH...]` from the RAW argv (the harness's own `_arg()` drops names it does not know, which is the trap the file itself warns about). Without the flag the original three configs run, so earlier readings stand.

MEASURED, all VERDICT B (rows clear in layout), hand rect bottom 101.0 against S/T top 104.0:
- 750x562: GAP +3.0 logical px = 2.8 px at stretch 0.9367 (his screenshot's window)
- 1280x720: +3.0 logical = 3.6 px at stretch 1.2
- 750x562 with the hover arm: +1.0 logical = 0.9 px
- 1080x2400 (phone aspect): +3.0 logical = 4.1 px at stretch 1.35
- 1600x900: +3.0 logical = 4.5 px at stretch 1.5
The gap is constant in logical units because the layout is, and the stretch only scales the pixels. The narrowest margin is the hover arm at 1.0 logical px.

## 2026-12-16: two lanes wrote two correct designs for the same probe eight minutes apart, and they compose

543e4245 gave hand_row_clear_probe.gd a `--sizes=WxH[,WxH...]` flag read from the raw `OS.get_cmdline_user_args()`. Eight minutes later a probe-only patch arrived cut on a tip from before it, carrying a per-size table in the header, the canvas centring, and two phone aspects in `CONFIGS`, plus a note explaining why a flag cannot work: the harness's own `_arg()` reads only ARG_VALUE_NAMES and silently drops the rest, so `--w=750` would have measured the default while reading as if the flag had been honoured.

Both were right. The note was right about the harness's reader; the flag was right because it bypasses that reader instead of trusting it. They solve the same trap from opposite ends.

The blob check turned a conflict into a decision: the patch's pre-image was 43aa39d, main's probe blob was 83d22f8a because of 543e4245, and `git apply --check` failed at line 21 - so nothing landed, nothing was hand-merged, and the choice went back to the parent. The decision was keep both: `CONFIGS` for the default five sizes, the flag for any size nobody thought of yet. That is strictly more than either design alone, and the only thing a revert would have cost is the ability to answer a question nobody has asked.

THE LESSON: a stale patch and a conflicting design look identical in `git apply` output. What separates them is the blob comparison - post-image against main for a duplicate, pre-image against main for a moved file - and it is one command.

## 2026-12-16: the corpus gate has one run scope and no per-invocation conclusions - the model, written down before the code

c81204ab fixed five bookkeeping defects and left the design fault they came from: the gate mixes RUN scope (the selection, start to finish) with INVOCATION scope (one process). `:302` truncates reds.txt on every invocation including `--resume`, and every conclusion that matters was recomputed from those per-invocation files. Confirmed symptoms, all one cause: PF21 recomputed at `:428` so a prior batch's warning vanishes on resume; CUTS read at `:412` from the truncated sidecar so prior incomplete batches vanish, and rc=124 with every path finished writes no durable exit marker at all; the RED list at `:432` can show no red cell while the run exits RED; "reds so far" is invocation-only; `done_files`/`files=`/`secs` restart on resume while the cell counts are cumulative; `batch_$done_files.log` restarts from zero and overwrites.

THE MODEL, which is what the patch must implement:
- Durable state is a MAP keyed by (path, cell name). A cell's verdict is recorded only when its file reached its OWN FILE END in that batch - a verdict from an unfinished batch is DISCARDED. A later finished attempt for the same key REPLACES the earlier one. A path is FINISHED once it has a FILE END in any batch of the run.
- Every RESULT field is computed from that map at the end; nothing is incremented during the run. PF21 is per-cell in the map, so it apportions by path.
- THE DRIVER MUST CHANGE for that to be honest: `duel_harness.gd:3050-3054` and `:3521-3523` emit a batch warning-KEY total, a per-key body line with a bare cell name and NO filename, and a deduplicated file::cell line with NO per-pair count. 35 of 89 default batches have cross-file name collisions, so the total cannot be assigned to paths exactly. Emit one structured diagnostic per (path, cell, expect key) and keep the batch total as a human summary nothing derives from. Static failures get their own path/issue map - a static problem can exist with no CELL verdict at all.
- The selection manifest is frozen at run start with tree, driver and pack identity, and pending paths are derived by EXACT IDENTITY, never by offset or by a count of file ends: `:287-289` slices the remaining list using only the number of previous ends, so a reorder or a changed selection can skip a path that never ran, and `skipped.txt` is written and never read back. A manual skip is recorded as SKIPPED and is never FINISHED. If tree, driver or pack identity differs on resume, the run is INCOMPLETE for that reason and the RESULT line says which.
- Exit is computed from the map: RED, CONTROL-BROKEN, INCOMPLETE (reason: cut, or identity changed), PF21 nonzero, else GREEN.
- Batch log names carry run id plus a monotonic ordinal that is never reused on resume.
- At run end, reconcile run.log's FILE END lines against the map: a path whose FILE END is in run.log but whose cells never reached the map is REPLAYED, not counted finished and not counted cut.

FALSIFIERS, synthetic logs, no engine, each run against c81204ab first so the red is on record: pf21 in batch one then a clean resume must report PF21 nonzero; a cut resumed to completion must be FINISHED; a true RED in batch one with a clean batch two must list that RED and exit RED; killed at 124 with every path finished must exit on its verdicts; one path still cut must exit INCOMPLETE; a skip in invocation one must not drop a different path in invocation two; a changed driver identity on resume must report INCOMPLETE with identity as the reason.

SCOPE OF THE BLAST: a bounded grep across the tracked harness, game tools, release tools, workflows and Markdown found no other automation reading reds.txt, batch logs or GATE RESULT outside corpus_gate.sh. NOTES prose names the gate and nothing else does. So the patch is the gate plus the driver's diagnostic line.

## 2026-12-16: three ledger lines - the gate (harness), the peer strip (player-facing), and the deck-save fix that is NOT live

**c81204ab - CORPUS GATE, harness only, nothing a player sees.** One `CELL_VERDICT_RE` variable serving all three readers; PF21 added to the exit condition plus `pf21=N` on the RESULT line; `count_file_ends()` replacing the duplicated matcher; streaming `run.log` so a killed batch keeps the files it finished; an EXIT/INT/TERM trap that kills the engine and names it. WHAT GREEN MEANS AFTER IT, and it belongs in the same breath: GREEN means no red was parsed AND the file-end count reconciles AND PF21 did not fire. It does NOT mean a claim was judged. The per-run model that makes GREEN mean more is the next patch, so nobody may read GREEN as validation until it lands.

**d4c369b8 - DIVIDER STRIP, player-facing, rides the next build.** The opponent's client version in the band between the fields, carried by `lan.gd`'s fifth HELLO field, with `peer_build` empty rather than "same as mine" for a four-field peer, and a per-session reset so a second duel cannot inherit the first peer's version. The old-client arm was measured with a REAL old client: a four-field build joined a five-field one and the new client showed an empty strip rather than inventing a version. Its Arabic is still a lane's draft and goes to him before it ships.

**02cc6e7e - DECK SAVE, FIXED ON MAIN AND NOT LIVE.** The id-0 defect is fixed in the tree: Blue-Eyes is id 0, a 40-card deck was saving as 37 with no message, and deck codes carrying it were refused 400. `relay-server/server.js:308` now reads `id < 0 || id > 0xffff` and `:407` reads `n >= 0`. BUT THE RELAY HAS NOT REDEPLOYED, so no player has it: at 12:06Z the relay reported version 2.3.1 with uptimeSec 69068, which puts its process start at 2026-12-15 16:55:34Z, and the fix landed at 2026-12-15 18:07:09Z - 72 minutes AFTER the process started. The fix is on main and awaiting a relay redeploy; no later reader may take it as shipped. It also landed inside a NOTES commit, which is why it is invisible in `git log` and why this line exists.

**6ae3ef2e - THE HAND-FLIGHT ANIMATION FIX IS IN 2.2.3.** `git merge-base --is-ancestor 6ae3ef2e dd71654d` says yes, and dd71654d is the tree the 2.2.3 APK was built on. It was NOT in 2.2.2, which was cut at f17adac7 before it landed.

## 2026-12-16: e6d3ec87's body overstates its diff - three of the seven ordered items are in the code, and the "frozen selection" it claims is not there

The commit is correct in what it does and wrong in what it says it does. It is NOT rewritten; this line is the correction, and the sha stands. Read from the code at b8252757, not from the message.

IN THE CODE:
- The (path, cell) map: verdicts recorded only on a FILE END, a later finished attempt replaces an earlier one, a path is finished once it has a FILE END anywhere (`corpus_gate.sh:515-565`).
- Exit computed from the map: RED, CONTROL BROKEN, INCOMPLETE, PF21, else GREEN (`:591-607`).
- Run id plus a monotonic batch ordinal in the log name (`:439-440`).
- Reconciliation by rebuilding the map from `run.log` at the end of every invocation (`:515`). That is the whole of the "reconcile" item; there is no separate replay step.

NOT IN THE CODE, and the body does not say so plainly:
- The driver's per-(path, cell, expect key) diagnostic. `duel_harness.gd` is not in this commit's three files. PF21 is still the batch trailer `pf21_warn=` summed across batches (`:459`, `:540-542`), and `:599` prints "a batch total; not yet apportioned by path". So PF21 cannot be attributed to a path, which was the item that motivated changing the driver at all.
- The preflight real-path fix and the third INCOMPLETE reason. No MISSING reason exists in the exit path; the reasons are cut and identity only (`:601-602`). A cell dropped by a same-name preflight skip is still invisible to the gate.

NOT IN THE CODE, and here the body states the opposite:
- "the run's own total and frozen selection so a resume cannot silently change what the run was about" - `run_selection.txt` is written at `:386-391`, which is AFTER the resume slicing at `:371-374` and AFTER `--skip-first` at `:378-382`. What it freezes is the leftover list, not the run's selection.
- "Identity is compared by basename ... safe only because the tree identity is fixed for the run" - there is no tree, driver or pack identity anywhere in the gate. The comparison at `:552-560` is a bare-basename subset test: no check that the rest of the path agrees, no separate identity check. Two trees or two directories holding the same selected file names pass it.
- Pending paths are still `tail -n +$((DONE+1))`, positional by the count of past FILE ENDs (`:371-373`). `skipped.txt` is written at `:379` and never read back, and `RUN_TOTAL` is counted after the skip, so a skipped file leaves the total instead of being counted SKIPPED.

STILL LIVE BECAUSE OF THAT: invocation one skips A and finishes B; invocation two resumes [A,B,C]; `DONE=1` drops A and runs B again. A is silently skipped and the file reads complete. The falsifier case for it does not exist yet, and the falsifier's case B is wrong in the other direction (the stub's second batch assumes two scenario paths while the gate passes one), so the falsifier suite is not evidence for or against this until case B is fixed.

## 2026-12-16: the 3916 Dreadmaster rows were never blocked on a card - they were blocked on an instrument

6579d688 credits a plan's consumption to the channel the cell DECLARED (`plan`) instead of the entry's own channel, in the declare-picker branch of `_pump_live`. Nothing about the card changed. What changed is that R-DU can now see the channel it was already reading.

THE MEASURED TRIPLE, on `lane_fz_3797_dreadmaster_chain.json`, same tree and pack, FILE END reached each time:
- BEFORE: REFUSED, "the cell declared plan and no window of any kind read them".
- AFTER: REFUSED, R-KEY "allow_static_expect declared and NEVER CONSULTED" - which is what removing the stale allowance exposed.
- FINAL: GREEN, asserted+5, failure_events+0, guards+0.
- MUTANT: RED, failure_events+2, guards+1, "expected p0.grave.has:3641 == false, got true" and "PROMPT LEFT OPEN at scenario end".

THE FINDING, and it is the reason this line exists: THE CARD WORKS. The final board is p0 field {0: 3613@1600, 1: 3916@3200, 2: 3641@1600}, graveyard [3797, 2555]. Avian destroyed, both Destiny HERO monsters Special Summoned out of the GY, Dreadmaster reading 3200, and 3797 stamping its own mark at its summon site. Eight rows sat open on the belief that the card was broken; none of them was. They were open on an instrument that could not see a channel it was reading, which is the same defect as a run that judged nothing reading as green, one layer up.

AND THE CELL'S OWN NOTE WAS THE LAST STALE RECORD: it said "THE CELL STILL GETS NO VERDICT ... There is no shape that works today" in the commit that gives it one. The rewrite is in the same patch, and the lane re-ran the claim cell AFTER the note changed so the evidence belongs to the file that shipped rather than the version before it.

## 2026-12-16 (late): the ledger delta - what 2.2.4 shipped, what is landed and dark, and one standing note

**SHIPPED IN 2.2.4** (version code 97424981, built from run 49799160905 on 8a0ebda3, delivered 14:46):
- THE OPPONENT-VERSION DIVIDER STRIP. One caveat that belongs wherever this is described: an EMPTY strip against a pre-2.2.4 peer means "his build is too old to say", not "his version is the same as yours".
- THE TWIN DRAGONS (3979/3980 clause 1), THE SMOOTHER BATTLE-RESULT ANIMATION (12.5% interior RED to 0.0%), and 3709's Drawhand rider - the three things the Arabic notes line names.

**LANDED ON MAIN AND IN NO BUILD HE HAS** - 2.2.4 was cut at 8a0ebda3, and `git merge-base --is-ancestor 2ec397b2 8a0ebda3` says no:
- GUARDIAN SLIME AND MILLENNIUM KINGS SHIELD LAND IN DEFENCE INSTEAD OF ATTACK. Mechanism 2ec397b2, and it now has its wire proof: two Core instances over LoopT, def_pos=1 reads defence on BOTH machines, def_pos=0 reads attack on both, and the transport log shows op 0xf0c2 crossing at f119 on both sides. It ships in the NEXT build and not before.
  THE ONE-LINE VERSION FOR HIM WHEN THAT BUILD GOES OUT: Guardian Slime now lands in defence, measured on both clients in an online duel.
  STILL OWED BEFORE IT IS COMPLETE: the player's choice of position needs a prompt title in Arabic, which is his to write. The two answers under it already exist in his tree (Combination Attack's Attack Position / Defense Position); the title does not.

**NOT LEDGER MATERIAL, AND THE LEDGER SHOULD SAY SO IF IT CARRIES A "nothing to ship" LINE:** today's other twenty-odd landings are the regression gate (residual suite 7/7), the harness README, and harness/fixture work. No player can feel any of it, so it is neither ledger nor build material. The ledger's job is what he can feel.

**A STANDING NOTE, because it will be asked again: THE FREEZE IS NOT CLOSED, AND THE EARLIER VERSION OF THIS PARAGRAPH WAS WRONG.** It said the harness never sends the 0xf002 handshake and that the stall was therefore our instrument rather than his game. Measured the same evening from the transport log: **0xf002 IS sent (A=2, B=1) and IS received (A=1, B=2)**, and at the stall 0xa15a44 reads 0x6000 - bit 0x80 is clear on a machine that received the packet. Three measurements, each of which killed the sentence before it, and the sequence is the record rather than any current theory:
1. THE PACKET IS SENT. 0xf002 sent A=2 B=1, received A=1 B=2 - measured from the transport log. This killed "the harness never sends it".
2. THE PUMP IS NOT WHERE IT STOPS. At the end of the run the inbox is EMPTY (A=0, B=0) and 0xa15a44 reads 0x4000 on both machines, so f53eda0 takes neither of its early exits (not net active, bit 0x100 set, pkt_size == 0). This killed "the fault sits in the pump f53eda0".
3. THE FLAG IS CLEARED BY THE HANDLER THAT WAITS ON IT. f578a70 clears bit 0x80 itself when the handshake completes (duel_port_n:170).
So the measured sentence is short and it is all that is known: the handshake completes, the bit is consumed and cleared, and the machine still sits in state 8. No cause is named here because three names have already been killed by numbers, and a fourth written before its measurement would be the same mistake with a fresher date.
WHAT THAT MEANS: the freeze is a defect in the port until proven otherwise, and it is the family his players report. It does NOT go on a list of his bugs yet either - the cause is unnamed, and "we think we know" is how the previous version of this paragraph got written. What stays true from the earlier note is the consequence for evidence: a cross-machine measurement made before this is a reading about a shape whose handover does not complete, and a result has to say so. The move-packet proof is unaffected - op 0xf0c2 crosses and applies, which is a different mechanism.
Two cells carry the honest state: ft_skip_draw is red and names the gap without naming a cause, and ft_skip_draw_netoff walks all four turns on the local path and no longer asserts a draw-match in a shape built to have none.

## 2026-12-16 (later still): patch 11 was pulled, patch 12 replaced it, and neither is a build anyone has

**WHAT HAPPENED, IN THE ORDER IT HAPPENED.** Patch 11 published at 16:42:19Z (18:44 Cairo) from a tag at f5cc339, announced as the fix that gives a 2.1.6 client the deck guard. It did not. Its `core/online_deck_gate.gdc` is byte-identical to the copy inside the 2.2.4 APK - 9c92df21, 4,716 bytes - and the only code it adds over the 2.1.6 base is an `offline_only` refusal loop in the gate. The harm is the call site the patch brings with it: at f5cc339, `lan_connect.gd:570-580` runs the rival's deck through that gate on packet 0xf004, and the gate's `_zone` (line 27) reads `raw if raw is Array else []` while the rival's deck arrives as a `PackedInt32Array`. Main reads empty, the size refusal fires, and the duel does not start. The 2.1.6 base tree (37fbd9ee) has no rival-deck call at all, so the patch did not merely fail to fix 2.2.4's bug - it carried a check to a client that never had one.

**THE PULL.** `update-feed` was reverted, e965432c, a `git revert` of 97755280. That restores the patch-10 manifest byte for byte - patch_version 10, patch_size_bytes 6,278,156, patch_sha256 213dab22... - and needs no re-signing. A hand edit of the manifest would have failed the signature on every client and silenced the update line for everyone; it was not done and must not be.

**THE REPLACEMENT.** Patch 12 published at c50876a0, cut from a tag at da5b1ffc: 11,122,744 bytes, sha256 1e6dd8bab348ef7e5fc2e2ec1fd313ee0c059909d0acb1b92f57411e225c8c95, 84 files, 43 chunks. The served pack was downloaded and hashed, and every chunk re-hashed against the manifest, with the last chunk ending exactly at the file's length - so the manifest and the served bytes agree. Its four fixed files are byte-identical to the copies the 2.2.5 APK carries: online_deck_gate db87fd47 (4,716 -> 5,292 bytes, the fix's compiled code arriving), lan_connect b20a7fac, normal_duel 556e36e3, duel 15256c16.

**THE UNPROVEN HALF, WRITTEN AS UNPROVEN.** Nobody has applied patch 12 to a client that already holds patch 11. Full-file replacement of the same paths is the mechanism; it is not a measurement, and nothing in this ledger claims it as one.

**AND THE OPERATIONAL FACT THAT OUTRANKS ALL OF IT.** `android_update.json` on branch `update-feed` (top level) still declares version 1.10.10-<suffix>, version_code 97348382, and points at `PowerOfChaos-v1.10.10.apk`. So a fresh install lands on a build patch 12 cannot mount on - patch 12 targets base 97361034 and reaches 2.1.6 clients only. Advancing that feed is an open decision and is not this lane's to take.

**NOTHING IN THIS SECTION IS "SHIPPED" IN THE SENSE OF A PLAYER HOLDING IT.** 2.2.5 exists as an APK - 132,876,344 bytes, sha256 cf8131f7..., built from da5b1ffc, version code 97440147, carrying the wire-type gate fix and the whose-deck refusal - and it is on nobody's phone. No line anywhere should say a build reached a player when what happened is that an artifact was published.

## 2026-12-16 (night): what tonight actually shipped, and what carries it

Every line here names the artifact or feed commit that carries the item, because tonight produced three kinds of "done" that look alike in a log and are not: an APK published, a patch published, and a commit on main that no player can reach yet.

**THE FEED MOVED, AND THAT IS THE LINE THAT CHANGES THE OTHERS.** `android_update.json` on branch `update-feed` now declares version 2.2.6-<suffix>-android, version_code 97446913, url `.../latest-build/PowerOfChaos-v2.2.6.apk`, sha256 c1493ba9e63592ac91b0a7226ee2fd034a3e4173a8785d440f1a40cede6e69bc, size 132,876,344. Feed commit 1b5cbaa1, written by `tools/publish_update_feed.py` and not by hand, with the notice lines supplied by the user. **Read back from the raw URL a phone reads at 22:31:15 Cairo**: published 22:23:31, still serving 1.10.10 at 22:25:18, serving 2.2.6 at 22:31:15 - about eight minutes of edge cache, not five. The url was then downloaded and its sha256 matched the feed's, so the notice leads to a file the app can verify.
**THIS SUPERSEDES THE "OPERATIONAL FACT THAT OUTRANKS ALL OF IT" PARAGRAPH ABOVE.** That paragraph said the feed still declared 1.10.10 / 97348382 and that a fresh install landed on a build patch 12 cannot mount on. As of 22:31:15 that is no longer true: a fresh install is offered 2.2.6, whose base is itself, and patches mount on it. What the move costs is recorded there and was accepted: anyone on 2.1.6 or 2.2.5 is offered one ~130 MB download, once.

**SHIPPED AS ARTIFACTS, each verified from its own bytes:**
- **2.2.6** - APK published 18:50:58Z, versionCode 97446913, versionName 2.2.6, 132,876,344 bytes, sha256 c1493ba9..., built from main 6531e95c. It is the build the feed now offers. Whether any player has installed it is not known and is not claimed.
- **Patch 12** - update-feed commit c50876a0, 11,122,744 bytes, sha256 1e6dd8ba..., 84 files, 43 chunks, cut from a tag at da5b1ffc. Carries the wire-type gate fix (26731212) and the whose-deck refusal (98273954); its four fixed files are byte-identical to the 2.2.5 APK's copies.
- **Patch 13** - update-feed commit f0018060, 11,338,272 bytes, sha256 bb1b527a..., 86 files, 44 chunks, cut from a tag at 6531e95c. Carries 40f767a5.
- **2.2.5** was published as an APK and was never offered to anyone: the feed went from 1.10.10 straight to 2.2.6. It is a superseded artifact, not a release.

**ON MAIN AND REACHABLE NOW, because 2.2.6 and patch 13 carry them:**
- **40f767a5** - 2527 Chaos Emperor Dragon's fourth clause writes the tree-wide lock through `set_pflag_net`, and the two base-set validators read it. **The Joey half is NOT proven**: the harness has no assertable route for a base-set effect activation on Joey (the p16 activate op reads f570450, absent in that engine; joey_menu prints f5a02f0 without an assertable bit), and the Joey cell's own control is REFUSED under R-UW. What is proven on Joey is the shared gate through can_activate, not the line the patch adds.
- **2ec397b2** - Guardian Slime and Millennium King's Shield land in Defence. The earlier paragraph that listed this as "landed on main and in no build he has" is superseded: it is in 2.2.5 and in 2.2.6. The Arabic prompt title for the player's position choice is still owed and is still the user's to write.

**HARNESS AND INSTRUMENT WORK - no build, no patch, and the ledger says so rather than leaving them to look shipped:**
- **6579d688 (plan_credit_v2) with a17cf3b7 (its NOTES line)** - credits a plan's consumption to the channel the cell declared. **Its green is NOT mutant-backed in the tree**: the review pass found no mutant file on main, so nothing in this repository can show that green turning red. Treat the claim as measured by the cells it ran and unproven against a deliberate break.
- **a2795c5c** - the harness README's driver stamp now says HISTORICAL and names the current driver (6e713495 / 24,102 lines against the stamp's 707eea5c / 21,657).
- **d07056b3** - R8, skip-then-resume, wired into `gate_falsify.sh` as r8(); suite 12 passed 0 failed on the current gate; on the pre-manifest gate e6d3ec87 the case reports two FILE ENDs, which is the defect it exists to catch.
- **seq_key_check is CUT AND VERIFIED BUT NOT ON MAIN.** `git ls-tree` on main finds no such file. It is not shipped, it is not a build item, and it must not be read as landed anywhere.

## 2026-12-17 (dawn): 2597 Level Limit - Area B stops repeating online, and the red arm is the machine that asked twice

**8d0f59d9 - SHIPPED IN 2.2.8 (versionCode 97480947).** (This line read "landed on main, in no build he has" when it was written at 06:11; 2.2.8 was built at 06:19 and the phrase is struck out here rather than rewritten, so the record keeps both.) One line at the top of `cont_position_request` in `game/duel/core/custom_duel_ops.gd`: `if net_remote_owner(duel, p): return false`. Both clients run the enforce pass every frame and `change_position` queues a native 0x7f TOGGLE that XORs the position bit, so a monster controlled by the other player was asked for twice per settle, the two toggles cancelled, the monster went back to Attack, and the rule asked again for as long as the card was face up - his "its effect can be used without limit". One choke point covers all three continuous position rules (2597, 3037, 3123). It arrived as patch `2597-online-repeat-9df8e787.patch`, md5 db737a58ea15abe009cf59dd824af05b, 14154 bytes, one commit, three files (the ops file plus `tests/duel_harness/llab_probe.gd` and `.tscn`). Its pre-image 2b93974 IS main's blob at dfa79a81, so it applied to today's line with no re-cut and no fuzz.

**THE MEASUREMENT, RUN HERE ON THE LANDING TREE, BOTH ARMS.** `llab_probe.tscn`, headless, `--data=/tmp/data`, 8 s:
- GREEN on 8d0f59d9: `flips own/other A=1/1 B=1/1`, both monsters in Defence at the end, the two engines agree on every monster, offline arm reads one flip and stays in Defence. Exit 0.
- RED on the same probe with only `custom_duel_ops.gd` reverted to dfa79a81 (blob 2b93974, restored to 328442e after): `flips own/other A=1/2 B=2/1` and `A p0 atk=false p1 atk=true` - the opponent's monster left in Attack. Exit 1, failed=2. So the green belongs to the line and not to the fixture, and the offline arm passing in BOTH runs is what says single-engine play did not change.

**TWO LIMITS, KEPT AS THE LANE STATED THEM:** the two-engine arm is two Core engines on a loop transport, not a real relay with two phones, so it proves the rule and the disagreement, not the panel on his screen; and the presentation layer was not measured, so the "Opponent making move" loop in his clip is consistent with this cause but is not explained by it.

## 2026-12-17 (07:31, hourly ledger): two items struck out with the build that carries them

**SHIPPED IN 2.2.8 - versionCode 97480947, versionName 2.2.8, 132,876,344 bytes, sha256 a38196b0..., built from 8c7f261a (run 49974148136), published on the rolling latest-build release as PowerOfChaos-v2.2.8.apk:**
- **9f17471e - Ra's Disciple re-finds 3406 at pick time.** Landed before 2.2.7 was cut, so it was already in 2.2.7's tree; 2.2.8 is the first build he can install that carries it alongside the 2597 fix. The stale-index hole it closes is the one he filmed twice: a Spell sitting in a monster zone at 0/0 after a special summon.
- **8d0f59d9 - the 2597 continuous-rule fix.** One ask per monster, from the machine that controls it. Measured on the landing tree: green reads 1/1 1/1 with both monsters in Defence and the two engines agreeing; the same probe with only this file reverted reads A=1/2 B=2/1 and leaves the opponent's monster in Attack, so the green belongs to the line and not to the fixture.

**NOT SHIPPED AND NOT COUNTED AS RECEIVED: dfa79a81, the end-of-turn probe.** It is two files under `tests/duel_harness/`, tests are excluded from both export presets, and it landed after 2.2.8's build started. It exists for the stability lane to measure with; no player has it and no player can.

**AND THE THING THAT IS STILL NOT DELIVERED: patch 14 and the feed move.** 2.2.8 is an APK on the release, which he can install by hand today. The app does not offer it: `android_update.json` still declares 2.2.6 until patch 14 is cut with its note line and the feed is republished. So no line above should be read as "his phone updated".

## 2026-12-17 (08:44): patch 14 ships the two fixes he reported, on the build he already runs

**PATCH 14 IS PUBLISHED AND VERIFIED FROM THE SERVED BYTES.** Feed commit d43e819e on update-feed, built by run 49994181489 from tag patch-14-target at 8c7f261a. 852,500 bytes, sha256 552530ed988f8692bae238389a3e3b03f2f3401dc81441b2c124c29dc1107dde, 14 files, 4 chunks. base_apk_version 97446913 (2.2.6, the code he has) and target_apk_version the same, so the patch deliberately does not move the version code.
- THE NOTE IS HIS, character for character, compared in Python rather than by eye against the string he approved at 08:41: «تابع رع مش بينزّل كارت غلط في زون الوحوش، وليفل ليميت بطل يتكرر أونلاين.» 72 characters both.
- THE SIGNATURE WAS VERIFIED HERE, not taken from the run: the signed payload was rebuilt by hand (patch-pipeline/v1, version, base, target, size, sha256, sha256(notes)), the signature decoded, and `openssl dgst -sha256 -verify` run against the public key read out of `game/core/patch_public_key.gd` - the one that ships inside the APK. Verified OK.
- THE SERVED PACK WAS HASHED: the file at the raw URL is 852,500 bytes and hashes to the manifest's patch_sha256 exactly.

**STRUCK OUT - SHIPPED IN PATCH 14** (and in 2.2.8 for anyone who takes the APK instead):
- **9f17471e, Ra's Disciple re-finds 3406 at pick time** - `duel/core/custom_effects_horus.gdc` is in the patch's file list.
- **8d0f59d9, the 2597 continuous-rule fix** - `duel/core/custom_duel_ops.gdc` is in the patch's file list.
Both were written into this ledger earlier today as "in no build he has". That was true at 06:11 and is now false: he does not need 2.2.8 at all, because patch 14 mounts on his 2.2.6 install.

**THE FEED STAYS AT 2.2.6, deliberately.** The feed's APK is what a FRESH INSTALL gets. Moving it to 2.2.8 would put a 130 MB prompt in front of an existing install for fixes it can get in 852 KB. That is the documented gap in the nightly rule and not a surprise.

**NEW ROW - THE EXPORT FILTER STILL LETS TEST LEFTOVERS THROUGH.** Patch 14's file list carries four export-scratch `.scn` files under `.godot/exported/`, `.godot/uid_cache.bin`, two `.import` files, and - new in this patch - five scenario JSONs inside the exported tree: `scenarios/route_fgate_two.json`, `route_poly_field.json`, `route_poly_hand.json`, `route_poly_missing.json`, `zz_hh.json`. They are harmless and they carry no product change, but they are test material reaching a player's install, they inflate every patch, and no rule has been written that stops them. The fix belongs in the export filter, not in a patch report.

**NOT CUT AND NOT TO BE CUT YET:** a52ec2ea (trace close), 4455ef79 (probe) and a4434552 (auto-discard slot) are a trace close, a test probe and a test-only slot rule. Nothing a player would feel, so no build. They ride the next build that carries real work.

## 2026-12-17 (09:33, hourly ledger): one new open item, and three player-facing things he does not have yet

**OPEN - THE QUESTION BOX WITH TWO OPTIONS SHOWED ONE OK AND ANSWERED THE FIRST OPTION THE PLAYER NEVER SAW.** A type-3 dialog declares three buttons from its TYPE (`duel_port_b.gd:342`) while the window only builds its option list when the text carries more lines than that, so an Arabic entry with a question and two options - `:58`, choose Hand or Deck for a Special Summon - fell through and became a single OK whose answer was option 0. Clamped the count to the option lines the text actually has (`duel_dialog_window.gd`, 09cda45c, landed 09:29). Measured both ways through the real `setup()`: `DLGCLAMP lines=2 type=3` as landed, `DLGCLAMP lines=0 type=0` with the clamp reverted, run here rather than taken from the lane.
- SIDE EFFECT ACCEPTED AND RECORDED: the clamp covers type 2 as well as type 3 (`if (type == 2 or type == 3) ...`). Type 1, the yes/no box, is untouched. For type 2 the one changed case is a two-line text with two declared buttons, which used to show the whole text under one OK and now renders the first line as the question and the last as its single option. Consistent with the fix, wider than the fix's name, and written down here so nobody discovers it from a screenshot.
- BLAST RADIUS UNKNOWN, and it is the honest state: kind 3 has one raiser and it is an unported stub, so which messages the engine raises as type 3 is a property of the running game. A real-client run with a print at `setup()` would enumerate it and nobody has spent one.

**STRIKE NOTHING.** Patch 14 went out at 08:44 and its line is already struck; nothing else has reached a build today.

**AND THE STANDING NOTE FOR THE NEXT CUT, so it is not discovered from a patch report:** main now carries THREE player-facing things he does not have - the 2601/2578 chain event (bf946c44), the three-Tribute mask (f9802b48) and this clamp (09cda45c). The harness driver 800c47d9 rides along and ships to nobody. Patch 15 carries all three and waits on one Arabic note line from him, which has not been asked for yet because he already has questions from this morning.

## 2026-12-17 (09:49): the ft skip-draw cell has been RED THROUGHOUT, for three different reasons

Measured on three trees in one sitting, because the lane's summary of its own patch read like a green and the cell is not one. `tests/duel_harness/ft_skip_draw.json`, run here through the harness:
- **40cdc463** (before the type-8 driver): FAILED - "FT CLAIM END: the run ended by budget, not stop". MATCH and LAST DRAW green over turns [0,1,2].
- **800c47d9** (with the driver): FAILED - "FT CLAIM LAST DRAW: the last turn (4/4) did not reach a Draw Phase on both machines (A=false B=true) - the walk parked", plus a pump gap.
- **33d14711** (the claims patch): FAILED - the two claims are now green ("MATCH ... turns [0,1,2,3,4]", "LAST DRAW ... (3 of terminal 4)"), and the only failure left is "PUMP GAP ... type-8 discard window opened with no `discard_pick` declared; the engine picks the card, not the cell", which the harness marks NOT a PASS under --strict.

WHAT THAT MEANS: a cell that has never been green is a cell whose reds were never evidence, and each of those three reds was a different fact about the fixture rather than about the game. The claims patch (33d14711) did what it said - it removed a claim no run of this fixture could meet - and it did not make the cell pass.
THE LAST THING BETWEEN IT AND AN HONEST GREEN: the fixture declares no `discard_pick` for the type-8 window it now reaches, because 800c47d9 made the walk answer that window. Filling it in is a real assertion (which card, plus a control proving the cell can fail if a different one goes), and it belongs to the coverage lane.

**PATCH 16'S LINE:** none of today's harness work is in it and none of it should be. Nothing player-facing has gone unshipped since patch 15 (78e99786, 1,740,084 bytes, sha256 a07b1506...).

## 2026-12-17 (10:13): patch 16 is published, and its line is wider than the commit behind it

**PATCH 16 - SERVED BYTES, VERIFIED HERE.** patch_version 16, platform android, engine 4.7.2, base_apk_version **97446913** (2.2.6, the code he runs) and target_apk_version 97446913, so the version code did not advance. **1,752,720 bytes**, sha256 `e8dbf3c07836ed82fd4bc091c4f3df67155a46b4eda971e5a9f0896001b795ff`, 21 files, 7 chunks. Published to `update-feed` as commit **71c7677d**, "patch 16: 1752720 bytes". The notes field was compared character by character in Python against the line the owner wrote (sha256 of the note `ab696c8c...`), not against a transcription. The signature was rebuilt by hand from the six-line `patch-pipeline/v1` payload and verified with `openssl dgst -sha256 -verify` against the PEM read out of `game/core/patch_public_key.gd`: **Verified OK**. The served pack was downloaded from the raw URL and matches the manifest in byte count and sha256. File list carries no `build_version.txt`, no `build_info.json`, no `project.binary`; all three are declared in `not_patchable`.

**WHAT IT CARRIES THAT A PLAYER FEELS: d8bf50b4 alone** - a forfeit claim that does not match the receiver's state settles the RECEIVER's side as a draw instead of "you timed out - you lose". Player-facing, so it is in a patch and its line is the owner's.

**AND THE LINE IS WIDER THAN THE COMMIT, WHICH IS RECORDED HERE RATHER THAN DISCOVERED LATER.** The stability lane measured, two clients on the real relay, that only one side changed: the CLAIMANT still settles itself a WIN. Its claim never reaches the receiver - the claimant sends its claim and closes the socket in the same finish, so the receiver's own `Lan` is CLOSED (state 5) by the time it decides and `Lan.send` has nowhere to go. Measured: receiver `RANKED_ANNOUNCE outcome=3`, claimant `RANKED_CLAIM mine=1 peer=0 -> WIN, pts 0 -> 10`; receiver `END pts=0/0`, claimant `END pts=10/0`. So "the match now ends in a draw" is true for the player who was waiting and false for the player who claimed. A patch whose note is false for one of two players is worse than no patch, and this one is already on the feed: his client will offer it at next launch.
- THE TWO WAYS OUT, both the owner's call and neither taken yet: revert 71c7677d on `update-feed`, which restores patch 15 byte for byte and needs no re-signing (the patch-10 precedent); or leave it and let patch 17 carry the ordering fix with an honest line, accepting that he may be prompted for 16 first.

**HARNESS-ONLY, NO PLAYER EFFECT, NO BUILD, recorded so nobody thinks they shipped:** `0909296b` (cell roster: a path that ended is not a path that measured its cells), `36d2a86a` (R9, the roster's own acceptance case with the pre-roster gate and the original stub as its before-arm), `19261b8b` (the ft walk declares the card its type-8 window discards, plus a control that names a card no hand holds and is declared `expect_fail`), `5c83b887` (the falsify suite's case dirs are per-process, so two overlapping runs cannot share a log - found because two of my own runs did exactly that and one assertion went red for it).

**R9 CLOSED, both arms, six of six:** MISS, EXTRA and COUNT each come out rc 3 with the named charge against the tree's gate, and rc 0 GREEN against the pre-roster gate `b0b4a44a` with the original stub `5d32057`. COUNT reads `declared=4 executed=3` with `count_mismatch=1`, so the counter is not swallowed by the last `FILE END` line.

**STRIKE NOTHING.** Nothing else has reached a build today.

## 2026-12-17 (10:18): a feed revert is not a withdrawal - the raw URL served patch 16 for 4m16s after the branch was reverted

Patch 16 was published and then pulled the same morning. Both halves are on the record and the second one is the lesson.

**WHY 16 WAS PULLED, and it is the fix rather than the wording.** Its line said the match ends in a draw, and the stability lane measured that only the receiver changed: the claimant still settles a WIN (RANKED_CLAIM mine=1 peer=0 -> WIN, pts 0 -> 10) because it closes its socket in the same finish, so the receiver's `Lan` is CLOSED and its send has nowhere to go. Before 16 the receiver lost and the claimant won - unfair, but the two machines agreed. After 16 the receiver draws and the claimant wins, so the same duel is a draw on one phone and a win on the other, and ranked points come off it. Trading one wrong result for two contradictory ones is not a fix. `d8bf50b4` stays on main and rides patch 17 with the ordering fix, one line, both sides.

**THE MECHANISM, measured end to end.** `update-feed` was reverted with c025c45c, a `git revert` of the publish commit 71c7677d: `patch_manifest.json` returns to patch 15 byte for byte (1,740,084 bytes, sha256 `a07b15064ae25cc5c884cc0a05f8384fe143a70b956f9e9a894e8e595d2e4be1`) and needs no re-signing. `patch-16.pck` was deliberately kept on the branch as an unreferenced orphan rather than deleted. `android_update.json` was untouched - same blob `16eea607` before and after, so the APK feed did not move.

**AND THE PART NOBODY HAD SAID OUT LOUD: THE GAME DOES NOT READ THE BRANCH, IT READS A CDN.** The publish commit landed 08:12:19Z; the revert landed 08:13:48Z; the raw URL `https://raw.githubusercontent.com/.../update-feed/patch_manifest.json` kept serving patch_version **16** until it flipped to **15** at **08:18:04Z**. That is **4 minutes 16 seconds after the revert** and 5 minutes 45 seconds after the publish. `cache-control: max-age=300`, `x-cache: HIT`, and the `source-age` header climbed 161 -> 238 -> 258 -> 278 -> 298 before the object expired and the next request fetched the reverted file at `source-age: 0`. **Query-string cache busters do not bypass it** - `?v=`, `?cb=`, `?x=` and `?z=` all returned 16. The GitHub contents API against `ref=update-feed` was correct the whole time, which is exactly why the git log and the API are not evidence for what a player's client sees.
- STANDING FACT: a published manifest is withdrawn when the CDN expires, not when the branch is reverted. The honest window between "publish" and "nobody can fetch it" is about five minutes longer than the git log suggests.
- FOLLOW-ONS WORTH THEIR OWN ROW if that window is ever too long to live with: point the client at a URL that is not CDN-cached, or carry a revocation field in the manifest the client checks before mounting.

**AND THE PROCESS RULE, written as a rule rather than as an apology.** A line and a commit to ship arrived, and the dispatch went out inside a minute; the correction lost the race by seconds. From here: when a patch line and a commit to ship are both given, dispatch only after the line has been sent back and come back confirmed - the way patch 15 was done - and not before. Nothing else in this ledger changes: patch 16 does not ship, and nothing is struck.

### CORRECTION TO THE 10:18 ENTRY: 16 was withdrawn for a note wider than its commit, and the commit under it was wider than its own intent

The entry above says patch 16 was pulled because its line claimed more than the commit delivered. That is true and it is not the whole truth, and a reader who finds only the wording will assume the code was fine. **The code was not fine.** `d8bf50b4` does not change only the rare mismatch case; it changes the ORDINARY timeout, and it changes it in the wrong direction.

**THE MECHANISM, read here in both versions rather than taken from a report.** In `_handle_online_disconnect`, before the commit the block ended:
```
if Lan.peer_auto_ends >= 0 and _online_timer.claim_is_concession(Lan.peer_auto_ends):
    _finish_online_forfeit_win("timeout")          # I win
    return
_finish_online_forfeit_win("timeout", true)        # I lose - the ordinary answer
```
The commit inserts a third case between them:
```
if Lan.peer_auto_ends >= 0:
    _forfeit_claim_mismatch()                      # outcome 0 = draw
    return
```
`claim_is_concession(count)` reads the CLAIMANT's count (`note_opponent_auto_ends(count)`, `online_turn_timer.gd:112-114`). In the ordinary timeout the claimant is healthy - its own `auto_ends` is 0 - so `claim_is_concession(0)` is false, the first branch is skipped, `peer_auto_ends >= 0` is true, and the receiver lands in the mismatch branch. **So a player who genuinely idles out now settles a draw instead of a loss.** That is not a rarer case than the one the commit meant to fix; it is the common one.

**WHERE THE FIX BELONGS.** In C, not in the ranked commit: the condition needs the receiver's own `_online_timer.local_conceded` - the receiver must also be at its own auto-end threshold - rather than merely "his count is not a concession". The stability lane is cutting that; patch 17 carries the correction with the ranked commit and one line that is true for both sides.

**THE LESSON, and it is a general one: a commit's message is not the set of behaviours it changes.** This one was read here as "receiver-side, mismatch only" and shipped inside patch 16 on that reading; what the diff actually did was move the fallthrough for every claim. Read the branch, not the sentence above it.

### 2026-12-17 (10:27): a3a07e62 narrows d8bf50b4's regression the same day - the NORMAL timeout is restored

`d8bf50b4` sent every claim that was not a concession into the mismatch branch, which made an ordinary timeout a draw for the receiver (see the correction above). **a3a07e62** adds one conjunct to that branch:

```
if Lan.peer_auto_ends >= 0 and _online_timer.draw:
    _forfeit_claim_mismatch()
```
`draw` is `local_conceded and opponent_conceded` (`online_turn_timer.gd:76`, set by `_update_draw()` at :123-124): BOTH sides at their own auto-end threshold. That is the case d8bf50b4 was written for, and it is the only one that still reaches the draw. The normal timeout - claimant healthy (its count is 0), the idle one is me - falls through to `_finish_online_forfeit_win("timeout", true)`, which is my loss, the answer that shipped before the regression. `claim_is_concession()` calls `_update_draw()` just before this test, so `draw` is current at the branch. `local_conceded` alone would have been too wide: it is true when I am the idle side and the other is playing normally.

**A CONJUNCT CAN ONLY NARROW.** The worst case is that the branch never fires, which is exactly the pre-d8bf50b4 behaviour, so main cannot be worse after this commit than before it whatever the arms say - that is why it landed ahead of the two-client arms rather than behind them.

**WHAT RAN ON MAIN, from the runs and not from the commit:**
- static suite (ygojson + extra effects): `Ran 11 tests ... OK`
- `boot_duel_reach.py --selftest`: `SELFTEST OK (clean tree passes, one new reference is refused with its line)`
- `boot_duel_reach.py` ratchet: `OK reachable=95 baseline=95 latent=148` - unchanged, the baseline was not raised
- `tests/check_pool_indices.py`: `OK rows=942 index=1115..2107 internal_id=1924..3992 ... warnings=1` - the one warning is card 3987 Tokusano Shinkyojin's English description naming "Send", and it is not from this commit
- `tools/audit_custom_effects_ids.py`: helper-only ids 0, HOOK_ONLY_IDS drift 0, every hook-only id registered
- `tests/duel_harness/check_census_copies.py`: rc 0, `matched=2 diverged=0 unpaired=10 of 4 fixture(s)`
- the ft fixture through the duel scene: rc 0, zero `SCRIPT ERROR` lines. THAT is the parse check for `_online_timer.draw`, because `--check-only --script` cannot see autoloads and fails on a clean tree with "Identifier not found: Paths" at `normal_duel.gd:115` - a check that reports a clean tree broken is not a check.

**STILL HELD:** no build and no patch until the stability lane's arm 1 (the receiver's own banner and delta on an ordinary timeout) and arm 2 (both sides draw on a mismatch) are both green. The font work (e2139ad6) and this commit both sit on main and both wait for that, so patch 17 carries them with one honest line.

### 2026-12-17 (11:00): the guard covered part of what the run depends on and said nothing about the rest - R10, R10b, R11

**THE CLASS, NAMED ONCE.** A check that covers part of the thing it guards, and is silent about the part it does not,
reads as if it covers all of it. Four instances today, three of them in the gate's own identity:

1. **R2 (2026-12-16), the fixtures.** The identity carried `tree_rev=HEAD`; an edited fixture passed a resume because
   HEAD does not move in a working tree. Closed by `selection=` (the selected files' contents).
2. **R10, the engine.** The same hole one level out: the driver and the fixtures were digested, and every file a cell
   actually EXECUTES - `duel/core`, `autoload`, `core`, `scenes`, the card data a fixture asserts against - was covered
   only by HEAD. Measured on `580d8b7f`: run one finished its selection, one uncommitted line went into
   `game/duel/core/custom_effects_monsters_1.gd`, run two resumed with `identity_changed=0`, 0 paths pending, GREEN.
3. **R10b, the pack.** `pack` hashed each top-level name and size. A same-length edit passed it (measured: one
   character changed in the pack's card data, `identity_changed=0`, GREEN), and subdirectories were not hashed at all.
4. **R11, the census resume.** The entry point appended `selection=` to the identity AFTER comparing it, so the frozen
   line always had one field more than the line it was compared against and EVERY `--census-log --resume` refused,
   edited or not. R4 asserts that refusal and passed for a year-shaped reason: the rule fired on everything, so it
   could not be told apart from a rule that works. **A rule that always fires is not a rule that works**, exactly as a
   green no control backs is not a green.

**HOW THE FIX AVOIDS THE SAME SHAPE.** Not a list of what is covered - a list is the thing that drifts (the per-kind key
table, the alias sweep that missed `_cd`/`_cdr`/`_cd3`). The coverage is derived from the tree the run loads: the run
is `godot --path $GAME`, so every file under `game/` is digested by content, 1,756 files / 113 MB / 0.25 s measured,
against a corpus pass measured in hours. The exclusions are two, each with a mechanism rather than an opinion - the
fixture corpus (covered by `selection=` instead) and `.godot/` (derived) - and both are printed on every invocation
with counts the scan produced. A refusal names the component and the paths, because a digest that only says
"something changed" is not a statement.

**THE SHAPE TO RECOGNISE NEXT TIME.** Ask of any guard: what does the run depend on, and which of those does this check
touch? Then make the check state the difference itself. The mirror image is the same defect wearing the other hat: a
verdict that tests nothing - a cell that activates a card the engine's own menu refused, because the op does not gate
on the Activate bit and the cell declares neither `expect_activate_bit` nor `expect_mask_set` (the HERO lane's finding,
2026-12-17). A red there blames the card for the instrument; a green there counts an action the game would not allow.
Both directions: a verdict that does not mean what it says.

**WHERE THE FIX LIVES.** `corpus_gate.sh` identity block (tree scan, pack contents, `godot=`, `identity_diff`), the
census resume check, and `gate_falsify.sh` R9 (the pair: no edit GREEN, one-line edit refuses) and R10 (the census
resume control). UNRUN against a real engine - the falsification here is synthetic-log and stub-engine only.

## 2026-12-17 (11:14): a patch report names the pack the tree carries, beside the base sha

Owner's rule, from the HERO lane's finding the same hour. `game/assets/cards/extra_cards.json` IS the card pool the tree carries: **942 rows, sha256 a5b37db3a3f1ec9e** on main. A tree at `60d5b3f0` carries **891** - fifty-one cards fewer - and a red reproduced there does not exist on main, because it was measuring a different card set.

**THE RULE:** every patch report names the pack by row count and sha256 in the same line as the base sha. A patch cut on a tree with a stale pack can carry a fixture whose board cannot exist on main, and `git apply` takes it silently - the third silent-acceptance route found today after a wrong path and a missing pre-image.
**STATE HERE, measured not assumed:** main is 580d8b7f and the tree's pool is 942 rows / a5b37db3a3f1ec9e, so the patch-17 cut was made on main's pack. No worktree of mine is at 60d5b3f0; `git worktree list` shows the main tree at 580d8b7f and seven detached leftovers from earlier work, none of them at that commit.

## 2026-12-17 (11:35, hourly ledger delta): two patches shipped, one withdrawn, one fix still dark

**SHIPPED - STRIKE THROUGH.**
- **Patch 15** (feed commit 78e99786, 1,740,084 bytes, sha256 a07b1506...): card 2601 activates correctly, and the box that asks you to choose now shows the choices instead of closing on you. Told at 09:37.
- **Patch 17** (feed commit 17a6c87d, 1,909,076 bytes, sha256 838a8b986aba0290e56f068231af5f1e9f6d26a9a7a0123c9a9ccfb00cdfd97f, 22 files): if the forfeit claims do not match, the duel is a draw for BOTH sides rather than one side winning and the other losing; and the Japanese font, so the kanji that drew as boxes now render. Told at 10:48. **The cause belongs beside it:** the kana were all there; what was missing was 40 kanji in the custom cards - 79 glyphs across 46 cards - and the face now covers all 1,388 Japanese codepoints of the corpus.
- **Patch 16 does not exist as a shipped thing.** Published 10:11 and reverted 10:13 to patch 15 byte for byte (see the entries above). **Withdrawn**, for two reasons and both are recorded: its line was wider than its commit, and the commit under it changed the ordinary timeout as well as the mismatch case. A gap in the numbering is not a lost patch.

**NEW, OPEN.**
- **Deck save silently drops id-0 cards.** A 40-card Kaiba deck saves as 37 and the player is told nothing, and publishing a deck code containing Blue-Eyes answers 400. The fix is IN THE CODE AND DARK - it needs a Manual Deploy in Render, asked twice, not yet done. This is the one open item that is a fix he asked for and cannot get without one button; nothing on this side can press it.

**IN PROGRESS, NOTHING SHIPPED.** The online hub's six complaints from the 18:16 recording - item 1's profile-scroll attempt first, then 2 and 5 with the hovered-control recipe, 3 and 4 in the same pass, then item 6's label.

**NOT LEDGER ITEMS, and deliberately not added to his list:** today's harness work (the identity coverage, R-AD and its forced-outcome split, the touch-injection recipe in the README) and the fixture landings. None of it changes anything a player sees.

## 2026-12-17 (11:41): a GREEN on an expect_fail cell is the CONTROL WORKING, and the trailer is what says so

I reported the 1068 and 1046 twins as "GREEN where it must go RED" and called them holes. **That was a misreading, and it is recorded here so a later lane does not find it and believe it.** The logs say otherwise, in the harness's own words:

- `== DONE 3/6 '1068 TWIN (must go RED) ...' control-ok (5.5s)` - the harness's word for a must-fail control that failed correctly.
- `== COVERAGE CONTROL STOPPED EARLY: ... reached 1 of its 2 declared claim(s); a must-fail control stops at its first failure, which is what it is for`.
- the trailer: `excluded=1 expect_fail_ran=1 broken=0` - the twin ran, a failed check was absorbed by it, and no expect_fail control unexpectedly passed. Same three numbers in 1046.
A cell declared `expect_fail` has its expectation INVERTED, so a control that does its job is reported GREEN and its failed assert is absorbed. **The rule: on a control cell read the DONE word (`control-ok`), the COVERAGE line and `broken=` / `expect_fail_ran=` / `excluded=`, never the colour alone.** A verdict that does not mean what its word suggests, in the other direction from this morning's.

**WHAT IS GENUINELY WRONG IN THOSE TWO FIXTURES IS THREE CONTROLS APIECE, AND IT IS NOT THE SAME THING.** Each comes back UNMEASURED with the harness's own reason - "every asserted key already held its expected value before the act ... the cell asserts the board it set up, not a change the act made" - because they assert an ABSENCE and this instrument cannot witness an absence without something that moves. The remedy the harness itself names: declare `allow_static_expect` with a mutant twin that goes RED on the same board, the way the claim already has one. That is the fix, and it is authoring, not a rewrite.

## 2026-12-17 (12:45, hourly ledger delta): patch 17 shipped two of these, and two new player-facing items are waiting for a build

**SHIPPED IN PATCH 17 - STRUCK.** Feed commit 17a6c87d, 1,909,076 bytes, sha256 838a8b98..., 22 files, verified from the served manifest at 10:48. Told at 10:48.
- **The Japanese font face.** The queued entry at "Kana render as notdef boxes in every text panel" is struck IN PLACE above, as this file's own rule asks. What a player sees: the kanji that drew as boxes now render. The cause belongs beside it and corrects the row: the kana were all there; what was missing was 40 distinct kanji, 79 glyphs across 46 custom cards, and the face now covers all 1,388 Japanese codepoints of the corpus.
- **A forfeit claim that does not match the receiver's state.** The duel is a draw for BOTH sides rather than one side winning and the other losing, with the ordering fix in the same patch. The earlier entry's open question - patch 16's line was wider than the commit under it - is closed by this patch and not by a re-reading of patch 16.

**NEW, OPEN, LANDED ON MAIN AND WAITING FOR A BUILD.**
- **3249 Dusk Crow clause 2** (commit e65a9db9, HERO lane): "from your Deck or GY" is now the player's choice. What a player sees: with a legal Masked HERO in both piles the Graveyard is offered now; before, the Deck was taken and the GY was never an option. Measured both ways - 2/2 green, including the GY-only fallback - and the red before it was a real red, not a refusal: with the pick declaration removed so the cell could be judged, the Deck copy was taken and the claim failed.
- **The online press fix** (commit dbcd2218). What a player sees: a tap made while the engine was waiting on the network is no longer spent unread, and a tap that answers a dialog cannot be a second stale one. **UNMEASURED - no run has seen it on a build, and this entry must not read as confirmed.** The patch note line that carries it says so in the player's own terms: "the online press bug is fixed and unmeasured - tell me if a press still does nothing online".

**NOT LEDGER ITEMS, and deliberately not added to his list:** today's harness work (the four board-building facts, the standby fixtures, the capability table, the attack-declare route, the 730 scratch cell) and the fixture landings. None of it is something a player feels.

## 2026-12-17 (13:37, hourly ledger delta): patch 18 carries 1046, and two server-side items stay open

**SHIPPED - PATCH 18 IS LIVE ON THE RAW URL, verified there and not in a run log.** patch_version 18, base **97446913** (2.2.6, the code he runs) and target the same so the version code does not lie, **3,618,016 bytes**, sha256 `997fedbdc768e43c9eff0927b0499df827291ee7a82fb625f82b9ac4f5e3e4ec`, 25 files, feed commit **8969596a** at 11:20:36Z. Notes read off the served manifest and equal to the line character for character (96 characters): «بطاقة ١٠٤٦ بقت تنقّص هجوم الوحش فعلاً. قبل كده كانت بتنقل الوحش من مكانه من غير ما الـATK يتغير.» Signature rebuilt by hand from the six-line `patch-pipeline/v1` payload and openssl-verified `Verified OK` against the PEM in `game/core/patch_public_key.gd`; the served pack downloaded and hashing to the manifest's own digest; no `build_version.txt`, `build_info.json` or `project.binary` in the file list.
- **1046 Germ Infection - STRIKE, shipped in patch 18.** What a player sees: the monster it is equipped to now actually loses 300 ATK on the opponent's Standby Phase. Before, the card moved the monster into the activator's own S/T zone and wrote the -300 where no reader looks, so it was code-complete and did nothing. Measured on the harness, same board: 1000 before, 700 after, with a control that fails on the 1000 and a no-card control that stays at 1000. Commit `5c240326`.
- **2683 Winged Kuriboh LV6 - CARRIED, NOT ANNOUNCED.** Confirmed inside the patch 18 payload rather than assumed: `3f163172` is an ancestor of the tag the patch was built from (`fc4664ff`), and both files that commit changes - `duel/core/custom_duel_ops.gdc` and `duel/core/custom_effects_monsters_1.gdc` - are in the 25-file list. It is deliberately NOT in the note: it is a card he may never meet in his own packs, and a note that lists a fix he cannot feel teaches him the notes are noise.
- **730 Relinquished and 1068 Snatch Steal are NOT struck this hour.** 730's equip was measured green today (four cells, `zz_730_relinquished_equip.json`) and 1068's standby heal was measured before it, but neither is struck off the strength of the old combined card entry: what the ledger can say about a card is what a run said about THAT card, and the three cards were carried in one line for a week.

**STILL OPEN, both server-side and both waiting on the same button.**
- **Deck save silently drops id-0 cards** - the fix is on main and dark; the relay has not been redeployed, so nothing about it has changed and it is not struck.
- **The report system** is NOT struck either, and its 15 Dec line stands as what it is: a measurement made on the live relay that day. What this hour can add is the boundary - the relay process has not restarted since 2026-12-15 16:55Z, so whether the routes on main today are the routes that answered then is unverified, and there is no deployment evidence either way. Not shipped, not withdrawn, unresolved.

**NOT LEDGER ITEMS, as before:** today's harness work, the fit probe, the tests commit and the phase-counting convention in the ops file. None of it is something a player feels.

## 2026-12-17 (17:40, hourly ledger delta): patch 19 carries the deck-editor press, and one thing only

**SHIPPED - PATCH 19 IS LIVE ON THE RAW URL, verified there and not in a run log.** patch_version **19**, base **97446913** (2.2.6, the code he runs) and target the same so the version code does not lie, **4,048,972 bytes**, sha256 `f4b7e92376013536baec9881ba03d9aad3cd9df001f7dc68d24e33fe1a135634`, 26 files, feed commit **4cea9e29** at 15:26:55Z, run **50088091010** on ref `cut/patch-19` (`bdf1fa7d` = patch 18's target `fc4664ff` plus the one fix). Notes read off the served manifest and equal to the ordered line character for character; the payload downloaded from the manifest's own `patch_url` and hashing to the manifest's own digest; the raw URL served 18 for about two minutes after the feed commit and then flipped to 19.

- **The deck editor press - STRUCK, shipped in patch 19.** What a player sees: لمست الكارت بقت لمسة عادية مش سحب في شاشة تعديل الديك. Before: the same press that selected a card also set `_dragging` on the press frame, so the card left its slot the instant it was touched and its lift was read as a drop into whatever zone the finger ended in. Now `_dragging` waits for 8 px of movement, and a press that never gets there is a tap that moves nothing. Measured both ways on the real editor, same deck, same input path: old code rc 1 with two named checks failing ("the press frame is not a drag", "a 2 px drift is not a drag", `_dragging` true on the press frame); fixed tree rc 0, ten checks, none failed, including a 60 px drag still dropping the card into the side zone and a still press still selecting the card it pressed. Commit `b455e5e8`.
- **THE FILE LIST, stated so the 26 is not read as 26 changes.** The only product file patch 19 carries that patch 18 did not is `scenes/deck_editor/deck_editor.gdc`. Twenty of the rest are byte-identical to patch 18's payload - the pipeline always diffs against the APK, so a patch cut after another one necessarily re-carries it - and the five `.godot` bookkeeping files differ only by the build path the export embeds. Not in it: the Droid Sans Fallback licence file, `third_party_notices.gdc`, anything from the blocked net work, anything from the divider. Checked against the manifest's file list and the payload bytes, not the commit message.

**STILL OPEN, both server-side and both waiting on the same button, unchanged this hour.**
- **Deck save silently drops id-0 cards** - the fix is on main and dark; the relay has not been redeployed, so nothing about it has changed and it is not struck.
- **The report system** is not struck either. Its 15 Dec line stands as a measurement made on the live relay that day, and the relay process has still not restarted, so whether the routes on main today are the routes that answered then remains unverified. Not shipped, not withdrawn, unresolved.

**NOT LEDGER ITEMS, as before:** everything else that landed today is tests or harness - `81eb204e` (three stale assertions in online_deck_cell), `e7a7ac97` (2507 Ancient Chant), `1cb928d1` (the 3201 cell), `b1076ce2` (sp2_b33), and `bdf1fa7d` is the cut ref itself. None of it is something a player feels, and a ledger that records it teaches him to stop reading the ledger.

## 2026-12-17 (21:45, hourly ledger delta): patch 20 carries both card fixes

**SHIPPED - PATCH 20 IS LIVE ON THE RAW URL.** patch_version **20**, base and target **97446913**, **7,363,596 bytes**, sha256 `a174e67e4d117a1045a74cd4b9def2d1dfa86f1d8d028722e16a38321bafc8f1`, 29 files, run **50133194396** on `main` at `df9e4e93`, notes equal to the line he approved character for character. It is a patch and not a build because both card files ship inside the pack: `extra_cards.json` and `translations/arabic-cards.json` sit in the APK as ordinary res:// entries, and `make_patch.py` refuses only `project.binary`, `build_version.txt` and `build_info.json`.

- **Level Up! (3130) - STRUCK, shipped in patch 20.** The question this ledger was holding is answered: yes, the game asks which LV monster to send when two are legal. The player chooses between Armed Dragon LV5 and LV10 when both are available, the card no longer picks for him, and LV7 now upgrades itself in the End Phase. The root cause was one missing sentence of card text in all seven languages, which is why the table and the effect both stopped at LV5. Commit `975ce9d0`.
- **Liquid Soldier (3271) - shipped in patch 20, and it was never in this ledger before.** The draw-2-discard-1 on being used as Fusion Material did not fire because the only fusion hook asks about the card that ARRIVED and never about the materials consumed. Fixed, measured both ways - the claim green with the control green on the same board where no material prints the clause. Commit `54b3db7b`.

**ALSO IN PATCH 20, named so it is not a surprise later:** the Droid Sans Fallback Apache 2.0 notice, carried as the rewritten `third_party_notices.gdc` (4,816 bytes in the APK, 17,292 in the patch) with the full licence text inside the screen. No standalone licence file ships - the export does not carry a bare `.txt`, and the APK never had one.

## 2026-12-18 (09:10): the patch notice is a modal the game cannot see - measured, fixed, and NOT pushed

**THE DEFECT, and it is player-facing on its own.** `scenes/launcher/update_dialog.gd` is a full-rect `Control` with `mouse_filter = MOUSE_FILTER_STOP` (lines 36-38), parented onto a `CanvasLayer` at layer 200 added to `get_tree().root` (`autoload/patch_boot.gd:51`, `:171-193`). It covers every screen, the duel included, and eats GUI input. `Game.has_active_root_dialog()` (`autoload/game.gd:330-360`) is the one gate every hand-rolled hit test in the game asks - `normal_duel.gd:1191-1193` returns from `_input` on it, and `mobile_pointer.gd` asks it at `:120`, `:127`, `:161`, `:363`, `:476`, `:611`, `:929`, `:1089` and `:1273`, and routes a touch to the root viewport instead of the scene's when it is true (`:119-131`). The patch notice is not one of the dialogs that gate lists and it is not an embedded subwindow, so while the notice covered the screen the gate said nothing was up: the duel kept taking presses, and a touch was transformed into the duel's coordinates instead of the notice's. `PatchBoot.patch_notice_visible()` (`autoload/patch_boot.gd:218`) is the accessor written for exactly this question and it had one definition and ZERO call sites. `_on_offered` (`:288-296`) presents the notice the moment a manifest lands, with no "a duel is running" guard, so the notice can appear over a live duel.

**MEASURED BOTH WAYS, on tree `efa87cb`, one line of production code apart, same cell, same pack.** `tests/patch_notice_over_duel_cell.gd` (+ `.tscn`), run under `xvfb-run` against a real `Game.open_normal_duel("yugi")` with the real notice node built the way `patch_boot._begin_update` builds it and handed to `PatchBoot._dialog` (the reference the accessor answers about):
- BEFORE: `checks=6 fails=2`, exit 1. `NOTICE visible=true accessor=true gate=false`; a press at (400,300) on the duel's own input entry with the notice up left `_press_bits=0x200` - the duel acted under the notice.
- AFTER: `checks=6 fails=0`, exit 0. `gate=true`, the same press leaves `_press_bits=0`, and the control still shows the press reaching the duel with the notice hidden (`0x200`), so the cell is measuring the gate and not the press.
- The notice's own way out is unchanged with the gate on: the dialog and its skip button are still visible and enabled (`WAY OUT` line in the cell).

**THE FIX, one guarded line** in `autoload/game.gd:345`, before the invite branch: `if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible(): return true`, with the comment above it naming the three call sites it changes. Nothing else in the tree is touched.

**NOT SHIPPED, NOT PUSHED, NOT IN ANY BUILD.** This box has no push credentials for the repo (`git push --dry-run` fails on a missing username), so the change exists as a patch against `efa87cb` and a local commit. No build was cut and no patch was published; nothing in this row may be described to him as fixed until it is on main and in a patch. Two arms are NOT covered and are named so they are not assumed: the launcher's own hand-rolled rows with the notice up (same gate, not measured here), and the phone (no device run).

**NOT THE 09:00 DIALOG AND NOT THE 3295 HANG.** The 0.0 كيلو dialog is a manifest the client refused (`patch_fetch.gd:124` assigns `manifest` before the base gate, so `patch_pending()` is true and `_total` at `:80` is never reached) - a different defect, already recorded by its own lane. The 3295 duel report stays open and unmeasured as a hang; the card's whole path is green in every rig that can be built here, and that row stands where it was.

## 2026-12-18 (10:51, hourly ledger delta): patch 22 is live, and its Level Up! line ships broken

**SHIPPED - PATCH 22 IS LIVE ON THE RAW URL, verified there at 10:19.** patch_version **22**, base and target **97446913**, **20,338,924 bytes**, sha256 `59fd83f5b1849b7a9cbba4b806f504c9788a6d93abf0525be77257b691f57cf0`, **865 files**, 78 chunks, cut from `dbf3e736`, notes 171 characters and character-identical to the line he approved. `target_commit` is stamped for the first time: `dbf3e73657df194d8aac99b32c096cfb868d64b3`. The served pck was downloaded and hashed: same sha256, so the manifest describes the bytes it points at.

- **The hand tap opening the menu instead of playing the card, with its settings row «لمسة الكارت تفعّله» - STRUCK, shipped in patch 22.** He found the row in Settings himself, which is the first time a fix's arrival was confirmed by the thing it added rather than by a report.
- **The deck-code dialog's synthetic click no longer turning the cursor on, on the phone arrangement - STRUCK, shipped in patch 22.** `tests/touch_code_dialog_cell.gd` passes all eleven checks on the shipped tree, including B1: the tap leaves `show_pointer=false`.
- **The modal gate - STRUCK, shipped in patch 22.** `autoload/game.gd`: a root dialog now takes the press before the duel's input entry sees it.
- **The dead game-tree copy in update-feed, and the build guard - STRUCK, shipped in patch 22.** The guard refuses a checkout off the dispatched sha and stamps `target_commit`; patch 22 is the first patch to carry the stamp.
- **The Level Up! downgrade filter - STRUCK AS SHIPPED AND BROKEN, not as working.** It is in patch 22 - the artifact's compiled `duel/core/custom_effects_spells.gdc` differs from patch 21's (568,512 B `2a6f5210...` against 567,652 B `489461a7...`, and the only source change between the two trees is the filter commit `8fca68a3`) - and he still went from Armed Dragon LV7 down to LV5 on a build whose Settings row proves patch 22 is mounted. The lane cannot reproduce it on any board it can build and is waiting on his exact board. Nothing about this line is closed.

**LANDED TODAY, NOT YET SHIPPED - content for patch 23.**
- `12761d7a` **the field-card guard.** A tap on a monster in his own monster zone, S/T zone or field spell zone no longer sends the fallback click, so it opens the menu instead of flipping the battle position. `_own_hand_card()` now answers for every card he owns and only when the hit names a real card (id "0" is an empty zone). Predicate cell `hand_tap_guard_scope_cell`: 13 checks, 0 failed. The menu half of the field arm is unmeasured and the cell says so.
- `ada9f71b` the Level Up! fixture recut and INSTRUMENT_GAPS entry 6.
- `5841bca5` **the desktop arm of the deck-code cell**, which is the measurement he asked for in his own words («اوعى تكون مسيت الpc»): a real mouse on the PC arrangement gives the field focus, arrives 0.0 px from where the mouse was, carries no touch-derived meta, and the pointer is still drawn; the phone arm still injects one touch-derived click and leaves the PC pointer off.
- The NO DELTA guard in the harness - **uncommitted until its red arm exists**: a cell whose act does nothing plus one step-level expect that moves on its own.

**NOT LEDGER ITEMS:** the two note guards (one line, 200 characters) and the comment that now carries both limits, the fixture-recut bookkeeping, and the amended discard_cost fixture, which is still refused in both shapes it has been sent in.

## 2026-12-18 (11:52, hourly ledger delta): the patch mounts and never replaces a preloaded script

**THE FINDING OF THE DAY, and it is a defect in the delivery system rather than in a card.**

- **THE PATCH MOUNTS AND NEVER REPLACES A PRELOADED SCRIPT.** Measured on the base pack built from the 2.2.6 APK with `patch-22.pck` mounted exactly the way `PatchBoot` does, `load_resource_pack(..., true)` returning true: `duel/core/custom_effects_spells.gd` is `cached=true`, **157 methods**, and **no `_level_up_reliefs`** before AND after the mount; `core/mobile_pointer.gd` is **55 methods** with **no `_own_hand_card`** either way. Why: `custom_effects_spells.gd` line 1 is `class_name CustomEffectsSpells`, so Godot loads it at startup, before any autoload can mount anything - 154 scripts carry a `class_name`, and `mobile_pointer.gd` is cached too by something else. So every patch to a preloaded script has been silently ignored.
- **THE EVICTION PASS DOES NOT WORK.** 24 of 24 scripts reloaded with `CACHE_MODE_REPLACE` plus `take_over_path` in **867 ms**, and neither body changed. Arm A says why: the patch's own `.gdc` IS reachable at its path through the mounted pack but loads with **zero methods**, while the same path without the patch loads 157 - the `.gd` name resolves through the base pack's `.gd.remap` to the base `.gdc`, and nothing points the name at the patch's file.
- **WHAT IT EXPLAINS:** his Level Up! downgrade, the field-card guard being dark, and why only screens behaved - scenes are built after the mount.
- **CONSEQUENCE, ORDERED:** the next fix goes out as a **full build**; patches carry data and art only. Release commit **`c8352010`** is in - name **2.2.9**, code **97446914**, counter 95 - and is **NOT DISPATCHED**: it waits on the Level Up! lane.
- **INSTRUMENTS LANDED:** `b38c5b16` `tests/mount_cache_probe.gd` and `485244ad` `tests/level_up_level_probe.gd`. The second one also killed its own hypothesis: with our `extra_cards.json` and with the APK's own copy, 2512 reads level 7, 2508 reads 10, 2511 reads 5, refused=0 - the levels are right on both packs, so "the sent level reads 0" is not the cause.

**STRIKE - LANDED AND WAITING FOR THE BUILD.**

- **`f716e938` the activation presentation pair:** a Normal Monster with nothing to activate no longer gets the burst, and a card that is NOWHERE no longer gets a phantom one. Measured both directions on the real consumer; the lane's own limit travels with it - no data pack on that box, so no real duel and no phone, and the phantom is measured as "no event produced" rather than as frames. This is the one he asked about twice, the last time at 11:13.
- **`12761d7a` the field-card guard** (from the 10:51 delta, still unshipped).
- **`5841bca5` the desktop arm of the deck-code cell** - the PC measurement he asked for, and he has been told the result.

**OPEN AND BLOCKING THE BUILD.**

- **رفع المستوى:** he confirmed the settings row is present, so patch 22 is mounted and the filter is dark for the reason above. His board: **OFFLINE**, LV7 on the field, an LV10 in his HAND and in his deck, and LV5 arrived. Plus the always-ask ruling at 10:59 - the window opens even at one candidate, and still refuses at zero.
- He was told at 11:01 that duel fixes in past patches never reached him, and at 11:02 that the next delivery is a full build.

## 2026-12-18 (19:24, the PC patch workflow): a gate that promised a comparison it never made

- **`patch-release-pc.yml`'s base check was dead twice over.** Its comment said the base pack must be the build the patch claims and that it reads the pack's own `build_info.json` "rather than trusting the number that was typed into the form". The code then (a) iterated `read_pack(...)["files"]`, which is a dict keyed by path, indexing each key as if it were an entry, and (b) never compared the version at all - it only asserted that `build_info.json` existed. First run of the workflow, `50348570313`, died on (a) with `TypeError: string indices must be integers, not 'str'` at line 9. Fixed in `cd92d6f6`: dict access plus a real `pc_version_code != want` refusal.
- **Same class of defect as the dead ritual guard: a gate whose comment describes a check the code does not perform.** It was caught only because the job died on the bug next to it - a check that merely *asserted existence* would have passed silently forever and cut patches against bases nobody has.
- **Rule that follows:** a gate is measured by the failure it produces. For every step that says "must be", the artifact should be one that fails when the operand is wrong - and the failure has to name the operands.
## 2026-12-19 (15:00): card search reads the effect text, and a related-cards toggle in both card screens

- **The search indexes the whole card text, not only the name.** `CardDB._card_search_haystack` now appends the card's
  effect text (the language on screen, English and Arabic) after the four names, the id and the password. Measured on the
  pack in `/tmp/packdata` (2074 cards): first full search over the pool 152 ms, so the search box does not stall; "blue"
  returns 19 cards, of which 6 have no "blue" in the name, and "1000" returns 98, one of them Slifer the Sky Dragon, whose
  English row has no 1000 and whose Arabic overlay does. Control in the cell: every hit has to carry the token in a field
  the search reads, and none came back without one.
- **`CardDB.related_cards(card)`**: every other card whose effect text names this card in full. The key is the printed
  ENGLISH name, the same key `names_a_destiny_hero` and `lists_a_sacred_beast` use, so the answer does not move with the
  UI language. Names under four characters are refused rather than matched. A card that only names the archetype
  ("a Red-Eyes card") does NOT answer yes - that needs the archetype list, and guessing it from the name would fold
  Dark Magician into Dark. Cross-checked in the cell against a raw scan of every description for five cards: identical.
- **Two entry points, one behaviour.** Collection: a «مرتبطة» pill beside the search pill, acts on the card in the detail
  panel, shows the count, and a second press (or a typed query, or إعادة) puts the list back. Deck editor: the same
  toggle as a row in the search panel, filtering the bag. Both read `_detail_card`, both clear the query and the filters
  so the count is the related set.
- **`_related_on` is a bool, not `_related_anchor != 0`.** Index 816 in the shipped `cards.json` is Blue-Eyes White
  Dragon with `internal_id` **0**, so a zero anchor is a real card and the first version of the toggle filtered nothing.
  Found by the shot rig, not by reading the code.
- **NOT SHIPPABLE AS A PATCH.** The haystack lives in `autoload/card_db.gd`, and an autoload script is compiled before
  PatchBoot mounts anything (`docs/patch-code-mount.md`): a patch would carry the two scene files and not this one, and
  the button would call a method the old autoload does not have. It goes out as a full build; the patch rides on that base.
- **Instruments:** `tests/card_search_related_test.gd` (20 checks, GREEN), `tests/card_list_related_shot.gd` and
  `tests/deck_editor_related_shot.gd` (the photos: collection 2059 -> 4 -> 2059; deck editor 38 -> 3 -> 38).
