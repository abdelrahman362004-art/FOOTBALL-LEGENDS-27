# Multi-platform targets

FOOTBALL LEGENDS 27 is being prepared as a Godot project with export presets for:

- Android (ARMv7 and ARM64)
- Windows desktop (x86_64)
- Linux desktop (x86_64)
- macOS (universal preset)
- iOS / iPhone

## Build requirements and limitations

These are export configurations, not finished installers or app packages. No platform binaries have been built or tested yet.

- Android: Godot export templates and Android SDK/JDK configuration are required.
- Windows/Linux: matching Godot export templates are required; test on real target systems.
- macOS: export templates are required; signing/notarization may be needed for distribution.
- iOS: export must be completed on macOS with Xcode, an Apple developer signing identity, provisioning profile, and bundle registration. Installing or distributing on iPhone requires Apple's supported signing/distribution process.

## Quality assurance
Test keyboard/mouse controls on desktop and touch controls on phones/tablets. Confirm window resizing, screen aspect ratios, performance, audio, and platform-specific behavior before release.

The project is currently an early 2D prototype. These presets do not mean the game already runs on every device, and online multiplayer, advanced 3D graphics, and payment systems are not production-ready.
