# PROJECT-STRIKE online server (starter)

This is the first backend scaffold for realtime matchmaking and match-room state. It is intentionally separate from the Unity client and the existing browser game.

## Included in this first server milestone

- WebSocket endpoint and HTTP health endpoint at `/health`
- Match queues for 1v1 duel and 5v5 competitive / objective modes
- Private room creation and joining by room code
- Team assignment, ready state, round state and score
- Abstract in-game objective events: one team activates the objective, the other secures it
- Server-owned room state; client score claims are not trusted

## Run locally

Requires Node.js 20+.

```bash
cd Server
npm install
npm start
```

The server listens on port 2567 by default. Check `http://localhost:2567/health`.

## WebSocket protocol (JSON)

Connect to `ws://HOST:2567`. The server sends `hello`. Then send:

```json
{"type":"authenticate","name":"Player"}
{"type":"queue","mode":"duel"}
{"type":"queue","mode":"competitive"}
{"type":"queue","mode":"bomb","confirmBombMode":true}
{"type":"cancel_queue"}
{"type":"create_room","mode":"duel"}
{"type":"join_room","roomId":"ROOMCODE"}
{"type":"ready","value":true}
{"type":"leave_room"}
{"type":"ping"}
```

For objective mode, the server accepts `plant_objective` from team alpha and `defuse_objective` from team bravo while a round is active. These are abstract game events; Unity must later enforce the interaction zones and animation locally while the server validates timing and state.

## Unity integration still required

The current Unity prototype does not connect to this server yet. The next client milestone is a connection manager, lobby UI, queue buttons, room state replication, and reconnect handling. Real player movement, firing, hit validation, latency compensation and anti-cheat must be implemented as server-authoritative gameplay before public competitive matches.

## Deployment and production requirements

- Deploy this folder to a persistent Node.js host or Docker host with WebSocket support.
- Configure TLS and connect using `wss://`.
- Set a strong secret using the environment variable in `.env.example`; do not commit real secrets.
- This starter keeps player sessions, rooms and queues in memory. Restarting the process clears them. It is not yet a production ranked service.
- Persistent accounts, database-backed ratings, moderation, rate limits, reconnect tokens, regional servers and load testing are future milestones.
- Do not expose a public server until authentication, abuse protection and authoritative combat validation are complete.
