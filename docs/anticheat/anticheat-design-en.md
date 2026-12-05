**Framing (his, 5 Dec 2026, voice 65106840): a card that does something other than what it should counts as CHEATING, not as a bug.** So the integrity check is not only about a file hash. It is about a card's behaviour matching its own text, whoever or whatever caused the difference: a modified client, a modified network peer, or a card in our own build that does something that is not its own. The two-threat split in the v3 addendum covers the first two. The third (our own card misbehaving) is why his next step is "first make sure every card works". STATUS: PARKED. Plan complete, nothing applied to any client or relay.

HARD RULE (do not delete in a refactor): the early return in custom_duel_ops.gd (about line 4745, for role == "remote") is what closes the pile-filter question. The kind "pile" branch in net_wait_tick (about 4487-4492) and its registration (about 4787) are dead only because of that early return. Do not move or remove the early return without first adding keep/filter validation to the registration. Line numbers come from the build lanes' worktree, not from the public HEAD I can read (7b590da), where they differ. Find all three by content, not by number.

# Anti-cheat / integrity design for the Yu-Gi-Oh online duels (design only, nothing built or deployed)

Repo checked: https://github.com/secondaryschool2271976-hash/yogiu7 (note: the owner name is ...2271976-hash; the brief had ...2276). Files read: relay-server/server.js, db.js, ranked_match.js; game/autoload/lan.gd, scenes/lan/lan_connect.gd, duel/joey/joey_port_zs.gd, duel/core/custom_duel_ops.gd, custom_card_effects.gd, core/android_content_pack.gd, core/updates_android.gd, export_presets.cfg, .github/workflows/build-android.yml. Live relay /health answers (v2.3.0, Postgres storage, 1536 registered players).

## 0. What the code actually does (facts that shape the design)

1. The relay is dumb about duels. Binary WebSocket frames are "raw Joey duel packets forwarded verbatim between Host and Guest" (server.js, ~line 1621). It never reads them. JSON messages are only presence, matchmaking, chat, invites, host/join. The only things it checks at host/join are the claimed `game` string ("joey"), the pool, and the `allCardsUnlocked` flag from its own database.
2. The duel is lockstep. Both phones run the full Joey engine port; the wire carries engine packets plus custom packet kinds (0xf0c0 pick, 0xf0c1 hand activation, 0xf0c2 move, 0xf0c3 deck order, 0xf0c4..6 requests).
3. The hole that made his case possible: custom_duel_ops.gd says it outright: "La maquina que resuelve el efecto envia cada movimiento directo de pila; la otra lo aplica sin reenviarlo". For custom effects, the machine that resolves the effect decides what moves, and the opponent's phone applies those moves without recomputing. A modified Spell on the cheater's phone therefore changes the opponent's board too. (I did not run it. Whether Pot of Greed in his case went through this path or through the native engine image is not established from the code alone. The design below does not depend on which.)
4. The only version check, `Lan.PROTOCOL_VERSION`, is a number the client claims about itself. Spoofable. Nothing on the relay compares build or content.
5. There is no ban, device or install concept anywhere in the relay or db. Identity today: Guest (6-digit Player ID, created freely), Username+Password, Google Sign-In. A banned guest just makes a new guest.
6. Content layout: card data and scripts are inside the APK (extra_cards.json, arabic_cards.zip, GDScript with script_export_mode=1, i.e. tokenized, not encrypted). The original game data is a separate user-imported PCK under res://data (validated, not encrypted, by android_content_pack.gd). Because each user builds that PCK from their own game copy, its bytes may differ between honest users. Do not hash the PCK file blindly; hash its inner files and measure first.
7. Build and signing: CI (build-android.yml) signs with one fixed keystore held as a GitHub secret and pins the expected certificate SHA-256 (5e1946af...ee60). The APK updater already pins that cert and checks the APK SHA-256. Good base to reuse.

## 1. What can and cannot be enforced

Rule: anything that runs only in the player's client can be switched off by the person who edited the client. A modified build can also skip the check, or send the answer an honest build would send.

| Layer | Where it lives | Real strength |
|---|---|---|
| Client self-hash of scripts/cards/art, sent to relay | client, verified by relay | Deterrence. Stops accidental differences, stale builds, lazy mods. A modder who reads the code can send stored honest hashes. |
| Android key attestation (hardware-backed, proves which signing certificate the installed app has) | Android system produces it, relay verifies | Strong against a repackaged APK (re-signing changes the certificate digest). Cannot be faked from inside the app. Does not stop runtime patching on a rooted phone. Needs a small Godot Android plugin. Android only. |
| Relay-side behavioral check of the move packets (0xf0c2 etc.) against an envelope derived from the original code | relay | The only check that works on any platform, because the cheater's phone must send the effect's result and the relay sees those bytes. Catches the exact case (a Spell that wipes the field). Does not catch a mod that stays inside the envelope (e.g. a small stat boost). |
| Honest opponent as witness | opponent client reports, relay re-verifies against the bytes it forwarded itself | Evidence source only. Never a ban on its own, because the reporter could be the cheater. |
| Account bans, ban checks at login/host/join/matchmaking | relay + Postgres | Fully enforceable. Evasion is limited by how hard accounts are to recreate (see section 4). |

Must be on the relay: ban list, manifest, nonce challenge, attestation verification, packet envelope check, evidence storage. Client-only parts are deterrence and a way to give friendly messages ("update your game").
Plainly: on PC (the Windows build) there is no strong proof available. There the relay-side behavioral check plus bans are the only real tools.

## 2. What to hash, and how the manifest stays unforgeable

Hash units (SHA-256 each, computed in CI on the exact build):
- Each GDScript under res://duel/ (core + joey), plus the files that load them (lan.gd, online_service.gd, the new integrity file itself). Read at runtime with FileAccess.get_sha256("res://...") on the exported resource. To be spiked: confirm this returns stable bytes for tokenized scripts on Android and on Windows.
- assets/cards/extra_cards.json and arabic_cards.zip (whole file), plus a row-level hash per card id (so the evidence can say "card 1010 differs").
- Art: one hash over the sorted list of per-image hashes (card_art_b64.json, card_backs). Low priority, art does not change gameplay.
- Data PCK: hash selected inner files (res://data/common/db/cards.json, res://data/common/duel/*_image.bin, inventory.json), not the pack. Collect real values from several legit users first. The native Pot of Greed behavior lives in the *_image.bin engine image.
- Build identity: BuildInfo version string (0.48.<run>-custom-android) plus the APK signing cert digest (via attestation, section 1).

Manifest: JSON `{build, created, files:{path:sha256}, card_rows:{id:sha256}, cert_sha256, envelope_table_hash}`.
- CI generates it at the end of build-android.yml / build-windows.yml, signs it with an Ed25519 private key stored as a new GitHub secret (never in the APK).
- The relay stores every supported build's manifest in Postgres and holds the Ed25519 public key (as an environment variable). The manifest is uploaded to the relay by CI with the existing admin auth, or by hand through /admin. The relay verifies the signature before accepting it.
- The manifest never goes to the client in full. The client only needs to be told "build X" and answer challenges. A leaked client public key is harmless.

How a client proves a match without a secret (a secret in the APK is extractable): challenge-response with a fresh random nonce per match, per player. Relay picks a random subset of ~8 files plus the card-row hash; the client returns SHA-256(nonce || file bytes) for each. A recorded old answer is useless because the nonce is new. What this does not stop: a modder who keeps a pristine copy and hashes that. That is why this layer is labeled deterrence and why attestation and the relay behavioral check exist.

## 3. Match start, during the duel, on mismatch

Match start (host/join/matchmaking_join, before "ready" is sent):
1. Relay rejects banned accounts immediately ("account_banned" with a case number).
2. Client sends build, claimed manifest id, and, on Android, a key attestation made over the room nonce.
3. Relay verifies: build is supported, attestation chain valid and cert digest equals the pinned one, answers to the file challenge match the manifest.
4. Pass: send "ready" as today. Fail: do not send "ready"; reply with a typed error. Wrong build is "please update" (not an accusation, no flag). Failed attestation or hash mismatch refuses the match and writes a flag (not a ban).
Two-sided: both players are checked; the opponent sees only "match could not start", never why.

During the duel:
- Relay keeps a ring buffer of the last N binary frames per room (for evidence) and parses the custom move packets (kind u16 at the start of the engine payload; the exact framing through lan.gd must be confirmed in a spike before any rule is written).
- Envelope check (first version, deliberately small): a resolution of a card must not move more cards than a limit derived from the original code. Start with the one class that matches his case: mass destruction. A whitelist of cards allowed to clear a field (Dark Hole, Raigeki, Harpie's Feather Duster, Lightning Vortex and the like) is generated from the original data in CI. If a card not on that list produces a batch that sends N or more field cards to the Graveyard in one resolution, the rule fires. The same shape later extends to "draws more than its text", "special summons from nowhere", "life points set directly".
- Periodic re-challenge (every few turns, small subset) only to catch mid-session file swaps. Cheap.

On mismatch mid-duel (policy, in order of severity, applied by the relay):
1. Envelope violation: the relay ends the duel as void for both (no ranked change, no win for the cheater, no loss for the victim), tells the victim "duel cancelled, the other build sent an invalid move", keeps the evidence, flags the sender.
2. Failed periodic challenge: same as 1.
3. Nothing at this stage bans anyone. A ban follows section 4's rules.
Why void and not forfeit: a forfeit assumes we are right. A void costs the cheater the duel and costs an honest player nothing even if our rule is wrong.

## 4. Identification and the ban

Identity, strongest to weakest:
- Player account. Strong only if accounts are costly to recreate. Today a Guest costs nothing. Recommendation: for competitive/ranked duels require a Google or username account (decision for him; it changes the player experience). Guests keep sandbox/casual play.
- Google `sub` (already stored for Google Sign-In). Survives reinstall, phone change.
- Device ID: Godot OS.get_unique_id() on Android is ANDROID_ID. It survives reinstall but is scoped to the app's signing key, so a repackaged APK signed with the cheater's own key gets a different value than their original install. Useful as a soft link only. It resets on factory reset.
- IP: weak. Mobile carriers share addresses between many people. Never a ban basis, only a note in the case file.

Ban rules (no ban on one ambiguous signal):
- Signals are classed: A = attestation certificate mismatch (strong), B = envelope violation seen in relay bytes (strong), C = file-hash mismatch (medium, can be stale or corrupt files), D = device/IP link to a banned account (weak, never counts alone).
- Automatic action on first strong or medium signal: refuse or void, set account to "under review" (can still log in, cannot enter ranked or online duels until reviewed).
- Permanent ban requires either: two independent signal classes among A/B/C on the same account, or a B in two different duels, or an admin pressing confirm after reading the evidence in the /admin panel. D alone or with C only never bans.
- Permanent ban = the player account, all linked Google subs, and the device ID marked banned. New accounts from a banned device are not auto-banned; they go to "under review" on their first online duel.

Evidence stored per case (Postgres tables `integrity_events`, `bans`): player id, opponent id, room code, time, build version, manifest id, signal class and rule id, which file or card id differed, the relay-observed packet excerpt (hash plus the bytes of the offending batch, retention 90 days), attestation result, device ID hash. Opponent identity is shown to admins only.

Appeal: the banned player sees a case number at login. An in-game "appeal" button sends the case number and a text to the relay; the case appears in /admin with all evidence. Admin can unban (clears ban and flags, restores nothing else needed since rank was never changed by void duels), or uphold. Replays of the stored packet batch against the unmodified code are the decisive test for rule B cases. Every change is logged with who and when.
Known false-positive sources to design out before enforcing: old build still on a phone after a release, corrupted download, differences in the user-imported PCK, a legitimate card the envelope forgot (a board wiper missing from the whitelist), and an opponent falsely reporting. That is the reason for shadow mode in phase 1.

## 5. Build order

Phase 1 (smallest, catches his exact case, no player impact at first):
 a. Relay: tables `integrity_events`, `bans`; ban check at presence/host/join/matchmaking_join; admin "ban / unban / view case" in the existing /admin.
 b. Relay: forwards-and-parses move packets, runs the mass-destruction envelope with the CI-generated whitelist, in SHADOW MODE first (logs only, no action) for about a week to measure false positives against real duels. Then switch to void-and-flag.
 c. Admin reviews flags and bans by hand. This already stops his case: the Spell wipe is seen in the bytes, the duel is voided, the account is flagged and can be banned permanently.
 Needs no client change at all, so it also covers old builds and the Windows build.
Phase 2: manifest + file/card hashing + nonce challenge. Client integrity file, CI manifest step with Ed25519, relay verification. Log-only first, then refuse-match, then force minimum build.
Phase 3: Android key attestation plugin; relay verifies chain and pinned cert digest. Catches repackaged APKs before a duel starts.
Phase 4: automatic ban rules (two-signal rule), under-review state, in-game appeal screen, account requirement for ranked.
Phase 5: widen the envelope table (draw counts, summons, LP changes) generated from the original effect code in CI; consider replaying suspicious batches server-side.

## 6. Cost

Client (Phases 2 to 4): one new GDScript autoload (hash + answer challenge), send build and proof inside the existing host/join/matchmaking_join JSON, new error texts (Arabic/English/Spanish), an under-review/banned/appeal screen, and for Phase 3 a small Kotlin Godot Android plugin plus export config. Phase 1 needs none.
Relay: server.js handlers (ban gate, challenge, packet parser, void-duel path), db.js tables and queries (both the Postgres and the local JSON store paths exist, both need the change), admin_ui.js case screen, new tests next to relay-server/test. Roughly +600 to 900 lines for Phases 1+2. Render stays on the current service; Postgres is already used. Extra memory for the ring buffers is small.
Build process: CI step to generate and sign the manifest (new secret INTEGRITY_SIGNING_KEY), CI step to list board-wiper cards for the whitelist, upload of the manifest to the relay for each release. A release without its manifest must fail the workflow.
Deploy: relay redeploy (Render) with new env vars (public key, optional attestation settings); new APK and Windows release through the existing release flow; set a minimum supported build only after most players updated. Order: relay first in shadow mode, then clients.
Risks and limits to tell him: it will not make cheating impossible; a determined modder on a rooted phone can still get through Phase 2 and 3, and the Phase 1 behavioral check is the net under both. First enforcement should wait for the shadow-mode data.

## Open items I could not settle from the code
- Exact framing of the custom packets inside the Lan layer (needed to parse 0xf0c2 on the relay).
- Whether FileAccess.get_sha256 on exported tokenized scripts is stable per build on both platforms.
- Whether the user-imported PCK inner files are byte-identical across honest users.
- Which path Pot of Greed took in his reported case (custom effect vs native image).
- Android attestation needs a physical-device test; I did not verify availability on all his players' phones.
