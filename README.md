# SUDAN LIFE

An original open-world action-adventure design and technical specification set in a fictional, present-day-inspired Sudan.

This repository currently contains the Milestone 1 design documents. The Unreal Engine project and gameplay systems have not been implemented yet.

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

**Milestone 1 - Design Documents:** in progress.

The specifications are drafts pending review and approval. No gameplay systems or production assets are implemented.

## Unreal Engine Project

The source scaffold is located in `SudanLife.uproject` and `Source/`. It defines the Milestone 2 module boundaries, build targets, and base configuration.

An Unreal Editor installation is required to generate project files and compile the project. The exact installed UE 5.x version must be recorded in `Config/DefaultEngine.ini` and `Docs/PluginStatus.md` before production starts.

## Android APK

The repository includes a standalone Android launcher for the first deliverable. Build it with:

```sh
./Tools/build_apk.sh
```

The output is `build/SudanLife.apk`.