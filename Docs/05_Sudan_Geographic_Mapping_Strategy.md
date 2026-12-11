# SUDAN LIFE: Sudan Geographic Mapping Strategy

**Document status:** Draft v0.1
**Depends on:** 01 GDD, 02 TDD

## 1. Principles

1. Nothing is assumed accurate until verified.
2. Licenses come before import.
3. Real and fictional elements remain separable.
4. Attribution is retained in the credits and data register.
5. Map coverage does not imply playable detail.

## 2. Data Sources

Planned sources include OpenStreetMap, Natural Earth, NASA SRTM, Copernicus DEM, OCHA administrative boundaries, open satellite programs, published academic sources, and commissioned field photography.

Commercial map APIs, scraped geometry or imagery, and unlicensed web assets are not permitted.

All source licenses and provenance remain unverified until formal review.

## 3. Provenance

| Provenance | Meaning |
|---|---|
| Verified | Location or attribute checked against authoritative sources |
| Derived | Generated from verified data by a documented process |
| Fictional | Added for gameplay and not represented as real |

Every geographic record must carry a provenance field. Builds fail for missing provenance.

## 4. Coordinates

- Source coordinates: WGS 84.
- Working projections: UTM zones selected per state.
- In-engine: one local origin per state.
- Scale: 1 Unreal unit equals 1 cm.
- Heights are stored in meters with no vertical exaggeration by default.

## 5. Processing Pipeline

1. Acquire from official sources.
2. Verify license, boundary, and source.
3. Reproject, clip, simplify, and generate heightmaps in Python.
4. Build landscapes and roads in Unreal Engine.
5. Validate provenance and source registers.
6. Add required attribution to credits.

## 6. Landmark Verification

A landmark requires at least two independent confirmations or a site visit, a verified Arabic and English name, an accurate historical or architectural description, and a documented current-state review.

## 7. State Detail

L0 requires boundaries, elevation, rivers, main roads, and town locations. L1 adds layouts, landmarks, and population data. L2 adds building footprints and interiors.

## 8. Open Items

- Legal review of all data licenses.
- Exact elevation and OCHA license verification.
- Place-name transliteration convention.
- UTM zone confirmation.
