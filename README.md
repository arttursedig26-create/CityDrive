# CityDrive: Open World

A Godot 4.3 mobile 3D driving game prototype designed for portrait Android phones.

## Current features
- Portrait-first 720 × 1280 mobile layout.
- Procedurally generated city blocks, roads, road markings and streetlights.
- Arcade car driving with touch-and-hold steering, accelerator, brake and handbrake.
- Third-person and first-person camera toggle.
- Original procedural electronic driving soundtrack generated in-game.
- Working settings for music on/off, music volume and dynamic shadows.
- Settings are saved locally on the device.
- Loading screen, main menu, speedometer and return-to-menu control.

## Run locally
1. Install Godot 4.3.
2. Import `project.godot` in Godot Project Manager.
3. Press F6/F5 to run. Use the on-screen controls.

## Android APK
GitHub Actions exports a debug APK and publishes it as the **CityDrive-Android-APK** artifact. Open the repository's Actions tab, select the latest successful run, and download the artifact ZIP.

## Controls
- Hold ◀ / ▶ to steer.
- Hold GAS to accelerate.
- Hold BRAKE to brake / reverse.
- Hold HANDBRAKE for stronger slowdown.
- CAM toggles the camera.
- MENU returns to the main menu.

## Prototype status
This is an evolving prototype. The soundtrack is synthesized in-game and does not require downloaded music files. The city uses procedural placeholder geometry; traffic, missions, vehicle selection and saved progression are planned future features.
