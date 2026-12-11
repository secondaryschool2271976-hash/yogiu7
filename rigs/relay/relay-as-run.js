const { WebSocketServer } = require("/tmp/base/relay-server/node_modules/ws");
const rooms = new Map();
const wss = new WebSocketServer({ port: 8111 });
let seq = 0;
wss.on("connection", (ws) => {
  ws.on("message", (data, isBinary) => {
    if (isBinary) { forward(ws, data, true); return; }
    let msg = null;
    try { msg = JSON.parse(data.toString()); } catch (e) { forward(ws, data, false); return; }
    if (msg.type === "ping") { ws.send(JSON.stringify({ type: "pong" })); return; }
    if (msg.type === "host") {
      const code = "T" + String(1000 + (++seq));
      ws.room = code; ws.isHost = true;
      rooms.set(code, { host: ws });
      ws.send(JSON.stringify({ type: "hosted", code, pool: msg.pool || "" }));
      return;
    }
    if (msg.type === "join") {
      const room = rooms.get(String(msg.code || ""));
      if (!room || !room.host) { ws.send(JSON.stringify({ type: "error", code: "no_room" })); return; }
      room.guest = ws; ws.room = String(msg.code); ws.isHost = false;
      ws.send(JSON.stringify({ type: "ready", code: ws.room, opponent: "host" }));
      if (room.host.readyState === 1) room.host.send(JSON.stringify({ type: "ready", code: ws.room, opponent: "guest" }));
      return;
    }
    forward(ws, data, false);
  });
  ws.on("close", () => {
    const room = rooms.get(ws.room);
    if (!room) return;
    const peer = room.host === ws ? room.guest : room.host;
    if (peer && peer.readyState === 1) peer.send(JSON.stringify({ type: "peer_left", reason: "peer_left" }));
  });
});
function forward(ws, data, binary) {
  const room = rooms.get(ws.room);
  if (!room) return;
  const peer = room.host === ws ? room.guest : room.host;
  if (peer && peer.readyState === 1) peer.send(data, { binary });
}
console.log("relay on 8111");
