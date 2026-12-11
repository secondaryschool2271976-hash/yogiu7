"use strict";
// Run: cd relay-server && node --test test/collection_sync.test.js
// Starts a real relay on a spare port and talks HTTP to it.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const PORT = 18000 + Math.floor(Math.random() * 1000);
const base = `http://127.0.0.1:${PORT}`;
let proc;
let dir;
const j = async (p, o = {}) => { const r = await fetch(base + p, o); return [r.status, await r.json().catch(() => null)]; };
const post = (p, body, tok) => j(p, { method: "POST", headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: JSON.stringify(body) });
const me = async (tok) => (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.collection;

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-col-"));
  proc = spawn("node", ["server.js"], { cwd: path.join(__dirname, ".."), env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir }, stdio: "ignore" });
  for (let i = 0; i < 50; i++) { try { await fetch(base + "/health"); return; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  throw new Error("relay did not start");
});
test.after(() => { proc.kill(); });

test("old client sync (no replace flag) never lowers or drops cards; replace:true does", async () => {
  const g = (await post("/api/auth/guest", { displayName: "ColTest" }))[1];
  const tok = g.token;
  await post("/api/me/sync", { collection: { 100: 3, 200: 1 }, stats: {} }, tok);
  assert.deepStrictEqual(await me(tok), { 100: 3, 200: 1 });
  // an empty reinstall syncs: nothing is lost
  await post("/api/me/sync", { collection: {}, stats: {} }, tok);
  assert.deepStrictEqual(await me(tok), { 100: 3, 200: 1 });
  // fewer copies of 100, a new card 300: union, larger count kept
  await post("/api/me/sync", { collection: { 100: 1, 300: 2 }, stats: {} }, tok);
  assert.deepStrictEqual(await me(tok), { 100: 3, 200: 1, 300: 2 });
  // more copies raise the count
  await post("/api/me/sync", { collection: { 100: 5 }, stats: {} }, tok);
  assert.strictEqual((await me(tok))["100"], 5);
  // replace:true sets the list exactly (new clients that merged first)
  await post("/api/me/sync", { collection: { 100: 2 }, replace: true, stats: {} }, tok);
  assert.deepStrictEqual(await me(tok), { 100: 2 });
  // stats totals follow the stored collection
  const st = (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.stats;
  assert.strictEqual(st.total_cards, 2);
});

const deck = (main, updated, extra = {}) => ({ main, fusion: [], side: [], updated, ...extra });
const decksOf = async (tok) => (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.decks;

test("decks: merge per deck by newest update, nothing dropped by a missing deck, explicit delete only", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "DeckTest" }))[1].token;
  const other = (await post("/api/auth/guest", { displayName: "DeckOther" }))[1];
  await post("/api/me/sync", { collection: {}, decks: { items: { A: deck([1, 2], 100), B: deck([3], 100) }, active: { joey: deck([9], 100) } } }, tok);
  let d = await decksOf(tok);
  assert.deepStrictEqual(Object.keys(d.items).sort(), ["A", "B"]);
  // a device that only has C: A and B stay
  await post("/api/me/sync", { collection: {}, decks: { items: { C: deck([4], 50) } } }, tok);
  d = await decksOf(tok);
  assert.deepStrictEqual(Object.keys(d.items).sort(), ["A", "B", "C"]);
  // an older A does not replace a newer one, a newer A does
  await post("/api/me/sync", { collection: {}, decks: { items: { A: deck([7], 90) } } }, tok);
  assert.deepStrictEqual((await decksOf(tok)).items.A.main, [1, 2]);
  await post("/api/me/sync", { collection: {}, decks: { items: { A: deck([7, 8], 200) } } }, tok);
  assert.deepStrictEqual((await decksOf(tok)).items.A.main, [7, 8]);
  // a sync with no decks field (old client) leaves them alone
  await post("/api/me/sync", { collection: {}, stats: {} }, tok);
  assert.strictEqual(Object.keys((await decksOf(tok)).items).length, 3);
  // delete: older than the last update does nothing, newer removes
  await post("/api/me/sync", { collection: {}, decks: { deleted: { B: 50 } } }, tok);
  assert.ok((await decksOf(tok)).items.B);
  await post("/api/me/sync", { collection: {}, decks: { deleted: { B: 500 } } }, tok);
  assert.ok(!(await decksOf(tok)).items.B);
  // junk is cleaned: bad ids, empty decks, bad names. X is a deck of nothing but refusals - a non-numeric
  // id and an id past the ceiling - and must be dropped. Card id 0 is a real card as of this commit, so it is
  // no longer part of the junk fixture; its own behaviour is covered by test/deck_card_id_zero.test.js.
  await post("/api/me/sync", { collection: {}, decks: { items: { "": deck([1], 1), X: { main: ["a", 99999] }, Y: deck([5, "z", 10000, 6], 10) } } }, tok);
  d = await decksOf(tok);
  assert.ok(!d.items.X && !d.items[""]);
  assert.deepStrictEqual(d.items.Y.main, [5, 6]);
  // another player never sees them
  const view = (await j("/api/players/" + (await me2(tok)), { headers: { Authorization: "Bearer " + other.token } }));
  assert.ok(!(view[1] && view[1].player && view[1].player.decks));
});
async function me2(tok) { return (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.playerId; }
