"use strict";
// Run: cd relay-server && node --test test/availability_optout.test.js
//
// The launch question ("هل ستلعب أونلاين؟") is an answer the relay has to hold, not only the client.
// A player who answered no is still online: his light is lit, but nobody can send him a challenge,
// and the players list shows that light RED instead of green. This file measures both halves on a
// real relay with real sockets, plus the control that turning the answer back on reopens both, and
// the control that a client which never sends the field is left exactly as challengeable as before.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const WebSocket = require("ws");

const PORT = 19000 + Math.floor(Math.random() * 1000);
const base = `http://127.0.0.1:${PORT}`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let proc;
let dir;

const j = async (p, o = {}) => {
  const r = await fetch(base + p, o);
  return [r.status, await r.json().catch(() => null)];
};
const post = (p, body) =>
  j(p, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
const get = (p, tok) => j(p, { headers: { Authorization: "Bearer " + tok } });

function open(url, name) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    const peer = {
      name,
      msgs: [],
      ws,
      send: (obj) => ws.send(JSON.stringify(obj)),
      close: () => ws.close(),
      types: () => peer.msgs.map((m) => m.type),
      async waitFor(type, predicate = () => true, ms = 4000) {
        const deadline = Date.now() + ms;
        while (Date.now() < deadline) {
          const hit = peer.msgs.find((m) => m.type === type && predicate(m));
          if (hit) return hit;
          await sleep(10);
        }
        throw new Error(`${name}: no ${type} within ${ms}ms; got ${JSON.stringify(peer.types())}`);
      },
      async maybe(type, ms = 700) {
        try {
          return await peer.waitFor(type, () => true, ms);
        } catch {
          return null;
        }
      }
    };
    ws.on("message", (data) => {
      try {
        peer.msgs.push(JSON.parse(data.toString()));
      } catch {
        /* binary or junk: not part of these cases */
      }
    });
    ws.on("open", () => resolve(peer));
    ws.on("error", (err) => reject(new Error(`${name} socket error: ${err.message}`)));
  });
}

async function guest(name) {
  const [status, body] = await post("/api/auth/guest", { displayName: name });
  assert.strictEqual(status, 200, `guest account for ${name}: ${JSON.stringify(body)}`);
  const [meStatus, me] = await get("/api/me", body.token);
  assert.strictEqual(meStatus, 200);
  return { token: body.token, id: me.player.playerId };
}

async function presence(relayUrl, account, available) {
  const peer = await open(relayUrl, account.id);
  const frame = { type: "presence", token: account.token };
  if (available !== undefined) frame.available = available;
  peer.send(frame);
  await peer.waitFor("presence_ok");
  return peer;
}

const rowFor = async (viewerToken, id) => {
  const [status, body] = await get("/api/players", viewerToken);
  assert.strictEqual(status, 200);
  return (body.players || []).find((p) => p.playerId === id) || null;
};

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-availability-"));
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

test("a player who answered no is online, refuses challenges at the relay, and reads red in the list", async (t) => {
  const challenger = await guest("Hana");
  const declined = await guest("Omar");
  const relayUrl = `ws://127.0.0.1:${PORT}`;
  const a = await presence(relayUrl, challenger, true);
  const b = await presence(relayUrl, declined, false);
  t.after(() => {
    a.close();
    b.close();
  });

  // Half one, in the list: online, and the lamp's field says he is not accepting challenges.
  const optedOutRow = await rowFor(challenger.token, declined.id);
  assert.ok(optedOutRow, "the opted-out player is in the players list at all");
  assert.strictEqual(optedOutRow.online, true, "he said no to online play, he is not disconnected");
  assert.strictEqual(optedOutRow.acceptsChallenges, false, "his row says red, not green");
  const selfRow = await rowFor(challenger.token, challenger.id);
  assert.strictEqual(selfRow.acceptsChallenges, true, "the player who said yes still reads green");

  // Half two: the challenge is refused at the relay, not delivered and then declined on his device.
  const invite = { type: "invite_duel", targetId: declined.id, roomCode: "424242", game: "yugi", pool: "competitive", fromName: "Hana" };
  a.send(invite);
  const refused = await a.waitFor("invite_error");
  assert.strictEqual(refused.code, "target_not_accepting", `challenge answer: ${JSON.stringify(refused)}`);
  assert.strictEqual(refused.targetId, declined.id);
  const leaked = await b.maybe("duel_invite", 500);
  assert.strictEqual(leaked, null, "no invite reaches the player who said no");

  // Control: the same challenge to the same player, after he says yes, is delivered.
  b.send({ type: "availability", available: true });
  const ack = await b.waitFor("availability_ok");
  assert.strictEqual(ack.available, true);
  const rowNow = await rowFor(challenger.token, declined.id);
  assert.strictEqual(rowNow.acceptsChallenges, true, "the lamp follows the answer back to green");
  a.msgs.length = 0;
  a.send({ ...invite, roomCode: "424243" });
  const status = await a.waitFor("invite_status");
  assert.strictEqual(status.delivered, true, `after the yes the invite is delivered: ${JSON.stringify(status)}`);
  const arrived = await b.waitFor("duel_invite");
  assert.strictEqual(arrived.roomCode, "424243");
});

test("control: a client that never sends the field stays challengeable, and leaving clears the no", async (t) => {
  const challenger = await guest("Hana2");
  const quiet = await guest("Quiet");
  const relayUrl = `ws://127.0.0.1:${PORT}`;
  const a = await presence(relayUrl, challenger, true);
  // No `available` field: an older build, which must not be cut off by this change.
  const old = await presence(relayUrl, quiet, undefined);
  t.after(() => {
    a.close();
    old.close();
  });
  const oldRow = await rowFor(challenger.token, quiet.id);
  assert.strictEqual(oldRow.acceptsChallenges, true, "an older client that sends no answer stays green");
  a.send({ type: "invite_duel", targetId: quiet.id, roomCode: "515151", game: "yugi", pool: "competitive", fromName: "Hana2" });
  const status = await a.waitFor("invite_status");
  assert.strictEqual(status.delivered, true);

  // The answer belongs to the session: a player who disconnects and reconnects without a no is green
  // again, so a stale no can never outlive the connection that said it.
  const again = await guest("Again");
  const c = await presence(relayUrl, again, false);
  const declinedRow = await rowFor(challenger.token, again.id);
  assert.strictEqual(declinedRow.acceptsChallenges, false);
  c.close();
  await sleep(200);
  const reconnected = await presence(relayUrl, again, undefined);
  t.after(() => reconnected.close());
  const afterRow = await rowFor(challenger.token, again.id);
  assert.strictEqual(afterRow.acceptsChallenges, true, "the no did not survive the connection that gave it");
});
