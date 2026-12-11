<p align="center">
  <img src="game/assets/icons/launcher.svg" width="112" height="112" alt="PoC Remake icon">
</p>

# Yu-Gi-Oh! Power of Chaos Remake

> **🤖 دليل استكمال المشروع للشات الجديد (AI Assistant Handoff & Repositories Guide — اقرأ هذا القسم أولاً):**
>
> **أولاً: خطوات العمل الإلزامية بالترتيب لأي شات جديد:**
> 1. **استخدام المستودع المرجعي الأكثر إفادة (`ProjectIgnis/CardScripts`):**
>    - الرابط: `https://github.com/ProjectIgnis/CardScripts`
>    - **لماذا هو الأكثر إفادة؟** لأن قاعدة بيانات مشروعنا (`game/assets/cards/extra_cards.json`) تحتوي بالفعل على جميع بيانات الـ 630 بطاقة الإضافية (`2500..3129`) من `YGOJSON` (الأسماء والوصف بـ 7 لغات منها العربية، الهجوم، الدفاع، الصور المحلية `.webp`، وحقل `"password"` المكون من 8 أرقام لكل بطاقة). كل `"password"` يطابق مباشرة ملف `c<password>.lua` في مستودع `ProjectIgnis/CardScripts`، والذي يشرح برمجياً شروط التفعيل (`SetCondition`)، التكلفة (`SetCost`)، الأهداف (`SetTarget`)، والتنفيذ (`SetOperation`).
> 2. **قائمة المستودعات والمصادر المرجعية المعتمدة في المشروع:**
>    - **1. `ProjectIgnis/CardScripts` (الأكثر إفادة — منطق التأثيرات بلغة Lua):** `https://github.com/ProjectIgnis/CardScripts`
>    - **2. `ProjectIgnis/BabelCDB` (قاعدة بيانات SQLite للنصوص والأرقام الرسمية):** `https://github.com/ProjectIgnis/BabelCDB`
>    - **3. `iconmaster5326/YGOJSON` (قاعدة بيانات JSON المجمعة — فرع `aggregate`):** `https://github.com/iconmaster5326/YGOJSON`
>    - **4. `YGOPRODeck JSON API v7` (بيانات وصور البطاقات):** `https://db.ygoprodeck.com/api/v7/cardinfo.php` *(تنبيه: يجب دائماً حفظ الصور محلياً داخل المشروع وعدم سحبها من الرابط مباشرة أثناء اللعب لتجنب حظر الـ IP)*.
>    - **5. `duelists-unite/omega-releases` (مرجع إصدارات YGO Omega من Duelists Unite):** `https://github.com/duelists-unite/omega-releases` — الصفحة الرئيسية: `https://duelistsunite.org/` *(مرجع استشارة فقط؛ راجع الترخيص قبل نسخ أي كود أو بيانات)*.
>    - **6. `Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake` (مرجع Power of Chaos Remake):** `https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake` *(مرجع استشارة فقط؛ راجع الترخيص قبل نسخ أي كود أو بيانات)*.
> 3. **خريطة ملفات المحركين (Core + Joey) وتأثيرات البطاقات:**
>    - الموزع الرئيسي للتأثيرات المخصصة (`cid >= 2500` فقط لحماية البطاقات الأصلية `0..2499`): `game/duel/core/custom_card_effects.gd`
>    - العمليات والأنيميشن الموحدة للمحركين: `game/duel/core/custom_duel_ops.gd`
>    - تأثيرات الفخاخ المخصصة (97 بطاقة): `game/duel/core/custom_effects_traps.gd`
>    - تأثيرات السحر المخصصة (146 بطاقة): `game/duel/core/custom_effects_spells.gd`
>    - تأثيرات الوحوش المخصصة 1 (`2500..2799`، 184 بطاقة): `game/duel/core/custom_effects_monsters_1.gd`
>    - تأثيرات الوحوش المخصصة 2 (`2800..3129`، 162 بطاقة): `game/duel/core/custom_effects_monsters_2.gd`
>    - قواعد الدمج والطقوس الإضافية: `game/duel/core/extra_card_effects.gd`
>    - أرقام العناصر في المحرك (`CustomDuelOps.monster_attr`): `1`=LIGHT, `2`=DARK, `3`=WATER, `4`=FIRE, `5`=EARTH, `6`=WIND, `7`=DIVINE.
>    - أرقام الفصائل في المحرك (`CustomDuelOps.monster_race`): `1`=Dragon, `2`=Zombie, `3`=Fiend, `4`=Pyro, `5`=Sea Serpent, `6`=Rock, `7`=Machine, `8`=Fish, `9`=Dinosaur, `10`=Insect, `11`=Beast, `12`=Beast-Warrior, `13`=Plant, `14`=Aqua, `15`=Warrior, `16`=Winged Beast, `17`=Fairy, `18`=Spellcaster, `19`=Thunder, `20`=Reptile, `24`=Divine-Beast.
> 4. **قواعد البناء الصارمة (Godot 4.7 & CI Audit):**
>    - لا تستخدم `:=` مع قيم `Variant` غير محددة النوع في GDScript.
>    - لا تضف ملفات جديدة غير مدرجة في `tools/prepare_public.py` حتى لا يفشل فحص `python tools/build_windows.py --audit`.
>    - شغّل دائماً اختبارات التحقق قبل إنهاء أي مهمة: `python3 -m unittest tools/tests/test_ygojson_and_extra_effects.py -v`.

**English** | [Español](README.es.md)

[![Download EXE for Windows](https://img.shields.io/badge/Download_EXE-Windows-2ea44f?style=for-the-badge)](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/releases/download/v0.1.0-alpha.43/PowerOfChaos.exe)

[![Download Android APK](https://img.shields.io/badge/Android-APK-3DDC84?style=for-the-badge)](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/releases/download/v0.1.0-alpha.43/PowerOfChaos-Android.apk)

**Direct download · Windows · v0.1.0-alpha.43 preview · No ZIP required**

**Bring your Power of Chaos games together in one modern Windows launcher.**

**New in alpha.43.** The launcher now mutes completely. This update also fixes lingering damage numbers after Kuriboh, stray fusion markers, and effects that reveal the opponent's hand. [Release notes](RELEASE_NOTES.md)

## Contents

- [Why use it?](#why-use-it)
- [Launcher settings](#launcher-settings)
- [Your ISO → PC or Android APK](#your-iso--pc-or-android-apk)
- [Launcher screenshots](#launcher-screenshots)
- [What is this remake?](#what-is-this-remake)
- [Get started on Windows](#get-started-on-windows)
- [How it works](#how-it-works)
- [Compatibility and current limits](#compatibility-and-current-limits)
- [Languages and voice packs](#languages-and-voice-packs)
- [Run from source](#run-from-source)
- [Automatic Windows builds](#automatic-windows-builds)
- [Project status and notices](#project-status-and-notices)
- [Build your Android APK](#build-your-android-apk)

## Why use it?

- **PC or Android from the same launcher.** Prepare your games for Windows, or get the public Android APK together with a private resource pack. Import the pack once on Android and keep it through app updates.
- **Joey network duels without DirectPlay.** Modern LAN networking replaces the legacy Windows component. Connections have been tested between PC and PC, and between PC and Android.
- **Portable.** Keep the EXE and its **`PoC Data`** folder together: your resources, saves and settings travel with them.
- **Lighter game resources.** Lossless WebP images and OGG audio reduce storage; the tested Yugi library takes about **44% less space** than its uncompressed converted version. Savings vary by game and edition.
- **16:9 decorative side panels.** Widescreen decorations surround the original 4:3 duel area in the supported Yugi, Kaiba and Joey views, each with its own background.
- **All three games in one place.** Yugi the Destiny, Kaiba the Revenge and Joey the Passion share one launcher. Import just one to start and add the others whenever you want.
- **Shared collection, separate decks.** Keep your cards across games with the original compatibility: Yugi uses its own catalog, Kaiba also uses Yugi cards, and Joey uses all three. Each title keeps its active deck.
- **Choose your pace and display.** Select 30 FPS, 60 FPS or your display refresh rate, choose stretched, original 4:3 or decorative backgrounds, and play at normal or 2× speed.
- **Optional quick play in all three games.** Skip character scenes, voices and scene wipes while keeping music and sound effects. [See launcher settings](#launcher-settings).
- **The same play options on Android.** Aspect, FPS, simulation speed, quick play and improved Spanish card text accompany the existing touch controls, scrolling, dragging and tribute selection.

## Launcher settings

Open the **gear** in the launcher to choose how you play:

| Setting | Options |
|---|---|
| Aspect | **Stretched** fills the window; **Original, no background** keeps 4:3 with black bars; **Overlay** adds each game's decorative duel background around the original 4:3 area. |
| FPS | **30**, **60**, or **Display**, which follows the current monitor's refresh rate. |
| Simulation | **Normal** or **2×**. Simulation speed is independent of the FPS limit. |
| Quick play | Skip character introductions, outros, portrait reactions, spoken lines and scene wipes in **Yugi, Kaiba and Joey**. Music and sound effects remain enabled. |
| Improved card translations | **Original** or **Improved (ES)**: Spanish names and descriptions for all **771 cards**, using public community sources and adaptations that preserve the original effects. |

**Default settings:** display refresh rate, normal simulation speed and quick play off.

Preferences are remembered between launches. Quick play is optional and starts **off**;
turn it off to restore the original presentation. The launcher opens maximized from
the start, and you can still resize the window or use **F11 / Alt+Enter** for fullscreen.

**Improved card translations** is optional and starts **off**. It covers Spanish names and descriptions for all **771 cards** across the three games, using public community databases with reviewed adaptations for the original English effects. Menus and game rules stay as they are; this is a community improvement, not an official translation pack.

Enable it with an internet connection to prepare the local pack. The first download is approximately **110 MB**; afterward the texts work offline. Opening the launcher does not start downloads. If preparation fails, imported texts remain available. Turn the option off at any time to restore them.

## Your ISO → PC or Android APK

Select your ISO images or installed game folders, then choose:

- **Build** appears after selecting an ISO or folder and prepares the games for Windows.
- **Android → Create .pck** prepares a private **`.pck` resource pack** made from your games, saved with its validation receipt in **`PoC Data/android/pck/`**. Already prepared games can also be reused.
- **Android → Download APK** downloads this version's public Android APK from GitHub.

**Android setup is handled by the launcher.** The public APK is built and signed by GitHub Actions; the launcher prepares the resource pack locally. No account, Android SDK, JDK, signing-key setup or author signing key is needed for this normal workflow. Install the APK, open it and select your `.pck` once. Later compatible updates keep those resources and your saves. [Prepare your Android files](#build-your-android-apk).

Your ISO images and converted resources stay on your computer; no original game data is included in the download. Joey's networking has been tested between **PC and PC**, and between **PC and Android**. This is still an alpha: feedback, bug reports and testing on other editions and devices are welcome.

## Launcher screenshots

**Your library, with all three games prepared (English interface)**

![English launcher with Yugi, Kaiba and Joey ready to play](docs/images/launcher-library-en.png)

**Import your resources and choose PC extraction or Android APK creation**

![English import screen with ISO and folder selection](docs/images/launcher-import-en.png)

The screenshots show the Windows launcher. Game logos appear after importing your own compatible copies.

## What is this remake?

Yu-Gi-Oh! Power of Chaos Remake is an experimental Godot reimplementation of the engine behind **Yugi the Destiny, Kaiba the Revenge, and Joey the Passion**. It aims to preserve the original games' rules, presentation and feel while making them easier to launch and maintain on modern PCs.

You provide a compatible copy of the game you want to play. The launcher reads its resources locally and prepares them for the new engine. **One game is enough to get started.** You can add the other two later.

> **Early preview:** development and compatibility testing are ongoing. This is not a finished, fully faithful replacement for every original release.

### More launcher features

- **One launcher for three games.** Open an imported game by clicking its logo, or add another from the same menu.
- **One Windows executable.** The packaged launcher includes Godot, the local converter and 7-Zip. Players do not need to install those tools separately.
- **Start with the game you own.** Import Yugi, Kaiba or Joey independently; the other two are optional.
- **Use an ISO or an installed game folder.** Supported disc images are read as archives without running their installers or original game executables.
- **A portable game folder.** Resources, saves, preferences, conversion tools and temporary extraction files stay in **`PoC Data` beside the EXE**. Move the EXE and that folder together.
- **Smaller resource storage.** Images use pixel-exact lossless WebP when smaller; music and longer voices use OGG Vorbis. Very short effects remain WAV, as in the Android optimization process.
- **Keep your files local.** Your disc images, extracted resources and saved games are not uploaded to GitHub or a conversion service.
- **Add games without starting over.** Later imports preserve previously prepared games and existing remake saves.
- **Choose your language.** The launcher offers English, Spanish, German, French, Italian and Japanese, selects a supported system language on first use and remembers your preference.
- **A launcher made for this project.** Original launcher music, gold-accented controls, a custom application icon, volume settings and quick access to your games.
- **A maintainable engine.** Gameplay runs in Godot rather than by patching or launching the original Windows executables. Original resources are supplied separately by each player.

"Remake" refers to the engine reconstruction. It does not mean the original card illustrations, voices or music have been redrawn or re-recorded.

## Get started on Windows

1. [Download **`PowerOfChaos.exe`** directly](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/releases/download/v0.1.0-alpha.43/PowerOfChaos.exe). Development builds are also available in [Actions](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/actions/workflows/build-windows.yml).
2. Put the EXE in a folder where you want to keep the launcher and its saves, then open it.
3. In **ADD YOUR RESOURCES**, move over the game you want to add and choose **ISO** or **Folder**.
4. Select a compatible disc image or installed game folder, then click **Build** and wait for conversion to finish.
5. Click the prepared game's logo to play. The remaining games can be added later from the same screen.

The download is a single EXE; no installation wizard is required. The first import extracts and verifies the bundled conversion tools in `PoC Data/tools/`. Opening the menu does not wait for that extraction.

GitHub may package Actions artifacts in a ZIP. Release downloads expose the EXE directly.

### What you need

- A Windows PC capable of running Godot's OpenGL compatibility renderer.
- A compatible copy of at least one original game.
- Enough free disk space for the converted resources and temporary extraction files.

An installed game folder must contain `Data.dat`, `Voice.dat`, `Region.dat` and the corresponding original executable. Some third-party installers unpack `Data.dat` into a `data` folder of loose files; that layout is accepted too. The executable is read to obtain supported engine tables; it is not launched.

Yugi the Destiny supports the European/Spanish and US editions. For the original US release (165 cards), select the Yugi disc or ISO. When prompted for the December 2003 update, select the US Kaiba the Revenge disc or ISO. The importer prepares Yugi automatically from both discs. If Yugi is already updated, select its installation folder. Kaiba the Revenge and Joey the Passion support their English editions.

## How it works

```text
Your ISO or installed game folder
                |
       Local validation and extraction
                |
       Converted resources on your PC
                |
          Godot game engine
```

The distributed EXE contains the launcher, engine code and conversion tools. Original game binaries, card artwork, voices and in-game music are not distributed with it. They are read from the copy you select and converted locally.

Conversion works in a temporary directory inside `PoC Data`. It validates and compresses the new library before switching it into `PoC Data/resources/`. When adding a game, it uses the existing library as its base and retires the superseded generated copy after a successful switch. Original disc images, installed game folders and saves are not overwritten.

The importer validates supported executable profiles and rejects unsupported revisions. It also rejects damaged or truncated disc images. It does not download missing game resources.

### Where files are stored

| Files | Location relative to the EXE |
| --- | --- |
| Converted WebP/OGG resources and engine data | `PoC Data/resources/` |
| Remake saves | `PoC Data/saves/` |
| Launcher settings | `PoC Data/content.cfg` |
| Bundled conversion tools and licenses | `PoC Data/tools/` |
| Temporary extraction files | `PoC Data/temp/` and transient staging directories inside `PoC Data/` |
| Last import error report | `PoC Data/import-last-error.log` |

Import failures show the affected game, source file or folder, stage and cause. Use **Copy details** or **Open log** in the error dialog, and **View error** to reopen it. General conversion, compression or write failures identify their stage without blaming an ISO without evidence.

Keep **`PowerOfChaos.exe` and `PoC Data` together** when moving or backing up the game. The launcher uses relative resource paths, so moving the pair to another folder or drive does not require importing again. Choose a writable folder; if it is read-only, the launcher asks you to move it instead of silently storing games elsewhere.

When upgrading in the same folder, the launcher copies existing adjacent `saves/` into `PoC Data/saves/` without replacing newer portable saves. It also migrates the older application preferences and prepares a compact local copy of the previous imported library. Migration keeps the old source intact until the new library is verified. If upgrading to a different folder, copy your previous `saves/` beside the new EXE before its first run, or move an existing `PoC Data` folder with it.

## Compatibility and current limits

The launcher checks GitHub releases on startup. The circular **update** button next to the power button appears only when a newer version is detected. The footer shows your version, update status, GitHub and license links. You can download an update and restart from the launcher: SHA-256 is verified before replacing only the EXE, preserving `PoC Data`. Downloads can be canceled. If replacement or process launch fails, the helper attempts to restore the previous EXE; diagnostics are saved in `PoC Data/updates/last-update.log`. Alpha/beta builds also follow previews; stable builds stay on stable releases. Windows, an internet connection and a writable EXE folder are required.

This preview targets **Windows PC**. Other platforms are not part of this release workflow.

The current development checks cover:

| Game | Import sources checked | Engine checks |
| --- | --- | --- |
| Yugi the Destiny | Compatible ISO and installed folder | Independent title and normal-duel startup |
| Kaiba the Revenge | Compatible ISO and installed folder | Independent title and normal-duel startup; supported executable profiles normalized without requiring Yugi |
| Joey the Passion | Compatible ISO and installed folder | Independent title and normal-duel startup |

Compatible ISO images of all three games have been imported; truncated images are rejected with details identifying the affected game. Support for other revisions and regions is still expanding.

Gameplay, AI, presentation and timing are under active comparison with the originals. Passing these checks does not certify every duel or every card interaction. Please report the game, edition, import source and steps needed to reproduce a problem; do not attach original game files to issues.

Field Spell backgrounds follow the game being played. The Yugi pack ships seven terrains (`normal`, `mori`, `kouya`, `yama`, `sougen`, `umi`, `yami`); a Field Spell that selects a terrain above those - Fallen Paradise and Fallen Paradise of the Sacred Beasts at 7, Wedju Temple at 11, Array of Revealing Light at 12, Pandemonium at 13 - falls back to `fie_normal` when its own background image is not present. That fallback is silent by design: a plain field is a valid background, so a missing custom image shows as an ordinary field rather than as an error. If a Field Spell leaves the field looking plain, check `assets/field_art/fie_custom_<id>.jpg` and the terrain row in `CUSTOM_FIELD_TERRAIN` before looking anywhere else.

Supported original MSI/CAB discs are extracted with bundled 7-Zip. Inno Setup media require `innoextract` on `PATH`; other unsupported installers should be installed separately before selecting their installed folder.

## Languages and voice packs

The language selector controls the launcher and the game's available text resources. Availability depends on the imported edition. `Data.dat` can differ between regions and revisions; the importer does not assume every release has identical data.

Voice packs are detected from the supplied `Voice.dat`. Switching language uses the matching installed dub when available, otherwise the primary imported dub remains in use. Selecting a language does not download its voices.

Open **Import more resources**, choose the game and select its `Voice.dat` with **Import voices**. If you have selected an ISO or folder, click **Build** to import them together. For an already prepared game, voice import starts when you select the file. The source tools can do the same:

```powershell
python -m pocx.import_games --base "existing-data" --voice "joey=C:\My Joey Copy\Voice.dat" --out "new-data"
```

Use a new output directory for manual imports. The launcher manages its own atomic in-place updates. Two different voice packs for the same game and language are rejected as a conflict rather than silently replacing one another.

The same menu imports `.ydc` decks into the shared library and `.ydr` replays into the selected or detected game. It also restores the original `Common/system.dat` or the remake’s `system.json`, including the unlocked collection and progress. Replacing a file requires confirmation, and the launcher backs up the active save before replacing it.

## Run from source

Development requires **Godot 4.7.2** and **Python 3.12 or newer**. The Windows build workflow uses Python 3.13.

```powershell
git clone https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake.git
cd Yu-Gi-Oh-Power-of-Chaos-Remake
python -m pip install ./tools
godot --editor --path game
```

Run `game/project.godot` from the editor. Start with an ISO or installed folder, just as in the packaged launcher. If Python is in a virtual environment, launch Godot from a shell with that environment activated.

Source-based imports need 7-Zip available through `PATH` or its usual Windows installation location. The distributed EXE already includes it and the audio encoder; FFmpeg is not needed for normal imports.

Synthetic importer checks do not require original game resources:

```powershell
$env:PYTHONPATH = "tools"
python -m unittest discover -s tools/tests -p "test_*import.py" -v
```

## Automatic Windows builds

Shared code changes require an Android parity review before publication; see the [Android release procedure](docs/ANDROID_UPDATES.md).

Each release includes [English change notes](RELEASE_NOTES.md) describing its improvements and fixes.

[Launcher Windows](https://github.com/Johanfer12/Yu-Gi-Oh-Power-of-Chaos-Remake/actions/workflows/build-windows.yml) builds from the public sources:

- Pushes to `main` and pull requests generate a Windows build.
- The workflow can also be started manually.
- Tags beginning with `v` generate a GitHub prerelease containing the EXE, its SHA-256 checksum and a build manifest.

Each build checks the source file policy, runs synthetic importer tests, creates a clean export project, bundles the local converter and verifies the embedded tools. Game resources are not required by the build and are not included in it.

Installed copies can check and download new releases with the update button; replacement and restart require confirming the update.

## Project status and notices

PoC Remake is an independent, unofficial project. It is not affiliated with or endorsed by the original games' publishers or rights holders. Game names identify compatible titles; their assets and trademarks remain with their respective owners.

The launcher theme, the three external duel backgrounds and the custom application icon belong to this project. The pending-game frames include vector outlines derived from the original logos; the original logo images are loaded only after importing a user's copy.

The source includes work derived through reverse engineering. Its provenance and project-wide licensing remain under review; no blanket license for the repository has been assigned. Publishing the sources does not license the original games or grant rights to redistribute their assets.

Third-party components retain their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and **Licenses** in the packaged launcher for the bundled engine and tool notices, including the matching 7-Zip source archive.

## Build your Android APK

1. Select your ISO images/folders or reuse the library already prepared for PC.
2. Open **Android → Create .pck**. The launcher downloads Godot's resource packer when needed, verifies its SHA-256 checksum and prepares your private resources locally. It opens **`PoC Data/android/pck/`**, containing the **`.pck`** and a JSON validation receipt.
3. Click **Download APK** to get this version's public APK from GitHub. Copy both the APK and PCK to your Android device.
4. Install the APK. At first launch, choose **Select .pck resource pack** and select that PCK. Import it once; the app keeps its own copy alongside your saves.
5. **Adding another game later** (for example Kaiba after Yugi): add it in the PC launcher and click **Create .pck** again; the new pack includes every prepared game. Copy it to the device, then in the Android launcher open **Settings → Save data → Import .pck…**, select it and reopen the app. Your saves and settings are kept.

The normal workflow needs no account, SDK, JDK, Android Studio or personal signing key. The APK is the same public, consistently signed application for every player; the private PCK contains the resources from your games and is never uploaded. Original game resources and the author's signing key are not included in the public download. Initial preparation requires internet and free space; downloaded tools are reused.

Android keeps the same display and play settings as PC, including optional improved Spanish names and descriptions for all 771 cards. Touch controls include scrolling, dragging and native selection of one or two tribute monsters.

### Android updates and existing installations

Use the update button in the Android launcher: from alpha.19 it downloads and verifies the APK inside the app and opens Android's installer, where you confirm the update. The first time, Android asks you to allow installs from Power of Chaos. **Update the installed app without uninstalling it** to retain its private resource pack, preferences and saves. If the in-app download fails, the APK download opens in your browser instead.

For an older installation, prepare your resource PCK from PC before switching to the public APK. If its signing key differs, Android cannot install it as an update. You can uninstall the old app if you accept losing its app data, then install the public APK and import your PCK once. Future compatible public updates keep your resources and saves without repeating that import.

Advanced users who need to retain a differently signed installation can keep their original key and optional `android-builder.json` configuration to produce matching updates. The public updater reports a signing mismatch instead of replacing the app. Saves remain in that installation while it is updated without uninstalling.

Everything stays inside the data folder:

| Android content | Location |
| --- | --- |
| Reusable tools and bundled sources | `PoC Data/android/tools/` |
| Private PCK and JSON validation receipt | `PoC Data/android/pck/` |
| Build logs and validation reports | `PoC Data/android/builds/` |
| Existing custom-build signing key, when used | `PoC Data/android/signing/debug.keystore` |

The APK is copied unchanged only after its pinned checksum and the private PCK's validation receipt match. Failed preparation leaves no incomplete installable pair. Temporary converted resources are removed without modifying your PC library. Failures show details and retain `PoC Data/apk-last-error.log`. Back up `PoC Data` with the EXE, especially any existing custom-build signing key.

Joey connections have previously been tested PC↔PC and PC↔Android. The new import and update workflow has been validated on the build computer; it has not yet been verified on a physical Android device. Engine fidelity and support for other configurations are still in development.

For developers, `tools/configure_android_builder.py --help` allows an optional custom toolchain and Android checkout through `android-builder.json`. The distributed EXE handles its normal setup inside the launcher.

## Designation coverage: Fiber Jar, Dark Cat and the Dark Sanctuary batch (2026-12-07)

Tree A = harness branch at `f3c7dad` (label 0.1.0-Abdo.94), driver `14e14194`. Tree B = shipping build `a6a2a070` (label
0.1.0-Abdo.113), full pack at `/tmp/data2/data`. Every verdict below names its tree. The six fixtures of this section are on
the tip; the two corrections that follow them are separate patches (`0005` the Sanctuary boards, `0006` the spirit reader).

**`des_2770_all.json` (tree A, GREEN, 9 asserts; control CONTROL OK).** Fiber Jar: "each player shuffles all cards from
their hand, field, and Graveyard into the Deck, then draws 5 cards". `seed_deck40` makes each player's pool exactly 40 by
construction (measured before: P0 hand 5 field 1 gy 1 deck 33; P1 hand 3 field 2 gy 1 deck 34), so the rule is asserted as
both fields empty, both graves empty, both hands 5, both decks 35 = 40 shuffled in, 5 drawn. No per-card location is
asserted: the 5 drawn come out of the shuffled deck, so "2530 is in the deck" is a claim about the shuffle order rather
than about the card - on the first run 2530 and 195 were drawn into the hand and the counts still conserved 40 per player.
The control flips 37 Summoned Skull (Normal) face-down in the same zone and reds every key except `p0.hand.count`, which is
5 both before and after on this board; P0's draw is carried by `p0.deck.count` 33 -> 35. W04 fires four times because these
are hand and deck counts; under `seed_deck40` the 35/5 pair follows from the card text, not from `_filler()`.

**`des_2900_all.json` (tree A, GREEN, 6 asserts; control CONTROL OK; answer-variant GREEN).** Dark Cat with White Tail:
"return 2 Monster Cards on your opponent's side of the field and 1 Monster Card on your side". The board gives p1 exactly 2
monsters and p0 only the flipped Dark Cat, so there is no legal choice and all three must go: both p1 monsters are in p1's
hand, Dark Cat is in p0's hand, both fields empty. The dialog "Choose the target" opens (2 buttons) and is answered;
answering 1 and answering 0 both leave the six keys true, which is the correct result for a board with nothing to choose
between. The surplus board - p0 controlling a second monster, where a real choice exists - is NOT built: it needs the
picker port to mean anything.

**`ds_neg.json` (tree B, landed).** a1/a2: Spirit Message N offered at Destiny Board stage 0, which wants I - GREEN (4
asserts: nothing placed, S/T zone 6 empty, N still in hand, no replacement prompt) and its pair a2, the same board and act
with I in hand - GREEN (9 asserts: I in Monster Zone 0 with ATK 0, DEF 0, Fiend, DARK, Level 1, S/T zone 6 empty, the hand
lost it, and the prompt opened - the log prints its literal text). b0/b1/b2: b0, the same Spirit Message placed as a trap
monster WITHOUT the sanct mark and with no Dark Sanctuary on the field, is destroyed - GREEN. b1, the same card WITH the
mark and still no Dark Sanctuary, SURVIVES - **RED, and that red is the finding**: the immunity is armed by the historical
sanct mark and never checked against Dark Sanctuary being on the field. `CustomDuelOps.sanct_card_immune`
(duel/core/custom_duel_ops.gd:734) tests `is_spirit_monster`, then `effect_source_p >= 0`, then `resolving_card !=
DESTINY_BOARD_ID`, and never calls `sanct_active` (:672, `has_faceup_id(duel, p, DSANCT_ID)`); callers at :2989, :5582 and
:5610. b2, Sanctuary face-up in the Field Spell zone, survives - GREEN. b1 stays an asserting RED: it is the cell that has
to flip red -> green when the engine fix lands, and these three cells are its proof.

**Per card on tree B, reader in place.** 3610 Dark Sanctuary: 6 of 6 green (placement replaces the S/T placement 9 asserts,
cannot be targeted for attacks 1, does not stop a direct attack 1, unaffected by a custom card effect 2, coin heads 4, coin
tails 3). 1528 Destiny Board: 5 of 5 green (native placement without Sanctuary 4, four letters in order 4, FINAL with four
monster letters 1, FINAL mixed 1, FINAL missing-letter control 1). 1541 Spirit Message I: 3 of 3 green (place replaces 9,
unaffected by native destroy 1, normal-monster destroy control 1). 1542 / 1543 / 1544: `ds_card_1542.json`,
`ds_card_1543.json`, `ds_card_1544.json`, 4 asserts each - with Destiny Board and Dark Sanctuary up, n placements put I in
Monster Zone 0, N in 1, A in 2, L in 3, each at ATK 0 and Level 1, each leaving the hand.

**The four protection cells now carry the card that grants the immunity (`0005`).** `ds_cannot_be_targeted_for_attacks`,
`ds_does_not_stop_direct_attack`, `ds_unaffected_by_custom_card_effect` and `ds_unaffected_by_native_destroy` all ran with a
sanct-marked Spirit Message on the board and no Dark Sanctuary anywhere on it, so each was a green that meant nothing - and
`ds_unaffected_by_native_destroy` was green for the wrong reason twice over, because the mark alone survives a native
destroy. All four now have 3610 face-up in the Field Spell zone (zone 10) and a name that says so: measured on `a6a2a070`,
GREEN with 1, 1, 2 and 1 asserts. Only the board changed, never a key.

**The `pN.spirit.Z` reader (`0006`).** The reader's companion file `engine_probe_spirit.gd` was missing on BOTH trees, not
only on .113: the harness `load()`s it in `_probe_capabilities()` and reports the capability ABSENT when the file is not
there, which makes `pN.spirit.Z` BLOCKED-BY-ENGINE and then RED with one undeclared guard whatever the card did. That is an
instrument gap producing fake reds, which is as bad as a fake green. The file is added here with a two-cell selftest,
`ds_spirit_selftest.json`: with the sanct mark the reader answers true, without it false, both GREEN. On `a6a2a070` the four
cells that used to read BLOCKED-BY-ENGINE now read their real verdicts (3610 and 1528 above).

**Row dependency, per card.** 3610's placement cells consume `answers: [1]` on the yes/no dialog "Dark Sanctuary: Special
Summon the Spirit Message as a Normal Monster instead of placing it?" - a yes/no, not a row index. 1528's FINAL cells
consume nothing. 1541's destroy cells consume nothing. 1542/1543/1544 consume `answers: [1]` once per placement, the same
yes/no. No cell in this batch asserts WHICH row a custom dialog chose; with the list-row fix still unlanded that assertion
cannot be trusted. And no mask on a board is not no designation anywhere: these cells measure what they name on the board
they declare, nothing wider.

## Two owners of the same fact (2026-12-09)

A shape to search for, not a bug to fix in bulk. Two places in the code hold a belief about the same fact - where a card
is, which mode a Summon took - and each is correct on its own. The card misbehaves because they disagree, and the
disagreement is invisible in either file alone.

Two members, both measured:

- **The True Sun God (3407), clause 1.** `custom_effects_horus.gd:83` offers the activation from the hand. The engine
  resolves the same card with `cloc` derived from its own chain entry at `duel_port_f.gd:1633`, and for a Continuous
  Spell that has just been placed that is `LOC_FIELD_ST`. Offer and resolution disagree about where the card is, so the
  activation resolved through the field branch and the search never ran. Fixed by telling the two apart with the chain
  entry (`ctx.has("chain_entry")`), not by loosening either side.
- **Gilasaurus (1520).** `duel_port_l.gd:1424`. The engine offers two Summon modes (action 11 and mode 1) and the GY
  revive fired on both, so a player who chose the plain Normal Summon still handed the opponent a monster. One side of
  the code believed both modes were the special one. Fixed by asking on the mode that is not the special Summon.

Why they are not the same bug: the first is a location computed twice by two owners; the second is a mode that was never
threaded through. A name like "location bug" would have hidden the second member and "mode bug" would have hidden the
first. What they share is the shape.

The tell: when a card behaves differently under `st_native` than under the custom resolver, look for a fact the engine
computes from its own chain entry that the card code computes from the act's arguments. That is a one-line search rather
than a card-by-card hunt.

Do not unify these on sight. Some member of this family is correct code on both sides that happens to disagree for a
reason, and merging the two owners without the reason breaks a card that currently works.

### A copy behind a gate: the same fact, one owner, a stale copy

The two-owners family has a second mechanism, and the distinction decides how you fix it.

- An EVENT copy: the summon animation draws its own copy of a card and never re-reads it. Fixed by a guard at the draw site (`d5b30c8e`).
- A TABLE copy: `table.piles[p][loc]["top"]` is a COPY of engine memory, refreshed only by two readers - `_follow_piles` at `duel_presentation.gd:1762-1776` and the idle backstop at `:1828-1857` - and both skip a location while `table.inflight[p]` has it. The backstop's own comment at `:1830-1833` says it: a flight entry that stays set means both pile readers skip it forever, and the pile keeps its last image while memory and the list already have it right. Fixed by unblocking the readers (`529c4f15`), not by a draw-site guard.

The tell for the second kind: memory and the list agree and only the pixels disagree. A lane that can show the table and the engine agreeing while the screen is wrong is looking at a copy behind a gate, and the fix is in the reader, not the renderer.
