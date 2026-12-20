"use strict";
// Run: cd relay-server && node --test test/drop_report.test.js
//
// A duel whose socket dies never reaches the result screen (Game.lan_lost -> open_title), so the
// local match log has no row for it and nothing anywhere counted a drop. This file measures the
// counter that closes that hole: the client posts one row per socket end that produced no result,
// the relay counts it by reason and by role on /health, and the relay's own view of a seat ending is
// counted beside it. The control that matters is the last one: a finished duel posts nothing, so the
// counter cannot fill up with duels that did not drop.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const WebSocket = require("ws");

const PORT = 20000 + Math.floor(Math.random() * 1000);
const base = `http://127.0.0.1:${PORT}`;
const wsUrl = `ws://127.0.0.1:${PORT}`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let proc;
let dir;

const j = async (p, o = {}) => {
  const r = await fetch(base + p, o);
  return [r.status, await r.json().catch(() => null)];
};
const post = (p, body) =>
  j(p, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
const health = async () => (await j("/health"))[1];

function open(name) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(wsUrl);
    const peer = {
      name,
      msgs: [],
      ws,
      send: (obj) => ws.send(JSON.stringify(obj)),
      types: () => peer.msgs.map((m) => m.type),
      async waitFor(type, ms = 4000) {
        const deadline = Date.now() + ms;
        while (Date.now() < deadline) {
          const hit = peer.msgs.find((m) => m.type === type);
          if (hit) return hit;
          await sleep(10);
        }
        throw new Error(`${name}: no ${type} within ${ms}ms; got ${JSON.stringify(peer.types())}`);
      }
    };
    ws.on("message", (data) => {
      try {
        peer.msgs.push(JSON.parse(data.toString()));
      } catch {
        /* binary: not part of these cases */
      }
    });
    ws.on("open", () => resolve(peer));
    ws.on("error", (err) => reject(new Error(`${name} socket error: ${err.message}`)));
  });
}

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-drops-"));
  proc = spawn("node", ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir },
    stdio: "ignore"
  });
  for (let i = 0; i < 60; i++) {
    try {
      await fetch(base + "/health");
      return;
    } catch {
      await sleep(100);
    }
  }
  throw new Error("relay did not start");
});
test.after(() => {
  proc.kill();
  fs.rmSync(dir, { recursive: true, force: true });
});

test("a drop row is counted by reason and by role, and the health endpoint shows it", async () => {
  const before = await health();
  assert.ok(before.drops, "/health carries a drops block");
  assert.ok(before.relayCloses, "/health carries a relayCloses block");
  const baseTotal = before.drops.total;

  const [s1, b1] = await post("/api/online/drop", {
    role: "guest",
    room: "123456",
    build: "v2.1.6-shadow",
    reason: "local_disconnect",
    ms: 41234,
    sent: 210,
    received: 7,
    focused: false,
    game: "yugi",
    pool: "competitive"
  });
  assert.strictEqual(s1, 200);
  assert.deepStrictEqual(b1, { ok: true });

  const [s2] = await post("/api/online/drop", {
    role: "host",
    room: "654321",
    build: "v2.1.6-shadow",
    reason: "opponent_silent",
    ms: 130012,
    sent: 44,
    received: 0,
    focused: true
  });
  assert.strictEqual(s2, 200);

  const after = await health();
  assert.strictEqual(after.drops.total, baseTotal + 2, "two rows counted");
  assert.strictEqual(after.drops.byReason.local_disconnect, 1);
  assert.strictEqual(after.drops.byReason.opponent_silent, 1);
  assert.strictEqual(after.drops.byRole.guest, 1);
  assert.strictEqual(after.drops.byRole.host, 1);
});

test("a reason is one short token: junk is cut down, and a missing reason is named, never stored", async () => {
  const [status] = await post("/api/online/drop", {
    role: "guest",
    reason: "  Peer_Left <script>alert(1)</script> " + "x".repeat(200)
  });
  assert.strictEqual(status, 200);
  const h = await health();
  const reasons = Object.keys(h.drops.byReason);
  const junk = reasons.find((r) => r.startsWith("peer_left"));
  assert.ok(junk, `a peer_left_* token is what got stored, got ${JSON.stringify(reasons)}`);
  assert.ok(junk.length <= 40, "the token is capped at 40 characters");
  assert.ok(!/[^a-z0-9_:-]/.test(junk), "nothing but [a-z0-9_:-] survives");

  await post("/api/online/drop", { role: "guest" });
  const h2 = await health();
  assert.strictEqual(h2.drops.byReason.unknown, 1, "a row with no reason is counted as unknown");
});

test("a malformed body is refused and counts nothing", async () => {
  const before = await health();
  const r = await fetch(base + "/api/online/drop", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: "{not json"
  });
  assert.strictEqual(r.status, 400);
  const after = await health();
  assert.strictEqual(after.drops.total, before.drops.total, "a refused body moves no counter");
});

test("a seat that ends on the relay is counted on the relay's own side, with its reason", async () => {
  const before = await health();
  const host = await open("host");
  host.send({ type: "host", game: "yugi", name: "DropProbe", pool: "sandbox", allowWatch: false });
  await host.waitFor("hosted");
  assert.ok(before.relayCloses.total >= 0);
  host.ws.terminate();
  let after = null;
  for (let i = 0; i < 80; i++) {
    await sleep(50);
    after = await health();
    if (after.relayCloses.total > before.relayCloses.total) break;
  }
  assert.ok(after.relayCloses.total > before.relayCloses.total, "the relay counted the seat ending");
  const counted = (after.relayCloses.byReason.disconnected || 0) + (after.relayCloses.byReason.timeout || 0) +
    (after.relayCloses.byReason.error || 0);
  assert.ok(counted >= 1, `a disconnect reason was recorded, got ${JSON.stringify(after.relayCloses.byReason)}`);
});

test("control: a duel that ends normally posts nothing, so the counter cannot fill with finished duels", async () => {
  // The client sends a drop row only from _finish_close(lost=true) and from the stall clock. A duel
  // that reaches its result screen closes the socket with lost=false, which posts no row. This is the
  // arm that would catch a counter wired to "every socket end" instead of "every lost socket".
  const before = await health();
  const host = await open("host2");
  host.send({ type: "host", game: "yugi", name: "CleanEnd", pool: "sandbox", allowWatch: false });
  await host.waitFor("hosted");
  host.ws.close(1000, "done");
  await sleep(600);
  const after = await health();
  assert.strictEqual(after.drops.total, before.drops.total, "a clean close adds no drop row");
  assert.ok(after.relayCloses.total > before.relayCloses.total, "but the relay still counted the seat ending");
});
