# SUDAN LIFE: Vehicle and Traffic Architecture

**Document status:** Draft v0.1
**Depends on:** 02 TDD, 03 Architecture, 06 Streaming, 07 NPC AI

## Vehicle Physics

Chaos Vehicles is the foundation. Vehicle archetypes are data assets specifying mass, center of mass, engine curve, transmission, suspension, tires, steering, braking, audio, damage, fuel, purchase price, and maintenance cost.

### Archetypes

Compact sedan, mid-size sedan, SUV, pickup truck, microbus, and motorcycle.

Sports cars, large trucks, buses, tractors, and carts are deferred.

All brands are fictional or properly licensed.

## Ownership

Player-owned vehicles persist across saves with location, fuel, damage, and maintenance state. Garages store and service vehicles.

## Road Network

Roads use splines and a lane graph. The lane graph defines intersections, turn rules, and signal phases. Driving side is right-hand traffic and must be confirmed against an official source before implementation.

## Traffic

Traffic uses full Chaos Vehicle actors near the player and lightweight Mass entities at distance. Promotion/demotion occurs with fade-in effects and distance thresholds.

Traffic types include private cars, taxis, minibuses, trucks, and motorcycles.

## Player Interaction

Enter and exit is context-based. NPC vehicle hijacking is excluded. Taxi hire is a core transport feature.

## Status

Planned. No vehicle or traffic system is implemented.
