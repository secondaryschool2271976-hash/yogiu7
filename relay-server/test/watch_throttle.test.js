"use strict";
// Run: cd relay-server && node --test test/watch_throttle.test.js
//
// INTERIM COVERAGE, throttle only. The attach gate needs a client build that sends keyAware, and no
// shipped build does, so this file measures the half that is deployable now: the rate limit. What it
// must prove is that an old client is served exactly as before and that the limit is what stops a
// sweep. Measured on the relay before any limit: 2,000 watch attempts answered in 38 ms, about 52,600
// per second from one socket, which walks the 900,000-code space in about 17 seconds.
const test = require("node:test");
const assert = require("node:assert");
const net = require("node:net");
const os = require("node:os");
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");

const PUBLIC_VIEW = Buffer.from([0x10, 0xfe, 0x7b, 0x22, 0x76, 0x22, 0x3a, 0x31, 0x7d]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const isNotFound = (m) => m.type === "error" && m.code === "not_found";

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
  const storeDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-throttle-"));
  const proc = spawn(process.execPath, ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: {
      ...process.env,
      PORT: String(port),
      STORE_DATA_DIR: storeDir,
      SESSION_SECRET: "throttle-test-secret",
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

/** Two players on one room. Nothing here sends keyAware: this is the old client. */
async function pair(relay) {
  const host = await open(relay.url);
  host.name = "host";
  host.send({ type: "host", game: "yugi", name: "Hana" });
  const hosted = await host.waitFor("hosted");
  const guest = await open(relay.url);
  guest.name = "guest";
  guest.send({ type: "join", code: hosted.code, game: "yugi", name: "Omar" });
  await host.waitFor("ready");
  await guest.waitFor("ready");
  return { host, guest, code: hosted.code };
}

test("a client that sends no key at all still attaches, and the board reaches it", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const obs = await open(relay.url);
  obs.name = "obs";
  t.after(() => obs.close());
  // the exact message a shipped build sends
  obs.send({ type: "watch", code });
  const watching = await obs.waitFor("watching");
  assert.strictEqual(watching.live, true, "an old client is served exactly as before");

  host.sendBin(PUBLIC_VIEW);
  const frames = await obs.waitFrames(1);
  assert.deepStrictEqual(frames[0], PUBLIC_VIEW, "and the snapshot reaches it byte for byte");
});

test("a client that sends no key at all still sees the live room in the list", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const viewer = await open(relay.url);
  viewer.name = "viewer";
  t.after(() => viewer.close());
  viewer.send({ type: "watch_list" });
  const list = await viewer.waitFor("watch_list");
  assert.deepStrictEqual(list.matches.map((m) => m.code), [code], "the old list is unchanged");
});

test("watch is throttled per socket at 12 in 10 s, and a refusal reads as a dead label", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const probe = await open(relay.url);
  probe.name = "probe";
  t.after(() => probe.close());

  const attempts = 14;
  for (let i = 0; i < attempts; i += 1) {
    probe.send({ type: "watch", code });
    await sleep(25);
  }
  await sleep(300);
  const attached = probe.msgs.filter((m) => m.type === "watching").length;
  const refused = probe.msgs.filter(isNotFound).length;
  assert.strictEqual(attached, 12, `12 attempts in the window attach, got ${attached}`);
  assert.strictEqual(refused, attempts - 12, `the rest are refused, got ${refused}`);

  // The refusal must be the bytes a dead label already answers with, or the limit itself is a
  // signal that something is live behind it.
  const throttled = probe.msgs.filter(isNotFound).pop();
  probe.msgs.length = 0;
  probe.send({ type: "watch", code: "000000" });
  await sleep(200);
  const dead = probe.msgs.filter(isNotFound).pop();
  assert.deepStrictEqual(throttled, dead, "a throttled watch and a dead label are the same answer");
});

test("the address axis catches what fresh sockets would escape", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  for (let s = 0; s < 5; s += 1) {
    const sock = await open(relay.url);
    sock.name = `sock${s}`;
    t.after(() => sock.close());
    for (let i = 0; i < 12; i += 1) {
      sock.send({ type: "watch", code });
      await sleep(15);
    }
    await sleep(80);
  }
  const fresh = await open(relay.url);
  fresh.name = "fresh";
  t.after(() => fresh.close());
  fresh.send({ type: "watch", code });
  await sleep(300);
  assert.strictEqual(fresh.msgs.filter((m) => m.type === "watching").length, 0, "a brand-new socket from the same address is refused once the address budget is spent");
  assert.strictEqual(fresh.msgs.filter(isNotFound).length, 1, "and it is refused with the dead-label answer");
});

test("a sweep of 2,000 attempts gets no board at all", async (t) => {
  const relay = await startRelay();
  t.after(() => relay.stop());
  const { host, guest, code } = await pair(relay);
  t.after(() => {
    host.close();
    guest.close();
  });

  const flood = await open(relay.url);
  flood.name = "flood";
  t.after(() => flood.close());
  const started = Date.now();
  for (let i = 0; i < 2000; i += 1) flood.send({ type: "watch", code });
  const deadline = Date.now() + 5000;
  while (Date.now() < deadline && flood.msgs.length < 2000) await sleep(5);
  const elapsed = Date.now() - started;
  await sleep(200);
  assert.strictEqual(flood.msgs.filter((m) => m.type === "watching").length, 12, "the sweep attaches at most one socket window's worth");
  assert.strictEqual(flood.frames.length, 0, "and no board reaches it");
  assert.ok(elapsed < 5000, `all 2,000 answers arrived in ${elapsed} ms`);
});
