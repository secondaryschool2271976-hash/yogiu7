# سجل المشروع — Project record

فرع `reference`، الرأس `eb0eb525`. مكتوب بناءً على طلب صاحب المشروع (رسالة صوتية، 2026-12-05).

---

## الملخص بالعربية (صفحة واحدة)

هذا الملف سجل واحد لكل عمل المشروع: ما أُضيف، وأخطاء أداة الاختبار نفسها، وكل خلل اكتُشف، وكل خلل أُصلح. كل سطر يحمل دليله: الـcommit، أو الملف والسطر، أو اسم الخلية التي تثبته.

**القاعدة التي بُني عليها الملف:** لا يُكتب «تم الإصلاح» لأن الكود كُتب. كل إصلاح في الجدول يحمل واحدة من ثلاث حالات:

- **أخضر مقيس** — الاختبار رُكض ونجح بعد الإصلاح.
- **أحمر مقيس** — الاختبار رُكض ولم ينجح، أو الخلية محفوظة حمراء بقصد.
- **غير مقيس** — لا يوجد تشغيل مسجّل. الكود موجود، والإثبات غائب.

**الأرقام:**

- 729 بطاقة إضافية في `extra_cards.json` (الفهارس 1115–1843، المعرفات الداخلية 2500–3246)، أُضيفت على 20 دفعة/commit.
- 318 ملف خلية اختبار JSON في `tests/duel_harness`، و65 ملف GDScript، و11 سكربت تشغيل، وسكربتات خلايا في `tests/cells`.
- 1304 commit على فرع `reference`، رأسه `eb0eb525`.
- آخر بناء `0.1.0-Abdo.92`. البناء `.91`: APK بحجم 105,130,969 بايت، وPCK بحجم 66,714,808 بايت، والملفان على gofile.

**أهم ما يجب أن تعرفه:**

1. **سلسلة الذكاء الاصطناعي (AI chain) صُلحت اليوم في ثلاثة commits:** `c09e55e` (الفخ المخصص يُفعَّل عندما يكون قانونياً)، `684f3c6` (بناء حلقة السلسلة في `f53bd50`)، `c67aa70` (الفخاخ الأصلية عبر مسار `f57fb00`). الخلية A وB خضراوان مقيساً. الخلية C (Seven Tools 1030) محفوظة **حمراء** بقصد: السلسلة تتكوّن ثم تتوقف عند رابط واحد ولا تُحلّ.
2. **أداة الاختبار نفسها كانت أكبر مصدر للنتائج الخضراء الكاذبة.** ستة أعطال فيها مذكورة بالتفصيل في القسم الرابع: خلايا تؤكد لا شيء، ومسح يقرأ كتل `expect` وحدها، ورقع لا تُطبَّق بين الشجرات فتُدمج يدوياً، وحزمة git رقيقة قاعدتها موجودة على sandbox واحد، و«أداة مشتركة» كانت نسخة أقدم ناقصة، وإزاحة نقر 0.65x بين مساحة العرض والشاشة.
3. **ما لم يُصلح بعد:** مسح السلسلة لا يقرأ الوحوش المكشوفة (`f552090` في `duel_port_h.gd`)، ونطاق المنطقة 10 (بطاقة المجال) يظهر 8 أو 0 في بعض المسارات، وخلية 2680 C2 (الوحش الألفي يذهب إلى المقبرة)، وبوابة 2680 المقلوبة، وبوابة 2658.
4. **بطاقات أُضيفت ولم تُختبر في الواجهة الحقيقية:** معظم الدفعات القديمة (نوفمبر) لا سجل اختبار واجهة لها. الدفعات التي لها إثبات واجهة حقيقي: دفعة HERO 3200–3237 و3182–3188 (لوحة `ui_kitab`، وضع Yugi)، والعجاما 3177–3181، والنيو-سبيسيان 3240–3246 (صفوف فقط، بدون استدعاء)، وست بطاقات أُغلقت ظهورها الخلفي.
5. **فرق واحد مهم:** بعض الإصلاحات موجودة على شجرات جانبية وليست على `reference`، وأهمها إصلاح منطقة 10 واختيار الوحش الألفي (`2626ac9`, `eff7f59`). كل سطر في الجداول يقول على أي شجرة هو.

**أين تجد ماذا:**

| القسم | المحتوى |
|---|---|
| 1 | كيف يُقرأ الملف، ومعنى الوسوم |
| 2 | الشجرات والفروع |
| 3 | كل ما أُضيف: البطاقات، الأنظمة، الشبكة، الأدوات، البناء |
| 4 | أخطاء أداة الاختبار نفسها |
| 5 | كل خلل اكتُشف |
| 6 | كل خلل أُصلح، مع الـcommit والاختبار والحالة |
| 7 | ما لم يُصلح، وما لم يُقس |
| 8 | القواعد الثابتة لعمل الاختبار |
| الملحق A | كل بطاقة إضافية برقمها السريّ والـcommit الذي أضافها |

---

## 1. How to read this record

Every row carries a label. Nothing is called fixed because the code exists.

| Label | Meaning |
|---|---|
| **MEASURED GREEN** | A fixture was run after the change and passed. Where the fixture has a control or a mutation, the control went red. |
| **MEASURED RED** | A fixture was run and failed. The cell is red on purpose, or the fix is not proven. |
| **UNMEASURED** | No run is recorded anywhere in this repo. Code only. |
| **CODE-READ** | Read in the source, not run. |
| **REPORTED** | Told to the writer by an agent or the owner; not reproduced by the writer. |

Evidence sources, in order of weight:

1. The commit itself on a branch that exists at `origin`. The hash is real and the diff can be read.
2. A fixture in `tests/` on `reference`. The path is given so the cell can be re-run.
3. `REFERENCE.md` (1107 lines at this commit), which already carries the harness lessons, sections A to L.
4. The owner's own list (voice note, 2026-12-05). Used only where the repo has no record, and marked REPORTED.

Two things this file refuses to do:

- It does not call a card fixed because a handler was written. Several handlers in this repo are written and never executed.
- It does not give a commit hash for work that exists only in an agent's sandbox. Where the work is real but unpushed, the row says so and gives the lane branch instead.

## 2. Trees and branches

There is more than one lineage in this repo, and a result from the wrong one is not a result (REFERENCE.md section F12). As of `eb0eb525`:

| Tree | Tip | What it is |
|---|---|---|
| `origin/reference` | `eb0eb525` | The reference branch this record goes on. 1304 commits. Carries `REFERENCE.md`, `VERIFICATION_NOTES.md`, `docs/`, the game, the harness and the tests. |
| `origin/build/b92` | `338bd20` | The build line the contact-fusion patch landed on. Merged into `reference` at `eb0eb52`. |
| `origin/build/b91` | `dae72dc` | Build 0.1.0-Abdo.91. |
| `origin/build/b77` | `97959c2` | The strict-harness baseline (REFERENCE.md K2). |
| `origin/b74/final` | `79493e5` | The base patches are cut against. Not the ship tree. |
| `origin/main` | `7b590da` | Public line plus the relay. `main` deploys the live relay on push, so nothing game-side is pushed there. |
| `origin/harness-series-patches` | `c82473c` | `docs/patches/`: the harness series 0001-0008, the 72fb1c7 patch and the three spell-line patches, with bases and dry-run results. Documentation only. |
| `origin/harness/spell-targets` | — | Lane branch. Carries `2626ac9` (zone 10) and `eff7f59` (Millennium pick), which are **not** on `reference`. |

The version string lives in three places per build: `project.godot` `config/version`, `export_presets.cfg` `version/name` and `version/code`. `PROTOCOL_VERSION` stays 6.

## 3. What was added

### 3.1 Card batches and sets

`extra_cards.json` on `reference` holds **729 rows**, index 1115-1843, internal ids 2500-3246. Every row has a unique passcode. Appendix A lists all 729 with passcode and the commit that introduced the row.

Twenty commits introduced rows. Nineteen are on `reference`; one is not and is marked.

| Commit | Date | Rows | Ids | Passcodes | In real UI |
|---|---|---|---|---|---|
| `ee9adf9` | 11-26 | 630 | 2500-3129 | 10000000 .. 05405694 | Not recorded. This is the import that came with the project (YGOJSON, 7 languages). |
| `40a3e4a` | 11-27 | 1 | 3130 | 25290459 (Level Up!) | Not recorded. |
| `d58757a` | 11-27 | 2 | 3131-3132 | 44397496, 92353449 (Red-Eyes Spirit, Red-Eyes Insight) | Not recorded. |
| `94e96d5` | 11-27 | 1 | 3133 | 18491580 (Red-Eyes Alternative Black Dragon) | Not recorded. |
| `fc7e12b` | 11-27 | 6 | 3134-3139 | 32566831 .. 27657173 (Red-Eyes batch 3) | Not recorded. |
| `812c3cc` | 11-27 | 3 | 3140-3142 | 93969023 .. 67300516 (Red-Eyes batch 4) | Not recorded. |
| `cb77f09` | 11-28 | 1 | 3143 | 90928333 (Dark Factory of Mass Production) | Not recorded. |
| `53b06ec` | 11-28 | 1 | 3144 | 43422537 (Double Summon) | Not recorded. |
| `90afcdf` | 11-28 | 4 | 3145-3148 | 81197327 .. 41436536 (HERO fusions: Steam Healer, Mudballman, Mariner, Phoenix Enforcer) | Not recorded. |
| `0cd9153` | 11-28 | 3 | 3149-3151 | 59793705 .. 60493189 (Bladedge, Wildedge, Plasma Vice) | Not recorded. |
| `7382731` | 11-28 | 5 | 3152-3156 | 98266377 .. 08949584 (Heat, Lady Heat, Woodsman, Emergency Call, A Hero Lives) | Not recorded. |
| `bf29b2d` | 11-28 | 6 | 3157-3162 | 62107981 .. 78387742 (Knospe, Ocean, Stratos, Hero Heart, Burst Return, Fake Hero) | Not recorded. |
| `910a42a` | 11-28 | 9 | 3163-3171 | 44676200 .. 76442616 (Captain Gold, Hero Barrier, Hero Signal, Hero Blast, Elemental Recharge, Edge Hammer, Clay Charge, Fifth Hope, HERO's Bond) | Not recorded. |
| `38fbe0e` | 11-28 | 3 | 3172-3174 | 19024706 .. 63060238 (Hero Counterattack, Reflector Ray, Blazeman) | Not recorded. |
| `15b570a` | 11-28 | 1 | 3175 | 89252153 (Necroshade) | Not recorded. |
| `0667d27` | 11-29 | 1 | 3176 | 6172122 (Red-Eyes Fusion) | Joey only (VERIFICATION_NOTES.md). |
| `16d00ba` | 12-04 | 6 | 1924, 3177-3181 | ffffffff (Ojama Token), 42941100 (Yellow), 79335209 (Black), 90140980 (King), 40391316 (Knight), 38395123 (Match) | Yes: Core real scene, real clicks on the GY pile for 3181 (3 pick dialogs, 3 Ojamas back to the Deck, draw 1); Joey summon of Yellow by UI; 3180 online shows exactly 2 zone prompts and the locks agree on both clients (REFERENCE.md F32). |
| `5eebc57` | 12-05 | 32 | 3200-3237 | 33574806 .. 75141056 (HERO/Neos/Yubel rows, index 1805-1836) | Partly: `ui_kitab` board proof on the real `normal_duel` scene, Yugi mode, 3200, 3210, 3220, 3230 show real faces; Kaiba and Joey modes 3200 only. All 32 rows checked by script in Yugi data: art true, collection count 3, deck-editor rule true, texture 200x290, BAD=0. Not run: online, the visual deck-editor screen, Android. |
| `98fc348` | 12-05 | 7 | 3182-3188 | 22908820 .. 47737087 (Ojama slice HERO rows, index 1798-1804) | Same script proof as above. Not run: online, device. |
| `338bd20` | 12-05 | 7 | 3240-3246 | 17732278 .. 78734254 (Neo-Spacian rows, index 1837-1843) | Rows and faces only. **No contact fusion exists**, so these cards are present and unsummonable (REFERENCE.md L-D item 7). Not run in any UI. |
| `7bd8705` | 12-05 | 2 | 3250-3251 | not in this repo. The lane records the face source ids 3642509 and 8593259. | **Not on `reference`.** On a lane branch only. |

Two rows need a note. `1924` (Ojama Token) carries passcode `ffffffff`, which is the token convention, not a real passcode. And `3250`/`3251` have no row on `reference`, so their passcodes cannot be given from this branch at all; the lane records only the two face source ids.

What "not recorded" means: no run of any UI check for that batch is stored in this repo, and no line in `REFERENCE.md` claims one. It does not mean the batch is broken. It means nobody can say from this repo whether a player sees those cards correctly.

### 3.2 Card data, art and grants

| Change | Commit | Evidence and state |
|---|---|---|
| `extra_cards.json` merge rule: a row is appended only when its `internal_id` is not in the base table, so an extra row cannot override a base row | in tree, `card_tables.gd` `_merge_extra_cards` | MEASURED by the builder (REFERENCE.md L-A5). |
| `original_art` map, keyed by the base row's `internal_id` | `card_db.gd` `_orig_art_map` | MEASURED (builder). Extra rows resolve faces from their own `image` / `arab_image`. |
| 54 faces into `arabic_cards.zip`: 32 row faces, 16 Arabic replacements for HERO rows 3145-3175, 6 faces for closed-back rows 3176-3181 | `5eebc57`, `9f3d550` | MEASURED: 1463 members, testzip OK. `2891` and `3129` were already in the zip with valid faces and were not changed, so six closed backs were fixed, not eight. |
| 7 Neo-Spacian faces | `338bd20` | MEASURED by the gate the same commit adds. |
| Offline card grant: 3 copies of every playable extra card, for new saves and once for existing saves | `d281ad0`, `71dd80d` | `unlock_all()` gives 3 copies only when `has_card_art(card)` is true AND `pack != 0`. The migration backs the save up to a timestamped `.bak` first, and logs loudly when it does not copy or migrate. No cell recorded. |
| Build gate: fails when a deck id does not resolve in `card_tables` | `71dd80d` | Gate exists. Not exercised in this record. |
| Build gate: fails when an `extra_cards` row does not resolve | `338bd20` | Gate added with the Neo-Spacian rows. |
| Fourth offline rival setup option `newdeck:random`, picking a band then a deck of the character's own game, plus `NewDeckRanking` | `30efff2` | No cell recorded. |
| Flip Monster filter in the card list and deck editor | `091e044` | Not run in this record. |
| Arabic names and descriptions for 3130-3148, private art overlay | `e136dbc` | Not run in this record. |

Six base rows have native bitmaps only and are in neither the `.pck`, `arabic_cards.zip` nor `card_art_b64.json`: Ring of Magnetism 1058, Sonic Bird 1122, Mysterious Puppeteer 165, Hysteric Fairy 1442, Mystic Probe 1138, Mystic Lamp 386. They resolve only from the owner's own extracted data directory, which the builder never saw. Riryoku Field 1531 resolves from the zip (`lon081.jpg`).

### 3.3 Online and relay

Every row is a change on `reference` unless it says otherwise. "Two clients" means the rig in REFERENCE.md section E: two headless Godot clients through the local relay, which proves packet flow and both machines' end state, not a phone.

| Change | Commits | Evidence and state |
|---|---|---|
| Joey room password gate, on Create Room, Join by IP, LAN and matchmaking | `49bd2f0`, `70b1c98`, `1809f8d`, `5af6d64` | MEASURED in the real UI: build agent on t80 `4c79bc1`, xvfb, local relay, host rc=0 with 39 checks 0 fails, guest rc=0 with 36 checks 0 fails. The hardening patch pins the password and the four refuse/cancel messages as literals and adds a typed-text check. Six mutations go red on both sides; three that were green before now go red. Mutations were not re-run on t80. |
| 30 s disconnect window before the forfeit win, client only, no rejoin | `c7311b6`, `728cdc2`, `12a9653`, `bc080a7` | MEASURED on t80-prep: clean-close drop passes in Kaiba, Joey and Yugi (grace from about 20 s, forfeit at about 49-50 s); silent drop (`run_silent.sh`, host frozen with SIGSTOP) forfeits correctly in all three. The two grace guards removed: red in all three. Not on a device, and no cell exercises the full 30 s countdown. |
| Ranked: their scoring (win +10, draw +5, loss -5), 7 tiers, matchmaking window, two boards (competitive and sandbox), rank card and top-100 leaderboard, every online duel scores except a duel between friends | `0caa05a`, `dd817b7`, `81a114c`, `0a89e1d`, `bf5e7b6`, `e3a7c81` | Relay side deployed from `main` `a614634`. Rollback target `ba0ac57`. The game-side UI (the التصنيف tab) is not verified in this record. |
| Cloud collection and cloud decks: merge the account's cards before the first upload, retry unsynced wins every 60 s, `replace:true`; named and active decks sync, merge on login, restore on a new install | `839bf93`, `aaf2d18` | Commit message records a run against a real relay. No cell, no UI run recorded here. |
| Online spell/effect activation flash at `NET_FLASH_SPEED` 1.5 (was 6.6x) | `e8c7778`, with `9a72b83` and `89c8c7f` reverting the offline half | `netflash_test` exists; the pacing tests expect the flash rate for `card_effect`. Two reverts in the same window, so read the pair, not one commit. |
| HOPT/OPT/OPD markers moved to op 24 (op 23 is the by-name flag; both branches were op 23 and the marker branch shadowed the flag branch) | `9e08844` | Cell `net_flag_hopt` (both ops in one duel, with a control). MEASURED per the commit. |
| Online timer HUD `z_index` 4097 to 4096 (4097 is out of Godot's range, so every setup errored and the panel stayed at z 0) | `a744200` | Code fix only. No cell. |
| Removed the fps/ms perf readout overlay from every duel screen | `bc7caa8`, test `2818846` | MEASURED: the label-scan cell is red on `a9c34ae` and green with the overlay removed (Yugi, Kaiba, Joey after 200 frames). |
| Duel list window: a press only picks on release, and only when the pointer did not move, so a touch drag no longer selects the card under the finger | `105327a` | The `tests/tap_intent` cell goes red under all 6 mutations (REFERENCE.md K1). |
| Face-up field cards draw the full 200x290 face instead of the 50x72 mini; backs and piles unchanged | `fb8d79c` | Visual change. No screenshot or cell recorded in this repo. |
| Own hand row and own deck count moved to the bottom edge (`HAND_INSET_OWN` 38 to 30 to 16) | `f9962f6`, `f6469a6`, `5e1d618`, `8d09596` | Visual. Four iterations in one day; no cell. |
| Joey: Flute of Summoning Dragon 966 (defer resolve, summon two Dragons, Flute to grave) | `e6a32d1` (WIP, second Dragon lost), `4909cd8` (both) | No cell recorded in this repo. |

### 3.4 The test tool itself: harness, rigs, drivers

What exists at `eb0eb525`: `tests/` holds 329 JSON fixtures (318 of them in `tests/duel_harness`), 65 GDScript files, 29 scenes, 11 shell runners and one Python tool. `duel_harness.gd` is 4289 lines. The drivers are `net_client.gd` (the two-client rig; `--rig=scene` is the real scene), `ui_driver.gd`, `ui_kitab.gd`, `scene_rig.gd` and `choice_run.gd`.

| Addition | Evidence and state |
|---|---|
| Unified expect: end-of-scenario LATE check, `UNASSERTED` in the trailer, `--strict`, `--control` (flip each passing expect and require the same evaluator to reject it), CONTROL HOLE detection, the `== TRAILER` line | REFERENCE.md section A, all executed. This is the single most valuable change in the test tool: before it, a scenario with no `expect` printed state and counted as run. |
| `expect_can` counted at every site | REFERENCE.md A2. Five "should not activate" scenarios had been checked inline and uncounted. |
| `expect_guards`: guards red by default, a fixture may declare `expect_guards: N` | In the harness series only (patch 0002 of `docs/patches/harness-series`). **Not on `reference`.** `duel_harness.gd` here has no `expect_guards` key. |
| `expect_cancel_offered`: the Cancel button is offered only where the printed text makes the effect optional | Present on `reference` (`duel_harness.gd`, `cancel_pile_gates.json`, `fd_name_lists.json`, `fd_optional_batch1.json`). |
| Two-client rig through the real relay, host and guest, Core packet driver and real scene | REFERENCE.md section E. Proves opcodes, the response-window decision on the machine that makes it, and both end states. Does not prove latency, art, or a phone. |
| `ui_driver` press and release as separate events | REFERENCE.md H1. Before the fix the driver mutated one event from pressed to released, so the engine only ever saw a release and every click path looked dead. |
| `ui_kitab` viewport-to-screen scaling on clicks | Section 4, T6. |
| `choice_run` honours `--game` | REFERENCE.md K1: it hardcoded yugi, so no Kaiba or Joey claim from `choice_run` was ever a Kaiba or Joey run. Fixed in the strict series, which is **not on `reference`**. |
| Engine identity printed by the harness and the rigs (image md5, then adapter script and `native_version` for Joey) | REFERENCE.md "Test tool errors found 2026-12-04" items 1 to 6 and the Joey identity correction. Joey is native on every path; only the view image is `yugi_image.bin`. A Joey check keys on engine identity, never on an image md5. |
| Harness series 0001-0008: scenario placement, control accounting, every act-kind branch runs its expects, `can_attack_target` expects, a declared step the engine cannot run, a field entry consumes its deck copy, hero cells reading a card from the field, two pending pick windows | `docs/patches/` on `origin/harness-series-patches`, `c82473c`. Dry run: **none of the eight applies to `reference` or to `build/b92` as it stands.** They need their own base `2dd159b3`, which is not on `origin` at all. |
| Strict series (11 test-only patches): strict by default, `choice_run --game`, `ui_driver` non-zero on unknown step, `waitfor` timeout and eval parse error, `net_client` fails loud, sweep guards | REFERENCE.md K2. Applied on b77 `97959c2` only. **Not in any build and not in the gate.** On that baseline, strict default flips 30 green cells red. |

### 3.5 Builds

| Build | Commit | Notes |
|---|---|---|
| 0.1.0-Abdo.86 | `b71f78f` | |
| 0.1.0-Abdo.87 | `f6469a6` | |
| 0.1.0-Abdo.88 | `a24a687` | |
| 0.1.0-Abdo.89 | `9c70df9` | |
| 0.1.0-Abdo.90 | `7d67814` | |
| 0.1.0-Abdo.91 | `dae72dc` | APK 105,130,969 B, md5 `8d28019e7d120626c38c36c289206c0b`; PCK 66,714,808 B, md5 `a43c6100c1c33afb735e22c7e564d2b9`; gofile folder https://gofile.io/d/gwEK8baX (the gofile response size and md5 equal the local file); certificate `5e1946af...ee60`, same as .90. |
| 0.1.0-Abdo.92 | `ec26cd2` | Head of `reference`. |

The version needs three places per build and `versionCode` must strictly increase. Release files go to a public host the owner chose (gofile), one file per link, verified anonymously, re-uploaded when the host returns empty content.

## 4. The test tool's own bugs

The owner asked for these by name. A test tool that lies is worse than no test tool: it turns a missing check into a green, and a green is what gets reported. Each entry says what it looked like, what was true, what it cost, and where it stands.

### T1. Cells that asserted nothing (the empty-expect class)

- Looked true: a scenario file that exits 0 and prints state had been tested.
- Was true: a scenario with no `expect`, or whose handler returned before calling `_check_expect`, printed state and counted as run, never as failed. Counted by mutation: 159 of 1854 scenarios hollow, 47 files fully hollow; in the spell/target slice 187 of 263 scenarios asserted nothing; 68 sweep cells asserted nothing; `redeyes.json` 6 of 16 and `core_regression.json` 5 of 31.
- Cost: weeks of "green" on cards nobody had tested.
- Fix: end-of-scenario LATE check, the `UNASSERTED` list in the trailer, `--strict` makes them fail, and `asserted=0` is not evidence. In `duel_harness.gd` on `reference`.
- State: MEASURED (REFERENCE.md A1, K1). The strict series that makes it the default is **not** on `reference`.

### T2. A scan that read only `expect` blocks, so it missed `expect_can` and `expect_guards`

- Looked true: a census of hollow cells, built by scanning fixtures for `expect` blocks, was complete.
- Was true: the scan counted one key. A cell that asserts only `expect_can` (the "this must not be activatable" cells) or only `expect_guards` (the guard-accounting cells) has no `expect` block, so the scan scored it as asserting nothing at all, and the census both over-counted hollow cells and hid the cells whose only real check is a negative. `expect_can` had separately gone uncounted for a while: five "should not activate" scenarios were checked inline and never added to the failure count (REFERENCE.md A2).
- Cost: the number that was supposed to size the problem was wrong in both directions.
- Fix: count `expect_can` at every site (`_check_bool`), and treat `expect_guards` as an assertion. `expect_guards` exists only in harness patch 0002, which is **not on `reference`**.
- State: `expect_can` MEASURED in the tree; `expect_guards` UNMEASURED here (patch only).

### T3. Patches that did not apply across trees, hand-merged into divergent copies

- Looked true: a patch that applies on the sender's tree can be applied on the receiver's.
- Was true: there are at least three lineages (REFERENCE.md F12), and the rig generation is newer than the ship tree, so cells and rig patches written on one conflict or script-error on another even when the production code is fine. Concrete cases: the p16 and effon patches carried `index` lines against blobs `cba1429` and `58a911f` that exist nowhere in the repo; `git apply --check` failed at the hunk context; they came from an unpublished local tree. And when a patch was hand-fitted, the copies diverged: 0022's three hunks were "placed by hand" and a third Joey answer site at about line 1350 was routed as well; 0024 was a "partial merge, strict-series hunks skipped" and added `guard_failures += 1` twice in a row at three sites, duplicates removed by hand.
- Cost: two trees silently running different harness code, and results that cannot be compared.
- Fix that stands: `git cat-file -t <base blob>` and `git apply --check` on the stated base before relying on a patch; grep the target file for an identifier the patch adds; one agent touches `duel_harness.gd` at a time.
- State: rule adopted. The divergent copies were merged by hand, not reconciled by a tool, so nothing proves the two copies are now the same.

### T4. A thin git bundle whose base existed on one sandbox only

- Looked true: `yogiu7_stack.bundle` (base `5cafb364`, the ten rig files at `build/b92` `338bd201`, tip `e002d1b4`) carried the whole stack, so fetching it gave a usable base.
- Was true: `git bundle verify` said "the bundle records a complete history", but the receiving repo had no commit in common with it (`git merge-base` returned nothing), because the base commit existed only on the sender's sandbox. The stack's own base was also internally broken: `port_e` at that base called `CustomDuelOps.dragon_lords_replace`, which `custom_duel_ops.gd` at that base does not define (it arrived later in `b23d524`).
- Cost: an afternoon of "the patch does not apply" that had nothing to do with the patch.
- Fix that stands: a bundle is only as good as its base. State the base hash, and check that the base is reachable from `origin` before cutting anything against it. `docs/patches/README.md` now records the base and the dry-run result for every patch it stores.
- State: recorded in `c82473c` on `origin/harness-series-patches`.

### T5. A whole-file "shared harness" that was an older fork

- Looked true: adopting one `duel_harness.gd` from another agent's tree, file for file, would give both trees the same harness and end the merge conflicts.
- Was true: the file offered was an older fork. It was missing `expect_cancel_offered` (the check that the Cancel button is offered only where the printed text makes the effect optional) and the Spell-to-GY placement. Adopting it would not have merged anything: it would have silently removed two checks, so cells using them would have gone green by not being checked at all. The comparison against the fork (`stack_h.gd` against "merged" and "ours") showed 202 lines present in neither of the other two copies.
- Cost: caught before adoption. Had it landed, every cell that relied on the Cancel check or on Spell placement would have become a vacuous green in one commit.
- Fix: never adopt a harness file whole. Take hunks, check the file for the identifiers the other tree added (`expect_cancel_offered`, `expect_guards`, the Spell-to-GY placement), then run one cell that depends on each.
- State: avoided. No commit. Recorded here because it is the class of error that produces a false green with no trace.

### T6. The 0.65x viewport-versus-screen click offset

- Looked true: a click computed from a card slot's position landed on the card, so a dialog or list window that did not respond was not responding to a real click.
- Was true: `_slot_pos` is in viewport space, while mouse events and the `_hit_cards` rects are in screen space. Under xvfb the two differ by about 0.65x, so the click landed at 0.65 of the intended point, missed the window, and the run recorded "the click did nothing".
- Cost: every negative click result from `ui_kitab` before the fix is void. Some of them had already been written down as product defects.
- Fix: scale by screenshot size over viewport size before dispatch. In `ui_kitab.gd`.
- State: fixed in the harness lane. MEASURED by re-running the affected cells with real clicks (the Attack-position and list-window gestures, with before and after screenshots).

### T7. Act-kind branches that return before `_check_expect`

- Looked true: an `expect` block on any cell was checked.
- Was true: 27 of 57 act-kind branches returned before reaching the check. The `ai_battle` and `joey_battle` branches produced a false "0 failed" with a monster visibly in the graveyard.
- Fix: two-line fix for `ai_battle` and `joey_battle`; a patch covering all 27 is assigned and ships as its own test-only patch.
- State: `reference` still has the joey half. `duel_harness.gd` around line 1375 returns without `_check_expect`; `ai_battle` has the check at its exits (around 1528-1556). A cell using one of the 27 is debt, not a green.

### T8. `st_native` steps default `auto_answer` to 0

- Was true: `duel_harness.gd:2015` reads `stp.get("auto_answer", act.get("auto_answer", 0))`, and 0 auto-answers every native dialog, so a prompt cell went green without any prompt opening.
- Fix: a prompt cell sets `auto_answer` to -1 at act level, and carries a Yes scenario and a No scenario.
- State: rule adopted; the default is unchanged.

### T9. `--headless` can never open a prompt

- Was true: `custom_duel_ops.gd` and `duel_harness.gd` check `DisplayServer.get_name() == "headless"` (e.g. `duel_harness.gd:3141, 3213, 3262`) and take the automatic option; the picker takes the first card.
- Consequence: a headless cell proves the fallback, not that the player chooses. Several "the card is broken" reports were this.
- Fix: prompt cells run under `xvfb-run -a`, one file at a time.

### T10. A stale zip listing used as art truth

- Was true: a cached zip listing produced two false "missing art" findings. The zip's own namelist, read at the time, is the only authority.
- Consequence: two of eight closed-back rows were false positives (REFERENCE.md L-A4).

### T11. Timeouts and exit codes read as verdicts

- Was true: a cell killed by a helper cap is unmeasured, not failed and not a hang. And a run can exit 134 (glibc heap corruption) after printing a clean summary, so `== N scenarios, M failed` is the verdict and the exit code is not. Reading the exit code alone turns green runs red.
- Fix: read the trailer; re-run with headroom before classifying; note the abort separately.

### T12. `--hand_ids` moves the card; `--deck_extra` only adds to the deck

- Was true: `--hand_ids` moves a card into the hand, so a deck-dependent cell sees an empty deck and fails for the wrong reason. Pyramid Turtle 2870 looked broken because of it.
- Fix: use `--deck_extra` when the card must be in the deck, `--hand_ids` when it must be in the hand.

### T13. A batch `git am` stops silently

- Was true: one `git am` of 20 patches stopped after 0009 with no error.
- Fix: apply one by one and check `git rev-list --count` against the base before reporting a run.

### T14. `git apply` from inside `game/` skips silently and exits 0

- Was true: from inside `game/` git prints "Skipped" and exits 0, leaving the tree unchanged, so a patch reported as applied had not been.
- Fix: run `git apply --check --directory=<prefix>` from the repo root on a clean worktree of the stated base, then grep the target file for an identifier the patch adds.

### T15. `choice_run` hardcodes yugi and ignores `--game`

- Was true: `choice_run.gd:35` hardcodes yugi, so no Kaiba or Joey claim from `choice_run` was ever a Kaiba or Joey run.
- Fix: in the strict series, not on `reference`.

### T16. Thirty-eight cells that declared a dialog and never opened one

- Looked true: 38 cells declared `auto_dlg` and were green.
- Was true: every run showed 0 AUTO_DLG lines and "AUTO_TIMEOUT after 200 frames". They were green and empty. Separately, 21 cells in ten files used the key `dlg_ans` where the harness reads `jdlg`, so those cells ran the default answer and never tested what they claimed.
- Fix: 0020 moved the fixtures to `jdlg`; 0021 makes such a cell fail with NO DIALOG; 0022 counts every answer route at one `_answer()` point and prints "NO AUTO DIALOG". The 38 cells turn red, which is correct, and the count goes in the debt number, not as a ship blocker.

### T17. `p16_steps` without `card` and `loc` asserts nothing

- Was true: a `p16_steps` act without `card` and `loc` runs `late=4` and asserts nothing: counters read 0 and even the control cannot fail. Adding the two keys took the same shape from `late=4` to `late=0`, 4 of 4 and 8 of 8 green.
- Fix: give every `p16_steps` act its `card` and `loc`, and treat `late>0` in the trailer as "this cell proved nothing".

### T18. Typo keys in `expect` are ignored

- Was true: `_norm_expect` drops unknown items and typo flags default to false, so the check never runs and the cell is green. A scenario error (SCRIPT ERROR, or an act with a missing `card`) also still printed "0 failed".
- Fix: the `run_checked.sh` wrapper, failing on a missing card, and the typo-key detection in the sweep patches (strict series, not on `reference`).

### T19. Zero scenarios executed still exits green

- Was true: a slice file that ran nothing exited 0. Also: an unknown `ui_driver` step, a `waitfor` timeout and an eval parse error all exit 0; `net_client` always exits 0; a driver with 0 clicks is green.
- Fix: NOTHING RAN / NOTHING ASSERTED guards, `net_client` fails loud, `ui_driver` non-zero on those three (strict series, not on `reference`).

### T20. The answers hook was installed after field setup

- Was true: the harness installed the `answers` hook after field setup, so a prompt that fired during setup had no hook, headless returned "not asked", and `_evolve_optional` auto-evolves on "not asked". The cell silently took the automatic answer and then tested the aftermath. Level Up AD3 to AD5 and a 2510/2636/2640/2641 family of nine cells were this.
- Fix: install `net_test_hook` before `start_normal` (commit 0040 on the 2384291 line; a standalone patch against `b74/final` is still owed). A cell that fields a card with a setup-time optional trigger needs re-reading before its green counts.

### T21. A harness over-step made God Set look like it went to the GY

- Was true: with the over-step removed, God Set works on both clients, the 0x200 mark holds and the Bottomless window opens. The "GY" reading was the harness stepping past the Set.

### T22. Hover is a record, not a pixel test

- Was true: the harness records the hover object it was handed, so cursor 0 says nothing about what the real UI would do with the pointer. A hover cell is not evidence about the real UI.

### T23. Host and guest frame counters are not the same clock

- Was true: the two clients' counters differ by 50-80 frames, so the same `f=` is not the same moment. A "desync" found by comparing same-`f` snapshots is not a desync.
- Fix: compare end states and state changes across the two logs.

## 5. Every defect discovered

Passcodes are the card's real 8-digit password from `extra_cards.json` (Appendix A), or the base game's password for a native card. "Engine fn" is the decompiled function the port names; the port keeps the original addresses so a fix can be checked against the binary.

### 5.1 The AI chain and the engine port

| # | Card or area (passcode) | What was wrong | File | Evidence | State |
|---|---|---|---|---|---|
| D1 | Chain scan, all cards | The port's chain scan never looks at face-up monsters. `f552090` loops the set Spell/Trap zones 5-10 and the hand, and has no monster-zone loop, so a face-up monster that can respond is never a candidate for the AI. | `duel_port_h.gd` ~862 | CODE-READ (function body at that line) plus the owner's list | **Open.** No fix commit in this repo. |
| D2 | Spell speed, every custom card | Spell speed was read from the original card table. A custom card has no row there, so `f551a40` returned 1 for every custom card, and a card at speed 1 can never chain to a link. Counter traps, which need speed 3, could never chain. | `duel_port_h.gd` (`f551a40`), `duel_decl.gd:1654` | Commit bodies `684f3c6` and `c67aa70`; `f5691b0` also hardcodes `other=0`, which is why counter traps failed even on the native path | **Fixed for the AI paths** in `c67aa70` (fallback through `f57fb00(effect)`). Cell C is red, so the fix is not proven end to end. |
| D3 | Chain code as a whole | A function the chain code calls was missing from the generated declaration file, so the calling file fails to compile as a whole and every function in it disappears at runtime. The cells then pass without running. | `duel_decl.gd` (generated by `re/scripts/gen_decl.py`, 3413 lines) | `duel_decl.gd` now declares `f53bd50` (436), `f551a40` (1654), `f551dc0` (1666), `f552090` (1672), `f57fb00` (3355); `duel_base.gd:443` documents `_unported()` as the stub body | **In tree, UNMEASURED.** No fixture names the declaration, so nothing proves the file compiles for the right reason. |
| D4 | A Legendary Ocean (00295517) and every "is Umi up" check | The native Umi check compared against id 333 only (`NATIVE_UMI := 333`). A Legendary Ocean, id 2697, is Umi by its printed text but is not 333, so it was not seen as Umi: WATER monsters kept their Levels and cards that require Umi did not work. | `custom_duel_ops.gd:80` (`NATIVE_UMI`), `:717-726`, `:5155`; `custom_effects_monsters_2.gd:511` (Levia-Dragon Daedalus 3122) | CODE-READ: the tree now tests `2697` beside `NATIVE_UMI` at each of those sites | **In tree, UNMEASURED** for the 2697 half. The Maiden of the Aqua 2816 fix (`266420b`) covers the "no Umi while a Field Spell is up" direction and was measured on Core, unexecuted on Joey. |
| D5 | Field Spell zone 10, all Field Spells | A zone-to-location mapping returned only 8 or 0 for the Field Spell zone, so any scan or query built on it never saw a card sitting in zone 10. Field Spells are in zone 10. | `custom_duel_ops.gd:15` (`LOC_FIELD_SPELL := 10`) and the callers that mapped zones | `2626ac9` ("effect usable from zone 10 (was only zones 5-9, so the face-up card did nothing in a real duel)"); REFERENCE.md F17 lists `753d6d59` / `223a842` for 2680 and 2760; F29 records 2760's `can_attack` loop reading zones 5-9 only | **Fixed on `origin/harness/spell-targets`, NOT on `reference`.** |
| D6 | Wedju Temple (63017368), cell C2 | The Millennium monster went to the GY instead of staying where the printed text puts it. | `custom_effects_spells.gd` (2680 handler), cell `2680` C2 | Owner's list; the 2680 cells exist and REFERENCE.md F31 records the related flip-up gate as owed | **Open / reported.** No fix commit in this repo. |
| D7 | AI defender, every set Trap | The AI defender never activated a set Trap at attack declaration. The CPU attack-response loop (`f569c30` state 200) reached `f5691b0` and `f551a40` with the right context and the custom `can_activate` returned true, then `f57f090`, the CPU per-card heuristic, ended in `return 0` for any id outside its original-card table, so custom cards were invisible to it. | `duel_port_o.gd` | `c09e55e`; red-first: cell A 3 failures before, 0 after, control with a non-legal set card stays face-down | **Fixed, MEASURED GREEN** (cell A). |
| D8 | AI chain link building | `f53bd50` state 200 was a stub that asked the chain heuristic about the opponent's chain entry (the card being responded to), so the AI never chose one of its own set cards and no link was ever built. | `duel_port_f.gd` | `684f3c6`; cell B 3 failed before, 14/14 after | **Fixed, MEASURED GREEN** (cell B). |
| D9 | Original counter traps (1030 Seven Tools, 3819470) | They never chained. `f5691b0` hardcodes `other=0`, which maps the event to the wrong chain category. | `duel_port_f.gd` (`f57fb00`) | `c67aa70`; cell C committed **RED** with a note: the chain forms but stalls at one link and never resolves | **Partially fixed, MEASURED RED.** |
| D10 | Native fusion, whole mechanic | Native fusion never matches: `f563e50` compares the remake card id against table keys that are card codes, so the option is never offered. Fusion Gate, and by the same call sites probably Polymerization, offline too. | `duel_port_*` (`f563e50`) | REFERENCE.md F33 | **Open**, reported to the owner. |
| D11 | Contact fusion, Neo-Spacians (3240-3246) | No generic contact-fusion path exists. Materials come from the field only, there is no End Phase return to the Deck, and the material rows were missing. Rows added in `338bd20`; the path does not exist. | `duel_port_e.gd:236`, `:244`, `duel_port_k.gd:543` (CODE-READ) | REFERENCE.md L-A3, L-D item 7 | **Rows added, mechanic open.** The seven cards are present and unsummonable. |
| D12 | Yubel (78371393) | No effect code at all. Five clauses written and measured red then green in the card-fix lane; the code is in patches 0006-0009 on top of `main` `2384291`, not in this repo. | `custom_effects_monsters_2.gd`, `custom_duel_ops.gd` | REFERENCE.md L-A2 | **Fixed in the lane, REPORTED.** Not on `reference`; no commit hash exists on any pushed branch. |

### 5.2 Card behaviour found and fixed earlier

| # | Card (passcode) | What was wrong | File | State |
|---|---|---|---|---|
| D13 | Array of Revealing Light (69296555) | It is a Field Spell, so it sits in zone 10, and the `can_attack` loop read zones 5-9 only, so it never blocked anything. | `custom_effects_spells.gd` | Fixed, patch 0027, 3/3 with the old range failing (lane). |
| D14 | Banner of Courage (10012614) | +200 ATK applied for the whole turn; the Arabic says Battle Phase only. Gated on `PHASE_BP` in Core and Joey. | `custom_duel_ops.gd` | Fixed, 4/4 with controls (lane). |
| D15 | Super Rejuvenation (27770341) | `tribute_zone` did not count Dragons sacrificed from hand or field, so the counter stayed 1 and the End Phase drew nothing. | `custom_duel_ops.gd` | Fixed, 4/4 with a non-Dragon control (lane). Engine tribute-summon Tributes are still not counted. |
| D16 | Kaiser Colosseum (35059553) | Did not block a real Normal Summon or Set: `colosseum_blocks` was called only from `special_locked`, `special_summon_from_pile` and `spawn_token`. | `custom_duel_ops.gd` | Fixed, Core and Joey, with controls (lane). |
| D17 | Buster Rancher (84740193), Skyscraper (63035430), Skyscraper 2 (47596607) | The +2500 and the Skyscraper boosts applied permanently instead of during damage calculation; 2646 also carried a spurious permanent +1000 with no basis in its text. | `custom_duel_ops.gd` (`on_damage_calc`) | Fixed; 2879 proven on two clients in a real battle, DEF case and Joey not run. |
| D18 | Combination Attack (08964854) | The Union returned to the monster zone but the equip bonus and the equip link stayed (2200 should drop to 1800), and there was no has-attacked check. | `custom_duel_ops.gd` (`special_summon_from_st`) | Root cause fixed in the lane; the fix is held because the same function serves Union unequip, trap-as-monster and every Spell/Trap that summons from the S/T zone. |
| D19 | Exodia (2574) | The Summon waited forever after the 5 Tributes were paid: an `after_queue` callback never ran during the card action. | `duel/core` summon path | Fixed on `reference`: `9a71c0f` (Core hand tap), `aeafcbe` (Joey). |
| D20 | Return of the Dragon Lords (6853254) | The banish-instead clause did not cover native effect destruction or battle destruction. | `duel_port_*`, `custom_duel_ops.gd` | Fixed on `reference`: `b23d524`. |
| D21 | Red-Eyes Fusion (6172122) | Could not target the base game's B. Skull Dragon 216; the recipe was missing. | `custom_effects_spells.gd` | Fixed on `reference`: `0401d47`. |
| D22 | Double Snare (03682106) | Targeted Skill Drain / Dragon's Bead instead of the cards that actually negate Trap effects (Jinzo, Royal Decree), and did not let the player choose. | `custom_effects_traps.gd` | Fixed on `reference`: `ba822e5`, `bb1ecfb`. |
| D23 | Morale Boost (93671934) | Only the controller's own equip worked; it must work for either player's equip, one effect per face-up copy. The leave-field clause also had to run ahead of the per-card equip branches. | `custom_effects_spells.gd` | `23d8178` (either player) and `0ee9568` (clause order, code only). |
| D24 | Millennium Revelation (41044418) | Effect 2 did not work: Ra could not be targeted by Monster Reborn, and the Ra Special Summoned that way did not go to the GY in the End Phase (`reborn_ra_turn` was written but never read). | `custom_effects_spells.gd` | Fixed on `reference`: `1bf5f17`, cell `3851bb4`. |
| D25 | Stern Mystic (1048), Tornado Bird (1521) | Both are native cards whose flip dispatch the engine never reached. Ported. | `duel_port_*` | Fixed on `reference`: `4b8ef57`. Still red: `p20_1048` (`p0.up.0` expected false, got true). |
| D26 | Maiden of the Aqua (17214465) | Treated itself as Umi even while a face-up Field Spell was up. | `custom_duel_ops.gd` | Fixed on `reference`: `266420b`. Core aura measured, Joey aura unexecuted. |
| D27 | Maiden of the Millennium Moon (2601) | Neither monster can be destroyed by a battle involving it; the opponent's side was unprotected. | `custom_effects_monsters_2.gd` | Fixed on `reference`: `bbd7d67`. |
| D28 | Millennium Seeker (2612) | A stray `, CustomDuelOps.lang_text(...)` made the whole file unparseable, so nothing in it ran. | `custom_effects_monsters_*.gd` | Fixed on `reference`: `2dd0ee2`. |
| D29 | Uria (2677) | The player must choose the 3 face-up Traps sent to the GY; the code took the first three. | `custom_effects_monsters_2.gd` | Fixed on `reference`: `d65f332`. |
| D30 | Book of Life (2793) | Activatable with no monster in the opponent's GY. | `custom_effects_spells.gd` | Fixed on `reference`: `26172d7`. |
| D31 | Winged Kuriboh LV6 (48486809) | When the cost card sat in the GY the handler did not wait for the pick, fell through the other cost choosers and returned -1: the player paid and no monster was summoned. | `custom_effects_monsters_*.gd` | Fixed in the lane (`a0a48c06` reported); four `wk6_ss` cells pass under xvfb with a live control. |
| D32 | Position locks, all cards that lock position | The human "Change position" menu asked native `f544100`, which never looked at any custom lock, so a card effect was blocked while the player could flip the monster by hand. | `duel_port_g.gd:91`, `duel_port_m.gd` | Fixed in the lane (`631ab7f4`, tip `012166e`), 6 of 6 cells with a failing control. |
| D33 | Ojama Trio tokens, online | The tokens lost the `ojama_token` flag on the token owner's machine (host saw none, guest true), so the 300 LP penalty could be skipped there. The flag packet arrived while the zone was still empty and the stale-zone sweep cleared it. | `custom_duel_ops.gd` (op 13 receive, `pending_token_zones`) | Fixed; two clients after the fix both flag the tokens and destroying one Token takes 300 LP from its owner on both machines. |

### 5.3 Interface and presentation

| # | Area | What was wrong | File | State |
|---|---|---|---|---|
| D34 | Online timer HUD | `z_index` 4097 is outside Godot's -4096..4096 range, so the assignment errored on every setup and the panel stayed at z 0. It worked only by child order. | `normal_duel.gd` | Fixed on `reference`: `a744200`. |
| D35 | Duel screens | An fps/ms perf readout overlay had shipped in the duel scene. | `normal_duel.gd`, `replay_viewer.gd` | Fixed on `reference`: `bc7caa8`, with a test that fails on the overlay. |
| D36 | Duel list window | A press picked a card, so a touch drag selected the card under the finger. | duel list window | Fixed on `reference`: `105327a`, `tap_intent` cell. |
| D37 | Character voice | The action ran ahead of the voice line: `VOICE_WAIT_CAP` was 15 ticks (0.5 s), and every longer line was overrun (26 Yugi, 20 of 21 Kaiba, 24 of 26 Joey lines are over 0.5 s, longest 2.00 s). | `duel_presentation.gd` | Fixed: cap 15 to 150. `tests/voice_wait_test.tscn` failed 6 of 20 checks before and passes after. |
| D38 | Joey Set from hand | Made a face-up defense monster on the AI, online and replay paths (the real-UI Set was already face-down). | `duel_port_*` | Fixed, patch 0027 (lane). |
| D39 | 2680 face-down flip-up | A face-down set copy cannot be flipped up with no monster in hand, although the printed text puts no condition on activating the card itself. | `custom_effects_spells.gd` | **Open**, fix ordered, not confirmed in the tree. |
| D40 | 2658 | The activation gate is stricter than its own resolve: the resolve handles no-Slifer by drawing both players to 6, but `can_activate` refuses unless Slifer is in the GY. | `custom_effects_traps.gd:520-526` | **Open**, fix ordered, not confirmed in the tree. |

## 6. Every defect fixed

The status column is the point of this document. A row says what was fixed, what proves it, and whether that proof exists.

- **MEASURED GREEN**: a fixture ran after the fix and passed. Where the fixture has a control, the control went red.
- **MEASURED RED**: a fixture ran and failed. Either the cell is red on purpose, or the fix is not proven.
- **UNMEASURED**: code only. No run is recorded in this repo.

| Defect | Fix | Fixture that proves it | On `reference`? | Status |
|---|---|---|---|---|
| D7 AI defender never activated a set Trap | `c09e55e` (`duel_port_o.gd`) | `tests/duel_harness/p23_ai_traps.json` cell A | Yes | **MEASURED GREEN**: 3 failures before, 0 after; control with a non-legal set card stays face-down. |
| D8 No AI chain link was ever built | `684f3c6` (`duel_port_f.gd`) | `p23_ai_traps.json` cell B | Yes | **MEASURED GREEN**: 3 failed before, 14/14 after. |
| D9 Original counter traps never chained | `c67aa70` (`f57fb00` effect fallback) | `p23_ai_traps.json` cell C (1030 Seven Tools) | Yes | **MEASURED RED**: the chain forms, stalls at one link, never resolves. Committed red on purpose. |
| D19 Exodia 2574 stalled after the Tributes | `9a71c0f`, `aeafcbe` | the 2574 kit cell, recorded in `VERIFICATION_NOTES.md` | Yes | **MEASURED GREEN**: red on the .80 source, green on t81, in Joey, Yugi and Kaiba. |
| D20 Return of the Dragon Lords 3137 | `b23d524` | 3137 cells (effect destruction, Dark Hole, Dragon on field) | Yes | **MEASURED GREEN** in Joey and Yugi. Battle destruction and Kaiba **UNMEASURED**. |
| D21 Red-Eyes Fusion 3176 could not target 216 | `0401d47` | `tests/cells/f3176c_joey.json` | Yes | **MEASURED GREEN** in Joey only. |
| D22 Double Snare 2704 | `ba822e5`, `bb1ecfb` | 2704 v2 cells (effect-choice 0020) | Yes | **MEASURED GREEN** in the lane. Note: the same cell is **MEASURED RED** on `build/b77` `97959c2` (REFERENCE.md K2), so the fix and that tree disagree. |
| D23 Morale Boost 93671934, either player's equip | `23d8178` | Morale Boost cells | Yes | **MEASURED GREEN** for the either-player half. |
| D23b Morale Boost, leave-field clause order | `0ee9568` | none | Yes | **UNMEASURED**. The commit says "code only, from e257ecf". |
| D24 Millennium Revelation 41044418 effect 2 | `1bf5f17` | `mr2610_reborn_chain.json` (and `3851bb4`) | Yes | **MEASURED GREEN** (headless; it agreed with its earlier result in the xvfb re-run, REFERENCE.md F12). |
| D25 Stern Mystic 1048, Tornado Bird 1521 | `4b8ef57` | `p20_1048.json` | Yes | **MEASURED RED**: on a clean `97959c2`, `p20_1048` still fails (`p0.up.0` expected false, got true). The port did not close it. |
| D26 Maiden of the Aqua 2816 | `266420b` | none in this repo | Yes | **UNMEASURED** here. The commit says the Core aura was measured and the Joey aura was unexecuted. |
| D27 Maiden of the Millennium Moon 2601 | `bbd7d67` | none in this repo | Yes | **UNMEASURED**. |
| D28 Millennium Seeker 2612 unparseable file | `2dd0ee2` | none | Yes | **UNMEASURED**. The file parses now; no cell was written for it. |
| D29 Uria 2677 took the first three Traps | `d65f332` | none in this repo | Yes | **UNMEASURED**. |
| D30 Book of Life 2793 with no monster in the opponent's GY | `26172d7` | book-of cells | Yes | **MEASURED GREEN** headless Core (REFERENCE.md F31). Real-scene UI **UNMEASURED**. |
| D33 Ojama Trio tokens lost the flag online | `pending_token_zones` in the op 13 receive path, merged with `16d00ba` | two-client rig | Yes | **MEASURED GREEN**: both clients flag the tokens; destroying one takes 300 LP from its owner on both (7700 each side). |
| D34 Online timer HUD z 4097 | `a744200` | none | Yes | **UNMEASURED**. |
| D35 fps/ms overlay in the duel scene | `bc7caa8` | `2818846` label scan (Yugi, Kaiba, Joey, after 200 frames) | Yes | **MEASURED GREEN**: red on `a9c34ae`, green with the overlay removed. |
| D36 A touch drag picked the card under the finger | `105327a` | `tests/tap_intent` | Yes | **MEASURED GREEN**: all 6 mutations go red. |
| D37 Voice line overrun by the next action | `VOICE_WAIT_CAP` 15 to 150 in `duel_presentation.gd` | `tests/voice_wait_test.tscn` | Yes (commit not identified here) | **MEASURED GREEN**: 6 of 20 checks failed on the old cap and all pass after. Device audio and the real feel are **UNMEASURED**. |
| D3 A chain declaration missing from `duel_decl.gd` | declaration present now | none | Yes | **UNMEASURED**. Nothing proves the file compiles for the right reason rather than by luck. |
| D4 A Legendary Ocean 2697 not treated as Umi | explicit 2697 checks beside `NATIVE_UMI` | none | Yes | **UNMEASURED** for the 2697 half. |
| D13 Array of Revealing Light 2760 | patch 0027 | 3/3 with the old zone range failing | **No** (lane) | **MEASURED GREEN** in the lane. |
| D14 Banner of Courage 2807 | patch 0024 | 4/4 with controls, later confirmed in a real `ai_battle` | **No** (lane) | **MEASURED GREEN** in the lane. |
| D15 Super Rejuvenation 2717 | patch 0028 | 4/4 with a non-Dragon control and a before-activation control | **No** (lane) | **MEASURED GREEN** in the lane. Engine tribute-summon Tributes still not counted. |
| D16 Kaiser Colosseum 2930 | patch 0025 | Core and Joey with controls | **No** (lane) | **MEASURED GREEN** in the lane. |
| D17 Buster Rancher 2879, Skyscraper 2645/2646 | lane patches | 2879 proven on two clients in a real battle | **No** (lane) | **MEASURED GREEN** for 2879 in a real battle. DEF case and Joey **UNMEASURED**. |
| D31 Winged Kuriboh LV6 2683 | lane, reported `a0a48c06` | four `wk6_ss` cells under xvfb with a live control | **No** (lane) | **MEASURED GREEN** as reported. |
| D32 Position locks | lane, reported `631ab7f4` / `012166e` | 6 of 6 cells with a failing control | **No** (lane) | **MEASURED GREEN** as reported. |
| D38 Joey Set from hand | patch 0027 | no tribute, flip or CPU regression after the patch | **No** (lane) | **MEASURED GREEN** as reported. |

Two rows above are worth reading twice. **D22** and **D25** are the reason this document has a status column: both were "fixed", and one is red on the baseline tree and the other is still red where it matters.

## 7. What is not fixed, not proven, or not measured

### 7.1 Open product defects

| Defect | What is missing |
|---|---|
| D1 Chain scan never reads face-up monsters (`f552090`) | A monster-zone loop in the scan, then a cell with a face-up monster that must respond. |
| D9 Counter traps stall at one link (cell C) | The chain-flow fix. `c67aa70` handles the effect fallback; the link never resolves. |
| D10 Native fusion never matches (`f563e50`) | A whole mechanic. The comparison uses the wrong id space. |
| D11 Contact fusion for the Neo-Spacians | A generic path plus the End Phase return. The rows exist; the mechanic does not. |
| D39 2680 face-down flip-up gate | Return true for a face-down copy in the Field Zone; keep the gate only when it is already face-up. |
| D40 2658 gate stricter than its own resolve | Keep the resolve, fix the gate. |
| D6 2680 C2, Millennium monster to the GY | Root cause not established in this repo. |
| Ritual summons stall | A material leaves the field inside the chain state machine before the ritual state machine selects it, so the level check sees half the materials. Cells exist (`ss_ritual_menu.json`, `ss_ritual_menu_joey.json`); no fix. |
| Yubel 3231 (Terror Incarnate) | Battle half done; End Phase wipe and the "leaves the field" evolution to 3234 in progress. |
| 2809 2nd-Standby destroy | Not observable: the engine command queue stays busy after a harness S/T activation, so the destroy never shows in field or GY. Blocked, which is neither a pass nor a defect. |

### 7.2 Fixed in code, never measured

These are the rows most likely to be reported as done by mistake: `0ee9568` (Morale Boost clause order), `a744200` (timer HUD z), `2dd0ee2` (2612 parse), `d65f332` (Uria pick), `bbd7d67` (2601), `266420b` (Joey aura half), the 2697 Umi half, the `duel_decl.gd` declaration, `fb8d79c` (field art), the four hand-inset commits, `30efff2` (rival decks), `091e044` (Flip Monster filter), `d281ad0`/`71dd80d` (card grant and its gate), `4909cd8` (Flute of Summoning Dragon).

### 7.3 What the owner should hear plainly

1. The AI chain works for the paths in cells A and B, and does not work for counter traps (cell C is red on purpose).
2. Eighteen of the 20 card batches have no record of ever being seen in a real UI. The two that do are the Ojama batch (`16d00ba`) and the HERO/Neos merge (`5eebc57`), and the second is a real-scene proof in Yugi mode only. The five most recent batches have a script proof of art and collection, which is not a UI run.
3. The strict harness that would make hollow cells fail is not on `reference` and not in any build. Until it is, a green cell from `reference` is worth what its trailer says, not what its exit code says.
4. Every negative click result from `ui_kitab` before the 0.65x fix is void, including any that were written down as product defects.

## 8. Standing rules for test work

Copied from REFERENCE.md section L-C, plus the two this record adds. They are rules because each one was learned the expensive way.

1. Every green needs a mutation that turns it red. Record the mutation and the red line next to the green. A fix to a checker needs its own failing cell.
2. A cell states its mode (yugi, kaiba or joey), proved from the engine identity line, not from the argument, and whether it ran online or offline.
3. A prompt cell sets `auto_answer` to -1 and has a Yes scenario and a No scenario.
4. Headless runs never prove a prompt. Prompt cells run on a display (xvfb).
5. Unmeasured is not green. A timeout, a SCRIPT ERROR, zero scenarios executed, or `asserted=0` in the trailer means no result.
6. A cell using an act kind that returns before `_check_expect` is debt until the kind is fixed.
7. Read the last TRAILER line every time: executed, asserted, unasserted, late, controls, holes, failed.
8. Tag every record MEASURED, CODE-READ or REPORTED, and give a commit hash only for work that is pushed.
9. A patch is not applied until `git apply --check` passed on the stated base and the target file contains an identifier the patch adds. A patch that applies cleanly can still land nothing.
10. Never adopt a whole tool file from another tree. Take hunks, then run one cell that depends on each identifier the other tree added.

## Appendix A. Every extra card, its passcode, and the commit that added it

Generated from `extra_cards.json` at `eb0eb525` (729 rows) and from the commit that first introduced each `internal_id` across all branches. `index` is the remake's internal index (1115-1843); `internal id` is the id the game uses. The passcode is the card's real 8-digit password; `ffffffff` on the Ojama Token is the token convention, not a password.

| internal id | index | passcode | name (eng) | added in | date |
|---:|---:|---|---|---|---|
| 1924 | 1797 | ffffffff | Ojama Token | 16d00ba | 2026-12-04 |
| 2500 | 1115 | 10000000 | Obelisk the Tormentor | ee9adf9 | 2026-11-26 |
| 2501 | 1116 | 10000010 | The Winged Dragon of Ra | ee9adf9 | 2026-11-26 |
| 2502 | 1117 | 10000020 | Slifer the Sky Dragon | ee9adf9 | 2026-11-26 |
| 2503 | 1118 | 10000080 | The Winged Dragon of Ra - Sphere Mode | ee9adf9 | 2026-11-26 |
| 2504 | 1119 | 10000090 | The Winged Dragon of Ra - Immortal Phoenix | ee9adf9 | 2026-11-26 |
| 2505 | 1120 | 10000040 | Holactie the Creator of Light | ee9adf9 | 2026-11-26 |
| 2506 | 1121 | 75380687 | Amulet Dragon | ee9adf9 | 2026-11-26 |
| 2507 | 1122 | 78665705 | Ancient Chant | ee9adf9 | 2026-11-26 |
| 2508 | 1123 | 59464593 | Armed Dragon LV10 | ee9adf9 | 2026-11-26 |
| 2509 | 1124 | 84425220 | Armed Dragon LV10 White | ee9adf9 | 2026-11-26 |
| 2510 | 1125 | 00980973 | Armed Dragon LV3 | ee9adf9 | 2026-11-26 |
| 2511 | 1126 | 46384672 | Armed Dragon LV5 | ee9adf9 | 2026-11-26 |
| 2512 | 1127 | 73879377 | Armed Dragon LV7 | ee9adf9 | 2026-11-26 |
| 2513 | 1128 | 43378048 | Armityle the Chaos Phantasm | ee9adf9 | 2026-11-26 |
| 2514 | 1129 | 60110982 | Armityle the Chaos Phantasm - Phantom of Fury | ee9adf9 | 2026-11-26 |
| 2515 | 1130 | 72989439 | Black Luster Soldier - Envoy of the Beginning | ee9adf9 | 2026-11-26 |
| 2516 | 1131 | 77498348 | Black Luster Soldier - Envoy of the Evening Twilight | ee9adf9 | 2026-11-26 |
| 2517 | 1132 | 04059313 | Blaze Cannon | ee9adf9 | 2026-11-26 |
| 2518 | 1133 | 53347303 | Blue-Eyes Shining Dragon | ee9adf9 | 2026-11-26 |
| 2519 | 1134 | 91461780 | Blue-Eyes Ultimate Dragon, the Boss-Surpassing Servant | ee9adf9 | 2026-11-26 |
| 2520 | 1135 | 14087893 | Book of Moon | ee9adf9 | 2026-11-26 |
| 2521 | 1136 | 29401950 | Bottomless Trap Hole | ee9adf9 | 2026-11-26 |
| 2522 | 1137 | 87910978 | Brain Control | ee9adf9 | 2026-11-26 |
| 2523 | 1138 | 44265115 | Brain Controller | ee9adf9 | 2026-11-26 |
| 2524 | 1139 | 71413901 | Breaker the Magical Warrior | ee9adf9 | 2026-11-26 |
| 2525 | 1140 | 50251045 | Calamity of the Sacred Beasts - Hamon, Lord of Striking Thunder | ee9adf9 | 2026-11-26 |
| 2526 | 1141 | 24175232 | Cerulean Sacred Phoenix of Nephthys | ee9adf9 | 2026-11-26 |
| 2527 | 1142 | 82301904 | Chaos Emperor Dragon - Envoy of the End | ee9adf9 | 2026-11-26 |
| 2528 | 1143 | 09596126 | Chaos Sorcerer | ee9adf9 | 2026-11-26 |
| 2529 | 1144 | 94192409 | Compulsory Evacuation Device | ee9adf9 | 2026-11-26 |
| 2530 | 1145 | 33244944 | Contract with Exodia | ee9adf9 | 2026-11-26 |
| 2531 | 1146 | 70095154 | Cyber Dragon | ee9adf9 | 2026-11-26 |
| 2532 | 1147 | 23893227 | Cyber Dragon Core | ee9adf9 | 2026-11-26 |
| 2533 | 1148 | 59281922 | Cyber Dragon Drei | ee9adf9 | 2026-11-26 |
| 2534 | 1149 | 56364287 | Cyber Dragon Herz | ee9adf9 | 2026-11-26 |
| 2535 | 1150 | 01142880 | Cyber Dragon Nachster | ee9adf9 | 2026-11-26 |
| 2536 | 1151 | 29975188 | Cyber Dragon Vier | ee9adf9 | 2026-11-26 |
| 2537 | 1152 | 05373478 | Cyber Dragon Zwei | ee9adf9 | 2026-11-26 |
| 2538 | 1153 | 01546123 | Cyber End Dragon | ee9adf9 | 2026-11-26 |
| 2539 | 1154 | 30275298 | Cyber End Dragon the Decisive Strike Dragon | ee9adf9 | 2026-11-26 |
| 2540 | 1155 | 74157028 | Cyber Twin Dragon | ee9adf9 | 2026-11-26 |
| 2541 | 1156 | 07572887 | D.D. Warrior Lady | ee9adf9 | 2026-11-26 |
| 2542 | 1157 | 43892408 | Dark Magician Girl the Dragon Knight | ee9adf9 | 2026-11-26 |
| 2543 | 1158 | 02501624 | Dark Magician Girl the Magician's Apprentice | ee9adf9 | 2026-11-26 |
| 2544 | 1159 | 40737112 | Dark Magician of Chaos | ee9adf9 | 2026-11-26 |
| 2545 | 1160 | 98502113 | Dark Paladin | ee9adf9 | 2026-11-26 |
| 2546 | 1161 | 53038955 | Dark Paladin - Wave-Motion | ee9adf9 | 2026-11-26 |
| 2547 | 1162 | 23557835 | Dimension Fusion | ee9adf9 | 2026-11-26 |
| 2548 | 1163 | 89190953 | Dimension Fusion Destruction | ee9adf9 | 2026-11-26 |
| 2549 | 1164 | 07373632 | Boss Evolution | ee9adf9 | 2026-11-26 |
| 2550 | 1165 | 76922029 | Don Zaloog | ee9adf9 | 2026-11-26 |
| 2551 | 1166 | 22804644 | Doom Virus Dragon | ee9adf9 | 2026-11-26 |
| 2552 | 1167 | 62873545 | Dragon Master Knight | ee9adf9 | 2026-11-26 |
| 2553 | 1168 | 43250041 | Draining Shield | ee9adf9 | 2026-11-26 |
| 2554 | 1169 | 42166000 | Egyptian Boss Slime | ee9adf9 | 2026-11-26 |
| 2555 | 1170 | 21844576 | Elemental HERO Avian | ee9adf9 | 2026-11-26 |
| 2556 | 1171 | 79979666 | Elemental HERO Bubbleman | ee9adf9 | 2026-11-26 |
| 2557 | 1172 | 58932615 | Elemental HERO Burstinatrix | ee9adf9 | 2026-11-26 |
| 2558 | 1173 | 84327329 | Elemental HERO Clayman | ee9adf9 | 2026-11-26 |
| 2559 | 1174 | 35809262 | Elemental HERO Flame Wingman | ee9adf9 | 2026-11-26 |
| 2560 | 1175 | 93347961 | Elemental HERO Flame Wingman - Infernal Rage | ee9adf9 | 2026-11-26 |
| 2561 | 1176 | 89943723 | Elemental HERO Neos | ee9adf9 | 2026-11-26 |
| 2562 | 1177 | 69884162 | Elemental HERO Neos Alius | ee9adf9 | 2026-11-26 |
| 2563 | 1178 | 90307498 | Elemental HERO Neos Kluger | ee9adf9 | 2026-11-26 |
| 2564 | 1179 | 72926163 | Elemental HERO Neos Knight | ee9adf9 | 2026-11-26 |
| 2565 | 1180 | 25366484 | Elemental HERO Shining Flare Wingman | ee9adf9 | 2026-11-26 |
| 2566 | 1181 | 20721928 | Elemental HERO Sparkman | ee9adf9 | 2026-11-26 |
| 2567 | 1182 | 83121692 | Elemental HERO Tempest | ee9adf9 | 2026-11-26 |
| 2568 | 1183 | 61204971 | Elemental HERO Thunder Giant | ee9adf9 | 2026-11-26 |
| 2569 | 1184 | 19222426 | Elemental HERO Thunder Giant - Voltic Thunder | ee9adf9 | 2026-11-26 |
| 2570 | 1185 | 86188410 | Elemental HERO Wildheart | ee9adf9 | 2026-11-26 |
| 2571 | 1186 | 98045062 | Enemy Controller | ee9adf9 | 2026-11-26 |
| 2572 | 1187 | 74131780 | Exiled Force | ee9adf9 | 2026-11-26 |
| 2573 | 1188 | 12600382 | Exodia Necross | ee9adf9 | 2026-11-26 |
| 2574 | 1189 | 05008836 | Exodia, the Legendary Defender | ee9adf9 | 2026-11-26 |
| 2575 | 1190 | 13893596 | Exodius the Ultimate Forbidden Lord | ee9adf9 | 2026-11-26 |
| 2576 | 1191 | 13301895 | Fallen Paradise | ee9adf9 | 2026-11-26 |
| 2577 | 1192 | 65861210 | Fallen Paradise of the Sacred Beasts | ee9adf9 | 2026-11-26 |
| 2578 | 1193 | 63947968 | Fiend Reflection of the Millennium | ee9adf9 | 2026-11-26 |
| 2579 | 1194 | 79868386 | Fist of Fate | ee9adf9 | 2026-11-26 |
| 2580 | 1195 | 99267150 | Five-Headed Dragon | ee9adf9 | 2026-11-26 |
| 2581 | 1196 | 64681432 | Gandora the Dragon of Destruction | ee9adf9 | 2026-11-26 |
| 2582 | 1197 | 02333466 | Gandora-G the Dragon of Destruction | ee9adf9 | 2026-11-26 |
| 2583 | 1198 | 100463002 | Gandora-X the Blackmetal Rampaging Dragon | ee9adf9 | 2026-11-26 |
| 2584 | 1199 | 71525232 | Gandora-X the Dragon of Demolition | ee9adf9 | 2026-11-26 |
| 2585 | 1200 | 58330108 | Gigarays Gandora the Dragon of Destruction | ee9adf9 | 2026-11-26 |
| 2586 | 1201 | 74169516 | Golem that Guards the Millennium Treasures | ee9adf9 | 2026-11-26 |
| 2587 | 1202 | 60229110 | Granmarg the Rock Monarch | ee9adf9 | 2026-11-26 |
| 2588 | 1203 | 15771991 | Guardian Slime | ee9adf9 | 2026-11-26 |
| 2589 | 1204 | 32491822 | Hamon, Lord of Striking Thunder | ee9adf9 | 2026-11-26 |
| 2590 | 1205 | 99307040 | Horus the Black Flame Boss | ee9adf9 | 2026-11-26 |
| 2591 | 1206 | 75830094 | Horus the Black Flame Dragon LV4 | ee9adf9 | 2026-11-26 |
| 2592 | 1207 | 11224103 | Horus the Black Flame Dragon LV6 | ee9adf9 | 2026-11-26 |
| 2593 | 1208 | 48229808 | Horus the Black Flame Dragon LV8 | ee9adf9 | 2026-11-26 |
| 2594 | 1209 | 23856331 | Inferno of the Sacred Beasts - Uria, Lord of Searing Flames | ee9adf9 | 2026-11-26 |
| 2595 | 1210 | 96345184 | Infinity of the Sacred Beasts - Raviel, Lord of Phantasms | ee9adf9 | 2026-11-26 |
| 2596 | 1211 | 79109599 | King of the Swamp | ee9adf9 | 2026-11-26 |
| 2597 | 1212 | 03136426 | Level Limit - Area B | ee9adf9 | 2026-11-26 |
| 2598 | 1213 | 69162969 | Lightning Vortex | ee9adf9 | 2026-11-26 |
| 2599 | 1214 | 85852291 | Magical Mallet | ee9adf9 | 2026-11-26 |
| 2600 | 1215 | 34206604 | Magical Scientist | ee9adf9 | 2026-11-26 |
| 2601 | 1216 | 37552929 | Maiden of the Millennium Moon | ee9adf9 | 2026-11-26 |
| 2602 | 1217 | 01710476 | Malefic Cyber End Dragon | ee9adf9 | 2026-11-26 |
| 2603 | 1218 | 31305911 | Marshmallon | ee9adf9 | 2026-11-26 |
| 2604 | 1219 | 66865880 | Marshmallon Glasses | ee9adf9 | 2026-11-26 |
| 2605 | 1220 | 39753577 | Mayakashi Metamorphosis | ee9adf9 | 2026-11-26 |
| 2606 | 1221 | 26905245 | Metal Reflect Slime | ee9adf9 | 2026-11-26 |
| 2607 | 1222 | 46411259 | Metamorphosis | ee9adf9 | 2026-11-26 |
| 2608 | 1223 | 37613663 | Millennium Ankh | ee9adf9 | 2026-11-26 |
| 2609 | 1224 | 47986555 | Millennium Golem | ee9adf9 | 2026-11-26 |
| 2610 | 1225 | 41044418 | Millennium Revelation | ee9adf9 | 2026-11-26 |
| 2611 | 1226 | 82482194 | Millennium Scorpion | ee9adf9 | 2026-11-26 |
| 2612 | 1227 | 05130393 | Millennium Seeker | ee9adf9 | 2026-11-26 |
| 2613 | 1228 | 89785779 | Millennium-Eyes Illusionist | ee9adf9 | 2026-11-26 |
| 2614 | 1229 | 41578483 | Millennium-Eyes Restrict | ee9adf9 | 2026-11-26 |
| 2615 | 1230 | 45906428 | Miracle Fusion | ee9adf9 | 2026-11-26 |
| 2616 | 1231 | 84687358 | Mirror Force Dragon | ee9adf9 | 2026-11-26 |
| 2617 | 1232 | 04929256 | Mobius the Frost Monarch | ee9adf9 | 2026-11-26 |
| 2618 | 1233 | 38505587 | Moremarshmallon | ee9adf9 | 2026-11-26 |
| 2619 | 1234 | 00269012 | Mound of the Bound Creator | ee9adf9 | 2026-11-26 |
| 2620 | 1235 | 56532353 | Neo Blue-Eyes Ultimate Dragon | ee9adf9 | 2026-11-26 |
| 2621 | 1236 | 64043465 | Obliterate!!! | ee9adf9 | 2026-11-26 |
| 2622 | 1237 | 00402416 | Obliterate!!! Blaze | ee9adf9 | 2026-11-26 |
| 2623 | 1238 | 26439287 | Proto-Cyber Dragon | ee9adf9 | 2026-11-26 |
| 2624 | 1239 | 69890967 | Raviel, Lord of Phantasms | ee9adf9 | 2026-11-26 |
| 2625 | 1240 | 28651380 | Raviel, Lord of Phantasms - Shimmering Scraper | ee9adf9 | 2026-11-26 |
| 2626 | 1241 | 79387392 | Reactor Slime | ee9adf9 | 2026-11-26 |
| 2627 | 1242 | 96561011 | Red-Eyes Darkness Dragon | ee9adf9 | 2026-11-26 |
| 2628 | 1243 | 88264978 | Red-Eyes Darkness Metal Dragon | ee9adf9 | 2026-11-26 |
| 2629 | 1244 | 27174286 | Return from the Different Dimension | ee9adf9 | 2026-11-26 |
| 2630 | 1245 | 61441708 | Sacred Phoenix of Nephthys | ee9adf9 | 2026-11-26 |
| 2631 | 1246 | 56120475 | Sakuretsu Armor | ee9adf9 | 2026-11-26 |
| 2632 | 1247 | 76232340 | Sengenjin | ee9adf9 | 2026-11-26 |
| 2633 | 1248 | 38775407 | Sengenjin Wakes from a Millennium | ee9adf9 | 2026-11-26 |
| 2634 | 1249 | 01164211 | Shield of the Millennium Dynasty | ee9adf9 | 2026-11-26 |
| 2635 | 1250 | 41175645 | Silent Magician | ee9adf9 | 2026-11-26 |
| 2636 | 1251 | 73665146 | Silent Magician LV4 | ee9adf9 | 2026-11-26 |
| 2637 | 1252 | 72443568 | Silent Magician LV8 | ee9adf9 | 2026-11-26 |
| 2638 | 1253 | 65726770 | Silent Magician Zero | ee9adf9 | 2026-11-26 |
| 2639 | 1254 | 15180041 | Silent Swordsman | ee9adf9 | 2026-11-26 |
| 2640 | 1255 | 01995985 | Silent Swordsman LV3 | ee9adf9 | 2026-11-26 |
| 2641 | 1256 | 74388798 | Silent Swordsman LV5 | ee9adf9 | 2026-11-26 |
| 2642 | 1257 | 37267041 | Silent Swordsman LV7 | ee9adf9 | 2026-11-26 |
| 2643 | 1258 | 39321065 | Silent Swordsman Zero | ee9adf9 | 2026-11-26 |
| 2644 | 1259 | 82732705 | Skill Drain | ee9adf9 | 2026-11-26 |
| 2645 | 1260 | 63035430 | Skyscraper | ee9adf9 | 2026-11-26 |
| 2646 | 1261 | 47596607 | Skyscraper 2 - Hero City | ee9adf9 | 2026-11-26 |
| 2647 | 1262 | 97169186 | Smashing Ground | ee9adf9 | 2026-11-26 |
| 2648 | 1263 | 88619463 | Sorcerer of Dark Magic | ee9adf9 | 2026-11-26 |
| 2649 | 1264 | 05253985 | Soul Crossing | ee9adf9 | 2026-11-26 |
| 2650 | 1265 | 79339613 | Soul Energy MAX!!! | ee9adf9 | 2026-11-26 |
| 2651 | 1266 | 23205979 | Spirit Reaper | ee9adf9 | 2026-11-26 |
| 2652 | 1267 | 77432167 | Sun Boss Unification | ee9adf9 | 2026-11-26 |
| 2653 | 1268 | 85182315 | The Breaking Ruin Boss | ee9adf9 | 2026-11-26 |
| 2654 | 1269 | 46232525 | The Claw of Hermos | ee9adf9 | 2026-11-26 |
| 2655 | 1270 | 01784686 | The Eye of Timaeus | ee9adf9 | 2026-11-26 |
| 2656 | 1271 | 11082056 | The Fang of Critias | ee9adf9 | 2026-11-26 |
| 2657 | 1272 | 58604027 | The Legendary Exodia Incarnate | ee9adf9 | 2026-11-26 |
| 2658 | 1273 | 59094601 | The Revived Sky Boss | ee9adf9 | 2026-11-26 |
| 2659 | 1274 | 39913299 | The True Name | ee9adf9 | 2026-11-26 |
| 2660 | 1275 | 83257450 | The Unstoppable Exodia Incarnate | ee9adf9 | 2026-11-26 |
| 2661 | 1276 | 21208154 | The Wicked Avatar | ee9adf9 | 2026-11-26 |
| 2662 | 1277 | 62180201 | The Wicked Dreadroot | ee9adf9 | 2026-11-26 |
| 2663 | 1278 | 57793869 | The Wicked Eraser | ee9adf9 | 2026-11-26 |
| 2664 | 1279 | 101403030 | The Winged Dragon of Ra, Sun Boss of Darkness | ee9adf9 | 2026-11-26 |
| 2665 | 1280 | 26205777 | Thestalos the Firestorm Monarch | ee9adf9 | 2026-11-26 |
| 2666 | 1281 | 42469671 | Thunderforce Attack | ee9adf9 | 2026-11-26 |
| 2667 | 1282 | 79875176 | Toon Cannon Soldier | ee9adf9 | 2026-11-26 |
| 2668 | 1283 | 83629030 | Toon Cyber Dragon | ee9adf9 | 2026-11-26 |
| 2669 | 1284 | 90960358 | Toon Dark Magician Girl | ee9adf9 | 2026-11-26 |
| 2670 | 1285 | 42386471 | Toon Gemini Elf | ee9adf9 | 2026-11-26 |
| 2671 | 1286 | 15270885 | Toon Goblin Attack Force | ee9adf9 | 2026-11-26 |
| 2672 | 1287 | 16392422 | Toon Masked Sorcerer | ee9adf9 | 2026-11-26 |
| 2673 | 1288 | 89997728 | Toon Table of Contents | ee9adf9 | 2026-11-26 |
| 2674 | 1289 | 37984331 | True Exodia | ee9adf9 | 2026-11-26 |
| 2675 | 1290 | 34853266 | Tsukuyomi | ee9adf9 | 2026-11-26 |
| 2676 | 1291 | 58293343 | Tyrant Burst Dragon | ee9adf9 | 2026-11-26 |
| 2677 | 1292 | 06007213 | Uria, Lord of Searing Flames | ee9adf9 | 2026-11-26 |
| 2678 | 1293 | 53839837 | Vampire Lord | ee9adf9 | 2026-11-26 |
| 2679 | 1294 | 38992735 | Wave-Motion Cannon | ee9adf9 | 2026-11-26 |
| 2680 | 1295 | 63017368 | Wedju Temple | ee9adf9 | 2026-11-26 |
| 2681 | 1296 | 57116033 | Winged Kuriboh | ee9adf9 | 2026-11-26 |
| 2682 | 1297 | 98585345 | Winged Kuriboh LV10 | ee9adf9 | 2026-11-26 |
| 2683 | 1298 | 48486809 | Winged Kuriboh LV6 | ee9adf9 | 2026-11-26 |
| 2684 | 1299 | 33776734 | Winged Kuriboh LV9 | ee9adf9 | 2026-11-26 |
| 2685 | 1300 | 40237839 | Winged Kuriboh Sabatiel LV10 | ee9adf9 | 2026-11-26 |
| 2686 | 1301 | 62651957 | X-Head Cannon | ee9adf9 | 2026-11-26 |
| 2687 | 1302 | 02111707 | XY-Dragon Cannon | ee9adf9 | 2026-11-26 |
| 2688 | 1303 | 91998119 | XYZ-Dragon Cannon | ee9adf9 | 2026-11-26 |
| 2689 | 1304 | 99724761 | XZ-Tank Cannon | ee9adf9 | 2026-11-26 |
| 2690 | 1305 | 65622692 | Y-Dragon Head | ee9adf9 | 2026-11-26 |
| 2691 | 1306 | 25119460 | YZ-Tank Dragon | ee9adf9 | 2026-11-26 |
| 2692 | 1307 | 64500000 | Z-Metal Tank | ee9adf9 | 2026-11-26 |
| 2693 | 1308 | 51945556 | Zaborg the Thunder Monarch | ee9adf9 | 2026-11-26 |
| 2694 | 1309 | 11901678 | Black Skull Dragon | ee9adf9 | 2026-11-26 |
| 2695 | 1310 | 19523799 | Ookazi | ee9adf9 | 2026-11-26 |
| 2696 | 1311 | 11761845 | Beast of Talwar | ee9adf9 | 2026-11-26 |
| 2697 | 1312 | 00295517 | A Legendary Ocean | ee9adf9 | 2026-11-26 |
| 2698 | 1313 | 00403847 | The A. Forces | ee9adf9 | 2026-11-26 |
| 2699 | 1314 | 01525329 | The Hunter with 7 Weapons | ee9adf9 | 2026-11-26 |
| 2700 | 1315 | 02134346 | Asura Priest | ee9adf9 | 2026-11-26 |
| 2701 | 1316 | 02356994 | Great Long Nose | ee9adf9 | 2026-11-26 |
| 2702 | 1317 | 02460565 | Marauding Captain | ee9adf9 | 2026-11-26 |
| 2703 | 1318 | 03078576 | Yata-Garasu | ee9adf9 | 2026-11-26 |
| 2704 | 1319 | 03682106 | Double Snare | ee9adf9 | 2026-11-26 |
| 2705 | 1320 | 06979239 | Woodland Sprite | ee9adf9 | 2026-11-26 |
| 2706 | 1321 | 14291024 | Gradius' Option | ee9adf9 | 2026-11-26 |
| 2707 | 1322 | 14318794 | Life Absorbing Machine | ee9adf9 | 2026-11-26 |
| 2708 | 1323 | 14531242 | Opticlops | ee9adf9 | 2026-11-26 |
| 2709 | 1324 | 15653824 | Skull Knight #2 | ee9adf9 | 2026-11-26 |
| 2710 | 1325 | 16475472 | Lesser Fiend | ee9adf9 | 2026-11-26 |
| 2711 | 1326 | 17658803 | Luster Dragon #2 | ee9adf9 | 2026-11-26 |
| 2712 | 1327 | 18036057 | Airknight Parshath | ee9adf9 | 2026-11-26 |
| 2713 | 1328 | 19153634 | Patrician of Darkness | ee9adf9 | 2026-11-26 |
| 2714 | 1329 | 20831168 | Lizard Soldier | ee9adf9 | 2026-11-26 |
| 2715 | 1330 | 24623598 | Disappear | ee9adf9 | 2026-11-26 |
| 2716 | 1331 | 25345186 | After the Struggle | ee9adf9 | 2026-11-26 |
| 2717 | 1332 | 27770341 | Super Rejuvenation | ee9adf9 | 2026-11-26 |
| 2718 | 1333 | 28566710 | Last Turn | ee9adf9 | 2026-11-26 |
| 2719 | 1334 | 28596933 | A Wingbeat of Giant Dragon | ee9adf9 | 2026-11-26 |
| 2720 | 1335 | 29389368 | Nutrient Z | ee9adf9 | 2026-11-26 |
| 2721 | 1336 | 29618570 | Gray Wing | ee9adf9 | 2026-11-26 |
| 2722 | 1337 | 31036355 | Creature Swap | ee9adf9 | 2026-11-26 |
| 2723 | 1338 | 31553716 | Spear Dragon | ee9adf9 | 2026-11-26 |
| 2724 | 1339 | 31785398 | Ready for Intercepting | ee9adf9 | 2026-11-26 |
| 2725 | 1340 | 32807846 | Reinforcement of the Army | ee9adf9 | 2026-11-26 |
| 2726 | 1341 | 36562627 | Second Coin Toss | ee9adf9 | 2026-11-26 |
| 2727 | 1342 | 37406863 | Fengsheng Mirror | ee9adf9 | 2026-11-26 |
| 2728 | 1343 | 37620434 | Shadow Tamer | ee9adf9 | 2026-11-26 |
| 2729 | 1344 | 37684215 | Fusion Sword Murasame Blade | ee9adf9 | 2026-11-26 |
| 2730 | 1345 | 38538445 | Fushi No Tori | ee9adf9 | 2026-11-26 |
| 2731 | 1346 | 38742075 | Frontier Wiseman | ee9adf9 | 2026-11-26 |
| 2732 | 1347 | 39751094 | Otohime | ee9adf9 | 2026-11-26 |
| 2733 | 1348 | 40473581 | Susa Soldier | ee9adf9 | 2026-11-26 |
| 2734 | 1349 | 40633297 | Bad Reaction to Simochi | ee9adf9 | 2026-11-26 |
| 2735 | 1350 | 40695128 | Maharaghi | ee9adf9 | 2026-11-26 |
| 2736 | 1351 | 40703393 | The Puppet Magic of Dark Ruler | ee9adf9 | 2026-11-26 |
| 2737 | 1352 | 41925941 | Bark of Dark Ruler | ee9adf9 | 2026-11-26 |
| 2738 | 1353 | 42647539 | Ryu-Kishin Clown | ee9adf9 | 2026-11-26 |
| 2739 | 1354 | 43586926 | Twin-Headed Behemoth | ee9adf9 | 2026-11-26 |
| 2740 | 1355 | 44203504 | Robotic Knight | ee9adf9 | 2026-11-26 |
| 2741 | 1356 | 49868263 | Ryu Senshi | ee9adf9 | 2026-11-26 |
| 2742 | 1357 | 52860176 | Possessed Dark Soul | ee9adf9 | 2026-11-26 |
| 2743 | 1358 | 53046408 | Emergency Provisions | ee9adf9 | 2026-11-26 |
| 2744 | 1359 | 53982768 | Dark Ruler Ha Des | ee9adf9 | 2026-11-26 |
| 2745 | 1360 | 54178050 | Dragon's Rage | ee9adf9 | 2026-11-26 |
| 2746 | 1361 | 55013285 | Troop Dragon | ee9adf9 | 2026-11-26 |
| 2747 | 1362 | 55773067 | Drop Off | ee9adf9 | 2026-11-26 |
| 2748 | 1363 | 55991637 | Dragon's Gunfire | ee9adf9 | 2026-11-26 |
| 2749 | 1364 | 56369281 | Wolf Axwielder | ee9adf9 | 2026-11-26 |
| 2750 | 1365 | 56995655 | Ominous Fortunetelling | ee9adf9 | 2026-11-26 |
| 2751 | 1366 | 61622107 | Bubble Crash | ee9adf9 | 2026-11-26 |
| 2752 | 1367 | 61844784 | Magic Reflector | ee9adf9 | 2026-11-26 |
| 2753 | 1368 | 62966332 | Convulsion of Nature | ee9adf9 | 2026-11-26 |
| 2754 | 1369 | 63018132 | Dragon Manipulator | ee9adf9 | 2026-11-26 |
| 2755 | 1370 | 63789924 | Smoke Grenade of the Thief | ee9adf9 | 2026-11-26 |
| 2756 | 1371 | 64801562 | Heart of Clear Water | ee9adf9 | 2026-11-26 |
| 2757 | 1372 | 66235877 | Fiend Skull Dragon | ee9adf9 | 2026-11-26 |
| 2758 | 1373 | 67957315 | Spirit Ryu | ee9adf9 | 2026-11-26 |
| 2759 | 1374 | 68170903 | A Feint Plan | ee9adf9 | 2026-11-26 |
| 2760 | 1375 | 69296555 | Array of Revealing Light | ee9adf9 | 2026-11-26 |
| 2761 | 1376 | 70797118 | Thunder Nyan Nyan | ee9adf9 | 2026-11-26 |
| 2762 | 1377 | 71829750 | Serpentine Princess | ee9adf9 | 2026-11-26 |
| 2763 | 1378 | 75745607 | Hino-Kagu-Tsuchi | ee9adf9 | 2026-11-26 |
| 2764 | 1379 | 75953262 | Warrior Dai Grepher | ee9adf9 | 2026-11-26 |
| 2765 | 1380 | 76075810 | Throwstone Unit | ee9adf9 | 2026-11-26 |
| 2766 | 1381 | 76297408 | Soul Demolition | ee9adf9 | 2026-11-26 |
| 2767 | 1382 | 76862289 | Yamata Dragon | ee9adf9 | 2026-11-26 |
| 2768 | 1383 | 77084837 | Inaba White Rabbit | ee9adf9 | 2026-11-26 |
| 2769 | 1384 | 77910045 | Fatal Abacus | ee9adf9 | 2026-11-26 |
| 2770 | 1385 | 78706415 | Fiber Jar | ee9adf9 | 2026-11-26 |
| 2771 | 1386 | 79575620 | Injection Fairy Lily | ee9adf9 | 2026-11-26 |
| 2772 | 1387 | 80071763 | Dark Balter the Terrible | ee9adf9 | 2026-11-26 |
| 2773 | 1388 | 80163754 | Burst Breath | ee9adf9 | 2026-11-26 |
| 2774 | 1389 | 81172176 | Fiend Comedian | ee9adf9 | 2026-11-26 |
| 2775 | 1390 | 81385346 | Stamping Destruction | ee9adf9 | 2026-11-26 |
| 2776 | 1391 | 83764996 | The Illusory Gentleman | ee9adf9 | 2026-11-26 |
| 2777 | 1392 | 88132637 | Twin-Headed Wolf | ee9adf9 | 2026-11-26 |
| 2778 | 1393 | 89258225 | Winged Minion | ee9adf9 | 2026-11-26 |
| 2779 | 1394 | 92394653 | Spirit's Invitation | ee9adf9 | 2026-11-26 |
| 2780 | 1395 | 92408984 | The Dragon's Bead | ee9adf9 | 2026-11-26 |
| 2781 | 1396 | 93016201 | Royal Oppression | ee9adf9 | 2026-11-26 |
| 2782 | 1397 | 93220472 | Cave Dragon | ee9adf9 | 2026-11-26 |
| 2783 | 1398 | 93346024 | The Dragon Dwelling in the Cave | ee9adf9 | 2026-11-26 |
| 2784 | 1399 | 94425169 | Spring of Rebirth | ee9adf9 | 2026-11-26 |
| 2785 | 1400 | 94568601 | Tyrant Dragon | ee9adf9 | 2026-11-26 |
| 2786 | 1401 | 95281259 | The Warrior Returning Alive | ee9adf9 | 2026-11-26 |
| 2787 | 1402 | 98239899 | Blast with Chain | ee9adf9 | 2026-11-26 |
| 2788 | 1403 | 99173029 | Spiritual Energy Settle Machine | ee9adf9 | 2026-11-26 |
| 2789 | 1404 | 99351431 | The Secret of the Bandit | ee9adf9 | 2026-11-26 |
| 2790 | 1405 | 00102380 | Lava Golem | ee9adf9 | 2026-11-26 |
| 2791 | 1406 | 01082946 | Pyro Clock of Destiny | ee9adf9 | 2026-11-26 |
| 2792 | 1407 | 01804528 | Dark Coffin | ee9adf9 | 2026-11-26 |
| 2793 | 1408 | 02204140 | Book of Life | ee9adf9 | 2026-11-26 |
| 2794 | 1409 | 02326738 | Des Lacooda | ee9adf9 | 2026-11-26 |
| 2795 | 1410 | 02792265 | Servant of Catabolism | ee9adf9 | 2026-11-26 |
| 2796 | 1411 | 02833249 | D. Tribe | ee9adf9 | 2026-11-26 |
| 2797 | 1412 | 02926176 | Curse of Royal | ee9adf9 | 2026-11-26 |
| 2798 | 1413 | 03055837 | Trap of Board Eraser | ee9adf9 | 2026-11-26 |
| 2799 | 1414 | 03149764 | Tutan Mask | ee9adf9 | 2026-11-26 |
| 2800 | 1415 | 03549275 | Dice Jar | ee9adf9 | 2026-11-26 |
| 2801 | 1416 | 04035199 | Shapesnatch | ee9adf9 | 2026-11-26 |
| 2802 | 1417 | 04178474 | Raigeki Break | ee9adf9 | 2026-11-26 |
| 2803 | 1418 | 04335645 | Newdoria | ee9adf9 | 2026-11-26 |
| 2804 | 1419 | 04861205 | Call of the Mummy | ee9adf9 | 2026-11-26 |
| 2805 | 1420 | 05257687 | Jowls of Dark Demise | ee9adf9 | 2026-11-26 |
| 2806 | 1421 | 05990062 | Reversal Quiz | ee9adf9 | 2026-11-26 |
| 2807 | 1422 | 10012614 | Banner of Courage | ee9adf9 | 2026-11-26 |
| 2808 | 1423 | 10248192 | Hieroglyph Lithograph | ee9adf9 | 2026-11-26 |
| 2809 | 1424 | 11961740 | Different Dimension Capsule | ee9adf9 | 2026-11-26 |
| 2810 | 1425 | 12183332 | Card Shuffle | ee9adf9 | 2026-11-26 |
| 2811 | 1426 | 14261867 | 8-Claws Scorpion | ee9adf9 | 2026-11-26 |
| 2812 | 1427 | 15383415 | Swarm of Scarabs | ee9adf9 | 2026-11-26 |
| 2813 | 1428 | 16222645 | Sasuke Samurai | ee9adf9 | 2026-11-26 |
| 2814 | 1429 | 16509093 | Royal Keeper | ee9adf9 | 2026-11-26 |
| 2815 | 1430 | 17192817 | Molten Behemoth | ee9adf9 | 2026-11-26 |
| 2816 | 1431 | 17214465 | Maiden of the Aqua | ee9adf9 | 2026-11-26 |
| 2817 | 1432 | 17597059 | Byser Shock | ee9adf9 | 2026-11-26 |
| 2818 | 1433 | 23927567 | An Owl of Luck | ee9adf9 | 2026-11-26 |
| 2819 | 1434 | 24140059 | A Cat of Ill Omen | ee9adf9 | 2026-11-26 |
| 2820 | 1435 | 24317029 | Gravekeeper's Spy | ee9adf9 | 2026-11-26 |
| 2821 | 1436 | 24530661 | Master Kyonshee | ee9adf9 | 2026-11-26 |
| 2822 | 1437 | 25262697 | Gravekeeper's Assailant | ee9adf9 | 2026-11-26 |
| 2823 | 1438 | 26084285 | Gravekeeper's Watcher | ee9adf9 | 2026-11-26 |
| 2824 | 1439 | 30450531 | Rite of Spirit | ee9adf9 | 2026-11-26 |
| 2825 | 1440 | 31242786 | Souleater | ee9adf9 | 2026-11-26 |
| 2826 | 1441 | 37101832 | Gravekeeper's Guard | ee9adf9 | 2026-11-26 |
| 2827 | 1442 | 37576645 | Reckless Greed | ee9adf9 | 2026-11-26 |
| 2828 | 1443 | 38299233 | Needle Wall | ee9adf9 | 2026-11-26 |
| 2829 | 1444 | 38411870 | Needle Ceiling | ee9adf9 | 2026-11-26 |
| 2830 | 1445 | 38699854 | Book of Taiyou | ee9adf9 | 2026-11-26 |
| 2831 | 1446 | 38723936 | Question | ee9adf9 | 2026-11-26 |
| 2832 | 1447 | 39537362 | Ordeal of a Traveler | ee9adf9 | 2026-11-26 |
| 2833 | 1448 | 39711336 | Fushioh Richie | ee9adf9 | 2026-11-26 |
| 2834 | 1449 | 40350910 | Timidity | ee9adf9 | 2026-11-26 |
| 2835 | 1450 | 40659562 | Guardian Sphinx | ee9adf9 | 2026-11-26 |
| 2836 | 1451 | 40933924 | Dark Scorpion Burglars | ee9adf9 | 2026-11-26 |
| 2837 | 1452 | 41398771 | Curse of Aging | ee9adf9 | 2026-11-26 |
| 2838 | 1453 | 41482598 | Mirage of Nightmare | ee9adf9 | 2026-11-26 |
| 2839 | 1454 | 41872150 | Swarm of Locusts | ee9adf9 | 2026-11-26 |
| 2840 | 1455 | 42364374 | Arsenal Bug | ee9adf9 | 2026-11-26 |
| 2841 | 1456 | 42994702 | Wandering Mummy | ee9adf9 | 2026-11-26 |
| 2842 | 1457 | 43716289 | Poison Mummy | ee9adf9 | 2026-11-26 |
| 2843 | 1458 | 44913552 | Timeater | ee9adf9 | 2026-11-26 |
| 2844 | 1459 | 45547649 | Birdface | ee9adf9 | 2026-11-26 |
| 2845 | 1460 | 47233801 | Dark Snake Syndrome | ee9adf9 | 2026-11-26 |
| 2846 | 1461 | 47355498 | Necrovalley | ee9adf9 | 2026-11-26 |
| 2847 | 1462 | 50412166 | Charm of Shabti | ee9adf9 | 2026-11-26 |
| 2848 | 1463 | 50712728 | Gravekeeper's Curse | ee9adf9 | 2026-11-26 |
| 2849 | 1464 | 51351302 | A Man with Wdjat | ee9adf9 | 2026-11-26 |
| 2850 | 1465 | 51534754 | Yomi Ship | ee9adf9 | 2026-11-26 |
| 2851 | 1466 | 51934376 | Kabazauls | ee9adf9 | 2026-11-26 |
| 2852 | 1467 | 54704216 | Nightmare Wheel | ee9adf9 | 2026-11-26 |
| 2853 | 1468 | 58577036 | Reasoning | ee9adf9 | 2026-11-26 |
| 2854 | 1469 | 59290628 | Nightmare Horse | ee9adf9 | 2026-11-26 |
| 2855 | 1470 | 62473983 | Gravekeeper's Chief | ee9adf9 | 2026-11-26 |
| 2856 | 1471 | 63571750 | Pharaoh's Treasure | ee9adf9 | 2026-11-26 |
| 2857 | 1472 | 63695531 | Gravekeeper's Spear Soldier | ee9adf9 | 2026-11-26 |
| 2858 | 1473 | 64697231 | Trap Dustshoot | ee9adf9 | 2026-11-26 |
| 2859 | 1474 | 65810489 | Statue of the Wicked | ee9adf9 | 2026-11-26 |
| 2860 | 1475 | 65830223 | Coffin Seller | ee9adf9 | 2026-11-26 |
| 2861 | 1476 | 70307656 | Mucus Yolk | ee9adf9 | 2026-11-26 |
| 2862 | 1477 | 72405967 | Royal Tribute | ee9adf9 | 2026-11-26 |
| 2863 | 1478 | 73628505 | Terraforming | ee9adf9 | 2026-11-26 |
| 2864 | 1479 | 75109441 | Cobraman Sakuzy | ee9adf9 | 2026-11-26 |
| 2865 | 1480 | 75285069 | Moisture Creature | ee9adf9 | 2026-11-26 |
| 2866 | 1481 | 76052811 | Helpoemer | ee9adf9 | 2026-11-26 |
| 2867 | 1482 | 76532077 | Bottomless Shifting Sand | ee9adf9 | 2026-11-26 |
| 2868 | 1483 | 76754619 | Pyramid Energy | ee9adf9 | 2026-11-26 |
| 2869 | 1484 | 76848240 | Non Aggression Area | ee9adf9 | 2026-11-26 |
| 2870 | 1485 | 77044671 | Pyramid Turtle | ee9adf9 | 2026-11-26 |
| 2871 | 1486 | 77561728 | Disturbance Strategy | ee9adf9 | 2026-11-26 |
| 2872 | 1487 | 77876207 | Secret Pass to the Treasures | ee9adf9 | 2026-11-26 |
| 2873 | 1488 | 78053598 | Dark Designator | ee9adf9 | 2026-11-26 |
| 2874 | 1489 | 78266168 | Giant Axe Mummy | ee9adf9 | 2026-11-26 |
| 2875 | 1490 | 78783370 | Barrel Behind the Door | ee9adf9 | 2026-11-26 |
| 2876 | 1491 | 80233946 | Gora Turtle | ee9adf9 | 2026-11-26 |
| 2877 | 1492 | 82642348 | Kryuel | ee9adf9 | 2026-11-26 |
| 2878 | 1493 | 83986578 | King Tiger Wanghu | ee9adf9 | 2026-11-26 |
| 2879 | 1494 | 84740193 | Buster Rancher | ee9adf9 | 2026-11-26 |
| 2880 | 1495 | 85562745 | Dark Room of Nightmare | ee9adf9 | 2026-11-26 |
| 2881 | 1496 | 85684223 | Reaper on the Nightmare | ee9adf9 | 2026-11-26 |
| 2882 | 1497 | 86801871 | Cobra Jar | ee9adf9 | 2026-11-26 |
| 2883 | 1498 | 87523462 | Winged Sage Falcos | ee9adf9 | 2026-11-26 |
| 2884 | 1499 | 88989706 | Great Dezard | ee9adf9 | 2026-11-26 |
| 2885 | 1500 | 89111398 | Dark Dust Spirit | ee9adf9 | 2026-11-26 |
| 2886 | 1501 | 90980792 | Dark Jeroid | ee9adf9 | 2026-11-26 |
| 2887 | 1502 | 93382620 | Rope of Life | ee9adf9 | 2026-11-26 |
| 2888 | 1503 | 97923414 | Inpachi | ee9adf9 | 2026-11-26 |
| 2889 | 1504 | 98745000 | Mystical Knight of Jackal | ee9adf9 | 2026-11-26 |
| 2890 | 1505 | 99690140 | Gravekeeper's Vassal | ee9adf9 | 2026-11-26 |
| 2891 | 1506 | 99877698 | Gravekeeper's Cannonholder | ee9adf9 | 2026-11-26 |
| 2892 | 1507 | 02903036 | Tribute Doll | ee9adf9 | 2026-11-26 |
| 2893 | 1508 | 06390406 | Emblem of Dragon Destroyer | ee9adf9 | 2026-11-26 |
| 2894 | 1509 | 06967870 | Dark Scorpion - Cliff the Trap Remover | ee9adf9 | 2026-11-26 |
| 2895 | 1510 | 07180418 | Armor Exe | ee9adf9 | 2026-11-26 |
| 2896 | 1511 | 07512044 | Gather Your Mind | ee9adf9 | 2026-11-26 |
| 2897 | 1512 | 07625614 | Raregold Armor | ee9adf9 | 2026-11-26 |
| 2898 | 1513 | 07802006 | Magical Plant Mandragola | ee9adf9 | 2026-11-26 |
| 2899 | 1514 | 08034697 | Magical Marionette | ee9adf9 | 2026-11-26 |
| 2900 | 1515 | 08634636 | Dark Cat with White Tail | ee9adf9 | 2026-11-26 |
| 2901 | 1516 | 08842266 | Poison of the Old Man | ee9adf9 | 2026-11-26 |
| 2902 | 1517 | 08964854 | Combination Attack | ee9adf9 | 2026-11-26 |
| 2903 | 1518 | 09156135 | Apprentice Magician | ee9adf9 | 2026-11-26 |
| 2904 | 1519 | 09786492 | White Dragon Ritual | ee9adf9 | 2026-11-26 |
| 2905 | 1520 | 10209545 | Decayed Commander | ee9adf9 | 2026-11-26 |
| 2906 | 1521 | 10809984 | Great Phantom Thief | ee9adf9 | 2026-11-26 |
| 2907 | 1522 | 10979723 | Amazoness Tiger | ee9adf9 | 2026-11-26 |
| 2908 | 1523 | 11021521 | Neko Mane King | ee9adf9 | 2026-11-26 |
| 2909 | 1524 | 11091375 | Luster Dragon | ee9adf9 | 2026-11-26 |
| 2910 | 1525 | 11321183 | Dark Blade | ee9adf9 | 2026-11-26 |
| 2911 | 1526 | 11743119 | Union Rider | ee9adf9 | 2026-11-26 |
| 2912 | 1527 | 11813953 | Great Angus | ee9adf9 | 2026-11-26 |
| 2913 | 1528 | 12143771 | People Running About | ee9adf9 | 2026-11-26 |
| 2914 | 1529 | 12965761 | Des Dendle | ee9adf9 | 2026-11-26 |
| 2915 | 1530 | 19086954 | Second Goblin | ee9adf9 | 2026-11-26 |
| 2916 | 1531 | 20727787 | Disarmament | ee9adf9 | 2026-11-26 |
| 2917 | 1532 | 21840375 | Hidden Spellbook | ee9adf9 | 2026-11-26 |
| 2918 | 1533 | 24096228 | Double Spell | ee9adf9 | 2026-11-26 |
| 2919 | 1534 | 26931058 | Formation Union | ee9adf9 | 2026-11-26 |
| 2920 | 1535 | 27053506 | Secret Barrel | ee9adf9 | 2026-11-26 |
| 2921 | 1536 | 32062913 | Mega Ton Magical Cannon | ee9adf9 | 2026-11-26 |
| 2922 | 1537 | 32240937 | Ultimate Obedient Fiend | ee9adf9 | 2026-11-26 |
| 2923 | 1538 | 32362575 | Magical Merchant | ee9adf9 | 2026-11-26 |
| 2924 | 1539 | 33114323 | Metalsilver Armor | ee9adf9 | 2026-11-26 |
| 2925 | 1540 | 33184167 | Tribe-Infecting Virus | ee9adf9 | 2026-11-26 |
| 2926 | 1541 | 33784505 | Jar Robber | ee9adf9 | 2026-11-26 |
| 2927 | 1542 | 34029630 | Pitch-Black Power Stone | ee9adf9 | 2026-11-26 |
| 2928 | 1543 | 34236961 | Ante | ee9adf9 | 2026-11-26 |
| 2929 | 1544 | 34906152 | Mass Driver | ee9adf9 | 2026-11-26 |
| 2930 | 1545 | 35059553 | Kaiser Colosseum | ee9adf9 | 2026-11-26 |
| 2931 | 1546 | 35429292 | Pixie Knight | ee9adf9 | 2026-11-26 |
| 2932 | 1547 | 38275183 | Spell Shield Type-8 | ee9adf9 | 2026-11-26 |
| 2933 | 1548 | 45141844 | Old Vindictive Magician | ee9adf9 | 2026-11-26 |
| 2934 | 1549 | 46181000 | Frontline Base | ee9adf9 | 2026-11-26 |
| 2935 | 1550 | 46303688 | Roulette Barrel | ee9adf9 | 2026-11-26 |
| 2936 | 1551 | 46363422 | Skilled White Magician | ee9adf9 | 2026-11-26 |
| 2937 | 1552 | 46571052 | Vampiric Orchis | ee9adf9 | 2026-11-26 |
| 2938 | 1553 | 47025270 | Helping Robo for Combat | ee9adf9 | 2026-11-26 |
| 2939 | 1554 | 47415292 | Pitch-Dark Dragon | ee9adf9 | 2026-11-26 |
| 2940 | 1555 | 47480070 | Amazoness Paladin | ee9adf9 | 2026-11-26 |
| 2941 | 1556 | 47693640 | Zombie Tiger | ee9adf9 | 2026-11-26 |
| 2942 | 1557 | 48148828 | D.D. Crazy Beast | ee9adf9 | 2026-11-26 |
| 2943 | 1558 | 48202661 | Aitsu | ee9adf9 | 2026-11-26 |
| 2944 | 1559 | 53112492 | Anti-Spell | ee9adf9 | 2026-11-26 |
| 2945 | 1560 | 55821894 | Amazoness Fighter | ee9adf9 | 2026-11-26 |
| 2946 | 1561 | 58538870 | Oppressed People | ee9adf9 | 2026-11-26 |
| 2947 | 1562 | 59364406 | Burning Beast | ee9adf9 | 2026-11-26 |
| 2948 | 1563 | 60391791 | Senri Eye | ee9adf9 | 2026-11-26 |
| 2949 | 1564 | 60519422 | Kishido Spirit | ee9adf9 | 2026-11-26 |
| 2950 | 1565 | 61127349 | Big Bang Shot | ee9adf9 | 2026-11-26 |
| 2951 | 1566 | 62325062 | Adhesion Trap Hole | ee9adf9 | 2026-11-26 |
| 2952 | 1567 | 63442604 | Physical Double | ee9adf9 | 2026-11-26 |
| 2953 | 1568 | 64274292 | Meteorain | ee9adf9 | 2026-11-26 |
| 2954 | 1569 | 65396880 | Huge Revolution | ee9adf9 | 2026-11-26 |
| 2955 | 1570 | 67987611 | Amazoness Archers | ee9adf9 | 2026-11-26 |
| 2956 | 1571 | 68057622 | Continuous Destruction Punch | ee9adf9 | 2026-11-26 |
| 2957 | 1572 | 68334074 | Miracle Restoring | ee9adf9 | 2026-11-26 |
| 2958 | 1573 | 69279219 | My Body as a Shield | ee9adf9 | 2026-11-26 |
| 2959 | 1574 | 69456283 | Koitsu | ee9adf9 | 2026-11-26 |
| 2960 | 1575 | 69579761 | Des Koala | ee9adf9 | 2026-11-26 |
| 2961 | 1576 | 70231910 | Dark Core | ee9adf9 | 2026-11-26 |
| 2962 | 1577 | 70791313 | Royal Magical Library | ee9adf9 | 2026-11-26 |
| 2963 | 1578 | 71453557 | Autonomous Action Unit | ee9adf9 | 2026-11-26 |
| 2964 | 1579 | 72575145 | Demotion | ee9adf9 | 2026-11-26 |
| 2965 | 1580 | 72630549 | Chaos Command Magician | ee9adf9 | 2026-11-26 |
| 2966 | 1581 | 73398797 | Paladin of White Dragon | ee9adf9 | 2026-11-26 |
| 2967 | 1582 | 73414375 | Dimension Jar | ee9adf9 | 2026-11-26 |
| 2968 | 1583 | 73574678 | Amazoness Blowpiper | ee9adf9 | 2026-11-26 |
| 2969 | 1584 | 73698349 | Giant Orc | ee9adf9 | 2026-11-26 |
| 2970 | 1585 | 73752131 | Skilled Dark Magician | ee9adf9 | 2026-11-26 |
| 2971 | 1586 | 80193355 | Dramatic Rescue | ee9adf9 | 2026-11-26 |
| 2972 | 1587 | 81325903 | Amazoness Spellcaster | ee9adf9 | 2026-11-26 |
| 2973 | 1588 | 84696266 | Sonic Duck | ee9adf9 | 2026-11-26 |
| 2974 | 1589 | 84814897 | Kiryu | ee9adf9 | 2026-11-26 |
| 2975 | 1590 | 85359414 | Freezing Beast | ee9adf9 | 2026-11-26 |
| 2976 | 1591 | 85936485 | United Resistance | ee9adf9 | 2026-11-26 |
| 2977 | 1592 | 87880531 | Diffusion Wave-Motion | ee9adf9 | 2026-11-26 |
| 2978 | 1593 | 90669991 | Pineapple Blast | ee9adf9 | 2026-11-26 |
| 2979 | 1594 | 90846359 | Rivalry of Warlords | ee9adf9 | 2026-11-26 |
| 2980 | 1595 | 91781589 | Thunder of Ruler | ee9adf9 | 2026-11-26 |
| 2981 | 1596 | 94004268 | Amazoness Swords Woman | ee9adf9 | 2026-11-26 |
| 2982 | 1597 | 95451366 | Exhausting Spell | ee9adf9 | 2026-11-26 |
| 2983 | 1598 | 95841282 | Cat's Ear Tribe | ee9adf9 | 2026-11-26 |
| 2984 | 1599 | 96677818 | Spellbook Organization | ee9adf9 | 2026-11-26 |
| 2985 | 1600 | 99517131 | The Spell Absorbing Life | ee9adf9 | 2026-11-26 |
| 2986 | 1601 | 00425934 | Goblin of Greed | ee9adf9 | 2026-11-26 |
| 2987 | 1602 | 02851070 | Reflect Bounder | ee9adf9 | 2026-11-26 |
| 2988 | 1603 | 06850209 | A Deal with Dark Ruler | ee9adf9 | 2026-11-26 |
| 2989 | 1604 | 07369217 | Metallizing Parasite - Lunatite | ee9adf9 | 2026-11-26 |
| 2990 | 1605 | 08581705 | Infernalqueen Archfiend | ee9adf9 | 2026-11-26 |
| 2991 | 1606 | 08794435 | Maju Garzett | ee9adf9 | 2026-11-26 |
| 2992 | 1607 | 09603356 | Shadowknight Archfiend | ee9adf9 | 2026-11-26 |
| 2993 | 1608 | 09633505 | Guardian Kay'est | ee9adf9 | 2026-11-26 |
| 2994 | 1609 | 09817927 | Gyaku-Gire Panda | ee9adf9 | 2026-11-26 |
| 2995 | 1610 | 10755153 | Guardian Ceal | ee9adf9 | 2026-11-26 |
| 2996 | 1611 | 11548522 | Outstanding Dog Marron | ee9adf9 | 2026-11-26 |
| 2997 | 1612 | 11760174 | Sasuke Samurai #2 | ee9adf9 | 2026-11-26 |
| 2998 | 1613 | 11987744 | Nin-Ken Dog | ee9adf9 | 2026-11-26 |
| 2999 | 1614 | 12482652 | Ojama Green | ee9adf9 | 2026-11-26 |
| 3000 | 1615 | 13722870 | Dark Flare Knight | ee9adf9 | 2026-11-26 |
| 3001 | 1616 | 16135253 | Agido | ee9adf9 | 2026-11-26 |
| 3002 | 1617 | 16268841 | Zolga | ee9adf9 | 2026-11-26 |
| 3003 | 1618 | 16435215 | Dragged Down into the Grave | ee9adf9 | 2026-11-26 |
| 3004 | 1619 | 20065549 | Non-Spellcasting Area | ee9adf9 | 2026-11-26 |
| 3005 | 1620 | 20188127 | Fairy of the Spring | ee9adf9 | 2026-11-26 |
| 3006 | 1621 | 20858318 | Dark Scorpion Combination | ee9adf9 | 2026-11-26 |
| 3007 | 1622 | 21070956 | Altar for Tribute | ee9adf9 | 2026-11-26 |
| 3008 | 1623 | 21900719 | Twin Swords of Flashing Light - Tryce | ee9adf9 | 2026-11-26 |
| 3009 | 1624 | 22796548 | Archfiend's Oath | ee9adf9 | 2026-11-26 |
| 3010 | 1625 | 23265313 | Cost Down | ee9adf9 | 2026-11-26 |
| 3011 | 1626 | 28106077 | Cestus of Dagla | ee9adf9 | 2026-11-26 |
| 3012 | 1627 | 28121403 | Really Eternal Rest | ee9adf9 | 2026-11-26 |
| 3013 | 1628 | 29228529 | Spell Reproduction | ee9adf9 | 2026-11-26 |
| 3014 | 1629 | 29735721 | Spell Vanishing | ee9adf9 | 2026-11-26 |
| 3015 | 1630 | 29843091 | Ojama Trio | ee9adf9 | 2026-11-26 |
| 3016 | 1631 | 32022366 | Gravity Axe - Grarl | ee9adf9 | 2026-11-26 |
| 3017 | 1632 | 32919136 | Falling Down | ee9adf9 | 2026-11-26 |
| 3018 | 1633 | 33031674 | Incandescent Ordeal | ee9adf9 | 2026-11-26 |
| 3019 | 1634 | 33977496 | Thousand Needles | ee9adf9 | 2026-11-26 |
| 3020 | 1635 | 34193084 | Fear from the Dark | ee9adf9 | 2026-11-26 |
| 3021 | 1636 | 35215622 | Blindly Loyal Goblin | ee9adf9 | 2026-11-26 |
| 3022 | 1637 | 35798491 | Darkbishop Archfiend | ee9adf9 | 2026-11-26 |
| 3023 | 1638 | 35975813 | Terrorking Archfiend | ee9adf9 | 2026-11-26 |
| 3024 | 1639 | 36261276 | Interdimensional Matter Transporter | ee9adf9 | 2026-11-26 |
| 3025 | 1640 | 39978267 | Cyber Raider | ee9adf9 | 2026-11-26 |
| 3026 | 1641 | 46037213 | Guardian Tryce | ee9adf9 | 2026-11-26 |
| 3027 | 1642 | 46820049 | Mefist the Infernal General | ee9adf9 | 2026-11-26 |
| 3028 | 1643 | 47150851 | Guardian Grarl | ee9adf9 | 2026-11-26 |
| 3029 | 1644 | 47372349 | Acrobat Monkey | ee9adf9 | 2026-11-26 |
| 3030 | 1645 | 47942531 | Great Maju Garzett | ee9adf9 | 2026-11-26 |
| 3031 | 1646 | 48094997 | Battle Footballer | ee9adf9 | 2026-11-26 |
| 3032 | 1647 | 48768179 | Dark Scorpion - Gorg the Strong | ee9adf9 | 2026-11-26 |
| 3033 | 1648 | 49003308 | Gagagigo | ee9adf9 | 2026-11-26 |
| 3034 | 1649 | 49217579 | Mirage Knight | ee9adf9 | 2026-11-26 |
| 3035 | 1650 | 49881766 | Archfiend Soldier | ee9adf9 | 2026-11-26 |
| 3036 | 1651 | 50939127 | Different Dimension Dragon | ee9adf9 | 2026-11-26 |
| 3037 | 1652 | 52503575 | Final Attack Orders | ee9adf9 | 2026-11-26 |
| 3038 | 1653 | 52824910 | Kaiser Glider | ee9adf9 | 2026-11-26 |
| 3039 | 1654 | 54878498 | Kelbek | ee9adf9 | 2026-11-26 |
| 3040 | 1655 | 55256016 | Judgment of Anubis | ee9adf9 | 2026-11-26 |
| 3041 | 1656 | 55348096 | Arsenal Robber | ee9adf9 | 2026-11-26 |
| 3042 | 1657 | 56246017 | Archfiend's Roar | ee9adf9 | 2026-11-26 |
| 3043 | 1658 | 56460688 | Different Dimension Gate | ee9adf9 | 2026-11-26 |
| 3044 | 1659 | 57069605 | Frozen Soul | ee9adf9 | 2026-11-26 |
| 3045 | 1660 | 57182235 | Token Thanksgiving | ee9adf9 | 2026-11-26 |
| 3046 | 1661 | 60258960 | Legendary Flame Lord | ee9adf9 | 2026-11-26 |
| 3047 | 1662 | 60365591 | Shinato's Ark | ee9adf9 | 2026-11-26 |
| 3048 | 1663 | 61370518 | Skull Archfiend of Lightning | ee9adf9 | 2026-11-26 |
| 3049 | 1664 | 61587183 | Dark Scorpion - Chick the Yellow | ee9adf9 | 2026-11-26 |
| 3050 | 1665 | 68191243 | Mustering of the Dark Scorpions | ee9adf9 | 2026-11-26 |
| 3051 | 1666 | 68304813 | Precious Cards from Beyond | ee9adf9 | 2026-11-26 |
| 3052 | 1667 | 68427465 | Wicked-Breaking Flamberge - Baou | ee9adf9 | 2026-11-26 |
| 3053 | 1668 | 69035382 | Contract with the Abyss | ee9adf9 | 2026-11-26 |
| 3054 | 1669 | 69243953 | Butterfly Dagger - Elma | ee9adf9 | 2026-11-26 |
| 3055 | 1670 | 69313735 | Checkmate | ee9adf9 | 2026-11-26 |
| 3056 | 1671 | 71200730 | Despair from the Dark | ee9adf9 | 2026-11-26 |
| 3057 | 1672 | 72192100 | Desrook Archfiend | ee9adf9 | 2026-11-26 |
| 3058 | 1673 | 73219648 | Vilepawn Archfiend | ee9adf9 | 2026-11-26 |
| 3059 | 1674 | 73431236 | Iron Blacksmith Kotetsu | ee9adf9 | 2026-11-26 |
| 3060 | 1675 | 73544866 | Guardian Baou | ee9adf9 | 2026-11-26 |
| 3061 | 1676 | 74153887 | Dark Scorpion - Meanae the Thorn | ee9adf9 | 2026-11-26 |
| 3062 | 1677 | 74367458 | Guardian Elma | ee9adf9 | 2026-11-26 |
| 3063 | 1678 | 75375465 | Pandemonium Watchbear | ee9adf9 | 2026-11-26 |
| 3064 | 1679 | 80441106 | Keldo | ee9adf9 | 2026-11-26 |
| 3065 | 1680 | 81985784 | Des Feral Imp | ee9adf9 | 2026-11-26 |
| 3066 | 1681 | 82108372 | Mudora | ee9adf9 | 2026-11-26 |
| 3067 | 1682 | 82529174 | Ray of Hope | ee9adf9 | 2026-11-26 |
| 3068 | 1683 | 83241722 | Dice Re-Roll | ee9adf9 | 2026-11-26 |
| 3069 | 1684 | 85489096 | Arsenal Summoner | ee9adf9 | 2026-11-26 |
| 3070 | 1685 | 85605684 | Berserk Dragon | ee9adf9 | 2026-11-26 |
| 3071 | 1686 | 86327225 | Shinato, King of a Higher Plane | ee9adf9 | 2026-11-26 |
| 3072 | 1687 | 86498013 | D.D. Trainer | ee9adf9 | 2026-11-26 |
| 3073 | 1688 | 89041555 | Blast Held by a Tribute | ee9adf9 | 2026-11-26 |
| 3074 | 1689 | 90790253 | Little-Winguard | ee9adf9 | 2026-11-26 |
| 3075 | 1690 | 92854392 | Staunch Defender | ee9adf9 | 2026-11-26 |
| 3076 | 1691 | 93671934 | Morale Boost | ee9adf9 | 2026-11-26 |
| 3077 | 1692 | 94463200 | Battle-Scarred | ee9adf9 | 2026-11-26 |
| 3078 | 1693 | 94585852 | Pandemonium | ee9adf9 | 2026-11-26 |
| 3079 | 1694 | 94793422 | Rod of the Mind's Eye | ee9adf9 | 2026-11-26 |
| 3080 | 1695 | 95308449 | Final Countdown | ee9adf9 | 2026-11-26 |
| 3081 | 1696 | 95515060 | Rod of Silence - Kay'est | ee9adf9 | 2026-11-26 |
| 3082 | 1697 | 95638658 | Shooting Star Bow - Ceal | ee9adf9 | 2026-11-26 |
| 3083 | 1698 | 96420087 | Contract with the Dark Master | ee9adf9 | 2026-11-26 |
| 3084 | 1699 | 97642679 | Dark Master - Zorc | ee9adf9 | 2026-11-26 |
| 3085 | 1700 | 00218704 | Fenrir | ee9adf9 | 2026-11-26 |
| 3086 | 1701 | 01434352 | Chaos Necromancer | ee9adf9 | 2026-11-26 |
| 3087 | 1702 | 02671330 | Hyper Hammerhead | ee9adf9 | 2026-11-26 |
| 3088 | 1703 | 03493978 | Don Turtle | ee9adf9 | 2026-11-26 |
| 3089 | 1704 | 03510565 | Stealth Bird | ee9adf9 | 2026-11-26 |
| 3090 | 1705 | 03773196 | D.D. Scout Plane | ee9adf9 | 2026-11-26 |
| 3091 | 1706 | 04542651 | Yellow Luster Shield | ee9adf9 | 2026-11-26 |
| 3092 | 1707 | 04732017 | Molten Zombie | ee9adf9 | 2026-11-26 |
| 3093 | 1708 | 04896788 | Spirit of the Pot of Greed | ee9adf9 | 2026-11-26 |
| 3094 | 1709 | 05464695 | Blazing Inpachi | ee9adf9 | 2026-11-26 |
| 3095 | 1710 | 08251996 | Ojama Delta Hurricane!! | ee9adf9 | 2026-11-26 |
| 3096 | 1711 | 09373534 | Fuhma Shuriken | ee9adf9 | 2026-11-26 |
| 3097 | 1712 | 13944422 | Granadora | ee9adf9 | 2026-11-26 |
| 3098 | 1713 | 14618326 | Crimson Ninja | ee9adf9 | 2026-11-26 |
| 3099 | 1714 | 15734813 | Soul Tiger | ee9adf9 | 2026-11-26 |
| 3100 | 1715 | 16556849 | Freed the Brave Wanderer | ee9adf9 | 2026-11-26 |
| 3101 | 1716 | 16587243 | Neo Bug | ee9adf9 | 2026-11-26 |
| 3102 | 1717 | 19252988 | Trap Jammer | ee9adf9 | 2026-11-26 |
| 3103 | 1718 | 20374520 | Begone, Knave! | ee9adf9 | 2026-11-26 |
| 3104 | 1719 | 20522190 | Dark Mirror Force | ee9adf9 | 2026-11-26 |
| 3105 | 1720 | 20644748 | Spatial Collapse | ee9adf9 | 2026-11-26 |
| 3106 | 1721 | 21219755 | Destruction Ring | ee9adf9 | 2026-11-26 |
| 3107 | 1722 | 21466326 | Blasting the Ruins | ee9adf9 | 2026-11-26 |
| 3108 | 1723 | 21597117 | A Hero Emerges | ee9adf9 | 2026-11-26 |
| 3109 | 1724 | 21887179 | Getsu Fuhma | ee9adf9 | 2026-11-26 |
| 3110 | 1725 | 22431243 | Ultra Evolution Pill | ee9adf9 | 2026-11-26 |
| 3111 | 1726 | 22493811 | Multiplication of Ants | ee9adf9 | 2026-11-26 |
| 3112 | 1727 | 22589918 | Reload | ee9adf9 | 2026-11-26 |
| 3113 | 1728 | 22609617 | Mataza the Zapper | ee9adf9 | 2026-11-26 |
| 3114 | 1729 | 23701465 | Primal Seed | ee9adf9 | 2026-11-26 |
| 3115 | 1730 | 26185991 | Pinch Hopper | ee9adf9 | 2026-11-26 |
| 3116 | 1731 | 30914564 | Sacred Crane | ee9adf9 | 2026-11-26 |
| 3117 | 1732 | 33423043 | D.D. Designator | ee9adf9 | 2026-11-26 |
| 3118 | 1733 | 34370473 | Gryphon's Feather Duster | ee9adf9 | 2026-11-26 |
| 3119 | 1734 | 34646691 | Stumbling | ee9adf9 | 2026-11-26 |
| 3120 | 1735 | 35762283 | Heart of the Underdog | ee9adf9 | 2026-11-26 |
| 3121 | 1736 | 36584821 | Gren Maju Da Eiza | ee9adf9 | 2026-11-26 |
| 3122 | 1737 | 37721209 | Levia-Dragon - Daedalus | ee9adf9 | 2026-11-26 |
| 3123 | 1738 | 37957847 | Insect Princess | ee9adf9 | 2026-11-26 |
| 3124 | 1739 | 38670435 | Black Tyranno | ee9adf9 | 2026-11-26 |
| 3125 | 1740 | 39168895 | Berserk Gorilla | ee9adf9 | 2026-11-26 |
| 3126 | 1741 | 39892082 | Balloon Lizard | ee9adf9 | 2026-11-26 |
| 3127 | 1742 | 40320754 | Lord Poison | ee9adf9 | 2026-11-26 |
| 3128 | 1743 | 40884383 | Chopman the Desperate Outlaw | ee9adf9 | 2026-11-26 |
| 3129 | 1744 | 05405694 | Black Luster Soldier | ee9adf9 | 2026-11-26 |
| 3130 | 1745 | 25290459 | Level Up! | 40a3e4a | 2026-11-27 |
| 3131 | 1746 | 44397496 | Red-Eyes Spirit | d58757a | 2026-11-27 |
| 3132 | 1747 | 92353449 | Red-Eyes Insight | d58757a | 2026-11-27 |
| 3133 | 1748 | 18491580 | Red-Eyes Alternative Black Dragon | 94e96d5 | 2026-11-27 |
| 3134 | 1749 | 32566831 | Cards of the Red Stone | fc7e12b | 2026-11-27 |
| 3135 | 1750 | 52684508 | Inferno Fire Blast | fc7e12b | 2026-11-27 |
| 3136 | 1752 | 36262024 | Black Dragon's Chick | fc7e12b | 2026-11-27 |
| 3137 | 1751 | 6853254 | Return of the Dragon Lords | fc7e12b | 2026-11-27 |
| 3138 | 1753 | 66574418 | The Black Stone of Legend | fc7e12b | 2026-11-27 |
| 3139 | 1754 | 27657173 | Red-Eyes Black Meteor Dragon | fc7e12b | 2026-11-27 |
| 3140 | 1755 | 93969023 | Black Metal Dragon | 812c3cc | 2026-11-27 |
| 3141 | 1756 | 58257569 | Red-Eyes Baby Dragon | 812c3cc | 2026-11-27 |
| 3142 | 1757 | 67300516 | Red-Eyes Wyvern | 812c3cc | 2026-11-27 |
| 3143 | 1758 | 90928333 | Dark Factory of Mass Production | cb77f09 | 2026-11-28 |
| 3144 | 1759 | 43422537 | Double Summon | 53b06ec | 2026-11-28 |
| 3145 | 1760 | 81197327 | Elemental HERO Steam Healer | 90afcdf | 2026-11-28 |
| 3146 | 1761 | 52031567 | Elemental HERO Mudballman | 90afcdf | 2026-11-28 |
| 3147 | 1762 | 14225239 | Elemental HERO Mariner | 90afcdf | 2026-11-28 |
| 3148 | 1763 | 41436536 | Elemental HERO Phoenix Enforcer | 90afcdf | 2026-11-28 |
| 3149 | 1764 | 59793705 | Elemental HERO Bladedge | 0cd9153 | 2026-11-28 |
| 3150 | 1765 | 10526791 | Elemental HERO Wildedge | 0cd9153 | 2026-11-28 |
| 3151 | 1766 | 60493189 | Elemental HERO Plasma Vice | 0cd9153 | 2026-11-28 |
| 3152 | 1767 | 98266377 | Elemental HERO Heat | 7382731 | 2026-11-28 |
| 3153 | 1768 | 95362816 | Elemental HERO Lady Heat | 7382731 | 2026-11-28 |
| 3154 | 1769 | 75434695 | Elemental HERO Woodsman | 7382731 | 2026-11-28 |
| 3155 | 1770 | 213326 | E - Emergency Call | 7382731 | 2026-11-28 |
| 3156 | 1771 | 8949584 | A Hero Lives | 7382731 | 2026-11-28 |
| 3157 | 1772 | 62107981 | Elemental HERO Knospe | bf29b2d | 2026-11-28 |
| 3158 | 1773 | 37195861 | Elemental HERO Ocean | bf29b2d | 2026-11-28 |
| 3159 | 1774 | 40044918 | Elemental HERO Stratos | bf29b2d | 2026-11-28 |
| 3160 | 1775 | 67951831 | Hero Heart | bf29b2d | 2026-11-28 |
| 3161 | 1776 | 27191436 | Burst Return | bf29b2d | 2026-11-28 |
| 3162 | 1777 | 78387742 | Fake Hero | bf29b2d | 2026-11-28 |
| 3163 | 1778 | 44676200 | Hero Barrier | 910a42a | 2026-11-28 |
| 3164 | 1779 | 22020907 | Hero Signal | 910a42a | 2026-11-28 |
| 3165 | 1780 | 37412656 | Hero Blast | 910a42a | 2026-11-28 |
| 3166 | 1781 | 80908502 | Elemental HERO Captain Gold | 910a42a | 2026-11-28 |
| 3167 | 1782 | 36586443 | Elemental Recharge | 910a42a | 2026-11-28 |
| 3168 | 1783 | 84361420 | Edge Hammer | 910a42a | 2026-11-28 |
| 3169 | 1784 | 22479888 | Clay Charge | 910a42a | 2026-11-28 |
| 3170 | 1785 | 55428811 | Fifth Hope | 910a42a | 2026-11-28 |
| 3171 | 1786 | 76442616 | HERO's Bond | 910a42a | 2026-11-28 |
| 3172 | 1787 | 19024706 | Hero Counterattack | 38fbe0e | 2026-11-28 |
| 3173 | 1788 | 74095602 | Change of Hero - Reflector Ray | 38fbe0e | 2026-11-28 |
| 3174 | 1789 | 63060238 | Elemental HERO Blazeman | 38fbe0e | 2026-11-28 |
| 3175 | 1790 | 89252153 | Elemental HERO Necroshade | 15b570a | 2026-11-28 |
| 3176 | 1791 | 6172122 | Red-Eyes Fusion | 0667d27 | 2026-11-29 |
| 3177 | 1792 | 42941100 | Ojama Yellow | 16d00ba | 2026-12-04 |
| 3178 | 1793 | 79335209 | Ojama Black | 16d00ba | 2026-12-04 |
| 3179 | 1794 | 90140980 | Ojama King | 16d00ba | 2026-12-04 |
| 3180 | 1795 | 40391316 | Ojama Knight | 16d00ba | 2026-12-04 |
| 3181 | 1796 | 38395123 | Ojama Match | 16d00ba | 2026-12-04 |
| 3182 | 1798 | 22908820 | Elemental HERO Sunrise | 98fc348 | 2026-12-05 |
| 3183 | 1799 | 32828466 | Wake Up Your Elemental HERO | 98fc348 | 2026-12-05 |
| 3184 | 1800 | 41517968 | Elemental HERO Darkbright | 98fc348 | 2026-12-05 |
| 3185 | 1801 | 45337544 | Heroic Envoy | 98fc348 | 2026-12-05 |
| 3186 | 1802 | 73239437 | Double Hero Attack | 98fc348 | 2026-12-05 |
| 3187 | 1803 | 50720316 | Elemental HERO Shadow Mist | 98fc348 | 2026-12-05 |
| 3188 | 1804 | 47737087 | Elemental HERO Rampart Blaster | 98fc348 | 2026-12-05 |
| 3200 | 1805 | 33574806 | Elemental HERO Escuridao | 5eebc57 | 2026-12-05 |
| 3201 | 1806 | 9327502 | Elemental HERO Voltic | 5eebc57 | 2026-12-05 |
| 3202 | 1807 | 68745629 | Elemental HERO Inferno | 5eebc57 | 2026-12-05 |
| 3203 | 1808 | 74711057 | Elemental HERO Terra Firma | 5eebc57 | 2026-12-05 |
| 3204 | 1809 | 22061412 | Elemental HERO The Shining | 5eebc57 | 2026-12-05 |
| 3205 | 1810 | 55615891 | Elemental HERO Wild Wingman | 5eebc57 | 2026-12-05 |
| 3206 | 1811 | 5285665 | Elemental HERO Neo Bubbleman | 5eebc57 | 2026-12-05 |
| 3210 | 1812 | 85507811 | Elemental HERO Glow Neos | 5eebc57 | 2026-12-05 |
| 3211 | 1813 | 78512663 | Elemental HERO Magma Neos | 5eebc57 | 2026-12-05 |
| 3212 | 1814 | 13256226 | Elemental HERO Spirit of Neos | 5eebc57 | 2026-12-05 |
| 3213 | 1815 | 1945387 | Elemental HERO Nova Master | 5eebc57 | 2026-12-05 |
| 3214 | 1816 | 89312388 | Elemental HERO Prisma | 5eebc57 | 2026-12-05 |
| 3215 | 1817 | 36841733 | Elemental HERO Grandmerge | 5eebc57 | 2026-12-05 |
| 3216 | 1818 | 88820235 | Elemental HERO Shining Phoenix Enforcer | 5eebc57 | 2026-12-05 |
| 3217 | 1819 | 11881272 | Favorite Hero | 5eebc57 | 2026-12-05 |
| 3220 | 1820 | 56733747 | Elemental HERO Shining Neos Wingman | 5eebc57 | 2026-12-05 |
| 3221 | 1821 | 49352945 | Elemental HERO Storm Neos | 5eebc57 | 2026-12-05 |
| 3222 | 1822 | 55171412 | Elemental HERO Aqua Neos | 5eebc57 | 2026-12-05 |
| 3223 | 1823 | 28677304 | Elemental HERO Dark Neos | 5eebc57 | 2026-12-05 |
| 3224 | 1824 | 48996569 | Elemental HERO Grand Neos | 5eebc57 | 2026-12-05 |
| 3225 | 1825 | 17032740 | Elemental HERO Chaos Neos | 5eebc57 | 2026-12-05 |
| 3226 | 1826 | 81566151 | Elemental HERO Flare Neos | 5eebc57 | 2026-12-05 |
| 3227 | 1827 | 14124483 | Elemental HERO Honest Neos | 5eebc57 | 2026-12-05 |
| 3228 | 1828 | 5128859 | Elemental HERO Marine Neos | 5eebc57 | 2026-12-05 |
| 3230 | 1829 | 78371393 | Yubel | 5eebc57 | 2026-12-05 |
| 3231 | 1830 | 4779091 | Yubel - Terror Incarnate | 5eebc57 | 2026-12-05 |
| 3232 | 1831 | 90829280 | Spirit of Yubel | 5eebc57 | 2026-12-05 |
| 3233 | 1832 | 47172959 | Yubel - The Loving Defender Forever | 5eebc57 | 2026-12-05 |
| 3234 | 1833 | 31764700 | Yubel - The Ultimate Nightmare | 5eebc57 | 2026-12-05 |
| 3235 | 1834 | 81003500 | Elemental HERO Necroid Shaman | 5eebc57 | 2026-12-05 |
| 3236 | 1835 | 40522482 | Skydive Scorcher | 5eebc57 | 2026-12-05 |
| 3237 | 1836 | 75141056 | Hero Mask | 5eebc57 | 2026-12-05 |
| 3240 | 1837 | 17732278 | Neo-Spacian Glow Moss | 338bd20 | 2026-12-05 |
| 3241 | 1838 | 17955766 | Neo-Spacian Aqua Dolphin | 338bd20 | 2026-12-05 |
| 3242 | 1839 | 54959865 | Neo-Spacian Air Hummingbird | 338bd20 | 2026-12-05 |
| 3243 | 1840 | 43237273 | Neo-Spacian Dark Panther | 338bd20 | 2026-12-05 |
| 3244 | 1841 | 80344569 | Neo-Spacian Grand Mole | 338bd20 | 2026-12-05 |
| 3245 | 1842 | 89621922 | Neo-Spacian Flare Scarab | 338bd20 | 2026-12-05 |
| 3246 | 1843 | 78734254 | Neo-Spacian Marine Dolphin | 338bd20 | 2026-12-05 |
