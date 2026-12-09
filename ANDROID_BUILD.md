# Android APK build

The project now includes an Android export preset at `export_presets.cfg`.

## Before exporting
1. Open the project in Godot 4.
2. Install the matching Godot Android export templates from the Editor export-template manager.
3. Install and configure the Android SDK and a compatible JDK in Editor Settings > Export > Android.
4. Open Project > Export, select the Android preset, and confirm the package identifier and app name.
5. Export a debug APK to test on a device.

## Important
- This repository contains source code and export settings; it does not yet contain a built APK.
- Android export requires the Godot export templates and Android build tools.
- The current game is an early 2D prototype. Online multiplayer, advanced 3D graphics, payments, and production release signing are not implemented.
- Do not publish a release build until a proper release keystore is configured and tested.
