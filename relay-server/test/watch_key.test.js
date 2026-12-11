"use strict";
// Run: cd relay-server && node --test test/watch_key.test.js
//
// The watch path used to need nothing but a room code, and the room code was on offer: any socket
// could ask for the live list and be handed it. Measured before this patch, on this relay: a socket
// with no token and no account received the live room code, attached as a spectator, and received
// the host's snapshot; and 2,000 watch attempts were answered in 38 ms with no throttle, which
// sweeps the whole 900,000-code space in about 17 seconds.
//
// Every test here is about a refusal being indistinguishable from another refusal, because the way
// this hole comes back is a helpful error message that tells the caller which rooms exist.
//
// The key is half the answer. The other half is a public flag, off unless a room's owner sets it:
// a public room is listed and watched by anyone, and every other room is private, absent from the
// list and refused on the watch path in exactly the bytes a dead label gets.
const test = require("node:test");
const assert = require("node:assert");
const net = require("node:net");
const os = require("node:os");
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");

// Type 0xfe10 as the client writes it: little-endian, so the bytes are 10 fe.
const PUBLIC_VIEW = Buffer.from([0x10, 0xfe, 0x7b, 0x22, 0x76, 0x22, 0x3a, 0x31, 0x7d]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
// The refusal is an {type:"error", code:"watch_unavailable"} envelope, and version_mismatch is the
// same envelope with another code. Both are matched on the pair, never on the code alone.
const isRefusal = (m) => m.type === "error" && m.code === "watch_unavailable";
const isVersionMismatch = (m) => m.type === "error" && m.code === "version_mismatch";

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

async function startRelay() {
  const port = await freePort();
  const storeDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-watchkey-"));
  const proc = spawn(process.execPath, ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: {
      ...process.env,
      PORT: String(port),
      STORE_DATA_DIR: storeDir,
      SESSION_SECRET: "watch-key-test-secret",
      SELF_PING_URL: "",
      RENDER_EXTERNAL_URL: ""
    },
    stdio: ["ignore", "pipe", "pipe"]
  });
  let log = "";
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`relay did not start:\n${log}`)), 10000);
    proc.stdout.on("data", (c) => {
      log += c.toString();
      if (log.includes("listening on")) {
        clearTimeout(timer);
        resolve();
      }
    });
    proc.stderr.on("data", (c) => {
      log += c.toString();
    });
    proc.on("exit", (code) => {
      clearTimeout(timer);
      reject(new Error(`relay exited early (${code}):\n${log}`));
    });
  });
  return {
    url: `ws://127.0.0.1:${port}`,
    stop: async () => {
      proc.kill("SIGKILL");
      await sleep(50);
      fs.rmSync(storeDir, { recursive: true, force: true });
    }
  };
}

function open(url) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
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
        throw new Error(`${peer.name}: no ${type} within ${ms}ms; got ${JSON.stringify(peer.types())}`);
      },
      async waitFrames(count, ms = 4000) {
        const deadline = Date.now() + ms;
        while (Date.now() < deadline) {
          if (peer.frames.length >= count) return peer.frames;
          await sleep(10);
        }
        throw new Error(`${peer.name}: wanted ${count} frames, got ${peer.frames.length}`);
      }
    };
    ws.addEventListener("message", (event) => {
      if (typeof event.data === "string") {
        try {
          peer.msgs.push(JSON.parse(event.data));
        } catch {
          peer.msgs.push({ type: "__unparsed__" });
        }
      } else {
        peer.frames.push(Buffer.from(new Uint8Array(event.data)));
      }
    });
    ws.addEventListener("open", () => resolve(peer));
    ws.addEventListener("error", (err) => reject(new Error(`${peer.name} socket error: ${err.message}`)));
  });
}

/** Two players on one room, and the key the room minted for them. Private unless asked otherwise. */
async function pair(relay, opts = {}) {
  const host = await open(relay.url);
  host.name = "host";
  const hostMsg = { type: "host", game: "yugi", name: "Hana" };
  if (opts.publicRoom) hostMsg.public = true;
  host.send(hostMsg);
  const hosted = await host.waitFor("hosted");
  const guest = await open(relay.url);
  guest.name = "guest";
  guest.send({ type: "join", code: hosted.code, game: "yugi", name: "Omar" });
  const hostReady = await host.waitFor("ready");
  const guestReady = await guest.waitFor("ready");
  return { host, guest, code: hosted.code, hosted, hostReady, guestReady };
}

test("the room hands its key to both seats, and two rooms do not share one", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const first = await pair(relay);
  t.after(() => {
    first.host.close();
    first.guest.close();
  });

  assert.match(first.hosted.watchKey, /^[A-Z2-9]{12}$/, "the host is given a 12-character key over A-Z2-9");
  assert.strictEqual(first.guestReady.watchKey, first.hosted.watchKey, "the guest is given the same key as the host");
  assert.strictEqual(first.hostReady.watchKey, first.hosted.watchKey, "the host's ready carries the same key");

  const second = await pair(relay);
  t.after(() => {
    second.host.close();
    second.guest.close();
  });
  assert.notStrictEqual(second.hosted.watchKey, first.hosted.watchKey, "two rooms mint different keys");
});

test("watch without the key is refused, in the same bytes as a missing room and a closed room", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const spy = await open(relay.url);
  spy.name = "spy";
  t.after(() => spy.close());

  // the room exists, is live, is watchable, and the caller has no key
  spy.send({ type: "watch", code, keyAware: true });
  const noKey = await spy.waitFor("error", isRefusal);

  // a code that opens nothing
  spy.send({ type: "watch", code: "000000", keyAware: true });
  await sleep(150);
  const missing = spy.msgs.filter(isRefusal).pop();

  // the right code with a wrong key
  spy.send({ type: "watch", code, keyAware: true, watchKey: "AAAAAAAAAAAA" });
  await sleep(150);
  const wrongKey = spy.msgs.filter(isRefusal).pop();

  assert.deepStrictEqual(missing, noKey, "a missing room answers exactly like a live room with no key");
  assert.deepStrictEqual(wrongKey, noKey, "a wrong key answers exactly like a live room with no key");

  // A room closed by its host, asked for WITH the correct key, is the one case that gets a reason:
  // the caller already holds the key, so telling it the room is closed reveals nothing to anyone
  // who does not. That is the only branch past the key check.
  host.send({ type: "set_watchable", watchable: false });
  await sleep(200);
  spy.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
  const closed = await spy.waitFor("error", (m) => m.code === "watch_disabled");
  assert.strictEqual(closed.code, "watch_disabled", "a key holder is told the room was closed");
  assert.notDeepStrictEqual(closed, noKey, "and that is the only answer that differs from the generic refusal");

  assert.strictEqual(spy.msgs.filter((m) => m.type === "watching").length, 0, "nothing attached in any of the four attempts");
  assert.deepStrictEqual(spy.frames, [], "and no snapshot was sent to it");
});

test("the right key attaches, and the snapshot arrives as before", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const obs = await open(relay.url);
  obs.name = "obs";
  t.after(() => obs.close());
  obs.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
  const watching = await obs.waitFor("watching");
  assert.strictEqual(watching.live, true, "a spectator with the key is told the match is live");

  host.sendBin(PUBLIC_VIEW);
  const frames = await obs.waitFrames(1);
  assert.deepStrictEqual(frames[0], PUBLIC_VIEW, "the snapshot reaches the spectator byte for byte");
  await sleep(200);
  assert.deepStrictEqual(guest.frames, [], "and never reaches the guest");
});

test("a socket that cannot present a key is told version_mismatch, whatever the code is", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const old = await open(relay.url);
  old.name = "old";
  t.after(() => old.close());

  old.send({ type: "watch", code });
  const onLive = await old.waitFor("error", isVersionMismatch);
  old.send({ type: "watch", code: "000000" });
  await sleep(150);
  const onDead = old.msgs.filter(isVersionMismatch).pop();
  assert.deepStrictEqual(onDead, onLive, "a dead label and a live room answer the same to a build without the flag");

  old.send({ type: "watch_list" });
  await sleep(200);
  assert.ok(old.msgs.some(isVersionMismatch), "the list answers the same way");
  assert.ok(!old.msgs.some((m) => m.type === "watch_list"), "and no list is sent to it");
});

test("watch_list lists only a room its owner opened, and never a private one", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const priv = await pair(relay);
  t.after(() => {
    priv.host.close();
    priv.guest.close();
  });

  const spy = await open(relay.url);
  spy.name = "spy";
  t.after(() => spy.close());

  // the exact message the old client sent, and the one that used to return the live code
  spy.send({ type: "watch_list", keyAware: true });
  const empty = await spy.waitFor("watch_list");
  assert.deepStrictEqual(empty.matches, [], "a live private room is not in the list");

  // the room's own key does not put a private room on the list either: the list is not scoped by
  // key, it is scoped by the owner's decision
  spy.send({ type: "watch_list", keyAware: true, watchKey: priv.hosted.watchKey });
  await sleep(200);
  const keyed = spy.msgs.filter((m) => m.type === "watch_list").pop();
  assert.deepStrictEqual(keyed.matches, [], "and holding the key does not list it");

  // a room whose owner opened it is listed, and it is the only one listed
  const pub = await pair(relay, { publicRoom: true });
  t.after(() => {
    pub.host.close();
    pub.guest.close();
  });
  spy.send({ type: "watch_list", keyAware: true });
  await sleep(200);
  const listed = spy.msgs.filter((m) => m.type === "watch_list").pop();
  assert.deepStrictEqual(
    listed.matches.map((m) => m.code),
    [pub.code],
    "the public room is listed and the private one is not"
  );

  // the private code must not appear anywhere in any answer
  const all = JSON.stringify(spy.msgs);
  assert.ok(!all.includes(priv.code), `the private code ${priv.code} must not be in the answers`);
});

test("a public room is watched without a key, and closing it answers exactly as a dead label", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay, { publicRoom: true });
  t.after(() => {
    host.close();
    guest.close();
  });

  const stranger = await open(relay.url);
  stranger.name = "stranger";
  t.after(() => stranger.close());
  stranger.send({ type: "watch", code, keyAware: true });
  const watching = await stranger.waitFor("watching");
  assert.strictEqual(watching.live, true, "a stranger attaches to a public room with no key at all");
  host.sendBin(PUBLIC_VIEW);
  const frames = await stranger.waitFrames(1);
  assert.deepStrictEqual(frames[0], PUBLIC_VIEW, "and the board reaches it");

  // the owner closes the room to spectators: from outside it is now a dead label
  stranger.send({ type: "unwatch" });
  await sleep(100);
  host.send({ type: "set_watchable", watchable: false });
  await sleep(200);
  stranger.msgs.length = 0;
  stranger.send({ type: "watch", code, keyAware: true });
  const closedNoKey = await stranger.waitFor("error", isRefusal);
  stranger.send({ type: "watch", code: "000000", keyAware: true });
  await sleep(150);
  const dead = stranger.msgs.filter(isRefusal).pop();
  assert.deepStrictEqual(closedNoKey, dead, "a public room its owner closed answers byte for byte as a dead label");
  assert.strictEqual(stranger.msgs.filter((m) => m.type === "watching").length, 0, "and nothing attached");

  // the owner's own key still gets the reason, because whoever holds it is not a stranger
  stranger.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
  const closedWithKey = await stranger.waitFor("error", (m) => m.code === "watch_disabled");
  assert.strictEqual(closedWithKey.code, "watch_disabled", "the key holder is told the room was closed");
});

test("only the host can open its room, and the switch is off until it does", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const stranger = await open(relay.url);
  stranger.name = "stranger";
  t.after(() => stranger.close());

  // nobody but the owner can publish a room, and the refusal says nothing about the room
  guest.send({ type: "set_public", public: true });
  const byGuest = await guest.waitFor("error");
  assert.strictEqual(byGuest.code, "bad_request", "a guest cannot open the room");
  stranger.send({ type: "set_public", public: true });
  const byStranger = await stranger.waitFor("error");
  assert.strictEqual(byStranger.code, "bad_request", "and neither can a socket with no room");

  stranger.msgs.length = 0;
  stranger.send({ type: "watch_list", keyAware: true });
  await sleep(200);
  assert.deepStrictEqual(
    stranger.msgs.filter((m) => m.type === "watch_list").pop().matches,
    [],
    "the room stayed private through both attempts"
  );

  host.send({ type: "set_public", public: true });
  const answer = await host.waitFor("public");
  assert.strictEqual(answer.public, true, "the host's own switch is acknowledged");

  stranger.msgs.length = 0;
  stranger.send({ type: "watch_list", keyAware: true });
  await sleep(200);
  assert.deepStrictEqual(
    stranger.msgs.filter((m) => m.type === "watch_list").pop().matches.map((m) => m.code),
    [code],
    "and the room is listed from that moment"
  );
});

test("watch is throttled per socket at 12 in 10 s, with a valid key", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const probe = await open(relay.url);
  probe.name = "probe";
  t.after(() => probe.close());

  // Every attempt carries the real key, so a refusal can only be the limiter and not a wrong key.
  const attempts = 14;
  for (let i = 0; i < attempts; i += 1) {
    probe.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
    await sleep(25);
  }
  await sleep(300);
  const attached = probe.msgs.filter((m) => m.type === "watching").length;
  const refused = probe.msgs.filter(isRefusal).length;
  assert.strictEqual(attached, 12, `12 attempts in the window attach, got ${attached}`);
  assert.strictEqual(refused, attempts - 12, `the rest are refused, got ${refused}`);
});

test("the address axis catches what fresh sockets would escape", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  // Five sockets x 12 attempts = the per-address budget of 60, each socket staying under its own.
  for (let s = 0; s < 5; s += 1) {
    const sock = await open(relay.url);
    sock.name = `sock${s}`;
    t.after(() => sock.close());
    for (let i = 0; i < 12; i += 1) {
      sock.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
      await sleep(15);
    }
    await sleep(80);
  }
  const fresh = await open(relay.url);
  fresh.name = "fresh";
  t.after(() => fresh.close());
  fresh.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
  await sleep(300);
  assert.strictEqual(fresh.msgs.filter((m) => m.type === "watching").length, 0, "a brand-new socket from the same address is refused once the address budget is spent");
  assert.strictEqual(fresh.msgs.filter(isRefusal).length, 1, "and it is refused with the ordinary answer");
});

test("a player still cannot watch its own match", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code, hosted } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });
  guest.send({ type: "watch", code, keyAware: true, watchKey: hosted.watchKey });
  const answer = await guest.waitFor("error");
  assert.strictEqual(answer.code, "bad_request", "a seated player is refused by role, before the key is looked at");
});
