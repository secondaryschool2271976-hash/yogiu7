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
