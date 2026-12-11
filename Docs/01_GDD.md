# SUDAN LIFE: Game Design Document (GDD)

**Document status:** Draft v0.1, pending approval
**Owner:** Technical Director / Game Direction
**Related documents:** 02 TDD, 03 Architecture, 05 Geographic Strategy, 12 Roadmap, 13 QA Plan

## 1. Vision

SUDAN LIFE is an original open-world action-adventure set in a fictional, present-day-inspired Sudan. The player explores a geographically grounded map, drives roads, takes jobs and missions, builds a business, and lives among believable NPCs.

GTA-style open-world design is a gameplay reference only. No GTA characters, maps, missions, code, models, sounds, branding, or copyrighted assets are used.

**Design pillars:** Sudan as the protagonist; freedom with purpose; respectful storytelling; a living city; honest scope.

## 2. Setting

The game is set in a fictional, unspecified recent period. Geography is real; the political timeline is fictional.

- The armed conflict that began in April 2023 is not depicted or used as gameplay backdrop.
- Khartoum streets, landmarks, and districts are real and mapped from verified data.
- Damage states, checkpoints, and military activity are not used in v1.
- Fictional government bodies, companies, and institutions are used where required.

## 3. Core Loop

1. Explore on foot or by vehicle.
2. Earn through transport jobs, deliveries, farming contracts, or repair work.
3. Invest in a vehicle, property, or business.
4. Advance through story missions that unlock districts and contacts.

Target session length: 20 to 60 minutes, with no forced sequence.

## 4. Systems Summary

| System | v1 Scope | Status |
|---|---|---|
| Third-person player | Movement, interaction, inventory | Planned |
| First-person camera | Driving and selected interiors | Planned |
| Vehicles | 6 archetypes | Planned |
| Traffic | Cars, taxis, minibuses, trucks, pedestrians | Planned |
| NPC population | Scheduled NPCs with 3 simulation tiers | Planned |
| Interactive buildings | Shops, cafés, garages, homes, clinics, offices | Planned |
| Economy | Currency, jobs, property, vehicles, one business type | Planned |
| Missions | 1 main chapter, 5 side mission types | Planned |
| Save and load | Versioned save system | Planned |
| Weather and time | Day/night, sandstorm, rain | Planned |

## 4.1 First Playable Vertical Slice

The approved first playable slice targets Android and covers one compact, fictionalized Khartoum-inspired district. It includes one player character, one drivable vehicle, a small NPC population, Arabic/English HUD, and one delivery mission across a river bridge. This is a prototype scope, not the complete game's v1.0.0 scope or a change to the full game's Windows PC target.

All characters are fictional. The district is a blockout until geographic sources, licenses, and cultural review are complete. Visual fidelity depends on original or properly licensed assets; engine primitives are temporary placeholders.

## 5. Map Scope

- L0 geographic skeleton: terrain, rivers, roads, boundaries, city footprints.
- L1 landmark level: towns, landmarks, road dressing, basic NPC population.
- L2 full district: interiors, dense NPC simulation, economy, missions.

Khartoum is the first L2 production region. All other states begin at L0, with expansion planned later.

## 6. Cultural and Content Policy

Sudanese cultural and linguistic consultants must review names, dialogue, clothing, food, music, religious references, and customs. Real suffering, casualties, named events, and real political figures are not gameplay content. Regional diversity must be based on research and consultation.

## 7. Accessibility and Localization

- Arabic is the primary language; English is secondary.
- RTL layout and Arabic text shaping are required.
- Arabic and English subtitles are required.
- Remappable controls and controller support are planned.

## 8. Open Decisions

| ID | Decision | Status |
|---|---|---|
| D-01 | Fictional recent setting | Awaiting approval |
| D-02 | Fictional Nile Pound currency | Awaiting approval |
| D-03 | Yousif as male default with a female option | Awaiting approval |
| D-04 | Windows PC v1 target | Confirmed |
| D-05 | Unreal Engine 5 | Confirmed |
| D-06 | Cultural consultants | Blocked |
| D-07 | Team size and budget | Blocked |
| D-08 | Darfur expansion timing | Awaiting approval |
