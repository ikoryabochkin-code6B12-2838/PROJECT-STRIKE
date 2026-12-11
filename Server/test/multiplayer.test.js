"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const { spawn } = require("node:child_process");
const path = require("node:path");
const WebSocket = require("ws");

function createClient(url) {
  const ws = new WebSocket(url);
  const inbox = [];
  const waiters = [];
  ws.on("message", (raw) => {
    let value;
    try { value = JSON.parse(raw.toString()); } catch { return; }
    inbox.push(value);
    for (let i = waiters.length - 1; i >= 0; i--) {
      if (waiters[i].match(value)) {
        const waiter = waiters.splice(i, 1)[0];
        clearTimeout(waiter.timer);
        waiter.resolve(value);
      }
    }
  });
  return {
    ws,
    next(type, timeoutMs = 8000) {
      const index = inbox.findIndex((item) => item.type === type);
      if (index >= 0) return Promise.resolve(inbox.splice(index, 1)[0]);
      return new Promise((resolve, reject) => {
        const waiter = {
          match: (item) => item.type === type,
          resolve,
          timer: setTimeout(() => {
            const i = waiters.indexOf(waiter);
            if (i >= 0) waiters.splice(i, 1);
            reject(new Error("Timed out waiting for " + type));
          }, timeoutMs)
        };
        waiters.push(waiter);
      });
    },
    send(value) { ws.send(JSON.stringify(value)); },
    close() { if (ws.readyState === WebSocket.OPEN) ws.close(); }
  };
}

test("duel matchmaking replicates players and validates a hit", async (t) => {
  const port = 27000 + Math.floor(Math.random() * 1000);
  const base = "http://127.0.0.1:" + port;
  const child = spawn(process.execPath, [path.join(__dirname, "../src/index.js")], {
    env: { ...process.env, HOST: "127.0.0.1", PORT: String(port), SERVER_JOIN_SECRET: "" },
    stdio: "ignore"
  });
  const clients = [];
  t.after(() => {
    for (const client of clients) client.close();
    child.kill();
  });

  let healthy = false;
  for (let i = 0; i < 60; i++) {
    try {
      const response = await fetch(base + "/health");
      if (response.ok) { healthy = true; break; }
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  assert.equal(healthy, true, "server should start and expose /health");

  const a = createClient("ws://127.0.0.1:" + port);
  const b = createClient("ws://127.0.0.1:" + port);
  clients.push(a, b);
  await Promise.all([
    new Promise((resolve, reject) => { a.ws.once("open", resolve); a.ws.once("error", reject); }),
    new Promise((resolve, reject) => { b.ws.once("open", resolve); b.ws.once("error", reject); })
  ]);
  await Promise.all([a.next("hello"), b.next("hello")]);
  a.send({ type: "authenticate", name: "Alpha" });
  b.send({ type: "authenticate", name: "Bravo" });
  await Promise.all([a.next("authenticated"), b.next("authenticated")]);

  a.send({ type: "queue", mode: "duel" });
  b.send({ type: "queue", mode: "duel" });
  const [aJoined, bJoined] = await Promise.all([a.next("joined_room"), b.next("joined_room")]);
  const [aRound, bRound] = await Promise.all([a.next("round_started"), b.next("round_started")]);
  assert.equal(aRound.room.status, "playing");
  assert.equal(bRound.room.players.length, 2);

  const alpha = aRound.room.players.find((p) => p.team === "alpha");
  const bravo = aRound.room.players.find((p) => p.team === "bravo");
  assert.ok(alpha && bravo);
  const alphaClient = aJoined.selfId === alpha.id ? a : b;
  const bravoClient = aJoined.selfId === bravo.id ? a : b;

  await new Promise((resolve) => setTimeout(resolve, 80));
  alphaClient.send({ type: "move", x: 0, y: 0, z: 3, yaw: 0 });
  await bravoClient.next("player_moved");
  alphaClient.send({ type: "fire", dx: 0, dy: 0, dz: 1 });
  const damage = await bravoClient.next("player_damaged");
  assert.equal(damage.playerId, bravo.id);
  assert.equal(damage.health, 66);
});
