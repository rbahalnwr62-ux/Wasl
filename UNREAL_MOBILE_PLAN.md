# Sudan Life 3D — Unreal Engine for Android

> Planning document only. This branch does not yet contain an Unreal Engine project, game assets, or an Android APK.

## Goal

Prepare a real 3D Sudan-inspired exploration game for a broad range of Android phones. The game should scale its visual quality to the device instead of requiring flagship hardware.

## Rendering and performance strategy

- Start from an Unreal Engine 5 version supported by the development machine and Android toolchain.
- Use the mobile renderer (Mobile Forward) as the baseline.
- Do not depend on desktop-only rendering features. Treat Lumen and Nanite as unavailable unless the exact target device and engine version are verified to support the intended feature and performance.
- Use scalable materials, baked or inexpensive lighting where practical, conservative shadow distance, and level-of-detail meshes.
- Stream the world in small areas; use occlusion and distance culling for buildings, foliage, and props.
- Provide Low, Medium, High, and Auto graphics presets. Auto should begin conservatively and be validated by on-device profiling.
- Keep a stable frame-rate target appropriate to each device tier; prioritize smooth controls and thermal stability over expensive effects.

## Android device tiers

| Tier | Intended devices | Default profile |
|---|---|---|
| Entry / older | Older or lower-memory Android phones | Low; reduced foliage, shadows, effects, and view distance |
| Mid-range | Mainstream Android phones | Medium; balanced detail and performance |
| Upper mid-range | Faster phones with more memory | High; improved materials, foliage, and view distance |
| Flagship | Current high-performance phones | High/Ultra where measured performance allows |

These are quality tiers, not guarantees for every phone. Actual compatibility must be established through testing on physical devices.

## Core game scope

1. Third-person character movement and camera.
2. Touch controls with adjustable sensitivity and a clear interaction button.
3. A compact, optimized Sudan-inspired district: Nile riverfront, streets, homes, market stalls, palms, and recognizable public spaces.
4. Entering and driving a vehicle, with safe transitions between walking and driving.
5. Pedestrians and simple traffic behavior.
6. A small set of complete exploration and delivery missions.
7. Save/load for settings and player progress.
8. Arabic-first interface, with localization-ready text.

## Production milestones

### M0 — Project and toolchain validation
- Create the Unreal project on a machine with Unreal Engine and Android SDK/NDK installed.
- Confirm Android packaging with a minimal test scene before building the full game.
- Record engine version, SDK/NDK versions, device used, and build result.

### M1 — Playable mobile prototype
- Character, camera, touch controls, one small test area, and one interaction.
- Package and install a development APK on at least one physical Android device.

### M2 — Driving and world systems
- Add one drivable vehicle, pedestrian prototypes, collisions, and area streaming.
- Profile CPU, GPU, memory, battery use, and device temperature.

### M3 — Content and progression
- Add the first complete district, missions, UI, audio, and save/load.
- Add quality presets and verify that settings take effect.

### M4 — Compatibility and release candidate
- Test entry, mid-range, and flagship devices.
- Fix crashes, overheating, memory pressure, touch issues, and unacceptable frame pacing.
- Produce a signed release APK/AAB only after the Android build and installation have been verified.

## Acceptance checklist

- [ ] Unreal project opens in the selected engine version.
- [ ] Android toolchain validation succeeds.
- [ ] Development build installs and launches on a physical Android device.
- [ ] Touch movement and interaction work reliably.
- [ ] Quality presets change real rendering settings.
- [ ] Performance is profiled on at least one device from each target tier.
- [ ] No claim of broad compatibility is made before the device matrix is tested.

## Important distinction

The existing Flutter APK is the separate 2D Sudan Life prototype. The existing `godot/` directory is a separate Godot 3D prototype. Neither is an Unreal Engine build. This document records the migration plan; it does not convert either project automatically.
