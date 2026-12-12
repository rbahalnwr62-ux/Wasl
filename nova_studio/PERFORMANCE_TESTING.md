# NOVA Studio — Performance and device compatibility

This checklist defines the Step 8 validation baseline. It is a test plan, not a claim that physical-device profiling has already been performed.

## Automated smoke coverage

Run from the `nova_studio` directory:

```sh
flutter test test/device_compatibility_test.dart
flutter test test/performance_smoke_test.dart
flutter test
```

- Layout coverage uses 320, 360, 400, and 600 logical-pixel widths.
- An enlarged text-scale case checks that the Creative Studio screen remains renderable.
- Image-processing smoke coverage exercises a representative 320×240 still-image pipeline and verifies that source pixels are not mutated.
- Timing assertions are deliberately generous. They detect pathological regressions; they are not device performance scores.

## Physical-device matrix

Before release, profile on at least:
- Entry-level Android device: 3–4 GB RAM, lower/mid-range CPU.
- Mid-range Android device: 6–8 GB RAM.
- Higher-resolution Android device: approximately 440+ logical-independent display density or equivalent high-resolution panel.
- Small viewport and large text accessibility settings.

Record device model, Android version, display size, Flutter version, test scenario, average frame build/raster time, peak memory, and whether any jank or app termination occurred.

## Scenarios to measure

1. Cold launch and return from background.
2. Import and display a large still image.
3. Apply a look and color grade, then undo/redo.
4. Open Creative Studio and generate a collage using the maximum supported image count.
5. Open a video project, scrub the trim viewer, and export a trimmed clip.
6. Navigate between home, projects, editor, and settings repeatedly.

## Release gates

- No uncaught exceptions or render overflow on supported viewport sizes.
- No source-image mutation during non-destructive editing.
- No unexplained memory growth after repeated imports/exports.
- No persistent frame jank during ordinary navigation and timeline scrubbing.
- Verify actual timings on physical devices; widget tests and stopwatch smoke tests alone cannot certify performance.

## Current limitations

This repository currently has no dedicated integration-test device farm or recorded physical-device benchmark results. Do not describe Step 8 as fully certified until the matrix above has been run and its results recorded.
