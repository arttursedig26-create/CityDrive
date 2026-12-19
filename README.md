# CityDrive: Open World

A Godot 4.3 mobile 3D open-world driving prototype.

## Features
- Procedurally generated modern city blocks, roads, buildings, lamps and trees.
- Player car with arcade driving physics and collision.
- Touch-and-hold steering, gas, brake and handbrake controls.
- Third-person and first-person camera toggle.
- Loading screen, main menu, pause/menu return, speedometer and gear indicator.

## Run locally
1. Install Godot 4.3.
2. Import this repository's `project.godot` in Godot Project Manager.
3. Press F6/F5 to run. Use the on-screen controls on a touchscreen.

## Android APK
A GitHub Actions workflow is included at `.github/workflows/android.yml`. It attempts to export a debug APK and publishes it as the **CityDrive-Android-APK** workflow artifact. Open the repository's Actions tab, select the successful workflow run, and download the artifact.

## Controls
- ◀ / ▶: steer
- GAS: accelerate
- BRAKE: brake / reverse
- HANDBRAKE: stronger slowdown
- CAM: toggle camera
- MENU: return to menu

## Prototype status
This is an early playable prototype, not a finished commercial game. Procedural placeholder geometry is used for the city and vehicle. Traffic AI, missions, vehicle selection, saved progression, advanced suspension and production audio are not included yet.
