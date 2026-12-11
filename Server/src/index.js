"use strict";

const http = require("node:http");
const crypto = require("node:crypto");
const { WebSocketServer, WebSocket } = require("ws");

const PORT = Number(process.env.PORT || 2567);
const HOST = process.env.HOST || "0.0.0.0";
const JOIN_SECRET = process.env.SERVER_JOIN_SECRET || "";
const MODES = new Set(["duel", "competitive", "bomb"]);
const MAX_PLAYERS = { duel: 2, competitive: 10, bomb: 10 };
const rooms = new Map();
const queues = { duel: [], competitive: [], bomb: [] };
const clients = new Map();

const server = http.createServer((req, res) => {
  if (req.url === "/health") {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: true, service: "project-strike", rooms: rooms.size, online: clients.size }));
    return;
  }
  res.writeHead(200, { "content-type": "text/plain" });
  res.end("PROJECT-STRIKE realtime server");
});

const wss = new WebSocketServer({ server, maxPayload: 16 * 1024 });
const now = () => Date.now();
const id = () => crypto.randomUUID();
const send = (ws, type, data = {}) => {
  if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify({ type, ...data }));
};
const publicPlayer = (p) => ({ id: p.id, name: p.name, team: p.team, ready: p.ready, connected: p.connected });
const roomSnapshot = (room) => ({
  roomId: room.id, mode: room.mode, status: room.status, round: room.round,
  score: room.score, objective: room.objective,
  players: [...room.players.values()].map(publicPlayer)
});
const broadcast = (room, type, data = {}) => {
  for (const p of room.players.values()) send(p.ws, type, data);
};
const notifyState = (room) => broadcast(room, "room_state", { room: roomSnapshot(room) });

function makeRoom(mode, isPrivate = false) {
  const room = {
    id: id().slice(0, 8), mode, isPrivate, status: "waiting", round: 0,
    score: { alpha: 0, bravo: 0 }, objective: { state: "idle", plantedAt: null },
    players: new Map(), roundTimer: null, createdAt: now()
  };
  rooms.set(room.id, room);
  return room;
}

function leaveQueue(playerId) {
  for (const list of Object.values(queues)) {
    const index = list.findIndex((entry) => entry.playerId === playerId);
    if (index >= 0) list.splice(index, 1);
  }
}

function leaveRoom(player) {
  if (!player.roomId) return;
  const room = rooms.get(player.roomId);
  player.roomId = null;
  if (!room) return;
  room.players.delete(player.id);
  if (room.players.size === 0) {
    clearTimeout(room.roundTimer);
    rooms.delete(room.id);
    return;
  }
  if (room.status === "playing") {
    // A disconnected player is removed; the round is not silently awarded.
    broadcast(room, "system", { message: player.name + " disconnected." });
  }
  notifyState(room);
}

function joinRoom(player, room) {
  if (room.players.size >= MAX_PLAYERS[room.mode]) {
    send(player.ws, "error", { message: "Room is full." });
    return;
  }
  leaveQueue(player.id);
  leaveRoom(player);
  const team = room.mode === "duel" ? (room.players.size === 0 ? "alpha" : "bravo")
    : ([...room.players.values()].filter((p) => p.team === "alpha").length <
       [...room.players.values()].filter((p) => p.team === "bravo").length ? "alpha" : "bravo");
  player.team = team;
  player.ready = false;
  player.roomId = room.id;
  room.players.set(player.id, player);
  send(player.ws, "joined_room", { room: roomSnapshot(room), selfId: player.id });
  notifyState(room);
}

function startRound(room) {
  if (room.status === "playing") return;
  const required = MAX_PLAYERS[room.mode];
  if (room.players.size !== required) {
    broadcast(room, "system", { message: "Waiting for " + (required - room.players.size) + " more player(s)." });
    return;
  }
  room.status = "playing";
  room.round += 1;
  room.objective = { state: room.mode === "duel" ? "none" : "idle", plantedAt: null };
  broadcast(room, "round_started", { round: room.round, durationSeconds: 100, room: roomSnapshot(room) });
  notifyState(room);
  clearTimeout(room.roundTimer);
  room.roundTimer = setTimeout(() => finishRound(room, "time"), 100000);
}

function finishRound(room, reason, winningTeam) {
  if (room.status !== "playing") return;
  clearTimeout(room.roundTimer);
  room.status = "intermission";
  if (winningTeam && room.score[winningTeam] !== undefined) room.score[winningTeam] += 1;
  broadcast(room, "round_ended", { reason, winningTeam: winningTeam || null, score: room.score });
  notifyState(room);
  setTimeout(() => {
    if (!rooms.has(room.id)) return;
    room.status = "waiting";
    room.objective = { state: "idle", plantedAt: null };
    notifyState(room);
  }, 5000);
}

function handleMessage(player, message) {
  const room = player.roomId ? rooms.get(player.roomId) : null;
  switch (message.type) {
    case "queue": {
      const mode = String(message.mode || "");
      if (!MODES.has(mode)) return send(player.ws, "error", { message: "Unknown mode." });
      if (mode === "bomb" && !message.confirmBombMode) {
        return send(player.ws, "error", { message: "Bomb mode must be explicitly selected." });
      }
      leaveRoom(player);
      leaveQueue(player.id);
      queues[mode].push({ playerId: player.id, queuedAt: now() });
      send(player.ws, "queue_joined", { mode, position: queues[mode].length });
      const needed = MAX_PLAYERS[mode];
      while (queues[mode].length >= needed) {
        const batch = queues[mode].splice(0, needed);
        const match = makeRoom(mode);
        for (const entry of batch) {
          const queuedPlayer = clients.get(entry.playerId);
          if (queuedPlayer && queuedPlayer.ws.readyState === WebSocket.OPEN) joinRoom(queuedPlayer, match);
        }
        if (match.players.size === needed) {
          for (const p of match.players.values()) p.ready = true;
          startRound(match);
        }
      }
      break;
    }
    case "cancel_queue":
      leaveQueue(player.id);
      send(player.ws, "queue_cancelled");
      break;
    case "create_room": {
      const mode = String(message.mode || "duel");
      if (!MODES.has(mode)) return send(player.ws, "error", { message: "Unknown mode." });
      if (mode === "bomb" && !message.confirmBombMode) {
        return send(player.ws, "error", { message: "Bomb mode must be explicitly selected." });
      }
      const created = makeRoom(mode, true);
      joinRoom(player, created);
      break;
    }
    case "join_room": {
      const target = rooms.get(String(message.roomId || ""));
      if (!target || !target.isPrivate || target.status !== "waiting") {
        return send(player.ws, "error", { message: "Room not found or unavailable." });
      }
      joinRoom(player, target);
      break;
    }
    case "leave_room":
      leaveRoom(player);
      send(player.ws, "left_room");
      break;
    case "ready":
      if (!room || room.status !== "waiting") return;
      player.ready = Boolean(message.value);
      notifyState(room);
      if (room.players.size === MAX_PLAYERS[room.mode] &&
          [...room.players.values()].every((p) => p.ready)) startRound(room);
      break;
    case "plant_objective":
      if (!room || room.status !== "playing" || !["competitive", "bomb"].includes(room.mode)) return;
      if (player.team !== "alpha" || room.objective.state !== "idle") return;
      room.objective = { state: "active", plantedAt: now() };
      broadcast(room, "objective_updated", { state: "active", by: player.id });
      clearTimeout(room.roundTimer);
      room.roundTimer = setTimeout(() => finishRound(room, "objective_timer", "alpha"), 35000);
      notifyState(room);
      break;
    case "defuse_objective":
      if (!room || room.status !== "playing" || room.objective.state !== "active" || player.team !== "bravo") return;
      room.objective = { state: "secured", plantedAt: null };
      broadcast(room, "objective_updated", { state: "secured", by: player.id });
      finishRound(room, "objective_secured", "bravo");
      break;
    case "report_elimination":
      // Placeholder for server-validated combat events. Never accept a client score claim.
      send(player.ws, "error", { message: "Combat scoring is not enabled until server-side hit validation is integrated." });
      break;
    case "ping":
      send(player.ws, "pong", { serverTime: now() });
      break;
    default:
      send(player.ws, "error", { message: "Unsupported message type." });
  }
}

wss.on("connection", (ws) => {
  const player = {
    id: id(), name: "Player", team: null, ready: false,
    connected: true, roomId: null, ws
  };
  clients.set(player.id, player);
  send(ws, "hello", { playerId: player.id, protocol: 1 });

  ws.on("message", (raw) => {
    let message;
    try { message = JSON.parse(raw.toString()); }
    catch { return send(ws, "error", { message: "Invalid JSON." }); }
    if (!message || typeof message.type !== "string") {
      return send(ws, "error", { message: "Message type is required." });
    }
    if (JOIN_SECRET && message.type === "authenticate") {
      if (message.secret !== JOIN_SECRET) return send(ws, "error", { message: "Authentication failed." });
      player.authenticated = true;
      player.name = String(message.name || "Player").replace(/[<>]/g, "").slice(0, 20) || "Player";
      return send(ws, "authenticated", { playerId: player.id, name: player.name });
    }
    if (JOIN_SECRET && !player.authenticated && message.type !== "authenticate") {
      return send(ws, "error", { message: "Authenticate first." });
    }
    if (message.type === "authenticate") {
      player.authenticated = true;
      player.name = String(message.name || "Player").replace(/[<>]/g, "").slice(0, 20) || "Player";
      return send(ws, "authenticated", { playerId: player.id, name: player.name });
    }
    handleMessage(player, message);
  });

  ws.on("close", () => {
    player.connected = false;
    leaveQueue(player.id);
    leaveRoom(player);
    clients.delete(player.id);
  });
  ws.on("error", () => {});
});

server.listen(PORT, HOST, () => {
  console.log("PROJECT-STRIKE server listening on " + HOST + ":" + PORT);
});
