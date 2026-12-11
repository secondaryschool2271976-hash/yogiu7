"use strict";
// Run: cd relay-server && node --test test/collection_ceiling.test.js
//
// The one-time collection revert runs on the client, so an old client on a second device can push the
// unlocked list straight back up and a later pull carries it to the upgraded device. This is the
// server's half: the ids the revert took away are recorded with the count the account was left with,
// and no later write may raise one of them. Only those ids: pack openings never reach the relay, so a
// ceiling over the whole collection would refuse every card he earns afterwards.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const PORT = 19000 + Math.floor(Math.random() * 900);
// The admin passcode is set here so the redemption arm can create a gift code without touching any
// real deployment. Everything below runs against a local server with JSON storage.
const ADMIN_PASSCODE = "ceiling-test-admin";
const base = `http://127.0.0.1:${PORT}`;
let proc;
let dir;
const j = async (p, o = {}) => { const r = await fetch(base + p, o); return [r.status, await r.json().catch(() => null)]; };
const post = (p, body, tok) => j(p, { method: "POST", headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: JSON.stringify(body) });
const meOf = async (tok) => (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player;
const me = async (tok) => (await meOf(tok)).collection;

async function guest(name) {
  const g = (await post("/api/auth/guest", { displayName: name }))[1];
  return g.token;
}

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-ceiling-"));
  proc = spawn("node", ["server.js"], { cwd: path.join(__dirname, ".."), env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir, ADMIN_PASSCODE }, stdio: "ignore" });
  for (let i = 0; i < 50; i++) { try { await fetch(base + "/health"); return; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  throw new Error("relay did not start");
});
test.after(() => { proc.kill(); });

test("the revert records a ceiling for the ids it took away, and is not refused by its own ceiling", async () => {
  const tok = await guest("CeilRevert");
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  assert.deepStrictEqual(await me(tok), { 100: 3, 200: 1 });

  // the one-time revert: keep one copy of 100, drop 200 entirely
  const [status, body] = await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);
  assert.strictEqual(status, 200, `the revert itself must pass, got ${status} ${JSON.stringify(body)}`);
  assert.deepStrictEqual(await me(tok), { 100: 1 }, "the revert lowered the collection");
  assert.ok((await meOf(tok)).unlockRevertedAt > 0, "the account carries the marker the client reads");
});

test("an old client cannot merge the granted ids back up", async () => {
  const tok = await guest("CeilOld");
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);

  // the exact shape an old build sends: no replace flag, so the relay merges by max
  const [status, body] = await post("/api/me/sync", { collection: { 200: 1 }, stats: {} }, tok);
  assert.strictEqual(status, 409, `an old client pushing 200 back up must be refused, got ${status}`);
  assert.strictEqual(body.error, "collection_ceiling_exceeded");
  assert.deepStrictEqual(body.cards, [{ card: "200", allowed: 0, sent: 1 }], "and it names the card and the cap");
  assert.deepStrictEqual(await me(tok), { 100: 1 }, "nothing was stored");
});

test("a card that was never in the grant saves normally after the revert", async () => {
  const tok = await guest("CeilNew");
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);

  const [status] = await post("/api/me/sync", { collection: { 300: 2 }, stats: {} }, tok);
  assert.strictEqual(status, 200, "a card outside the grant is unrestricted");
  assert.deepStrictEqual(await me(tok), { 100: 1, 300: 2 }, "and it is stored");
  // the ceiling did not turn into a freeze: a second new card, and more copies of the new one, pass too
  const [again] = await post("/api/me/sync", { collection: { 300: 4, 400: 1 }, stats: {} }, tok);
  assert.strictEqual(again, 200);
  assert.deepStrictEqual(await me(tok), { 100: 1, 300: 4, 400: 1 });
});

test("a granted id at its cap still passes, and a second revert does not widen what the first closed", async () => {
  const tok = await guest("CeilIdem");
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);

  // 100 sits at its cap of 1: an ordinary sync that does not raise it is fine
  const [okStatus] = await post("/api/me/sync", { collection: { 100: 1 }, stats: {} }, tok);
  assert.strictEqual(okStatus, 200, "a granted id at its cap is not refused");

  // a second revert on the same account must keep the cap closed rather than recompute it away
  const [second] = await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);
  assert.strictEqual(second, 200);
  const [after] = await post("/api/me/sync", { collection: { 200: 1 }, stats: {} }, tok);
  assert.strictEqual(after, 409, "the first revert's ceiling survives a second one");
});

test("a card the server itself hands out after the revert is not refused by the ceiling", async () => {
  const tok = await guest("CeilGrant");
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  await post("/api/me/sync", { collection: { 100: 1 }, replace: true, reverted: true, stats: {} }, tok);

  // the ceiling refuses 200 while nothing has granted it
  const [refused] = await post("/api/me/sync", { collection: { 200: 1 }, stats: {} }, tok);
  assert.strictEqual(refused, 409, "without a grant the capped id is refused");

  // the server hands out one copy of 200 through a gift code
  const [loginStatus, login] = await post("/api/admin/login", { passcode: ADMIN_PASSCODE });
  assert.strictEqual(loginStatus, 200, `admin login failed: ${JSON.stringify(login)}`);
  const adminTok = login.token;
  const code = "CEIL" + String(Math.floor(Math.random() * 1000000));
  const [createdStatus, created] = await post("/api/admin/gift-codes", { code, rewardType: "card", cardCode: "200", copies: 1, maxUses: 5 }, adminTok);
  assert.strictEqual(createdStatus, 201, `gift code creation failed: ${JSON.stringify(created)}`);
  const [redeemStatus, redeem] = await post("/api/gift-codes/redeem", { code }, tok);
  assert.strictEqual(redeemStatus, 200, `redemption failed: ${JSON.stringify(redeem)}`);

  // and now the same write passes, because the ceiling was widened by the grant itself
  const [allowed] = await post("/api/me/sync", { collection: { 200: 1 }, stats: {} }, tok);
  assert.strictEqual(allowed, 200, "a granted card is not refused by a ceiling written before it arrived");
  assert.deepStrictEqual(await me(tok), { 100: 1, 200: 1 }, "and it is stored");
});
