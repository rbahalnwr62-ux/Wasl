# SUDAN LIFE

An original open-world action-adventure design and technical specification set in a fictional, present-day-inspired Sudan.

The repository contains draft design documents, an Unreal Engine source scaffold, and a small playable Android prototype. The open-world Unreal game is not yet implemented.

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

**Design documents:** Draft v0.1, pending review.

The Android prototype implements one short delivery loop with touch movement and a stylized, fictionalized Khartoum-inspired map. It is not a realistic 3D open-world build, and the map is not based on verified geographic data.

## Unreal Engine Project

The source scaffold is located in `SudanLife.uproject` and `Source/`. It defines the Milestone 2 module boundaries, build targets, and base configuration.

An Unreal Editor installation is required to generate project files and compile the project. The exact installed UE 5.x version must be recorded in `Config/DefaultEngine.ini` and `Docs/PluginStatus.md` before production starts.

## Android Playable Prototype

Version **0.1.0** is an early playable prototype, not the game's v1.0.0 release. Use the left virtual stick to move, pick up a parcel at the Omdurman market, cross the river bridge, and deliver it to the Khartoum café. Tap the Arabic **تفاعل** button near a mission marker to interact.

Build it with:

```sh
./Tools/build_apk.sh
```

The output is `build/SudanLife.apk`. The build script requires a Java JDK and Android SDK Platform 23/build tools. The APK is debug-signed; distribution signing is not configured.