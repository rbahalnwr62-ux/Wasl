# SUDAN LIFE: Technical Design Document (TDD)

**Document status:** Draft v0.1, pending approval
**Depends on:** 01 GDD

## Engine

Use Unreal Engine 5.x. The complete game's v1 target remains Windows PC; the approved first playable vertical slice targets Android. The project scaffold currently references UE 5.6, which must be confirmed against the installed stable engine and its Android SDK/NDK requirements before packaging.

## Languages

- C++: core systems, simulation, save, NPC, mission, economy.
- Blueprints: content-facing flows and designer-tunable behavior.
- Python: geographic pipelines and asset validation.
- Slate/UMG: interface.

## Core Architecture

- Data-driven vehicles, NPCs, missions, buildings, districts, and economy.
- Modular runtime modules with public APIs.
- Typed event bus for cross-system gameplay events.
- Save data uses versioned `USaveGame` subclasses and migration functions.
- Arabic localization and RTL support require an early UI spike.

## Unreal Engine Features

World Partition, Data Layers, HLOD, Nanite, Lumen, Landscape, PCG, Chaos Vehicles, Mass, StateTree, Smart Objects, Enhanced Input, Common UI, MetaSounds, Niagara, Water, Geometry Script, Automation Test Framework, Gauntlet, and Unreal Insights.

Plugin availability must be verified for the selected UE release.

## Performance Targets

Targets are planning values, not measured claims:

| Metric | Minimum | Recommended |
|---|---|---|
| Average frame time | <= 33 ms | <= 16.7 ms |
| 1% worst frame time | <= 40 ms | <= 22 ms |

Android slice performance is not yet measured. Select reference devices and define mobile frame-time, memory, and thermal targets before claiming optimization or release readiness. The Android renderer disables Lumen and virtual shadow maps for the mobile blockout.

The current vertical-slice vehicle is a simple kinematic blockout pawn used to establish the drive/interact loop. It is not the production Chaos Vehicles implementation; the Chaos plugin and wheel/physics asset setup still require an Unreal build and handling validation.

## Simulation Tiers

Full, Reduced, Crowd (Mass), and Statistical representations are used according to distance from the player.

## Test Hooks

Every system provides debug APIs and editor/CI validation. Save/load and streaming require automated test entry points.

## Open Technical Decisions

- Exact UE 5.x version.
- Arabic UI implementation after RTL spike.
- Mass Traffic versus fallback traffic.
- Lumen status on minimum hardware.
