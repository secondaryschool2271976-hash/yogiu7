# Anti-cheat design v2: ranked requires an account (Google or Username); ban is per account

Decision (from him): ranked duels need a Google account or a Username. Guest is for trials only. Ban attaches to the account, not the device. Design only. No relay deploy or server change without his explicit OK.

## 1. The gate and what a Guest can still do (verified in relay-server/server.js, db.js)

Today "ranked" is just the `competitive` pool. The pool is requested by the client and defaults to competitive. Findings that matter:
- matchmaking_join already needs a valid session token, but does not look at account type.
- Room-code host/join (and reserved-room claim) do NOT need a token at all: the relay uses `ws._presenceId || verifyToken(token)` and carries on with a null player. An anonymous client can host or join a `competitive` room today. So the gate is not only "check authProvider"; it must also close the no-token path.
- The invite flow (invite_duel) uses resolveEffectivePool for the sender only; the invitee side is checked only for the unlocked flag.
- Points are client-reported (ranked_match.js says so), so ranked integrity also depends on who is allowed in.

Gate (one helper, `requireRankedIdentity(player)`: player exists AND authProvider is "google" or "account" AND not banned), called at every place a competitive pool is entered:
1. matchmaking_join (competitive queue)
2. host (new room, pool competitive) and host with claimCode (reserved room)
3. join (guest side of a competitive room), including reserved rooms
4. invite_duel (sender and target) when the pool is competitive
Failure returns a new typed error `account_required` (for no identity or Guest) or `account_banned` (with case number). Nothing is flagged or banned on `account_required`. It is a normal "sign in first" message.

What a Guest can still do:
- Offline (vs AI), deck building, collection: client only, untouched.
- LAN (direct ENet on the local network, lan.gd): never touches the relay, untouched. It also cannot be protected or counted for ranked. That is acceptable, nothing is ranked there.
- Online unranked: the existing `sandbox` pool ("Deck Testing server", already where all-cards-unlocked accounts play), room codes, friends, chat. Guests keep it because it is the trial path. Sandbox points go to a separate board, not the ranked ladder. The behavioral move check still runs there (a cheat in a sandbox duel is still evidence), but it only voids the duel and flags the guest id. Decision for him if he disagrees: close sandbox to Guests too (more restrictive, would break the "try it online" path).
Where the gate sits: relay only. The client gets a small change: show "sign in to play ranked" and offer the existing upgrade path when it receives `account_required`. Old clients will show their generic error for the new code, since online_hub.gd maps only known codes. Not blocking, but it is the one place Phase 1 now touches the client text.

## 2. Ban per account; Guests; promotion

- Ban key is the player id (playerId). That one id carries its login keys: username and linked Google sub. Login with a banned account's username or Google sub lands on the banned playerId, so it cannot be "re-entered".
- A Guest caught cheating (only possible in sandbox or casual online, since Guest cannot reach ranked): the guest playerId is flagged/banned the same way. Creating another Guest is free, so this ban is cheap to evade. That is accepted: a Guest has nothing to protect (no ranked), and every ranked path needs an account. Cost of a Guest ban is low, cost of a missed one is low.
- Promotion keeps progress. Verified: upgradePlayerAccount (Username) and linkPlayerGoogle both modify the same player record, same playerId, same stats and collection. So a Guest can upgrade without losing anything, and a ban or flag on the Guest id follows the player into the account. Upgrading does not launder a ban.
- Edge case to know: if a Guest signs in with a Google account that is already linked to another existing player, the relay logs into that existing player and does NOT merge the Guest's progress (server.js ~971). That is existing behavior, not new. Mention it in the UI text if players hit it.
- Honest limit: a Google or Username account is also free to create. The gate raises the cost a little (new Google account or password plus the new account has no ranked history) but does not make evasion impossible. Optional, not decided by him: a short probation for brand-new accounts (for example, ranked after N sandbox games, or the first ranked games are monitored harder). Say it as an option only.

## 3. Relay checks that now depend on account identity

Identity comes from the signed session token (HMAC with the relay's secret), checked on the relay. A modified client cannot forge it without the secret or another person's token. So identity is relay-enforced, not client-trusted.
Depend on identity:
- ban gate at login/presence/host/join/matchmaking/invite
- the ranked gate above
- attaching evidence and counting signals (A/B/C classes) to a playerId
- "under review" state, ban, appeal, unban
Do not depend on identity: the packet envelope check itself (it reads bytes) and the manifest challenge (they read the build). They only need the player id to know who to attach the result to.
Required fix for that: each room must hold both players' ids. Today `ws._playerId` can be null (room-code path). In competitive rooms both must be non-null, enforced by the gate. In sandbox rooms an unidentified side is recorded as "anonymous" and, because there is nothing to attach a ban to, the relay voids the duel and records the evidence against the room code only.

When the relay cannot resolve an identity (no token, bad or expired token, player record not found, database error):
- Ranked: fail closed. Refuse with `account_required` (no/invalid token) or a retryable `service_unavailable` (database error). No flag, no ban, no void.
- Sandbox: allow as anonymous (as today), unranked, no enforcement beyond voiding on an envelope hit.
- Enforcement actions never run on a guess: if the relay cannot write the evidence record (database down), it does not ban, flag or void. It only logs.
- Under no circumstance is an unresolved identity treated as a signal against anyone.

## 4. What in the earlier plan assumed device identity, and how it changes (listed, not silently edited)

1. Design doc section 4, identity list "Device ID (ANDROID_ID) ... soft link": removed from ban logic. Ban is per account only. Do not collect device id for banning. (Privacy side effect: nothing extra to store.)
2. Section 4 signal class D "device/IP link to a banned account": removed. Signals are A, B, C only. IP stays out of ban logic; may remain as a free-text note in a case file if he wants.
3. Section 4 "Permanent ban = account, all linked Google subs, and the device ID marked banned": now "the account (playerId), which includes its username and linked Google sub". No device marking.
4. Section 4 "New accounts from a banned device go to under review on first online duel": removed. A new account is not punished for a device. Replaced by the optional new-account probation in section 2 above.
5. Section 4 recommendation "require Google/username for ranked, decision for him": now a decided requirement, and moved from Phase 4 to Phase 1 (relay-only, closes the no-token hole first). It is the precondition for any ban meaning something.
6. Section 5 Phase 4 line "account requirement for ranked": moved up (see 5). Phase 4 keeps automatic ban rules, under-review state and the appeal screen.
7. Evidence list: "device ID hash" removed from stored evidence.
8. Arabic plan: the sentence that the ban covers "الحساب وحساب Google والجهاز", the line about "الجهاز لوحده", and the "قرار محتاج منك" section are rewritten (see Arabic file). The new Step 1 includes the account gate.
9. Phase 1 earlier claimed "needs no client change at all". Now it needs a small client text change for `account_required`, though not required for the relay logic.
Unchanged: manifest hashing, nonce challenge, attestation, envelope check, void-not-forfeit policy, two-signal rule, appeal flow, 90-day evidence retention.

## Phase 1 revised
a. Relay: ranked gate (`requireRankedIdentity`) at the 4 entry points; close the no-token path in competitive.
b. Relay: tables `integrity_events`, `bans`; ban check at login/presence and all entry points; admin ban/unban/case view in /admin.
c. Relay: move-packet envelope, shadow mode first, then void-and-flag.
d. Client: text for `account_required` / `account_banned`, button to the existing upgrade flow.
Sequence for deploy (each needs his OK): relay shadow release first (gate off, logging on), then gate on, then envelope enforcement. Existing Guests with ranked points: they keep stats and can upgrade; tell them before the gate goes live.

## Addendum (v3): second threat, a modified network peer. This changes Phase 5.

Input from main, from two lanes' independent code reads. Two threats, not one:
1. Modified client (his case). Build hash, manifest challenge and the move-packet envelope address it.
2. Modified network peer (no modified client needed). A build hash does not address it at all.

What the code read shows (custom_duel_ops.gd). Choice answers: a peer's answer to a card's choice question is clamped into a candidate list built locally (`matching_pile_indices`, defined ~4291 in the public HEAD), so it cannot put an out-of-filter card into play. Closed. Still open and unmeasured:
- A peer can choose WHICH candidate. The index is clamped but in-filter, so it can steer a card's choice.
- A peer can send an answer for a question it was never asked. Verified in the public HEAD: `net_stash` (~3843) stores any packet's `[answer, value]` in `net_inbox` keyed only by the u16 sequence number, with no check that the sequence was asked, no check of who sent it, and no ordering check. It is consumed when that sequence reaches the head of the wait list (`net_wait_tick`, ~3860).
- A peer can answer out of order, for the same reason. Early answers sit in the inbox until their turn.

What closes it, and where it has to live: the relay, because the peer is the attacker. Rule set the relay enforces from the binary frames it already forwards (it sees the 0xf0c4 request with its sequence number, and the 0xf0c0 pick answer with its sequence, answer and value):
1. An answer is accepted only from the player the question was sent to.
2. Only for a sequence the relay saw issued and not yet answered.
3. Once, and in issue order.
4. For declared-list requests (mode "list") the value must be below the option count the relay saw in the request. That is checkable today because the request carries the option count.
5. For pile choices the candidate list is built locally and is not on the wire, so the relay cannot check the index against the filter. Closing that needs the request to carry the candidate count (or a hash), or the resolver machine to be the only one that decides. That is a protocol change in both builds (the PROTOCOL_VERSION bump rule applies). Decision for him later, not done.
An answer that breaks rules 1 to 3 is dropped by the relay (not forwarded) and logged as a review signal in the same signal classes as before. It is never a ban by itself.
Limit: parsing the request/answer pairs needs the same framing spike as the move-packet envelope (Lan layer framing to be confirmed first).

Design constraint (a trap): the "pile" net branch and its registration (`_net_register(... "kind": "pile" ...)` ~4136 and the "pile" case in `net_wait_tick` ~3897) are dead code on the path as the lanes read it: an early return at custom_duel_ops.gd 4745 short-circuits them. Writing this down as a rule: do NOT move that early return without first adding the filter validation to the registration. Once moved, the branch becomes live and unvalidated: the answer goes to the callback as `val if ans >= 0 else -1` with no filter or range check at this point, and the peer-controlled index is the thing the earlier clamp protected.
Caveat on line numbers: the public HEAD I can read (7b590da) has no early return at 4745 (the line is inside `equip_count_on_monster`/`discard_matching_hand`), so the lanes are on a newer or local worktree than the one I can see. Re-find the early return by content, not by number, before acting on this rule.

Build order change: this is a separate step from the hash work, relay-only, and can run in the same shadow-mode week as the envelope check. It is Step 6 in the Arabic plan. In the plan for him it is one plain sentence about what the protection does and does not stop, with no function names.

## PARKED (22:25, his decision: first make sure every card works, then come back)
- Plan complete. Nothing applied to any client or relay. Nothing pushed. Nothing deployed.
- Parked pieces: relay-gate.patch and client-gate.patch (tested, apply clean on HEAD 7b590da, not applied anywhere), the manifest/hash design, the move-packet envelope, the Step 6 reply-validation rules.
- Hard rule, repeated here so it survives a refactor: do not move the early return in custom_duel_ops.gd (about 4745, role == "remote") without first adding keep/filter validation to the pile registration (about 4787). The pile branch in net_wait_tick (about 4487-4492) is dead only because of that early return. Find them by content; the numbers come from the lanes' worktree.
- Open decision, his to make: whether the relay should see the allowed-card list for pile choices (the question would carry the candidate count or a hash, a protocol change in both builds). Without it the relay cannot catch a peer steering a card's choice from inside the allowed list.
- Still waiting on him separately: when to warn Guests before the ranked gate ships. The relay deploy waits on it.
