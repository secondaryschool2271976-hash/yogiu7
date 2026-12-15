# دليل استكمال المشروع للشات الجديد (AI Assistant Handoff & Master README)

> **تعليمات إلزامية لأي جلسة ذكاء اصطناعي جديدة (MANDATORY FIRST READ FOR NEW CHAT SESSIONS):**
> عند بدء أي محادثة جديدة على هذا المشروع، اقرأ هذا الملف بالكامل أولاً واتبع الخطوات المرتبة أدناه قبل إجراء أي تعديل.

---

## Lane measurement rules (mandatory, 2026-12-08)

A measurement is only worth the tree it ran on, and this repo runs 45 worktrees over one object store. Four rules:

1. **Measure only in a worktree you created yourself, at an explicit sha, detached** - `git worktree add --detach /tmp/<name> <sha>`. Never measure in a worktree that has a branch name checked out: the branch moves under you, and a lane that measures a stale checkout while calling it `build-100` reports a tree it never measured.
2. **State the sha and the harness md5 in every report.** The harness gate is a file md5 plus its line count, printed in the run trailer - not a git sha. A green without them cannot be compared with anything.
3. **`/tmp/data` is read-only shared state.** Nobody repacks it. A repack changes every other lane's measurement at once, and silently.
4. **One cell run at a time on this box.** Declare a long run before starting it: the harness refuses to start when another Godot is alive (`GODOT-GUARD before run: no other Godot process alive`), and two runs at once can block or disturb each other. Background runs are only for files too long for one call, and only when no other lane is running.

A stale checkout with a live branch name is the one way a lane can honestly report the wrong tree. If you find one, report it; do not move another lane's worktree, because it may hold staged work.

5. **A claim that a patch is or is not in a build is checked against the tree and the artifact, never relayed.** On 2026-12-14 a lane reported the notification bell as "ship has not committed it". It had been on main since `806e7748`, the four files were byte-identical to the patch's own added bodies, and the bell was inside both the 1.9.6 and 1.9.7 APKs. The claim was a belief about another lane's state, and it was false; it was relayed to the user before anyone opened the artifact. Any statement about what is in a build comes from the build: unzip it, hash it, list its files.
6. **Measure the diff that applies, not a worktree that cannot be rebuilt.** A patch that fails `git apply` on its own base is not evidence about anything: the numbers taken on it belong to a tree that exists nowhere in the repo. Apply the patch to a pristine copy of the tip, diff the result against the file the measurement ran on, and report the md5 of the file the numbers belong to alongside the numbers.
7. **A patch from a lane is checked against the tree before it is applied, and "already present" is not the same as "already present and current".** The newer-on-main case is the one that can do damage, because applying a stale copy reverts a marker that is invisible in the diff: a 2798 fixture relayed on 2026-12-14 would have deleted its own `expect_fail` key and turned a recorded known-red back into a broken cell. Diff the file, not just the path.
8. **Fetch before the first cell of a batch, and put the tip sha in the first line of the report.** A lane that clones once is measuring a tree nobody will ship: main moved three times in one hour on 2026-12-14 (`4ffea83d`, `f93e9899`, `90795a0f`), and a lane that cloned at the first of those reported a patch whose "before" md5 was main's driver three commits earlier. Its two facts were both true of its clone - the newer commit did not exist there, and the tip it saw was real - and both were false of origin. `git fetch` then `git rev-parse --short HEAD` in the report's first line costs a second and prevents the whole class.

### Known stale worktrees (2026-12-08 - do not move them)

- `/tmp/b98` has branch `build-100` checked out at `f80102ab` while `origin/build-100` is `0f0051c6`. It holds staged work (modified README, two deleted files, modified `extra_cards.json` and `arabic_cards.zip`), so it belongs to a lane mid-task. Its owner must move it; nobody else should reset it.
- `/home/sandbox/r` is clean, on `main` at `7b590da9` against `origin/main` `1e424d73`, untouched since 2026-12-06 22:04. It is the primary worktree: leave it, and read from origin instead.

A lane that measures either of these and then reports a branch name is reporting a tree it never measured.


## Online duel problems: reproduce them yourself first

When an online problem is reported, read [docs/online-duel-testing.md](docs/online-duel-testing.md) and reproduce it with the
headless harness (baseline versus patched) before asking the user to test. The file lists the data pack steps, Godot
version, commands, scenario kinds, the one-job-at-a-time RAM limit, and what is proven and not proven.

**Standing rule for card fixes (from the project owner):** every card fix must be actually tested after it is made, not only
parse-checked. Test it in these 5 modes, in this order: **1. Joey, 2. Yugi, 3. Kaiba, 4. Online, 5. the Test screen**.
In the report, say for each mode whether it was run, how (harness scenario, full client, or not possible here), and the result.

## Game data (for testing)

- [Download YU_GI_OH_DATA.pck](https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file)
- Testing tools and bug lessons: read `/REFERENCE.md` first.
- The launcher card gate check (`game/tests/launcher_card_gate_check.sh`, run by gateset as LAUNCHERCARDGATE) needs a REAL game data folder with `inventory.json` inside it, e.g. `DATA=/tmp/data_full/data` and `{"games":{"yugi":{},"kaiba":{},"joey":{}}}` written to `inventory.json` in that folder. `inventory.json` ALONE IS NOT ENOUGH: with a folder holding only that file `Game.open_launcher()` does not open, `Game._screen` stays null, the probe dies on `scr._logos[0]` and the process HANGS instead of failing - a 90-second timeout with no output. With the real pack it runs in about 11 seconds. gateset takes the folder from `LAUNCHER_GATE_DATA` (default `/tmp/data`) and prints VOID with that reason when the folder is missing.

## 1. خطوات العمل الإلزامية بالترتيب عند بدء أي مهمة جديدة

1. **الخطوة الأولى — قراءة ملفات المراجع الموثقة:**
   - اقرأ هذا الملف (`/README.md`) والملف التفصيلي للمستودعات:
     - `/Yu-Gi-Oh-Power-of-Chaos-Remake-main/docs/EXTERNAL_REPOSITORIES_REFERENCE.md`
     - `/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/assets/cards/repositories_reference.json`
2. **الخطوة الثانية — تحديد المستودع المرجعي الأكثر إفادة:**
   - **المستودع رقم 1 الأكثر إفادة والأولوية القصوى:** هو **`ProjectIgnis/CardScripts`** (`https://github.com/ProjectIgnis/CardScripts`).
   - **لماذا هو الأكثر إفادة؟** لأن قاعدة بيانات مشروعنا (`/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/assets/cards/extra_cards.json`) تحتوي بالفعل على جميع بيانات الـ 630 بطاقة الإضافية (`2500..3129`) من `YGOJSON` (بما فيها الأسماء والوصف بـ 7 لغات منها العربية، الإحصائيات، الصور المحلية `.webp`، وحقل `"password"` المكون من 8 أرقام الرسمية لكل بطاقة). كل `"password"` يطابق مباشرة ملف `c<password>.lua` في مستودع `ProjectIgnis/CardScripts`، والذي يشرح برمجياً شروط التفعيل (`SetCondition`)، التكلفة (`SetCost`)، الأهداف (`SetTarget`)، والتنفيذ (`SetOperation`).
3. **الخطوة الثالثة — فحص الملفات المتأثرة في المحركين (Core + Joey):**
   - اللعبة تعمل بمحركين داخل Godot 4.7:
     - **محرك Core (يوجي وكايبا، وبديل جوي الاحتياطي):** `/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/duel/core/` (`duel.gd`, `duel_port_a.gd`..`duel_port_o.gd`).
     - **محرك Joey الأصلي:** `/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/duel/joey/` (`joey_engine.gd`, `joey_port_a.gd`..`joey_port_zs.gd`).
     - **منظومة التأثيرات المخصصة الموحدة للمحركين:**
       - الموزع الرئيسي: `game/duel/core/custom_card_effects.gd`
       - العمليات والأنيميشن الموحدة: `game/duel/core/custom_duel_ops.gd`
       - الفخاخ المخصصة (97 بطاقة): `game/duel/core/custom_effects_traps.gd`
       - السحر المخصص (146 بطاقة): `game/duel/core/custom_effects_spells.gd`
       - الوحوش المخصصة 1 (`2500..2799`، 184 بطاقة): `game/duel/core/custom_effects_monsters_1.gd`
       - الوحوش المخصصة 2 (`2800..3129`، 162 بطاقة): `game/duel/core/custom_effects_monsters_2.gd`
       - الدمج والطقوس الإضافية: `game/duel/core/extra_card_effects.gd`
4. **الخطوة الرابعة — الالتزام بقواعد Godot 4.7 الصارمة:**
   - **منع استخدام `:=` مع قيم `Variant` غير محددة النوع** (مثل فهرسة القواميس `dict["key"]` أو `dict.get(...)` أو خصائص `duel.m` غير المحددة النوع)؛ استخدم دائماً أنواعاً صريحة مثل `var x: int = int(...)` أو `var x = ...` حتى لا يفشل بناء الأندرويد (`Godot 4.7.2 --headless --editor --import`).
   - **التحقق من وجود الدوال في سلسلة الوراثة:** قبل استدعاء أي دالة `f5xxxxx` داخل `joey_port_*.gd` أو `duel_port_*.gd`، تأكد من وجودها في `joey_decl.gd` أو `duel_decl.gd`، أو استخدم دوال `CustomDuelOps` الموحدة (`CustomDuelOps.pile_count`, `CustomDuelOps.pile_idx`, `CustomDuelOps.zone_idx`, إلخ).
   - **حماية البطاقات الأصلية (`0..2499`):** لا تغير تأثيرات البطاقات الأصلية؛ `CustomCardEffects.handles(cid)` يجب أن يظل مقيداً بـ `cid >= 2500`.
5. **الخطوة الخامسة — تشغيل اختبارات التحقق قبل إنهاء أي تعديل:**
   - شغّل دائماً حزمة الاختبارات الآلية:
     ```bash
     python3 -m unittest Yu-Gi-Oh-Power-of-Chaos-Remake-main/tools/tests/test_ygojson_and_extra_effects.py -v
     ```

---

## 2. قائمة المستودعات المرجعية المعتمدة في المشروع

| # | اسم المستودع / المصدر | الرابط | الأهمية والغرض في مشروعنا |
|---|---|---|---|
| **1** | **Project Ignis / EDOPro (`CardScripts`)** *(الأكثر إفادة)* | `https://github.com/ProjectIgnis/CardScripts` | **المرجع البرمجي الأول:** يحتوي على سكريبتات `Lua` (`c<password>.lua`) لأكثر من 13,000 بطاقة، ويُستخدم لمطابقة وإصلاح منطق تأثيرات البطاقات وشروط تفعيلها بدقة 100% داخل `custom_effects_*.gd`. |
| **2** | **Project Ignis (`BabelCDB`)** | `https://github.com/ProjectIgnis/BabelCDB` | قواعد بيانات `SQLite` (`.cdb`) لنصوص التأثيرات وأسماء البطاقات وأرقامها الرسمية المقترنة بسكريبتات `CardScripts`. |
| **3** | **YGOJSON (`iconmaster5326/YGOJSON`)** | `https://github.com/iconmaster5326/YGOJSON` | قاعدة بيانات JSON المجمعة (فرع `aggregate`) التي استُخدمت لبناء بيانات الـ 630 بطاقة الإضافية في `game/assets/cards/extra_cards.json`. |
| **4** | **YGOPRODeck JSON API v7** | `https://db.ygoprodeck.com/api/v7/cardinfo.php` | ملف JSON شامل لبيانات وصور البطاقات. **ملاحظة مهمة:** يجب دائماً حفظ الصور محلياً داخل المشروع وعدم سحبها مباشرة من الرابط أثناء اللعب لتجنب حظر الـ IP. |
| **5** | **Spine2D-Master-Duel (`zeak6464/Spine2D-Master-Duel`)** *(مركون حاليا)* | `https://github.com/zeak6464/Spine2D-Master-Duel` | عارض ويب (HTML + Spine Player 4 + خادم `server.py`) لانيميشن بطاقات Yu-Gi-Oh! Master Duel المستخرجة: مجلد `spines/` فيه 1604 مجلد (حوالي 1.66 جيجا)، **247 منها فقط** فيها ريج Spine كامل (`P<id>JS.json` + atlas + png) والباقي صور PNG مفردة. **يحتوي على إكسوديا:** المجلد `C4027` هو Exodia the Forbidden One، بريج من 24 عظمة (رأس ويدان وأربع عظام سلسلة وعين) و23 طبقة وأنيميشن واحد مدته 5.47 ثانية (اسم البطاقة من جدول Master Duel ids طرف ثالث وليس من المستودع؛ عدد المجلدات والريجات مقيس من شجرة المستودع). **لا يحتوي** على كود شبكة ولا توقيت دويل ولا تأثيرات بطاقات. **بدون ترخيص**؛ الأصول ملك Konami من Master Duel (خطر ترخيص)، وأسلوبها الفني مختلف عن شكل PoC. **الحالة:** مركون الى ما بعد الانتهاء من تحسين زمن الاستجابة اونلاين، والمستخدم يريد بعدها بطاقات متحركة منه. لا تنسخ منه شيئا للمشروع قبل قرار المستخدم. |

---

## 3. جدول أرقام الفصائل والعناصر في محرك Power of Chaos

عند مراجعة أو كتابة أي تأثير في `custom_effects_*.gd`:
- **العناصر (`CustomDuelOps.monster_attr`):**
  - `1`: LIGHT (ضوء) | `2`: DARK (ظلام) | `3`: WATER (ماء) | `4`: FIRE (نار) | `5`: EARTH (أرض) | `6`: WIND (رياح) | `7`: DIVINE (إلهي)
- **الفصائل (`CustomDuelOps.monster_race`):**
  - `1`: Dragon | `2`: Zombie | `3`: Fiend | `4`: Pyro | `5`: Sea Serpent | `6`: Rock | `7`: Machine | `8`: Fish | `9`: Dinosaur | `10`: Insect | `11`: Beast | `12`: Beast-Warrior | `13`: Plant | `14`: Aqua | `15`: Warrior | `16`: Winged Beast | `17`: Fairy | `18`: Spellcaster | `19`: Thunder | `20`: Reptile | `24` (`0x18`): Divine-Beast

## Ready-made ladder decks and their validator (2026-12-10)

`game/tools/build_new_ladder_decks.py` composes the 96 ready-made ladder decks in `game/assets/decks/new_ladder.json`, and `tests/new_ladder_validate.tscn` checks them in the client. The validator reports fails=26 against the merged pack: 24 are ORIG for original ladder deck files that are not in the pack, and 2 are PICK failures that also fail on the base registry. Neither is evidence of a broken pack.
