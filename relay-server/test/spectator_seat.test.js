"use strict";
// Run: cd relay-server && node --test test/spectator_seat.test.js
//
// Drives a real relay over real sockets: two players and three spectators. Every assertion is about
// bytes that actually arrived, because the two ways a spectator feature takes a live duel down are
// both invisible in code review:
//
//   1. the host's snapshot reaching the guest. A player client ends its session on a packet type it
//      does not know (duel_port_f.gd:2112), so one misrouted frame kills the match it was meant to
//      let someone watch.
//   2. an observer's socket being treated like a player's. If an observer can send, it can end the
//      match; if an observer's disconnect deletes the room, watching a duel ends it.
//
// Both have a test here that fails if they break.
const test = require("node:test");
const assert = require("node:assert");
const net = require("node:net");
const os = require("node:os");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawn } = require("node:child_process");

const SESSION_SECRET = "spectator-test-secret";

/** A session token the relay will accept: same shape and HMAC as the one it mints itself. */
function mintToken(playerId) {
  const payload = Buffer.from(JSON.stringify({ sub: playerId, exp: Date.now() + 3600 * 1000 })).toString("base64url");
  const sig = crypto.createHmac("sha256", SESSION_SECRET).update(payload).digest("base64url");
  return `v1.${payload}.${sig}`;
}

/** A player record in the shape JsonStore keeps, so matchmaking can find it. */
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

// Type 0xfe10 as the client writes it: Godot's encode_u16 is little-endian, so the bytes are 10 fe.
const PUBLIC_VIEW = Buffer.from([0x10, 0xfe, 0x7b, 0x22, 0x76, 0x22, 0x3a, 0x31, 0x7d]);
// Type 0xfe11, the host's heartbeat: two bytes, no payload.
const PUBLIC_VIEW_BEAT = Buffer.from([0x11, 0xfe]);
const DUEL_FRAME = Buffer.from([0x01, 0x02, 0x03, 0x04]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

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

async function startRelay(players = null) {
  const port = await freePort();
  const storeDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-spectator-"));
  if (players) {
    // Seeded before the server starts: matchmaking needs real players behind the session tokens.
    fs.writeFileSync(
      path.join(storeDir, "store.json"),
      JSON.stringify({
        players,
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
  }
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
    port,
    url: `ws://127.0.0.1:${port}`,
    log: () => log,
    stop: async () => {
      proc.kill("SIGKILL");
      await sleep(50);
      fs.rmSync(storeDir, { recursive: true, force: true });
    }
  };
}

/** A socket that records what arrived and can be awaited on a condition. */
function open(url) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    // The global WebSocket hands binary back as a Blob unless asked for an ArrayBuffer.
    ws.binaryType = "arraybuffer";
    const peer = {
      name: "",
      msgs: [],
      frames: [],
      ws,
      send: (obj) => ws.send(JSON.stringify(obj)),
      sendBin: (buf) => ws.send(buf),
      close: () => ws.close(),
      types: () => peer.msgs.map((m) => m.type),
      async waitFor(type, predicate = () => true, ms = 4000) {
        const deadline = Date.now() + ms;
        while (Date.now() < deadline) {
          const hit = peer.msgs.find((m) => m.type === type && predicate(m));
          if (hit) return hit;
          await sleep(10);
        }
        throw new Error(
          `${peer.name}: no ${type} message within ${ms}ms; got ${JSON.stringify(peer.types())}`
        );
      },
      async waitFrames(count, ms = 4000) {
        const deadline = Date.now() + ms;
        while (Date.now() < deadline) {
          if (peer.frames.length >= count) return peer.frames;
          await sleep(10);
        }
        throw new Error(`${peer.name}: wanted ${count} binary frames, got ${peer.frames.length}`);
      },
      async expectSilence(ms = 250) {
        const before = { msgs: peer.msgs.length, frames: peer.frames.length };
        await sleep(ms);
        const late = peer.msgs.slice(before.msgs);
        assert.deepStrictEqual(
          late.map((m) => m.type),
          [],
          `${peer.name} received ${JSON.stringify(late.map((m) => m.type))} when it should have received nothing`
        );
        assert.strictEqual(
          peer.frames.length,
          before.frames,
          `${peer.name} received a binary frame when it should have received none`
        );
      }
    };
    ws.addEventListener("message", (event) => {
      if (typeof event.data === "string") {
        try {
          peer.msgs.push(JSON.parse(event.data));
        } catch {
          peer.msgs.push({ type: "__unparsed__", raw: event.data });
        }
      } else {
        peer.frames.push(Buffer.from(new Uint8Array(event.data)));
      }
    });
    ws.addEventListener("open", () => resolve(peer));
    ws.addEventListener("error", (err) => reject(new Error(`${peer.name} socket error: ${err.message}`)));
  });
}

// The room's watch key, set by pair(). Every watch and watch_list below carries it: the code alone
// stopped being a credential when watch_list was found handing live codes to any socket.
let ROOM_KEY = "";

async function pair(relay) {
  const host = await open(relay.url);
  host.name = "host";
  host.send({ type: "host", game: "yugi", name: "Hana" });
  const hosted = await host.waitFor("hosted");
  ROOM_KEY = hosted.watchKey;
  const guest = await open(relay.url);
  guest.name = "guest";
  guest.send({ type: "join", code: hosted.code, game: "yugi", name: "Omar" });
  await host.waitFor("ready");
  await guest.waitFor("ready");
  ROOM_KEY = hosted.watchKey;
  return { host, guest, code: hosted.code, watchKey: hosted.watchKey };
}

test("a spectator sees the duel, and nothing about it can reach the players", async (t) => {
  const relay = await startRelay();
  t.after(async () => {
    await relay.stop();
  });
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  // --- attach -------------------------------------------------------------------------------
  const obs1 = await open(relay.url);
  obs1.name = "obs1";
  t.after(() => obs1.close());
  obs1.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code, name: "Sam" });
  const watching = await obs1.waitFor("watching");
  assert.strictEqual(watching.live, true, "a spectator on a paired match is told it is live");
  const attached = await host.waitFor("watch_attached");
  assert.strictEqual(attached.count, 1, "the host is told one spectator is attached");

  // --- the snapshot reaches the spectator, and never the guest ------------------------------
  host.sendBin(PUBLIC_VIEW);
  const frames = await obs1.waitFrames(1);
  assert.deepStrictEqual(frames[0], PUBLIC_VIEW, "the spectator gets the frame byte for byte");
  await guest.expectSilence();
  assert.deepStrictEqual(guest.frames, [], "the guest must never receive the spectator snapshot");

  // --- the heartbeat reaches the spectator, and never the guest ------------------------------
  host.sendBin(PUBLIC_VIEW_BEAT);
  const withBeat = await obs1.waitFrames(2);
  assert.deepStrictEqual(withBeat[1], PUBLIC_VIEW_BEAT, "the heartbeat reaches the spectator unchanged");
  await guest.expectSilence();

  // --- the spectator cannot send ------------------------------------------------------------
  obs1.sendBin(DUEL_FRAME);
  await host.expectSilence();
  await guest.expectSilence();

  // --- and the match still works in both directions -----------------------------------------
  guest.sendBin(DUEL_FRAME);
  await host.waitFrames(1);
  host.sendBin(DUEL_FRAME);
  await guest.waitFrames(1);

  // --- a late spectator gets the board as it stands -----------------------------------------
  const obs2 = await open(relay.url);
  obs2.name = "obs2";
  t.after(() => obs2.close());
  obs2.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code, name: "Nour" });
  await obs2.waitFor("watching");
  const late = await obs2.waitFrames(1);
  assert.deepStrictEqual(late[0], PUBLIC_VIEW, "a spectator joining mid-match starts on the current board");
  assert.strictEqual((await host.waitFor("watch_attached", (m) => m.count === 2)).count, 2);

  // --- a spectator leaving does not touch the match -----------------------------------------
  obs1.close();
  await host.waitFor("watch_attached", (m) => m.count === 1);
  await guest.expectSilence();
  guest.sendBin(DUEL_FRAME);
  await host.waitFrames(2);
  host.sendBin(DUEL_FRAME);
  await guest.waitFrames(2);
  await obs2.expectSilence();

  // --- the list shows live matches -----------------------------------------------------------
  const viewer = await open(relay.url);
  viewer.name = "viewer";
  t.after(() => viewer.close());
  // The room is private until its owner says otherwise, and only a public room is listed.
  host.send({ type: "set_public", public: true });
  await host.waitFor("public");
  viewer.send({ type: "watch_list", keyAware: true, watchKey: ROOM_KEY });
  const list = await viewer.waitFor("watch_list");
  const entry = list.matches.find((m) => m.code === code);
  assert.ok(entry, "the live match is in the watchable list");
  assert.strictEqual(entry.watchers, 1);
  assert.strictEqual(entry.host, "Hana");

  // --- a host can close the match to spectators ---------------------------------------------
  host.send({ type: "set_watchable", watchable: false });
  const off = await host.waitFor("watchable");
  assert.strictEqual(off.watchable, false);
  const ended = await obs2.waitFor("watch_ended");
  assert.strictEqual(ended.reason, "watch_disabled");
  await host.waitFor("watch_attached", (m) => m.count === 0);
  host.sendBin(PUBLIC_VIEW);
  await obs2.expectSilence();
  await guest.expectSilence();
  viewer.msgs.length = 0;
  viewer.send({ type: "watch_list", keyAware: true, watchKey: ROOM_KEY });
  assert.deepStrictEqual(
    (await viewer.waitFor("watch_list")).matches.map((m) => m.code),
    [],
    "a match closed to spectators is not in the list"
  );
  const refused = await open(relay.url);
  refused.name = "refused";
  t.after(() => refused.close());
  refused.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code });
  assert.strictEqual((await refused.waitFor("error")).code, "watch_disabled");

  // --- when the match ends, the spectators are told and the room goes ------------------------
  host.send({ type: "set_watchable", watchable: true });
  await host.waitFor("watchable", (m) => m.watchable === true);
  const obs3 = await open(relay.url);
  obs3.name = "obs3";
  t.after(() => obs3.close());
  obs3.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code });
  await obs3.waitFor("watching");
  await host.waitFor("watch_attached", (m) => m.count === 1);
  guest.close();
  const finalEnd = await obs3.waitFor("watch_ended");
  assert.strictEqual(finalEnd.reason, "match_ended");
  await host.waitFor("peer_left");
});

test("a matchmade room can be watched, and a spectator leaving cannot end it", async (t) => {
  // The reserved-room claim is the path competitive matches take, so it gets its own test rather
  // than relying on the plain host/join path: an observer bug here costs a ranked game.
  const relay = await startRelay({
    "9001": playerRecord("9001", "Hana"),
    "9002": playerRecord("9002", "Omar")
  });
  t.after(async () => {
    await relay.stop();
  });

  const a = await open(relay.url);
  a.name = "A";
  t.after(() => a.close());
  a.send({ type: "presence", token: mintToken("9001") });
  await a.waitFor("presence_ok");
  a.send({ type: "matchmaking_join", game: "yugi", points: 1500 });
  await a.waitFor("matchmaking_queued");

  const b = await open(relay.url);
  b.name = "B";
  t.after(() => b.close());
  b.send({ type: "presence", token: mintToken("9002") });
  await b.waitFor("presence_ok");
  b.send({ type: "matchmaking_join", game: "yugi", points: 1500 });

  const foundA = await a.waitFor("match_found");
  const foundB = await b.waitFor("match_found");
  assert.strictEqual(foundA.roomCode, foundB.roomCode, "both queued players get the same room");
  const code = foundA.roomCode;
  // A matchmaking room mints its key with the room; both seats are told it in match_found.
  ROOM_KEY = foundA.watchKey;
  const host = foundA.isHost ? a : b;
  const guest = foundA.isHost ? b : a;
  host.name = "host";
  guest.name = "guest";

  // The claim: each side takes its seat in the reserved room.
  host.send({ type: "host", game: "yugi", name: "Hana", claimCode: code });
  await host.waitFor("hosted");
  guest.send({ type: "join", code, game: "yugi", name: "Omar" });
  await host.waitFor("ready");
  await guest.waitFor("ready");

  const obs = await open(relay.url);
  obs.name = "obs";
  obs.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code, name: "Sam" });
  const watching = await obs.waitFor("watching");
  assert.strictEqual(watching.live, true);
  await host.waitFor("watch_attached", (m) => m.count === 1);

  host.sendBin(PUBLIC_VIEW);
  assert.deepStrictEqual((await obs.waitFrames(1))[0], PUBLIC_VIEW);
  await guest.expectSilence();

  // The spectator leaves mid-match: the room, the seats and the duel must not notice.
  obs.close();
  await host.waitFor("watch_attached", (m) => m.count === 0);
  await guest.expectSilence();
  guest.sendBin(DUEL_FRAME);
  await host.waitFrames(1);
  host.sendBin(DUEL_FRAME);
  await guest.waitFrames(1);
});

test("a host who turned watching off is not watchable anywhere", async (t) => {
  const relay = await startRelay();
  t.after(async () => {
    await relay.stop();
  });
  const host = await open(relay.url);
  host.name = "host";
  t.after(() => host.close());
  host.send({ type: "host", game: "yugi", name: "Hana", allowWatch: false });
  const hosted = await host.waitFor("hosted");
  ROOM_KEY = hosted.watchKey;
  const guest = await open(relay.url);
  guest.name = "guest";
  t.after(() => guest.close());
  guest.send({ type: "join", code: hosted.code, game: "yugi", name: "Omar" });
  await host.waitFor("ready");
  await guest.waitFor("ready");

  // 1. not in the live list
  const viewer = await open(relay.url);
  viewer.name = "viewer";
  t.after(() => viewer.close());
  viewer.send({ type: "watch_list", keyAware: true, watchKey: ROOM_KEY });
  assert.deepStrictEqual(
    (await viewer.waitFor("watch_list")).matches.map((m) => m.code),
    [],
    "a match whose host turned watching off is not in the list"
  );

  // 2. refuses the attach
  const obs = await open(relay.url);
  obs.name = "obs";
  t.after(() => obs.close());
  obs.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code: hosted.code });
  assert.strictEqual((await obs.waitFor("error")).code, "watch_disabled");

  // 3. the host's counter never rises, so its emitter never opens. A count-0 message at creation is
  //    expected: that is the relay telling the host the room is closed to spectators.
  assert.deepStrictEqual(
    host.msgs.filter((m) => m.type === "watch_attached" && m.count > 0).map((m) => m.count),
    [],
    "the host is never told anyone is watching"
  );
  host.sendBin(PUBLIC_VIEW);
  await guest.expectSilence();
});

test("a guest who turned watching off closes the room to spectators", async (t) => {
  const relay = await startRelay();
  t.after(async () => {
    await relay.stop();
  });
  const host = await open(relay.url);
  host.name = "host";
  t.after(() => host.close());
  host.send({ type: "host", game: "yugi", name: "Hana" });
  const hosted = await host.waitFor("hosted");
  ROOM_KEY = hosted.watchKey;
  const guest = await open(relay.url);
  guest.name = "guest";
  t.after(() => guest.close());
  guest.send({ type: "join", code: hosted.code, game: "yugi", name: "Omar", allowWatch: false });
  await host.waitFor("ready");
  await guest.waitFor("ready");

  const viewer = await open(relay.url);
  viewer.name = "viewer";
  t.after(() => viewer.close());
  viewer.send({ type: "watch_list", keyAware: true, watchKey: ROOM_KEY });
  assert.deepStrictEqual(
    (await viewer.waitFor("watch_list")).matches.map((m) => m.code),
    [],
    "one player saying no is enough: being watched is about the guest's board too"
  );
  const obs = await open(relay.url);
  obs.name = "obs";
  t.after(() => obs.close());
  obs.send({ type: "watch", keyAware: true, watchKey: ROOM_KEY, code: hosted.code });
  assert.strictEqual((await obs.waitFor("error")).code, "watch_disabled");
  await host.waitFor("watch_attached", (m) => m.count === 0);
});
