# PROJECT-STRIKE — Unity Android prototype

This folder contains the first Unity gameplay scripts. The existing browser version at the repository root is kept unchanged.

## Current prototype

- Runtime-generated practice arena with walls and lane markings
- First-person player with CharacterController movement
- Four static practice targets plus three moving practice bots, with a score counter
- Main menu, crosshair, ammo display, firing and reload
- Android touch input: left half moves, right half looks; FIRE and RELOAD are on-screen
- Online lobby and basic match loop: WebSocket connection, duel/competitive/objective queues, private rooms, team spawns, round state and score
- Basic player replication: client movement updates, remote placeholder avatars, server-checked fire events, health, ammo and eliminations
- Desktop testing: WASD to move, hold right mouse button to look, left mouse button to fire, R to reload

## Create and run it

1. Install Unity Hub.
2. Install a current Unity LTS editor and add **Android Build Support**, including Android SDK & NDK Tools and OpenJDK. In **Project Settings → Player → Other Settings**, set **Active Input Handling** to **Input Manager (Old)** or **Both** because this prototype currently reads the legacy input API.
3. In Unity Hub, create a **3D (Built-In Render Pipeline)** project named `PROJECT-STRIKE`.
4. In Unity, open **Window → Package Manager**, choose **+ → Add package from git URL**, and add `https://github.com/endel/NativeWebSocket.git#upm`. Wait for installation to finish.
5. Copy the contents of this repository's `UnityProject/Assets` folder into the new project's `Assets` folder.
6. In Unity, create a new empty scene. Create an empty GameObject named `Game Bootstrap`.
7. Add the `TrainingRangeBootstrap` component to that object.
8. Press Play. The prototype creates its menu, player, arena and targets at runtime.

## Online client setup (prototype)

1. Deploy the Node.js service in the `Server/` folder to a public host that supports persistent WebSocket connections.
2. Use a secure WebSocket address beginning with `wss://` (not a local `localhost` address on a phone).
3. Select **ONLINE MATCHES**, enter the server address and player name, then press **CONNECT**.
4. Choose DUEL, COMP or BOMB to send a matchmaking request. Private rooms can be created or joined with the room code shown by the server.
5. Keep `SERVER_JOIN_SECRET` empty for the first connection test, or add a proper authentication flow before enabling it.

**Important current limits:** this is an early playable-network prototype, not a finished competitive FPS. Movement is simulated locally and checked by basic server speed/bounds rules; it is not full server-side physics. Hit checks are simplified and do not yet include map occlusion, latency compensation, detailed hitboxes or robust anti-cheat. The objective buttons are abstract events, not physical bomb sites with interaction zones. Player avatars are placeholders. Accounts, persistent rating, reconnects, moderation and a database are not implemented. The server is not deployed by this repository, so a public `wss://` endpoint must be configured before connecting. Do not expose a production ranked server yet.

## Android build

1. Open **File → Build Profiles** (or **Build Settings** in older Unity versions).
2. Select Android and switch platform.
3. Set the orientation to Landscape in Player Settings.
4. Connect an Android device with USB debugging enabled, or build an APK for testing.
5. For a first test, use Development Build. Profile performance and final package size before release.

## Next milestones

- Improve the visual environment and add original low-poly art
- Add real map geometry, objective sites and interaction zones
- Replace placeholder player avatars with original character models and animations
- Add secure accounts, reconnects, persistent profiles and rating
- Add settings, sound and optimized mobile effects
- Profile on real Android hardware

## Notes

- This is a source-code prototype, not a finished APK or a complete CS2 clone. The networking script requires the NativeWebSocket package above.
- Use original game names, maps, sounds and visual assets.
- Keep gameplay fictional and non-graphic.
- The 2 GB target is a maximum goal to verify after building and profiling, not a guaranteed size.
