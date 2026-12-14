"use strict";
// Run: cd relay-server && node --test test/challenge_ban.test.js
//
// The relay half of the challenge ladder. The client counts a decline only when it was the player's
// own (he was shown the prompt, looking at it, idle in the online lobby); the relay decides what the
// decline costs and keeps the record, so a ban survives a reinstall. The refusal itself is the one
// that already existed for a player who answered No, with storage behind it.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const WebSocket = require("ws");

const PORT = 19000 + Math.floor(Math.random() * 900);
const ADMIN_PASSCODE = "challenge-test-admin";
const base = `http://127.0.0.1:${PORT}`;
const wsBase = `ws://127.0.0.1:${PORT}`;
let proc;
let dir;

const post = async (p, body, tok) => {
  const r = await fetch(base + p, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) },
    body: JSON.stringify(body)
  });
  return [r.status, await r.json().catch(() => null)];
};

async function guest(name) {
  const [, body] = await post("/api/auth/guest", { displayName: name });
  return body;
}

/** A signed-in socket that keeps every frame it receives, so a test can wait for one by type. */
function connect(token) {
  const ws = new WebSocket(wsBase);
  const frames = [];
  const waiters = [];
  ws.on("message", (raw) => {
    let msg = null;
    try {
      msg = JSON.parse(String(raw));
    } catch {
      return;
    }
    frames.push(msg);
    for (let i = waiters.length - 1; i >= 0; i -= 1) {
      if (waiters[i].type === msg.type) {
        const w = waiters.splice(i, 1)[0];
        clearTimeout(w.timer);
        w.resolve(msg);
      }
    }
  });
  const ready = new Promise((resolve, reject) => {
    ws.once("open", resolve);
    ws.once("error", reject);
  });
  return {
    ws,
    frames,
    ready,
    send(obj) {
      ws.send(JSON.stringify(obj));
    },
    wait(type, ms = 4000) {
      // Frames are consumed: asking twice for the same type must return two different frames, or a
      // second decline would read the first one's answer.
      const i = frames.findIndex((f) => f.type === type);
      if (i >= 0) return Promise.resolve(frames.splice(i, 1)[0]);
      return new Promise((resolve, reject) => {
        const w = {
          type,
          resolve: (msg) => {
            const j = frames.indexOf(msg);
            if (j >= 0) frames.splice(j, 1);
            resolve(msg);
          }
        };
        w.timer = setTimeout(() => reject(new Error("no " + type + " frame")), ms);
        waiters.push(w);
      });
    },
    close() {
      ws.close();
    }
  };
}

async function signedInSocket(displayName) {
  const g = await guest(displayName);
  const s = connect(g.token);
  await s.ready;
  s.send({ type: "presence", token: g.token, available: true });
  await s.wait("presence_ok");
  return { ...s, token: g.token, playerId: g.player.id || g.player.playerId };
}

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-challenge-"));
  proc = spawn("node", ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(PORT), STORE_DATA_DIR: dir, ADMIN_PASSCODE },
    stdio: "ignore"
  });
  for (let i = 0; i < 60; i += 1) {
    try {
      await fetch(base + "/health");
      return;
    } catch {
      await new Promise((r) => setTimeout(r, 100));
    }
  }
  throw new Error("relay did not start");
});

test.after(() => {
  if (proc) proc.kill();
});

test("a challenge still reaches an ordinary player, and the relay answers a counted decline with the next step", async () => {
  const a = await signedInSocket("Challenger");
  const b = await signedInSocket("Decliner");
  const roomCode = "100001";

  a.send({ type: "invite_duel", targetId: b.playerId, roomCode, game: "yugi", pool: "competitive", fromName: "Challenger" });
  const status = await a.wait("invite_status");
  assert.strictEqual(status.delivered, true, "the challenge is delivered to a player who is not banned");
  const invite = await b.wait("duel_invite");
  assert.strictEqual(invite.roomCode, roomCode);

  b.send({ type: "challenge_decline", roomCode });
  const pen = await b.wait("challenge_penalty");
  assert.strictEqual(pen.counted, true, "a decline for an invite the relay delivered counts");
  assert.strictEqual(pen.step, 1, "the first decline is a warning");
  assert.strictEqual(pen.banSeconds, 0, "a warning bans for nothing");

  a.close();
  b.close();
});

test("a counted decline for a challenge that was never delivered is refused", async () => {
  const c = await signedInSocket("Inventor");
  c.send({ type: "challenge_decline", roomCode: "999999" });
  const pen = await c.wait("challenge_penalty");
  assert.strictEqual(pen.counted, false, "no invite was delivered for that room, so nothing counts");
  c.close();
});

test("the second decline bans for fifteen minutes and the relay refuses to deliver challenges to him", async () => {
  const a = await signedInSocket("SecondSender");
  const b = await signedInSocket("SecondDecliner");
  const roomCode = "100002";

  a.send({ type: "invite_duel", targetId: b.playerId, roomCode, game: "yugi", pool: "competitive", fromName: "SecondSender" });
  await b.wait("duel_invite");
  b.send({ type: "challenge_decline", roomCode });
  await b.wait("challenge_penalty");

  const roomCode2 = "100003";
  a.send({ type: "invite_duel", targetId: b.playerId, roomCode: roomCode2, game: "yugi", pool: "competitive", fromName: "SecondSender" });
  await b.wait("duel_invite");
  b.send({ type: "challenge_decline", roomCode: roomCode2 });
  const pen = await b.wait("challenge_penalty");
  assert.strictEqual(pen.step, 2);
  assert.strictEqual(pen.banSeconds, 900, "the second decline bans for 15 minutes");
  assert.ok(pen.banUntil > Date.now(), "the ban is in the future");

  // Now the refusal is the relay's, not the client's: the challenge is not delivered at all.
  a.send({ type: "invite_duel", targetId: b.playerId, roomCode: "100004", game: "yugi", pool: "competitive", fromName: "SecondSender" });
  const err = await a.wait("invite_error");
  assert.strictEqual(err.code, "target_banned", "a banned player is not delivered a challenge");
  assert.ok(!b.frames.some((f) => f.type === "duel_invite" && f.roomCode === "100004"), "and nothing reaches him");

  a.close();
  b.close();
});

test("a banned player cannot send a challenge either", async () => {
  const a = await signedInSocket("BannedSender");
  const b = await signedInSocket("Bystander");
  const roomCode = "100005";

  b.send({ type: "invite_duel", targetId: a.playerId, roomCode, game: "yugi", pool: "competitive", fromName: "Bystander" });
  await a.wait("duel_invite");
  a.send({ type: "challenge_decline", roomCode });
  await a.wait("challenge_penalty");
  const roomCode2 = "100006";
  b.send({ type: "invite_duel", targetId: a.playerId, roomCode: roomCode2, game: "yugi", pool: "competitive", fromName: "Bystander" });
  await a.wait("duel_invite");
  a.send({ type: "challenge_decline", roomCode: roomCode2 });
  await a.wait("challenge_penalty");

  a.send({ type: "invite_duel", targetId: b.playerId, roomCode: "100007", game: "yugi", pool: "competitive", fromName: "BannedSender" });
  const err = await a.wait("invite_error");
  assert.strictEqual(err.code, "sender_banned", "a ban blocks sending as well as receiving");

  a.close();
  b.close();
});

test("the record is on the player row, an admin can read and write it, and a fresh session learns the ban", async () => {
  const g = await guest("StoredBan");
  const playerId = g.player.id || g.player.playerId;
  const login = await post("/api/admin/login", { passcode: ADMIN_PASSCODE });
  assert.strictEqual(login[0], 200, "the admin passcode is the one the server was started with");
  const adminToken = login[1].token;

  const noAuth = await post(`/api/admin/players/${playerId}/challenge`, { banUntil: 1 });
  assert.strictEqual(noAuth[0], 401, "the endpoint is admin-only");

  const until = Date.now() + 900 * 1000;
  const wrote = await post(`/api/admin/players/${playerId}/challenge`, { banUntil: until, declineCount: 2, lastDeclineAt: Date.now() }, adminToken);
  assert.strictEqual(wrote[0], 200);
  assert.strictEqual(wrote[1].step, 2);
  assert.strictEqual(wrote[1].banUntil, until);

  // It is on the row, not in the process: a new session reads it back.
  const s = connect(g.token);
  await s.ready;
  s.send({ type: "presence", token: g.token, available: true });
  const ok = await s.wait("presence_ok");
  assert.strictEqual(ok.challengeBanUntil, until, "a fresh session learns the ban from the record");
  assert.strictEqual(ok.challengeDeclineCount, 2);
  s.close();

  const cleared = await post(`/api/admin/players/${playerId}/challenge`, { clear: true }, adminToken);
  assert.strictEqual(cleared[0], 200);
  assert.strictEqual(cleared[1].step, 0);
  assert.strictEqual(cleared[1].banUntil, 0);
});

test("a ban that has run out stops refusing, and the counter returns to the first step after 24 hours", async () => {
  const a = await signedInSocket("ExpiredSender");
  const b = await signedInSocket("ExpiredDecliner");
  const playerId = b.playerId;
  const login = await post("/api/admin/login", { passcode: ADMIN_PASSCODE });
  const adminToken = login[1].token;

  // A ban that ended a minute ago: delivery works again.
  await post(`/api/admin/players/${playerId}/challenge`, { banUntil: Date.now() - 60 * 1000, declineCount: 2, lastDeclineAt: Date.now() }, adminToken);
  a.send({ type: "invite_duel", targetId: playerId, roomCode: "100008", game: "yugi", pool: "competitive", fromName: "ExpiredSender" });
  const status = await a.wait("invite_status");
  assert.strictEqual(status.delivered, true, "an expired ban no longer refuses delivery");

  // A counted decline whose last one is older than the window starts the ladder over at step 1.
  await post(`/api/admin/players/${playerId}/challenge`, { banUntil: 0, declineCount: 2, lastDeclineAt: Date.now() - 86400 * 1000 - 1000 }, adminToken);
  const roomCode = "100009";
  a.send({ type: "invite_duel", targetId: playerId, roomCode, game: "yugi", pool: "competitive", fromName: "ExpiredSender" });
  await b.wait("duel_invite");
  b.send({ type: "challenge_decline", roomCode });
  const pen = await b.wait("challenge_penalty");
  assert.strictEqual(pen.step, 1, "24 hours with no decline returns the counter to the first step");
  assert.strictEqual(pen.banSeconds, 0, "so the decline is a warning again, not a ban");

  a.close();
  b.close();
});
