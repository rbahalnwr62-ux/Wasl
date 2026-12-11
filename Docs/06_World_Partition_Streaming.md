# SUDAN LIFE: World Partition and Streaming Architecture

**Document status:** Draft v0.1
**Depends on:** 02 TDD, 05 Geographic Strategy

## Goals

- Seamless open world within each connected region.
- Support for all 18 states without loading all states at full detail.
- Independent development and testing of regions.
- Predictable memory use on minimum hardware.

## World Representation

The persistent world uses World Partition and state-specific region tiles. Detail levels are L0, L1, and L2.

Planning grid cells vary between dense urban, suburban/town, and rural/desert regions. Loading ranges are data-layer-specific and remain to be measured.

## Data Layers

Terrain, roads, static buildings, interactive buildings, interiors, vegetation, NPC spawn anchors, traffic, story, weather, and debug content are split into data layers.

## HLOD

Static meshes use Nanite where appropriate. Distant building clusters use HLOD. HLOD rebuild is required whenever district building content changes.

## Seamless Transitions

Streaming occurs continuously inside regions. Where a state boundary is impractical to stream directly, a pre-warmed road corridor or short designed fade/load transition is used.

Interiors stream separately and are entered through a short fade. Entry is prohibited while a vehicle is moving at high speed.

## Tests

Required tests include fixed-route driving, repeated building entry/exit, region load cycles, state-boundary crossings, and stream-in timing.

## Status

Planned. No streaming configuration is implemented.
