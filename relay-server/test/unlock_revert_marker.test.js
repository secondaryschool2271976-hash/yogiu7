"use strict";
// Run: cd relay-server && node --test test/unlock_revert_marker.test.js
//
// The client half of the unlock revert marker is not written yet. This proves the SERVER half on its own, by
// sending the exact body the client will send once it exists - and it proves the defect too, by sending the body
// the current client sends today and showing that the account stays flagged unlocked forever.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const PORT = 19900 + Math.floor(Math.random() * 90);
const ADMIN_PASSCODE = "marker-test-admin";
const base = `http://127.0.0.1:${PORT}`;
let proc, dir;
const j = async (p, o = {}) => { const r = await fetch(base + p, o); return [r.status, await r.json().catch(() => null)]; };
const post = (p, body, tok) => j(p, { method: "POST", headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: JSON.stringify(body) });
const meOf = async (tok) => (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player;

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-marker-"));
  proc = spawn("node", ["server.js"], { cwd: path.join(__dirname, ".."), env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir, ADMIN_PASSCODE }, stdio: "ignore" });
  for (let i = 0; i < 50; i++) { try { await fetch(base + "/health"); return; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  throw new Error("relay did not start");
});
test.after(() => { proc.kill(); });

test("the old client body leaves the account flagged unlocked; the marker body clears it and arms the ceiling", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "marker" }))[1].token;

  // An account in the state the promotion leaves it in: flagged unlocked by a redeemed unlock-all gift code.
  const [, login] = await post("/api/admin/login", { passcode: ADMIN_PASSCODE });
  const code = "UNLOCK" + String(Math.floor(Math.random() * 1000000));
  const [created] = await post("/api/admin/gift-codes", { code, rewardType: "unlock_all", maxUses: 1 }, login.token);
  assert.strictEqual(created, 201, "gift code creation");
  const [redeemed] = await post("/api/gift-codes/redeem", { code }, tok);
  assert.strictEqual(redeemed, 200, "unlock-all redemption");

  // The unlocked collection, then the revert.
  assert.strictEqual((await post("/api/me/sync", { collection: { 100: 3 }, stats: {} }, tok))[0], 200);
  assert.strictEqual((await post("/api/me/sync", { collection: { 100: 3, 200: 2 }, stats: {} }, tok))[0], 200);
  const before = await meOf(tok);
  assert.strictEqual(before.allCardsUnlocked, true, "the account starts flagged unlocked");
  assert.strictEqual(before.unlockRevertedAt, 0);

  // WHAT THE CURRENT CLIENT SENDS: replace, and nothing about the unlock marker.
  const [oldStatus] = await post("/api/me/sync", { collection: { 100: 3 }, replace: true, decks: {} }, tok);
  assert.strictEqual(oldStatus, 200, "the revert push itself succeeds");
  const afterOld = await meOf(tok);
  assert.strictEqual(afterOld.allCardsUnlocked, true, "DEFECT: the flag survives a revert the server was never told about");
  assert.strictEqual(afterOld.unlockRevertedAt, 0, "and no revert stamp is recorded");

  // The unlocked list again, so the ceiling below has something to take away: the old-body revert above
  // already removed 200 before any ceiling existed, which is exactly why the ceiling has to be armed by
  // the same request that lowers the list.
  assert.strictEqual((await post("/api/me/sync", { collection: { 100: 3, 200: 2 }, stats: {} }, tok))[0], 200);

  // WHAT THE CLIENT WILL SEND ONCE THE HELD PATCH LANDS.
  const stamp = 1797000000000;
  const [newStatus] = await post("/api/me/sync", { collection: { 100: 3 }, replace: true, decks: {}, reverted: true, allCardsUnlocked: false, unlockRevertedAt: stamp }, tok);
  assert.strictEqual(newStatus, 200, "the marker body is accepted");
  const afterNew = await meOf(tok);
  assert.strictEqual(afterNew.allCardsUnlocked, false, "the flag is cleared");
  // The server stamps the revert itself when the body says reverted: true (setCollectionCeiling(..., Date.now())),
  // and GREATEST keeps the later of the two, so the client's value is a floor rather than the stored value.
  assert.ok(afterNew.unlockRevertedAt >= stamp, `a revert stamp is recorded (${afterNew.unlockRevertedAt})`);
  const storedStamp = afterNew.unlockRevertedAt;

  // The ceiling the revert armed: the id it took away cannot be raised again.
  const [raised, body] = await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  assert.strictEqual(raised, 409, "a reverted id cannot be pushed back up");
  assert.strictEqual(body.error, "collection_ceiling_exceeded", JSON.stringify(body));

  // And a monotonic stamp: an older one cannot rewind it.
  await post("/api/me/sync", { collection: { 100: 3 }, replace: true, decks: {}, unlockRevertedAt: stamp - 5000 }, tok);
  assert.strictEqual((await meOf(tok)).unlockRevertedAt, storedStamp, "GREATEST keeps the newer stamp");
});
