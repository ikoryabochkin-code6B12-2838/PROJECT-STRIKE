# PROJECT-STRIKE — Unity Android prototype

This folder contains the first Unity gameplay scripts. The existing browser version at the repository root is kept unchanged.

## Current prototype

- Runtime-generated practice arena with walls and lane markings
- First-person player with CharacterController movement
- Four static practice targets plus three moving practice bots, with a score counter
- Main menu, crosshair, ammo display, firing and reload
- Android touch input: left half moves, right half looks; FIRE and RELOAD are on-screen
- Desktop testing: WASD to move, hold right mouse button to look, left mouse button to fire, R to reload

## Create and run it

1. Install Unity Hub.
2. Install a current Unity LTS editor and add **Android Build Support**, including Android SDK & NDK Tools and OpenJDK. In **Project Settings → Player → Other Settings**, set **Active Input Handling** to **Input Manager (Old)** or **Both** because this prototype currently reads the legacy input API.
3. In Unity Hub, create a **3D (Built-In Render Pipeline)** project named `PROJECT-STRIKE`.
4. Copy the contents of this repository's `UnityProject/Assets` folder into the new project's `Assets` folder.
5. In Unity, create a new empty scene. Create an empty GameObject named `Game Bootstrap`.
6. Add the `TrainingRangeBootstrap` component to that object.
7. Press Play. The prototype creates its menu, player, arena and targets at runtime.

## Android build

1. Open **File → Build Profiles** (or **Build Settings** in older Unity versions).
2. Select Android and switch platform.
3. Set the orientation to Landscape in Player Settings.
4. Connect an Android device with USB debugging enabled, or build an APK for testing.
5. For a first test, use Development Build. Profile performance and final package size before release.

## Next milestones

- Improve the visual environment and add original low-poly art
- Add bot variety, round logic and objective practice
- Add settings, sound and optimized mobile effects
- Profile on real Android hardware

## Notes

- This is a source-code prototype, not a finished APK or a complete CS2 clone.
- Use original game names, maps, sounds and visual assets.
- Keep gameplay fictional and non-graphic.
- The 2 GB target is a maximum goal to verify after building and profiling, not a guaranteed size.
