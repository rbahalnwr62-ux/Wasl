# SUDAN LIFE: Technical Design Document (TDD)

**Document status:** Draft v0.1, pending approval
**Depends on:** 01 GDD

## Engine

Use Unreal Engine 5.x on Windows PC. The exact stable release and feature support are selected and recorded at Milestone 2.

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

## Simulation Tiers

Full, Reduced, Crowd (Mass), and Statistical representations are used according to distance from the player.

## Test Hooks

Every system provides debug APIs and editor/CI validation. Save/load and streaming require automated test entry points.

## Open Technical Decisions

- Exact UE 5.x version.
- Arabic UI implementation after RTL spike.
- Mass Traffic versus fallback traffic.
- Lumen status on minimum hardware.
