# PROJECT-STRIKE online server (starter)

This is the first backend scaffold for realtime matchmaking and match-room state. It is intentionally separate from the Unity client and the existing browser game.

## Included in this prototype milestone

- WebSocket endpoint and HTTP health endpoint at `/health`
- Match queues for 1v1 duel and 5v5 competitive / objective modes
- Private room creation and joining by room code
- Team assignment, team spawn lanes, ready state, rounds and score
- Client movement updates with arena bounds, update-rate and speed checks
- Server-side fire cooldown, ammo, simplified hit checks, health and eliminations
- Room snapshots and remote-player position updates
- Abstract objective events: one team activates the objective, the other secures it

## Run locally

Requires Node.js 20+.

```bash
cd Server
npm install
npm start
```

The server listens on port 2567 by default. Check `http://localhost:2567/health`.

## Automated smoke test

Run `npm test` from this folder. The test starts a temporary local server, creates a duel room with two test clients, verifies the round starts, and checks that player movement is broadcast to the other client. GitHub Actions is configured to run this test when files under `Server/` change.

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
{"type":"move","x":0,"y":0,"z":4,"yaw":0}
{"type":"fire","dx":0,"dy":0,"dz":1}
{"type":"reload"}
{"type":"leave_room"}
{"type":"ping"}
```

For objective mode, the server accepts `plant_objective` from team alpha and `defuse_objective` from team bravo while a round is active. These are abstract game events; Unity must later enforce the interaction zones and animation locally while the server validates timing and state.

## Current gameplay limitations

The Unity prototype now has a WebSocket client and a basic online arena loop: local movement is sent to the server, other players are shown as simple capsule avatars, and fire events are checked by the server against current player positions. Health, ammo and eliminations are server-owned.

This is still an early gameplay prototype, not a production competitive shooter:
- Player movement is client-simulated and only checked against basic speed and arena bounds; it is not full server-side physics.
- Hit checks are simplified distance-to-ray checks. There is no map occlusion, lag compensation, detailed hitboxes or robust anti-cheat.
- The objective buttons are abstract events; there are no physical objective sites, proximity checks, interaction animations or map-specific rules yet.
- Player models are placeholder capsules. No final art, sound, weapon animation or polished HUD is included.
- There is no account system, persistent profile, rating, reconnect flow, moderation or database.
- Private-room and matchmaking state is in memory and disappears when the server restarts.

Do not use this prototype as a public ranked service. Add secure account tokens, abuse protection, full server-side simulation and testing before production deployment.

## Deployment and production requirements

- Deploy this folder to a persistent Node.js host or Docker host with WebSocket support.
- Configure TLS and connect using `wss://`.
- Set a strong secret using the environment variable in `.env.example`; do not commit real secrets.
- This starter keeps player sessions, rooms and queues in memory. Restarting the process clears them. It is not yet a production ranked service.
- Persistent accounts, database-backed ratings, moderation, rate limits, reconnect tokens, regional servers and load testing are future milestones.
- Do not expose a public server until authentication, abuse protection and authoritative combat validation are complete.
