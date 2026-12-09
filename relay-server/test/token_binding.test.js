"use strict";
// Run: cd relay-server && node --test test/token_binding.test.js
//
// The ranked room's seat is claimed with a room code, not with the account that was matched. This file
// measures that: a real relay, real sockets, real session tokens, and the two seats of a room that
// matchmaking reserved for two specific players.
//
// The claim under test (online audit, "the ranked room's token check was read in code but never
// measured"): a client can present a token that is not bound to the room it claims, so a third player
// can take a seat in a ranked match it was never matched into.
//
// Every case prints the exact request and the exact answer, so a failure message is the evidence.
const test = require("node:test");
const assert = require("node:assert");
const net = require("node:net");
const os = require("node:os");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawn } = require("node:child_process");
const WebSocket = require("ws");

const SESSION_SECRET = "token-binding-test-secret";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** A session token in the shape the relay mints: v1.<b64url payload>.<hmac>. */
function mintToken(playerId, ttlMs = 3600 * 1000) {
  const payload = Buffer.from(JSON.stringify({ sub: playerId, exp: Date.now() + ttlMs })).toString("base64url");
  const sig = crypto.createHmac("sha256", SESSION_SECRET).update(payload).digest("base64url");
  return `v1.${payload}.${sig}`;
}

function playerRecord(playerId, displayName) {
  const now = Date.now();
  return {
    playerId,
    username: null,
    displayName,
    passwordHash: null,
    googleSub: null,
    email: null,
    avatarUrl: "",
    authProvider: "guest",
    collection: {},
    stats: {},
    allCardsUnlocked: false,
    createdAt: now,
    lastSeenAt: now
  };
}

function freePort() {
  return new Promise((resolve, reject) => {
    const srv = net.createServer();
    srv.on("error", reject);
    srv.listen(0, "127.0.0.1", () => {
      const { port } = srv.address();
      srv.close(() => resolve(port));
    });
  });
}

/** A relay with three seeded accounts: two to be matched, one stranger with a perfectly valid token. */
async function startRelay() {
  const port = await freePort();
  const storeDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-token-binding-"));
  fs.writeFileSync(
    path.join(storeDir, "store.json"),
    JSON.stringify({
      players: {
        "100001": playerRecord("100001", "Hana"),
        "100002": playerRecord("100002", "Omar"),
        "100003": playerRecord("100003", "Stranger")
      },
      friendships: [],
      friendRequests: [],
      globalMessages: [],
      directMessages: [],
      giftCodes: {},
      giftRedemptions: [],
      deckCodes: {},
      meta: {}
    })
  );
  const proc = spawn(process.execPath, ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: {
      ...process.env,
      PORT: String(port),
      STORE_DATA_DIR: storeDir,
      SESSION_SECRET,
      SELF_PING_URL: "",
      RENDER_EXTERNAL_URL: ""
    },
    stdio: ["ignore", "pipe", "pipe"]
  });
  let log = "";
  const ready = new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`relay did not start in time:\n${log}`)), 10000);
    proc.stdout.on("data", (chunk) => {
      log += chunk.toString();
      if (log.includes("listening on")) {
        clearTimeout(timer);
        resolve();
      }
    });
    proc.stderr.on("data", (chunk) => {
      log += chunk.toString();
    });
    proc.on("exit", (code) => {
      clearTimeout(timer);
      reject(new Error(`relay exited early (${code}):\n${log}`));
    });
  });
  await ready;
  return {
    url: `ws://127.0.0.1:${port}`,
    log: () => log,
    stop: async () => {
      proc.kill("SIGKILL");
      await sleep(50);
      fs.rmSync(storeDir, { recursive: true, force: true });
    }
  };
}

/** One socket that records what arrived and can be awaited on a type. */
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
      /** Waits up to `ms` for a type, and reports null instead of throwing when it never arrives. */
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

/** Queues two accounts for ranked and returns the room matchmaking reserved for them. */
async function matchPair(relay) {
  const a = await open(relay.url, "A");
  a.send({ type: "presence", token: mintToken("100001") });
  await a.waitFor("presence_ok");
  const b = await open(relay.url, "B");
  b.send({ type: "presence", token: mintToken("100002") });
  await b.waitFor("presence_ok");

  a.send({ type: "matchmaking_join", game: "yugi", pool: "competitive", points: 0 });
  await a.waitFor("matchmaking_queued");
  b.send({ type: "matchmaking_join", game: "yugi", pool: "competitive", points: 0 });
  const foundA = await a.waitFor("match_found");
  const foundB = await b.waitFor("match_found");
  assert.strictEqual(foundA.roomCode, foundB.roomCode, "both players are sent the same reserved room");
  assert.notStrictEqual(foundA.isHost, foundB.isHost, "exactly one of the two is the host");
  const hostPlayerId = foundA.isHost ? "100001" : "100002";
  const guestPlayerId = foundA.isHost ? "100002" : "100001";
  return { code: foundA.roomCode, pool: foundA.pool, hostPlayerId, guestPlayerId, a, b };
}

function report(tag, request, answer) {
  console.log(`  CASE ${tag}: request ${JSON.stringify(request)} -> answer ${JSON.stringify(answer)}`);
}

test("ranked room: the two matched players claim their own seats (the legitimate path)", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const room = await matchPair(relay);
  t.after(() => {
    room.a.close();
    room.b.close();
  });

  const host = await open(relay.url, "host");
  t.after(() => host.close());
  const hostReq = { type: "host", game: "yugi", name: "Hana", claimCode: room.code, token: mintToken(room.hostPlayerId) };
  host.send(hostReq);
  const hosted = await host.maybe("hosted");
  report("legit host", hostReq, hosted);
  assert.ok(hosted, "the matched host claims the room matchmaking reserved for it");

  const guest = await open(relay.url, "guest");
  t.after(() => guest.close());
  const guestReq = { type: "join", code: room.code, game: "yugi", name: "Omar", token: mintToken(room.guestPlayerId) };
  guest.send(guestReq);
  const ready = await guest.maybe("ready");
  report("legit guest", guestReq, ready);
  assert.ok(ready, "the matched guest joins the same room");
  await host.waitFor("ready");
});

test("ranked room: a stranger's valid token cannot claim the host seat", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const room = await matchPair(relay);
  t.after(() => {
    room.a.close();
    room.b.close();
  });

  const stranger = await open(relay.url, "stranger");
  t.after(() => stranger.close());
  const req = { type: "host", game: "yugi", name: "Stranger", claimCode: room.code, token: mintToken("100003") };
  stranger.send(req);
  const hosted = await stranger.maybe("hosted");
  const err = await stranger.maybe("error", 300);
  report("stranger claims host", req, hosted || err);
  assert.strictEqual(hosted, null, "a valid token for an account that was not matched must not claim the host seat");
  assert.ok(err, "the stranger is told why the claim was refused");
});

test("ranked room: a stranger's valid token cannot take the guest seat", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const room = await matchPair(relay);
  t.after(() => {
    room.a.close();
    room.b.close();
  });

  const host = await open(relay.url, "host");
  t.after(() => host.close());
  host.send({ type: "host", game: "yugi", name: "Hana", claimCode: room.code, token: mintToken(room.hostPlayerId) });
  await host.waitFor("hosted");

  const stranger = await open(relay.url, "stranger");
  t.after(() => stranger.close());
  const req = { type: "join", code: room.code, game: "yugi", name: "Stranger", token: mintToken("100003") };
  stranger.send(req);
  const ready = await stranger.maybe("ready");
  const err = await stranger.maybe("error", 300);
  report("stranger joins guest seat", req, ready || err);
  assert.strictEqual(ready, null, "a valid token for an account that was not matched must not take the guest seat");
  assert.ok(err, "the stranger is told why the join was refused");
});

test("ranked room: a garbage or expired token cannot claim a seat at all", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const room = await matchPair(relay);
  t.after(() => {
    room.a.close();
    room.b.close();
  });

  const junk = await open(relay.url, "junk");
  t.after(() => junk.close());
  const junkReq = { type: "host", game: "yugi", name: "Nobody", claimCode: room.code, token: "v1.garbage.garbage" };
  junk.send(junkReq);
  const junkHosted = await junk.maybe("hosted");
  const junkErr = await junk.maybe("error", 300);
  report("garbage token claims host", junkReq, junkHosted || junkErr);
  assert.strictEqual(junkHosted, null, "a token the relay cannot verify must not claim a ranked seat");

  const expired = await open(relay.url, "expired");
  t.after(() => expired.close());
  const expReq = { type: "host", game: "yugi", name: "Hana", claimCode: room.code, token: mintToken(room.hostPlayerId, -60 * 1000) };
  expired.send(expReq);
  const expHosted = await expired.maybe("hosted");
  const expErr = await expired.maybe("error", 300);
  report("expired token claims host", expReq, expHosted || expErr);
  assert.strictEqual(expHosted, null, "an expired token must not claim a ranked seat");
});
