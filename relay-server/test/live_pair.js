"use strict";
// Stands up a relay plus a host and a guest, then publishes a public board on a timer, so a real
// Godot client can attach as a spectator and be measured against the actual wire.
//
//   node test/live_pair.js [--stop-after=SECONDS] [--port=NNNN]
//
// Prints URL=... and ROOM=... once the room is live, then keeps going until killed. With
// --stop-after the host stops publishing after that many seconds, which is how the probe makes the
// viewer prove it says "stale" instead of showing an old board as if it were current.
const path = require("node:path");
const os = require("node:os");
const fs = require("node:fs");
const net = require("node:net");
const { spawn } = require("node:child_process");
const WebSocket = require("ws");

const STOP_AFTER = Number.parseInt(argOf("--stop-after", "0"), 10);
const FIXED_PORT = argOf("--port", "");

function argOf(flag, fallback) {
  const hit = process.argv.find((a) => a.startsWith(flag + "="));
  return hit ? hit.slice(flag.length + 1) : fallback;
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

function open(url) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    const peer = { ws, msgs: [] };
    ws.on("message", (data, isBinary) => {
      if (!isBinary) {
        try {
          peer.msgs.push(JSON.parse(data.toString()));
        } catch {
          /* ignore */
        }
      }
    });
    ws.on("open", () => resolve(peer));
    ws.on("error", reject);
  });
}

async function waitFor(peer, type, predicate = () => true, ms = 8000) {
  const deadline = Date.now() + ms;
  while (Date.now() < deadline) {
    const hit = peer.msgs.find((m) => m.type === type && predicate(m));
    if (hit) return hit;
    await new Promise((r) => setTimeout(r, 10));
  }
  throw new Error(`no ${type} from the relay: ${JSON.stringify(peer.msgs.map((m) => m.type))}`);
}

const SNAPSHOT_HEAD = Buffer.from([0x10, 0xfe]);
const BEAT = Buffer.from([0x11, 0xfe]);

function board(lp) {
  const zone = (z, extra) => Object.assign({ z, occupied: false }, extra || {});
  const faceUp = (z, id, atk, def) => zone(z, { occupied: true, face_up: true, id, atk, def, defense: false, counters: 0 });
  const set = (z) => zone(z, { occupied: true, face_up: false, defense: false, counters: 0 });
  const empty = [];
  for (let z = 0; z < 11; z += 1) empty.push(zone(z));
  const withZones = (replacements) => {
    const zones = empty.map((e) => Object.assign({}, e));
    for (const r of replacements) zones[r.z] = r;
    return zones;
  };
  return {
    v: 1,
    engine: "core",
    turn_player: 0,
    phase: 3,
    turn: 12,
    players: [
      {
        lp,
        hand: 3,
        deck: 30,
        fusion: 0,
        banished: 0,
        grave: [2749],
        // La zona 10 es la de magia de campo: el unico hueco que el visor nunca habia dibujado con carta.
        zones: withZones([faceUp(0, 2801, 2850, 2860), set(1), faceUp(2, 2870, 1200, 1000),
          zone(10, { occupied: true, face_up: true, id: 2645, counters: 0 })])
      },
      {
        lp: 4100,
        hand: 2,
        deck: 28,
        fusion: 0,
        banished: 1,
        grave: [2819],
        zones: withZones([faceUp(2, 2825, 2900, 2950), faceUp(5, 2831, 0, 0), set(6),
          zone(10, { occupied: true, face_up: true, id: 2697, counters: 0 })])
      }
    ]
  };
}

(async () => {
  const port = FIXED_PORT ? Number.parseInt(FIXED_PORT, 10) : await freePort();
  const storeDir = fs.mkdtempSync(path.join(os.tmpdir(), "relay-live-pair-"));
  const relay = spawn(process.execPath, ["server.js"], {
    cwd: path.join(__dirname, ".."),
    env: { ...process.env, PORT: String(port), STORE_DATA_DIR: storeDir, SESSION_SECRET: "live-pair", SELF_PING_URL: "", RENDER_EXTERNAL_URL: "" },
    stdio: ["ignore", "pipe", "pipe"]
  });
  let log = "";
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("relay did not start: " + log)), 10000);
    relay.stdout.on("data", (c) => {
      log += c.toString();
      if (log.includes("listening on")) {
        clearTimeout(timer);
        resolve();
      }
    });
    relay.stderr.on("data", (c) => {
      log += c.toString();
    });
  });

  const url = `ws://127.0.0.1:${port}`;
  const host = await open(url);
  host.ws.send(JSON.stringify({ type: "host", game: "yugi", name: "Hana" }));
  const hosted = await waitFor(host, "hosted");
  const guest = await open(url);
  guest.ws.send(JSON.stringify({ type: "join", code: hosted.code, game: "yugi", name: "Omar" }));
  await waitFor(host, "ready");
  await waitFor(guest, "ready");

  const started = Date.now();
  let lp = 6300;
  const snapshotTimer = setInterval(() => {
    if (STOP_AFTER > 0 && Date.now() - started > STOP_AFTER * 1000) return;
    lp = Math.max(100, lp - 100);
    const body = Buffer.from(JSON.stringify(board(lp)));
    host.ws.send(Buffer.concat([SNAPSHOT_HEAD, body]));
  }, 800);
  const beatTimer = setInterval(() => {
    if (STOP_AFTER > 0 && Date.now() - started > STOP_AFTER * 1000) return;
    host.ws.send(BEAT);
  }, 400);

  console.log(`URL=${url}`);
  console.log(`ROOM=${hosted.code}`);

  const shutdown = () => {
    clearInterval(snapshotTimer);
    clearInterval(beatTimer);
    try {
      host.ws.close();
      guest.ws.close();
    } catch {
      /* ignore */
    }
    relay.kill("SIGKILL");
    fs.rmSync(storeDir, { recursive: true, force: true });
    process.exit(0);
  };
  process.on("SIGTERM", shutdown);
  process.on("SIGINT", shutdown);
})().catch((err) => {
  console.error("live_pair failed:", err.message);
  process.exit(1);
});
