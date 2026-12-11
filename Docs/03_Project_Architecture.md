# SUDAN LIFE: Project Architecture

**Document status:** Draft v0.1
**Depends on:** 01 GDD, 02 TDD

## Layer Model

Presentation depends on Experience; Experience depends on Simulation; Simulation depends on Gameplay; Gameplay depends on World; World depends on Core.

## Modules

| Module | Responsibility |
|---|---|
| SudanCore | Event bus, data registry, logging, settings |
| SudanSave | Save/load, migration |
| SudanWorld | Districts, streaming, weather, geography |
| SudanPlayer | Character, camera, interaction, inventory |
| SudanVehicle | Chaos Vehicles, fuel, damage, garage |
| SudanTraffic | Lane graph, traffic, signals, parking |
| SudanNPC | Identity, schedules, navigation, crowd tiers |
| SudanEconomy | Currency, wages, properties, businesses |
| SudanMission | Mission state and objectives |
| SudanDialogue | Dialogue runtime and subtitles |
| SudanUI | Menus, HUD, map, inventory |
| SudanAudio | Dialogue, ambience, music |
| SudanData | Data assets and validation |
| SudanDebug | Development-only debug tools |

## Dependency Rules

- Lower layers never depend on upper layers.
- Core modules may depend only on engine APIs or SudanCore.
- Cross-module calls use interfaces or subsystems.
- No circular dependencies are allowed.
- UI is read-only at the state ownership boundary.

## Interfaces

- ISudanInteractable
- ISudanSaveable
- ISudanDamageable
- ISudanDistrictAware
- ISudanScheduled

## Status

All modules are planned. No module is implemented.
