# Phone-only production workflow — Sudan Life 3D

The developer currently has an Android phone only. Use a phone-first asset workflow for preparation, while keeping Unreal Engine as the target runtime. Do not claim that Unreal Editor runs natively on Android or that a finished game can be packaged from this phone alone.

## Recommended phone tools

### Prisma3D (Android)
Use for early mesh blockouts, simple props, scene layout, basic rigging/animation experiments, and exporting supported interchange formats. The app listing advertises OBJ, FBX, and glTF support. Confirm export options in the installed version before relying on a format.
- Official Google Play listing: https://play.google.com/store/apps/details?id=com.prisma3D.prisma3D

### Nomad Sculpt (Android)
Optional sculpting tool for shaping a head/body prototype and adding surface detail. Its documentation lists GLTF/GLB, OBJ, USD, PLY, STL, and FBX export; FBX and GLB export settings should be checked for the target pipeline.
- Official Google Play listing: https://play.google.com/store/apps/details?id=com.stephaneginier.nomad
- Export documentation: https://nomadsculpt.com/manual/files

## First practical tasks on the phone

1. Keep the supplied turnaround image as a visual reference; do not map the whole image onto a flat plane and call it a 3D character.
2. In Prisma3D, create a simple greybox of the first modern-Khartoum street block: road, sidewalks, building volumes, shopfronts, lamp posts, and a riverfront edge.
3. Export a small test scene and verify that the exported file reopens correctly before making a large scene.
4. Create a rough character mannequin first. Match overall silhouette, outfit blocks, and proportions before attempting facial likeness and fine clothing details.
5. If using Nomad Sculpt, sculpt the head and body as separate pieces, then export a test GLB/FBX and inspect the result in another viewer.
6. Keep each asset modular and lightweight. Use simple geometry for distant buildings and reserve detail for close-up hero assets.

## Character asset checklist

- [ ] Front, back, left, and right silhouette matches the supplied reference.
- [ ] Curly short hair, moustache, and goatee are represented consistently.
- [ ] Black zip hoodie with white sleeve stripes, white T-shirt, black cargo trousers, and white sneakers.
- [ ] Accessories are separate objects where practical.
- [ ] Neutral A-pose or T-pose, centered origin, consistent scale.
- [ ] Clean mesh with no obvious holes or intersecting garment surfaces.
- [ ] Rig and skin weights tested with a simple walk cycle before detailed animation.
- [ ] LOD or simplified version planned for lower-end Android devices.
- [ ] Use original or properly licensed brand marks and assets.

## First modern-Khartoum blockout checklist

- [ ] One two-way boulevard with sidewalks and crossings.
- [ ] A short Nile promenade and river edge.
- [ ] Three to five distinct modern building silhouettes.
- [ ] Ground-floor shops and Arabic sign placeholders.
- [ ] Streetlights, palms, bus stop, benches, and parking bays.
- [ ] Collision surfaces and a clear player start point.
- [ ] Daylight and night lighting concepts.
- [ ] Modular assets rather than one huge mesh.

## Unreal integration remains a later step

Unreal Engine packaging for Android requires Unreal Editor on a supported desktop operating system and the Android SDK/NDK toolchain. A cloud/remote desktop is an optional route, but it needs a compatible service, stable internet, and appropriate access; it should not be assumed available or free. Once assets are ready, import them into the existing `unreal/` scaffold, set up materials, skeleton/retargeting, collision, mobile scalability, and profile on physical Android devices.

## Status honesty

This document is a phone-first workflow and production checklist. It does not mean a rigged character, completed neighborhood, Unreal map, or APK has already been created. The existing Unreal folder is still an initial C++ scaffold.
