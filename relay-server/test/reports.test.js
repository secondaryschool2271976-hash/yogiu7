"use strict";
// Run: cd relay-server && node --test test/reports.test.js
//
// The report system's server half, driven over the wire against a real relay: intake from a player,
// the verified/unverified answer, the panel's list, the ban ladder on both sides, and the four places
// a ban has to hold (global chat, DM, invites in both directions, and the two room seats).
//
// Every cell below starts the relay itself and fails if it did not start, so a green run means the
// assertions ran against a live process and not against nothing.
const test = require("node:test");
const assert = require("node:assert");
const { spawn } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const WebSocket = require("ws");

const PORT = 20000 + Math.floor(Math.random() * 900);
const PORT_BARE = PORT + 901;
const REPORTS_PASSCODE = "reports-test-pass";
const ADMIN_PASSCODE = "admin-test-pass-different";
const base = `http://127.0.0.1:${PORT}`;
const wsBase = `ws://127.0.0.1:${PORT}`;
let proc;
let bareProc;
let dir;
let bareDir;

const post = async (p, body, tok) => {
  const r = await fetch(base + p, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) },
    body: JSON.stringify(body)
  });
  return [r.status, await r.json().catch(() => null)];
};

const get = async (p, tok) => {
  const r = await fetch(base + p, { headers: tok ? { Authorization: "Bearer " + tok } : {} });
  return [r.status, await r.json().catch(() => null)];
};

async function guest(name) {
  const [status, body] = await post("/api/auth/guest", { displayName: name });
  assert.equal(status, 200, "guest sign-in failed: " + JSON.stringify(body));
  return body;
}

/** A signed-in socket that keeps every frame it receives, so a cell can wait for one by type. */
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
      // Frames are consumed, so asking twice for the same type returns two different frames.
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
  const ok = await s.wait("presence_ok");
  return { ...s, token: g.token, playerId: g.player.id || g.player.playerId, displayName: ok.displayName || displayName, presence: ok };
}

let cachedReportsToken = "";
async function reportsToken() {
  if (cachedReportsToken) return cachedReportsToken;
  const [status, body] = await post("/api/reports/login", { passcode: REPORTS_PASSCODE });
  assert.equal(status, 200, "reports login failed: " + JSON.stringify(body));
  assert.ok(body.token, "no token");
  cachedReportsToken = body.token;
  return cachedReportsToken;
}

/** The panel row for one report id, read the way the game reads it. */
async function panelRow(id, tok) {
  const [status, body] = await get("/api/reports/list?status=all&limit=200", tok);
  assert.equal(status, 200, "list failed: " + JSON.stringify(body));
  return body.reports.find((r) => r.id === id) || null;
}

test.before(async () => {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-reports-"));
  proc = spawn("node", ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: {
      ...process.env,
      PORT: String(PORT),
      STORE_DATA_DIR: dir,
      ADMIN_PASSCODE,
      REPORTS_PASSCODE
    },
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
  if (bareProc) bareProc.kill();
});

test("1. a report stores both players' names and ids, and the panel returns them", async () => {
  const a = await signedInSocket("repa");
  const b = await signedInSocket("repb");
  const tok = await reportsToken();

  a.send({ type: "report_send", surface: "duel", reportedId: b.playerId, body: "you are trash" });
  const ok = await a.wait("report_ok");
  assert.equal(ok.reportedId, b.playerId);

  const row = await panelRow(ok.id, tok);
  assert.ok(row, "the report is not in the panel's list");
  assert.equal(row.reporterId, a.playerId);
  assert.equal(row.reportedId, b.playerId);
  assert.equal(row.reporterName, "repa");
  assert.equal(row.reportedName, "repb");
  assert.equal(row.surface, "duel");
  assert.equal(row.body, "you are trash");
  assert.equal(row.status, "open");
  assert.equal(row.verified, false);
  assert.equal(row.verifyReason, "duel_chat_not_stored");
  assert.equal(row.reportedBan.banned, false);
  a.close();
  b.close();
});

test("2. a global message report is verified against the row the relay itself stored", async () => {
  const a = await signedInSocket("gla");
  const b = await signedInSocket("glb");
  const tok = await reportsToken();

  a.send({ type: "chat_global_send", text: "hello world" });
  const heard = await b.wait("chat_global");
  assert.ok(heard.message && heard.message.id, "no message id on the broadcast");

  b.send({ type: "report_send", surface: "global", reportedId: a.playerId, messageId: heard.message.id, body: heard.message.body });
  const ok = await b.wait("report_ok");
  assert.equal(ok.verified, true, "a report of a message the relay stored should be verified");

  const row = await panelRow(ok.id, tok);
  assert.equal(row.verified, true);
  assert.equal(row.verifyReason, "");
  assert.equal(row.messageId, heard.message.id);
  a.close();
  b.close();
});

test("3. a report whose copy does not match the stored body is unverified, and says why", async () => {
  const a = await signedInSocket("cpa");
  const b = await signedInSocket("cpb");
  const tok = await reportsToken();

  a.send({ type: "chat_global_send", text: "the real words" });
  const heard = await b.wait("chat_global");

  b.send({ type: "report_send", surface: "global", reportedId: a.playerId, messageId: heard.message.id, body: "words he never said" });
  const ok = await b.wait("report_ok");
  assert.equal(ok.verified, false);

  const row = await panelRow(ok.id, tok);
  assert.equal(row.verified, false);
  assert.equal(row.verifyReason, "body_mismatch");
  a.close();
  b.close();
});

test("4. a DM report is verified only when the reporter is the receiving side", async () => {
  const a = await signedInSocket("dma");
  const b = await signedInSocket("dmb");
  const tok = await reportsToken();

  // Friends first: a DM is refused between strangers.
  await post("/api/friends/request", { targetId: b.playerId }, a.token);
  await post("/api/friends/respond", { fromId: a.playerId, accept: true }, b.token);

  a.send({ type: "chat_dm_send", toId: b.playerId, text: "private words" });
  const heard = await b.wait("chat_dm");
  assert.ok(heard.message && heard.message.id);

  b.send({ type: "report_send", surface: "dm", reportedId: a.playerId, messageId: heard.message.id, body: heard.message.body });
  const ok = await b.wait("report_ok");
  assert.equal(ok.verified, true, "the receiver's report of a stored DM should be verified");

  // The sender cannot report his own message as if the other player had written it.
  a.send({ type: "report_send", surface: "dm", reportedId: b.playerId, messageId: heard.message.id, body: heard.message.body });
  const bad = await a.wait("report_ok");
  assert.equal(bad.verified, false);
  const row = await panelRow(bad.id, tok);
  assert.equal(row.verifyReason, "sender_mismatch");
  a.close();
  b.close();
});

test("5. refusals: unauthenticated, self-report, empty body, unknown surface", async () => {
  const a = await signedInSocket("refa");

  // No presence, so no session: the report is refused rather than filed against nobody.
  const anon = connect("not-a-token");
  await anon.ready;
  anon.send({ type: "report_send", surface: "duel", reportedId: a.playerId, body: "x" });
  const unauthorized = await anon.wait("report_error");
  assert.equal(unauthorized.code, "unauthorized");
  anon.close();

  a.send({ type: "report_send", surface: "duel", reportedId: a.playerId, body: "myself" });
  assert.equal((await a.wait("report_error")).code, "bad_request");

  a.send({ type: "report_send", surface: "duel", reportedId: a.playerId + "9", body: "" });
  assert.equal((await a.wait("report_error")).code, "bad_request");

  a.send({ type: "report_send", surface: "telepathy", reportedId: a.playerId + "9", body: "x" });
  assert.equal((await a.wait("report_error")).code, "bad_request");

  a.close();
});

test("6. repeat reports on the same player are counted, so the panel can show a repeat", async () => {
  const a = await signedInSocket("rpa");
  const b = await signedInSocket("rpb");
  const c = await signedInSocket("rpc");
  const tok = await reportsToken();

  a.send({ type: "report_send", surface: "duel", reportedId: c.playerId, body: "first" });
  const one = await a.wait("report_ok");
  b.send({ type: "report_send", surface: "duel", reportedId: c.playerId, body: "second" });
  const two = await b.wait("report_ok");

  const rowOne = await panelRow(one.id, tok);
  const rowTwo = await panelRow(two.id, tok);
  assert.ok(rowOne.repeatCount >= 2, "the first report should already count the repeat");
  assert.equal(rowOne.repeatCount, rowTwo.repeatCount);
  assert.ok(rowOne.repeatCount >= 2);
  a.close();
  b.close();
  c.close();
});

test("7. a 1-day ban stops chat, DMs, invites both ways, the queue, and both room seats", async () => {
  const offender = await signedInSocket("banme");
  const other = await signedInSocket("victim");
  const host = await signedInSocket("hoster");
  const tok = await reportsToken();

  offender.send({ type: "report_send", surface: "duel", reportedId: other.playerId, body: "before the ban" });
  const report = await offender.wait("report_ok");

  // The ban lands on the reported player.
  const [status, applied] = await post(`/api/reports/${report.id}/action`, { action: "ban", target: "reported", duration: "1d" }, tok);
  assert.equal(status, 200, JSON.stringify(applied));
  assert.equal(applied.report.action, "ban");
  assert.equal(applied.report.actionTarget, "reported");
  assert.equal(applied.ban.banned, true);
  assert.ok(applied.ban.until > Date.now() + 23 * 3600 * 1000, "a 1-day ban should end about a day out");

  // His open session is told at once.
  const told = await other.wait("banned");
  assert.equal(told.banPermanent, false);

  // 1. global chat
  other.send({ type: "chat_global_send", text: "can I talk" });
  const chat = await other.wait("chat_error");
  assert.equal(chat.code, "banned");

  // 2. DM, refused before the friendship test so it does not read as "not_friends"
  other.send({ type: "chat_dm_send", toId: offender.playerId, text: "psst" });
  const dm = await other.wait("chat_error");
  assert.equal(dm.code, "banned");

  // 3. sending an invite
  other.send({ type: "invite_duel", targetId: offender.playerId, roomCode: "123456", game: "joey" });
  const sent = await other.wait("invite_error");
  assert.equal(sent.code, "sender_banned");

  // 4. receiving one
  offender.send({ type: "invite_duel", targetId: other.playerId, roomCode: "123456", game: "joey" });
  const received = await offender.wait("invite_error");
  assert.equal(received.code, "target_banned");

  // 5. opening a room
  other.send({ type: "host", game: "joey", name: "bannedhost" });
  const hosted = await other.wait("error");
  assert.equal(hosted.code, "banned");

  // 6. the matchmaking queue, so he is not paired with someone he cannot then play
  other.send({ type: "matchmaking_join", game: "yugi", pool: "competitive" });
  const queued = await other.wait("matchmaking_error");
  assert.equal(queued.code, "banned");

  // 7. joining one: a clean player opens a room and the banned one tries to take the seat
  host.send({ type: "host", game: "joey", name: "cleanhost" });
  const room = await host.wait("hosted");
  assert.ok(room.code);
  other.send({ type: "join", code: room.code, game: "joey", name: "bannedguest" });
  const joined = await other.wait("error");
  assert.equal(joined.code, "banned");

  offender.close();
  other.close();
  host.close();
});

test("8. the ladder: 1, 2, 3, 5 and 7 days and permanent, and a permanent ban can be lifted", async () => {
  const admin = await reportsToken();
  const target = await signedInSocket("ladder");
  const id = target.playerId;

  const dayMs = 24 * 3600 * 1000;
  for (const [label, days] of [["1d", 1], ["2d", 2], ["3d", 3], ["5d", 5], ["7d", 7]]) {
    const [status, body] = await post(`/api/reports/players/${id}/ban`, { duration: label }, admin);
    assert.equal(status, 200, label + ": " + JSON.stringify(body));
    assert.equal(body.ban.banned, true, label + " did not ban");
    const expected = Date.now() + days * dayMs;
    assert.ok(Math.abs(body.ban.until - expected) < 60 * 1000, `${label} ends ${Math.round((body.ban.until - expected) / 1000)}s off`);
  }

  const [permStatus, perm] = await post(`/api/reports/players/${id}/ban`, { duration: "permanent" }, admin);
  assert.equal(permStatus, 200);
  assert.equal(perm.ban.permanent, true);
  assert.equal(perm.ban.banned, true);

  // A permanent ban is lifted with one clear, or it is a life sentence by accident.
  const [clearStatus, cleared] = await post(`/api/reports/players/${id}/ban`, { clear: true }, admin);
  assert.equal(clearStatus, 200);
  assert.equal(cleared.ban.banned, false);
  assert.equal(cleared.ban.permanent, false);

  target.send({ type: "chat_global_send", text: "back to normal" });
  const heard = await target.wait("chat_global");
  assert.equal(heard.message.body, "back to normal");

  // A duration that is not on the ladder is refused, not rounded into one.
  const [badStatus] = await post(`/api/reports/players/${id}/ban`, { duration: "9d" }, admin);
  assert.equal(badStatus, 400);
  target.close();
});

test("9. the same ladder on the reporter, and the report records which side was banned", async () => {
  const liar = await signedInSocket("liar");
  const accused = await signedInSocket("accused");
  const tok = await reportsToken();

  liar.send({ type: "report_send", surface: "duel", reportedId: accused.playerId, body: "he said a thing" });
  const report = await liar.wait("report_ok");

  const [status, body] = await post(`/api/reports/${report.id}/action`, { action: "ban", target: "reporter", duration: "2d" }, tok);
  assert.equal(status, 200, JSON.stringify(body));
  assert.equal(body.report.actionTarget, "reporter");
  assert.equal(body.playerId, liar.playerId, "the ban landed on the wrong player");
  assert.equal(body.report.reporterBan.banned, true);
  assert.equal(body.report.reportedBan.banned, false);

  liar.send({ type: "chat_global_send", text: "still here" });
  const refused = await liar.wait("chat_error");
  assert.equal(refused.code, "banned");

  accused.send({ type: "chat_global_send", text: "not banned" });
  const fine = await accused.wait("chat_global");
  assert.equal(fine.message.body, "not banned");
  liar.close();
  accused.close();
});

test("10. a ban that runs out stops refusing by the clock, with no message and no round trip", async () => {
  const player = await signedInSocket("shortban");
  const tok = await reportsToken();

  const [status, body] = await post(`/api/reports/players/${player.playerId}/ban`, { durationSeconds: 1 }, tok);
  assert.equal(status, 200, JSON.stringify(body));
  assert.equal(body.ban.banned, true);

  player.send({ type: "chat_global_send", text: "too early" });
  assert.equal((await player.wait("chat_error")).code, "banned");

  await new Promise((r) => setTimeout(r, 1300));

  player.send({ type: "chat_global_send", text: "late enough" });
  const heard = await player.wait("chat_global");
  assert.equal(heard.message.body, "late enough");
  player.close();
});

test("11. the panel has its own passcode: the admin one is refused, and its token cannot touch admin routes", async () => {
  // The admin passcode does not open the reports panel.
  const [adminOnReports] = await post("/api/reports/login", { passcode: ADMIN_PASSCODE });
  assert.equal(adminOnReports, 401);
  // The reports passcode does not open the admin panel.
  const [reportsOnAdmin] = await post("/api/admin/login", { passcode: REPORTS_PASSCODE });
  assert.equal(reportsOnAdmin, 401);

  const tok = await reportsToken();
  const [noToken] = await get("/api/reports/list");
  assert.equal(noToken, 401);
  const [giftWithReports] = await get("/api/admin/gift-codes", tok);
  assert.equal(giftWithReports, 401, "a reports token must not reach the gift codes");

  // An admin token may read the same list, so the web panel does not need a second login.
  const [adminStatus, adminBody] = await post("/api/admin/login", { passcode: ADMIN_PASSCODE });
  assert.equal(adminStatus, 200);
  const [withAdmin] = await get("/api/reports/list", adminBody.token);
  assert.equal(withAdmin, 200);
});

test("12. with REPORTS_PASSCODE unset the ADMIN passcode opens the panel, and the token is still reports-only", async () => {
  bareDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-reports-bare-"));
  const bareBase = `http://127.0.0.1:${PORT_BARE}`;
  bareProc = spawn("node", ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(PORT_BARE), STORE_DATA_DIR: bareDir, ADMIN_PASSCODE },
    stdio: "ignore"
  });
  for (let i = 0; i < 60; i += 1) {
    try {
      await fetch(bareBase + "/health");
      break;
    } catch {
      await new Promise((r) => setTimeout(r, 100));
    }
  }
  const health = await (await fetch(bareBase + "/health")).json();
  assert.equal(health.reportsConfigured, true, "with ADMIN_PASSCODE set the panel can be opened");
  const status = await (await fetch(bareBase + "/api/reports/status")).json();
  assert.equal(status.configured, true);

  const barePost = async (p, body, tok) => {
    const r = await fetch(bareBase + p, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) },
      body: JSON.stringify(body)
    });
    return [r.status, await r.json().catch(() => null)];
  };

  // A wrong passcode is still refused.
  const [wrong] = await barePost("/api/reports/login", { passcode: "not-the-passcode" });
  assert.equal(wrong, 401);

  // The admin passcode opens it, because there is no override set.
  const [okStatus, okBody] = await barePost("/api/reports/login", { passcode: ADMIN_PASSCODE });
  assert.equal(okStatus, 200, JSON.stringify(okBody));
  assert.ok(okBody.token);

  // ...and what it buys is reports only: the same token is refused by an admin route.
  const gift = await fetch(bareBase + "/api/admin/gift-codes", {
    headers: { Authorization: "Bearer " + okBody.token }
  });
  assert.equal(gift.status, 401, "a reports token must not reach the gift codes, even when the passcode is shared");
  const list = await fetch(bareBase + "/api/reports/list?status=all", {
    headers: { Authorization: "Bearer " + okBody.token }
  });
  assert.equal(list.status, 200);
});

test("13. with neither passcode set the panel is closed, not open", async () => {
  const dir3 = fs.mkdtempSync(path.join(os.tmpdir(), "relay-reports-none-"));
  const port3 = PORT + 902;
  const base3 = `http://127.0.0.1:${port3}`;
  const proc3 = spawn("node", ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(port3), STORE_DATA_DIR: dir3, ADMIN_PASSCODE: "", REPORTS_PASSCODE: "" },
    stdio: "ignore"
  });
  try {
    for (let i = 0; i < 60; i += 1) {
      try {
        await fetch(base3 + "/health");
        break;
      } catch {
        await new Promise((r) => setTimeout(r, 100));
      }
    }
    const health = await (await fetch(base3 + "/health")).json();
    assert.equal(health.reportsConfigured, false);
    const login = await fetch(base3 + "/api/reports/login", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ passcode: "anything" })
    });
    assert.equal(login.status, 503);
  } finally {
    proc3.kill();
  }
});
