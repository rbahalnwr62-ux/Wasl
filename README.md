# SUDAN LIFE

An original open-world action-adventure design and technical specification set in a fictional, present-day-inspired Sudan.

The repository contains draft design documents and the source for an early Unreal Engine Android vertical slice. This is not the complete open-world game or its v1.0.0 release.

## Documentation

| Document | Scope |
|---|---|
| [01 GDD](Docs/01_GDD.md) | Vision, setting, gameplay, scope, cultural policy |
| [02 TDD](Docs/02_TDD.md) | Engine, systems, performance, save, localization |
| [03 Project Architecture](Docs/03_Project_Architecture.md) | Modules, dependencies, runtime ownership |
| [05 Geographic Mapping](Docs/05_Sudan_Geographic_Mapping_Strategy.md) | Data sources, coordinates, provenance, validation |
| [06 World Partition and Streaming](Docs/06_World_Partition_Streaming.md) | Regions, data layers, streaming, memory |
| [07 Character and NPC AI](Docs/07_Character_NPC_AI_Architecture.md) | Player, NPC tiers, schedules, StateTree |
| [08 Vehicle and Traffic](Docs/08_Vehicle_Traffic_Architecture.md) | Chaos Vehicles, ownership, lane traffic |
| [10 Economy and Interaction](Docs/10_Economy_Interaction_Systems.md) | Currency, properties, jobs, interaction, interiors |
| [11 Asset Production](Docs/11_Asset_Production_Plan.md) | Sourcing, budgets, art, audio, pipeline |
| [12 Development Roadmap](Docs/12_Development_Roadmap.md) | Milestones, state expansion, risks |

## Project Status

**First playable slice:** one compact district, a player character, one vehicle, a few NPC placeholders, and one delivery mission.

The current C++ scene uses engine primitives as blockout art. The fictional characters and district are not realistic production assets or verified representations of Khartoum.

## Unreal Engine Project

The project is configured for UE 5.6 and Android ARM64. Gameplay source is in `Source/SudanLife/`; the game mode generates a small district, mission markers, touch controls, a placeholder player, a simple prototype vehicle, and ambient character placeholders. The vehicle movement is provisional and is not the final Chaos Vehicles implementation.

**No Unreal APK is currently available.** The tracked `build/SudanLife.apk` is a legacy 2D Android experiment and is not the Unreal game. Unreal Editor and the matching Android SDK/NDK are not installed in the current build environment, so the new C++ source has not yet been compiled or run. Install UE 5.6 with Android support, open `SudanLife.uproject`, build for Android ARM64, and verify on a physical device before distributing.

High-quality character, vehicle, and environment art still requires original or properly licensed assets and cultural review. GTA assets, branding, maps, characters, and missions are not used.

## Linux Android Build Prerequisites

Install Unreal Engine 5.6 from an official Epic Games distribution, then install its supported Android SDK, NDK, build-tools, and platform-tools, including Android API 34. Install Java and connect an Android test device with USB debugging enabled. Android tooling versions must match the selected UE 5.6 release; use Epic's Android setup instructions rather than substituting arbitrary SDK/NDK versions.

From the repository root, verify the installed prerequisites with:

```sh
chmod +x Tools/verify_unreal_android_environment.sh
Tools/verify_unreal_android_environment.sh /path/to/UnrealEngine /path/to/Android/Sdk
```

The checker does not install Unreal Engine or Android tooling. After it passes, configure the SDK paths in Unreal, open `SudanLife.uproject`, compile, package Android ARM64, and test the APK on-device. This environment currently lacks Unreal Engine and Android SDK/NDK, so the checker cannot pass here and no new APK is claimed.