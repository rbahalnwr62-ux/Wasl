# SUDAN LIFE: Character and NPC AI Architecture

**Document status:** Draft v0.1
**Depends on:** 02 TDD, 03 Architecture, 06 Streaming

## Player Character

The player uses `ACharacter` and `UCharacterMovementComponent`, extended in C++. Sprint, jump, crouch, limited climbing and swimming, context interaction, vehicle entry/exit, and inventory are planned.

The first camera is used for driving and selected interiors. Third-person and first-person transitions must avoid disorientation.

## NPC Identity

Each NPC profile includes name, age band, appearance, dialect, profession, workplace, home location, schedule template, and relationship tags. Name pools are curated and culturally reviewed.

## Simulation Tiers

| Tier | Representation |
|---|---|
| Full | Actor, full animation, collisions, StateTree |
| Reduced | Animated proxy with simplified AI |
| Crowd | Mass entity and instanced mesh |
| Statistical | No mesh, schedule state updated periodically |

Promotion and demotion use hysteresis and preserve NPC identity and state.

## Schedules

Schedules are data-authored time-of-day blocks covering home, commute, work, breaks, leisure, and sleep. Individual variation and prayer-time inputs require consultant review.

## Navigation and AI

NPC navigation uses Recast, pedestrian avoidance, road-following where useful, and Mass steering for crowd tiers. Behavior uses StateTree with schedule activities, navigation, interaction, talking, reacting, and fleeing states.

Perception is sight and hearing based; it is not omniscient.

## Conversation

Full-tier NPCs use the dialogue system. Crowd and reduced tiers may use short ambient lines. Relationships are stored and saved.

## Save Behavior

Named story NPCs save full state. Procedural NPCs regenerate from profiles and schedules.

## Status

Planned. No NPC system is implemented.
