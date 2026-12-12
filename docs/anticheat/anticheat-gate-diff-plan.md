# Ranked identity gate: diff plan (code-ready, NOT deployed, NOT pushed)

The patches were applied only to a scratch clone of the public repo on my side. Nothing was pushed to GitHub and nothing was sent to the relay. Files: relay-gate.patch (relay-server/server.js, db.js, new test/ranked_gate.test.js) and client-gate.patch (GDScript text and error handling). Apply with `git apply` from the repo root.

## What the helper does (relay-server/server.js)
- `loadPlayerSafe(id)`: loads a player and never throws. `failed: true` means the database lookup broke, which is different from "no such player".
- `entryGate(player, pool, lookupFailed)` returns null (allowed) or `{ code, caseId? }`:
  1. If the player has an active ban (`store.getBan`), return `account_banned` with the case id, in ANY pool. If the ban lookup itself fails: ranked returns `service_unavailable`, sandbox continues (a broken lookup is never held against anyone).
  2. If the pool is sandbox, allow.
  3. Ranked (competitive): lookup failed gives `service_unavailable`; no player, bad or missing token, or authProvider not "google"/"account" gives `account_required`.
- It never bans, flags, voids or writes evidence. An unresolved identity is only ever a refusal of ranked.
- Order inside each call site: the existing checks (unlocked-account sandbox rule, game and pool mismatch) stay first, the gate comes right after the pool is known.
- Extra hardening in the same change: matched (reserved) rooms now store `allowedIds` (the two matched players). Only those two can claim (host with claimCode) or join the room; anyone else gets the existing `not_found`. Before, anyone holding the code, even without a token, could claim it.
- db.js: `getBan(playerId)` in both stores. JsonStore reads a new `bans` object from store.json. PostgresStore creates a `bans` table (player_id, case_id, reason, created_at, lifted_at) via CREATE TABLE IF NOT EXISTS. No code writes bans yet. Creating a ban is the admin work in Phase 1b, not in this diff.

## The four call sites: where each error is returned
| Call site (server.js) | Where in the code | Errors returned | Message type |
|---|---|---|---|
| matchmaking_join | right after `resolveEffectivePool` succeeds, before the queue | account_required, account_banned (+caseId), service_unavailable | matchmaking_error (with expectedPool "sandbox") |
| host, new room | after `resolveEffectivePool`, before `rooms.set` | same three | error |
| host with claimCode | after allowed-ids and unlocked checks, before claiming | same three, plus `not_found` if not one of the two matched players | error |
| join (normal and reserved) | after loading the guest, after unlocked check, before `room.guest = ws` | same three, plus `not_found` for a reserved room and a non-matched player | error |
| invite_duel | after pool is resolved for the sender; then target check | sender: same three; target is a non-account in ranked: `target_account_required` | invite_error |

## Client text change (client-gate.patch). Not compiled or run: Godot is not available in my environment, so these edits are visually checked only and need a run in the editor.
- autoload/lan.gd: for `account_banned` the case id goes into `status_detail`.
- autoload/online_service.gd: new `last_gate_case`, filled from `caseId` on matchmaking_error and invite_error.
- scenes/launcher/online_hub.gd: texts (Arabic, Spanish, English) `err_account_required`, `err_target_account_required`, `err_account_banned`; handlers for matchmaking, invite and room errors show them. Banned text appends the case number in brackets.
- scenes/lan/online_overlay.gd: same two texts for host/join errors.
- Not changed: the appeal button and screen (Phase 4). The banned text tells the player to send an appeal with the case number, but nothing in the game sends it yet. Until the appeal path exists, point them to a contact he chooses, or leave that sentence out. I flagged it; his call.
- Old clients (already installed) do not know the new codes and show their generic connection error. The block itself still works on them.

## Tests (relay-server/test/ranked_gate.test.js). Real relay process, JSON store, real WebSockets. Result in my scratch clone: 11 of 11 pass with the patch. The same file against the unpatched relay: 10 of 11 fail (only "anonymous can host sandbox" passes), which shows the tests do detect the hole. Existing relay tests (collection_sync 2, ranked_match 20) still pass.
1. host, anonymous (no token): competitive and default pool both return account_required, and the room count does not change. This is the hole. Anonymous sandbox host still works.
2. host, garbage token and a valid token with no player record: both account_required.
3. host: Guest competitive refused, Guest sandbox allowed, account competitive allowed. Banned account refused in both pools with caseId.
4. join: anonymous, Guest and banned account refused on a competitive room (account_required, account_required, account_banned); account joins and gets "ready"; anonymous join to a sandbox room still works.
5. matchmaking_join: Guest refused in competitive, queued in sandbox; banned refused with caseId.
6. matched room: anonymous claim and a third account claim both get not_found; the two matched players claim and get ready.
7. invite_duel: Guest sender refused (account_required); account inviting a Guest to ranked gets target_account_required; account to account delivered; Guest to Guest sandbox invite allowed.
8. promotion: a Guest refused for ranked, registers with upgradeGuestToken, keeps the same playerId, then hosts ranked successfully.
Not covered by an automated test: a database error during lookup (service_unavailable). The code path is a try/catch around the store calls. I would test it with an injected failing store, which needs the relay to export its handlers, a refactor I did not do here.

## Limits to keep in the plan
- Google and Username accounts are free too. The gate makes a banned cheater do a little more work to come back and gives every ban a stable identity, but it does not stop a determined person from making a new account. It is a precondition for the detection and ban work, not a protection by itself.
- Existing Guests with ranked points keep their stats and cards when they upgrade (same player id), but they should be told before this goes live: on the day it ships, every Guest loses ranked access.
- Gate applies only to online relay play. LAN and offline are untouched and unranked.

## Rollout, each step needs his explicit OK (nothing has been done)
1. Relay deploy with the gate and the new bans table (the table is created automatically on start in Postgres). Deploying the relay before the new APK is safe: old clients show a generic error.
2. New APK/Windows release with the texts.
3. Announcement to Guests before step 1 ideally.

## بالعربي (ملخص قصير)
- الـ relay بقى بيقفل الرانكد على أي حد مش Google أو Username، في 4 أماكن: matchmaking والغرفة الجديدة والدخول لغرفة والدعوة.
- الثغرة (غرفة رانكد من غير تسجيل دخول) اتقفلت، واتجرّبت: التست بيفشل على الكود القديم وبينجح على الجديد.
- الـ Guest لسه يقدر يلعب sandbox. والـ Guest لما يتحول لحساب بيحتفظ بكل حاجة.
- مفيش حاجة اتنشرت. كل خطوة نشر محتاجة OK منك.
- ملحوظة صريحة: حساب Google أو Username كمان ببلاش، فالشرط ده أساس للبان مش حماية لوحده.

## Note for translators and later edits
- The hub status label (online_hub.gd, _hub_status_label) has autowrap OFF. The Arabic ban line fits only because the text is about 682 px inside a 746 px label. A longer Arabic sentence there overflows the panel instead of wrapping. If the notice text changes, check that line's width. (Measured by the build lane's render, not by me.)
- Screenshots: the "Relay Server URL" field must be masked or the capture re-shot with <relay-url>. The URL must not appear in any shot, report, patch note or file that leaves the project.
