"use strict";
// Run: cd relay-server && node --test test/stats_merge.test.js
// Starts a real relay on a spare port and talks HTTP to it.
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
const statsOf = async (tok) => (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.stats;

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-stats-"));
  proc = spawn("node", ["server.js"], { cwd: path.join(__dirname, ".."), env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir }, stdio: "ignore" });
  for (let i = 0; i < 50; i++) { try { await fetch(base + "/health"); return; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  throw new Error("relay did not start");
});
test.after(() => { proc.kill(); });

const account = { collection: { 100: 3, 200: 2, 300: 1 }, stats: {
  wins: 50, losses: 20, draws: 1, monsters: 3, spells: 2, traps: 1, last_game: "kaiba",
  points: 1200, streak: 5, best_streak: 9, r_wins: 30, r_losses: 10, r_draws: 0,
  points_sandbox: 800, streak_sandbox: 2, best_streak_sandbox: 4, s_wins: 7, s_losses: 3, s_draws: 0
} };

test("a reinstall that sends zeros does not erase the account's record", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "Fresh" }))[1].token;
  await post("/api/me/sync", { collection: account.collection, stats: account.stats }, tok);
  // what a fresh install sends: an empty collection and zeroed counters
  await post("/api/me/sync", { collection: {}, stats: { wins: 0, losses: 0, draws: 0, points: 0, streak: 0, best_streak: 0, r_wins: 0, r_losses: 0, points_sandbox: 0, streak_sandbox: 0, s_wins: 0, s_losses: 0 } }, tok);
  const st = await statsOf(tok);
  assert.strictEqual(st.wins, 50);
  assert.strictEqual(st.losses, 20);
  assert.strictEqual(st.draws, 1);
  assert.strictEqual(st.r_wins, 30);
  assert.strictEqual(st.best_streak, 9);
  assert.strictEqual(st.points, 1200, "ranked points must survive a fresh device");
  assert.strictEqual(st.streak, 5, "a running streak must survive a fresh device");
  assert.strictEqual(st.points_sandbox, 800);
  assert.strictEqual(st.last_game, "kaiba");
  // and the cards are still there
  const col = (await j("/api/me", { headers: { Authorization: "Bearer " + tok } }))[1].player.collection;
  assert.deepStrictEqual(col, { 100: 3, 200: 2, 300: 1 });
});

test("lifetime counters never go down, even from a device that is up to date", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "Monotone" }))[1].token;
  await post("/api/me/sync", { collection: account.collection, stats: account.stats }, tok);
  await post("/api/me/sync", { collection: account.collection, stats: { ...account.stats, wins: 10, losses: 2, r_wins: 1, best_streak: 1 } }, tok);
  const st = await statsOf(tok);
  assert.strictEqual(st.wins, 50);
  assert.strictEqual(st.losses, 20);
  assert.strictEqual(st.r_wins, 30);
  assert.strictEqual(st.best_streak, 9);
});

test("a device that is not behind can still lower points and reset a streak", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "Legit" }))[1].token;
  await post("/api/me/sync", { collection: account.collection, stats: account.stats }, tok);
  // same collection: this device knows everything the account does, so its numbers are trusted
  await post("/api/me/sync", { collection: account.collection, stats: { ...account.stats, points: 1100, streak: 0, last_game: "joey" } }, tok);
  const st = await statsOf(tok);
  assert.strictEqual(st.points, 1100);
  assert.strictEqual(st.streak, 0);
  assert.strictEqual(st.last_game, "joey");
  assert.strictEqual(st.best_streak, 9, "the best streak stays the best");
});

test("per-game progress and the ladder survive a device that sends none, and only grow", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "Ladder" }))[1].token;
  await post("/api/me/sync", { collection: account.collection, stats: { ...account.stats,
    games: { yugi: { new_ladder: { level: 3, stages: { "1": ["NL1G0", "NL1G1"], "2": ["NL2G0"] } } } } } }, tok);
  // a 1.7.6 client, and a fresh install, send no games at all
  await post("/api/me/sync", { collection: {}, stats: { wins: 0 } }, tok);
  let st = await statsOf(tok);
  assert.strictEqual(st.games.yugi.new_ladder.level, 3);
  assert.deepStrictEqual(st.games.yugi.new_ladder.stages["1"], ["NL1G0", "NL1G1"]);
  // a later device adds a level: highest level wins, every earlier stage stays
  await post("/api/me/sync", { collection: account.collection, stats: { ...account.stats,
    games: { yugi: { new_ladder: { level: 4, stages: { "4": ["NL4G0"] } } } } } }, tok);
  st = await statsOf(tok);
  assert.strictEqual(st.games.yugi.new_ladder.level, 4);
  assert.deepStrictEqual(Object.keys(st.games.yugi.new_ladder.stages).sort(), ["1", "2", "4"]);
  assert.deepStrictEqual(st.games.yugi.new_ladder.stages["4"], ["NL4G0"]);
  // junk is refused rather than stored
  await post("/api/me/sync", { collection: account.collection, stats: { ...account.stats,
    games: { yugi: { new_ladder: { level: -4, stages: { "x": ["a"], "1": [1, "ok"] } } } } } }, tok);
  st = await statsOf(tok);
  assert.strictEqual(st.games.yugi.new_ladder.level, 4);
  assert.deepStrictEqual(st.games.yugi.new_ladder.stages["1"], ["NL1G0", "NL1G1", "ok"]);
});

test("a sync with no stats field at all keeps the account's stats", async () => {
  const tok = (await post("/api/auth/guest", { displayName: "NoStats" }))[1].token;
  await post("/api/me/sync", { collection: account.collection, stats: account.stats }, tok);
  await post("/api/me/sync", { collection: account.collection }, tok);
  const st = await statsOf(tok);
  assert.strictEqual(st.wins, 50);
  assert.strictEqual(st.points, 1200);
});
