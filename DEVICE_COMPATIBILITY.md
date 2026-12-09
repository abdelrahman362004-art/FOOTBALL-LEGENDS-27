# Android device compatibility

## Current compatibility setup
- Android export preset enables both ARMv7 (32-bit) and ARM64 (64-bit).
- The project uses Godot's Compatibility renderer (OpenGL-based) for broader graphics support.
- The viewport uses a fixed 16:9 design size and the `keep` stretch aspect setting. Devices with other aspect ratios may show letterboxing rather than cropping the game view.

## Target for the first test build
- Android phones and tablets using ARM processors.
- A broad range of screen sizes and aspect ratios.
- Android 8.0 and newer as an initial testing target, subject to verification with the final Godot export template and Android SDK.

## What still needs testing
- Install and launch on a low-end 32-bit ARM device.
- Install and launch on a 64-bit ARM device.
- Check portrait/landscape behavior and touch input.
- Check performance, memory use, audio, and safe areas around display cutouts.
- Confirm minimum Android version and target SDK in the actual exported APK.

## Important
No APK has been built or tested yet. Compatibility cannot be guaranteed for every device until real devices and Android versions have been tested. This document is a test plan, not a certification.
