"use strict";
// Run: cd relay-server && node --test test/privacy_allow_copy.test.js
// The copy switch ("Let people copy my collection") is the account's, so the relay has to hold it
// and refuse the collection itself. A client-only check is not enforcement: any socket can ask
// /api/players/<id> directly. This test drives a real relay over HTTP with two accounts.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const PORT = 19000 + Math.floor(Math.random() * 1000);
const base = `http://127.0.0.1:${PORT}`;
let proc;
let dir;

const j = async (p, o = {}) => { const r = await fetch(base + p, o); return [r.status, await r.json().catch(() => null)]; };
const post = (p, body, tok) => j(p, { method: "POST", headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: JSON.stringify(body) });
const patch = (p, body, tok) => j(p, { method: "PATCH", headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: JSON.stringify(body) });
const get = (p, tok) => j(p, { headers: tok ? { Authorization: "Bearer " + tok } : {} });
const selfId = async (tok) => (await get("/api/me", tok))[1].player.playerId;
// What another player's profile hands back for the collection, or null when the field is absent.
const otherView = async (viewerTok, targetId) => {
  const [status, body] = await get("/api/players/" + targetId, viewerTok);
  assert.strictEqual(status, 200);
  return body.player;
};

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-priv-"));
  proc = spawn("node", ["server.js"], { cwd: path.join(__dirname, ".."), env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir }, stdio: "ignore" });
  for (let i = 0; i < 50; i++) { try { await fetch(base + "/health"); return; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  throw new Error("relay did not start");
});
test.after(() => { proc.kill(); });

test("copy switch: default on, the owner can close it, and a closed collection is not served to anyone else", async () => {
  const owner = (await post("/api/auth/guest", { displayName: "Owner" }))[1];
  const other = (await post("/api/auth/guest", { displayName: "Viewer" }))[1];
  const ownerId = await selfId(owner.token);
  // The deck he plays online, sent as its own slot next to the collection.
  const onlineDeck = { main: [100, 100, 200], fusion: [], side: [], updated: 1700000000 };
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, replace: true, stats: {}, decks: { online: onlineDeck } }, owner.token);

  // Default: nobody touched the switch, so the switch reads true and a peer gets the deck he plays.
  // The collection is no longer served to anyone but the owner: that removal is the point of the
  // switch, and this assertion is the sentence that says so.
  let view = await otherView(other.token, ownerId);
  assert.strictEqual(view.allowCopy, true);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(view, "collection"), false);
  assert.deepStrictEqual(view.deck.main, [100, 100, 200]);
  assert.deepStrictEqual(view.deck.fusion, []);

  // The owner closes it.
  const [patchStatus, patchBody] = await patch("/api/me/privacy", { allowCopy: false }, owner.token);
  assert.strictEqual(patchStatus, 200);
  assert.strictEqual(patchBody.allowCopy, false);

  // The other player's socket no longer gets the cards at all, and it is told the switch is off.
  view = await otherView(other.token, ownerId);
  assert.strictEqual(view.allowCopy, false);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(view, "collection"), false);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(view, "deck"), false);

  // Control 1: the owner still sees their own collection, closed switch or not.
  const ownView = await otherView(owner.token, ownerId);
  assert.strictEqual(ownView.allowCopy, false);
  assert.deepStrictEqual(ownView.collection, { 100: 3, 200: 1 });
  assert.deepStrictEqual(ownView.decks.online.main, [100, 100, 200]);

  // Control 2: opening it again puts the cards back, so the gate follows the state and not the account.
  await patch("/api/me/privacy", { allowCopy: true }, owner.token);
  view = await otherView(other.token, ownerId);
  assert.deepStrictEqual(view.deck.main, [100, 100, 200]);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(view, "collection"), false);
});

test("no second read path hands out a closed collection, and the switch needs an owner", async () => {
  const owner = (await post("/api/auth/guest", { displayName: "Closed" }))[1];
  const other = (await post("/api/auth/guest", { displayName: "Peek" }))[1];
  const ownerId = await selfId(owner.token);
  await post("/api/me/sync", { collection: { 555: 4 }, replace: true, stats: {} }, owner.token);
  await patch("/api/me/privacy", { allowCopy: false }, owner.token);

  // The directory search carries no collection for anyone.
  const [listStatus, list] = await get("/api/players?q=Closed", other.token);
  assert.strictEqual(listStatus, 200);
  const row = list.players.find((p) => p.playerId === ownerId);
  assert.ok(row, "the closed account is still listed by name");
  assert.strictEqual(Object.prototype.hasOwnProperty.call(row, "collection"), false);

  // The friends list carries none either.
  const [friendsStatus, friends] = await get("/api/friends", other.token);
  assert.strictEqual(friendsStatus, 200);
  assert.ok(!JSON.stringify(friends).includes('"collection"'));

  // Reading the profile needs a session at all.
  const anon = await get("/api/players/" + ownerId);
  assert.strictEqual(anon[0], 401);

  // A switch that is not a boolean is refused rather than coerced.
  const [badStatus] = await patch("/api/me/privacy", { allowCopy: "off" }, owner.token);
  assert.strictEqual(badStatus, 400);

  // And nobody can set it for someone else: the route only ever reads the caller's own token.
  const [otherStatus, otherBody] = await patch("/api/me/privacy", { allowCopy: true }, other.token);
  assert.strictEqual(otherStatus, 200);
  assert.strictEqual(otherBody.player.playerId, (await selfId(other.token)));
  const stillClosed = await otherView(other.token, ownerId);
  assert.strictEqual(stillClosed.allowCopy, false);
});
