# Sudan Life 3D — Character and Modern Khartoum District Blockout

This document translates the uploaded character turnaround sheet and the approved modern-Khartoum direction into an implementation brief for the Unreal project.

## Character reference

Use the uploaded turnaround sheet in the project discussion as the visual source of truth. It shows one young adult Sudanese male character from the front, back, and both side profiles, plus close facial views.

### Appearance to preserve
- Short, dense, tightly curled black hair.
- Neatly shaped moustache and short goatee.
- Black zip-up athletic hoodie with white sleeve stripes and a small chest mark.
- Plain white crew-neck T-shirt.
- Black cargo trousers with side pockets.
- White athletic sneakers with dark accents.
- Silver-tone chain necklace and wristwatch.
- Natural, realistic human proportions and medium-brown skin tone.

The turnaround image is a 2D reference sheet, not a rigged 3D asset. Do not use the whole sheet as a flat character texture. Reconstruct a clean 3D character with front, back, left, and right consistency. Use original or properly licensed garment details and logos.

## Character production requirements

### Geometry and rig
- Full-body, game-ready humanoid mesh with clean deformation topology.
- Separate or well-defined head, hair, hoodie, shirt, trousers, shoes, and accessories.
- Skeletal rig compatible with Unreal's humanoid animation workflow; document the bone hierarchy and retargeting setup.
- Correctly weighted shoulders, elbows, wrists, hips, knees, and ankles.
- Facial mesh with enough detail for close third-person camera distance; facial animation can be a later milestone.
- Correct pivot, scale, and forward axis; target human height approximately 1.75–1.85 m, adjusted to the final design.

### Materials
- PBR materials for skin, hair, fabric, rubber, metal, and shoe materials.
- Fine fabric normal detail, restrained roughness variation, realistic skin response, and clean sneaker materials.
- Avoid baked lighting in the character textures.
- Preserve the black-and-white outfit palette from the reference.

### LOD and Android budgets
- LOD0 for close hero-camera views, then progressively simplified LODs.
- Reduce hair strand complexity for mobile; use a practical card/mesh hair solution.
- Limit transparent layers and expensive material features.
- Provide a lower-cost material and mesh variant for entry-level devices.
- Validate skeletal animation, GPU skinning, memory use, and frame pacing on physical Android devices.

### Required animation set
- Idle, walk, jog, run, start/stop, turn, jump/land.
- Enter/exit vehicle, seated driving, steering, and braking.
- Basic interaction and phone/UI gesture.
- Animation retargeting and foot placement must be checked in the actual level.

## First playable neighborhood: modern Khartoum-inspired district

The first district should be compact and detailed rather than a huge unfinished map. It is an original fictionalized district inspired by modern Khartoum, not a claim of exact geographic reconstruction.

### Blockout layout
1. **Nile waterfront promenade** — river edge, pedestrian path, planted areas, seating, streetlights, and open sightlines.
2. **Main boulevard** — two-way road, lane markings, sidewalks, crossings, traffic lights, bus stops, and street signage.
3. **Modern mixed-use block** — mid-rise offices, apartment buildings, ground-floor shops, shaded entrances, and parking.
4. **Residential side streets** — apartment compounds, walls, gates, small shops, trees, and service lanes.
5. **Market corner** — compact storefronts, awnings, Arabic signage, kiosks, and pedestrian activity.
6. **Landmark junction** — a bridge approach or large urban intersection that helps players navigate.

### Visual direction
- Warm, dusty daylight with realistic sun direction and soft atmospheric depth.
- Separate dusk and night lighting setups with practical shop and street lights.
- Realistic road asphalt, concrete, painted markings, glass, metal, plaster, and vegetation materials.
- Varied building silhouettes and facade layouts; avoid obvious repeated modular patterns.
- Use authored skyline silhouettes and a readable river horizon.
- Keep signs fictional or properly licensed; Arabic typography must remain legible.

### Gameplay systems for this district
- Third-person walking and running.
- One drivable vehicle with enter/exit interaction.
- Basic traffic lanes and pedestrian navigation.
- Collision on curbs, walls, buildings, street furniture, and major props.
- One short exploration mission and one delivery mission.
- Save player position and settings after the first playable milestone.

## Production sequence
- **A — Character asset:** create and validate the rigged 3D character from the turnaround reference.
- **B — Greybox district:** roads, blocks, riverfront, collision, navigation, and player start.
- **C — Art pass:** replace greybox pieces with optimized modular buildings, materials, props, vegetation, and lighting.
- **D — Gameplay pass:** vehicle, pedestrians, traffic, interactions, missions, and save system.
- **E — Mobile pass:** touch controls, LODs, scalable settings, memory/performance profiling, and device testing.

## Current implementation status

The repository currently contains an Unreal C++ starter scaffold and documentation. It does not yet contain the final character mesh, animations, district map, environment art, or an Android build. The uploaded image is a visual reference only. A 3D generation service was checked for this task but mesh generation is unavailable in the currently connected workspace, so no GLB was generated or imported. The next asset-production step requires a real 3D modeling/rigging workflow and then import into Unreal.
