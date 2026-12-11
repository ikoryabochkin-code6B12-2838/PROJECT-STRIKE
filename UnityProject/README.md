# PROJECT-STRIKE — Unity Android prototype

This folder contains the first Unity gameplay scripts. The existing browser version at the repository root is kept unchanged.

## Prototype target

- Unity for Android
- First-person movement and camera
- Touch movement joystick and touch-look area
- Offline test arena first; bots and round logic come later
- Lightweight assets and mobile-friendly settings, with a final APK/AAB size target of up to 2 GB

## Create the Unity project

1. Install Unity Hub.
2. Install a current Unity LTS editor and add **Android Build Support**, including Android SDK & NDK Tools and OpenJDK.
3. In Unity Hub, create a 3D (Built-In Render Pipeline) project named `PROJECT-STRIKE`.
4. Copy the contents of this `UnityProject/Assets` folder into the new project's `Assets` folder.
5. Create a player object with a CharacterController. Add a child Camera Pivot and a Camera under it. Assign Camera Pivot to FPSPlayerController.
6. Add a Canvas with an EventSystem. Put VirtualJoystick on the left-side joystick background and assign its handle and player. Put TouchLookArea on a transparent UI panel covering the right side of the screen and assign the player.
7. For desktop testing, use WASD for movement. Touch controls are intended for Android.

## Current status

This is a source-code starter, not a finished Unity scene or installable APK yet. The next milestones are a generated test arena, a simple target dummy, round flow, bot navigation, menus, and Android performance profiling.

## Notes

- Use original game names, maps, sounds, and visual assets.
- Keep gameplay fictional and non-graphic.
- The 2 GB target is a maximum goal to verify after building and profiling, not a guaranteed size.
