# MERCENARY — Android FPS

Offline first-person shooter prototype for Android, built with **Godot 4.4.1**.

## Visual target
- Mobile renderer (GL Compatibility) for broad Android GPU support.
- Filmic tonemapping, stylized procedural sky, distance fog and restrained glow.
- PBR metal / polymer materials, cold directional lighting and real-time shadows.
- GPU snow particles with device-scaled particle count.
- Procedural original modern rifle with optic, rail system, magazine, muzzle device and handling motion.
- Quality scaling keeps effects restrained on lower-core devices.

## Playable prototype
- Landscape, immersive full-screen Android build.
- First-person movement, jump, sprint and touch look.
- Left-side touch movement zone and right-side look zone.
- Fire, aim, reload and sprint buttons.
- Hitscan rifle, recoil, ammo and target range.
- Entire scene and materials are generated locally; no network access or external game assets are required.

## Build APK
GitHub Actions runs automatically on pushes to the default branch:
**Actions → MERCENARY Android APK (Godot)**.
The job exports build/Android/MERCENARY.apk and uploads the artifact
**MERCENARY-Android-APK**. No Unity account or Unity license is required.

The Unity prototype sources are retained in Assets/ for reference; the Android APK
workflow uses the Godot project at repository root.

## Performance approach
The initial renderer uses Godot's mobile-compatible GL Compatibility path, one shadowed
directional light, static range geometry, bounded snow particles, no screen-space
reflections, no screen-space indirect lighting and no volumetric fog. This favors
consistent frame pacing on mid-range Android devices. Visual quality can be raised
through later device-tier presets after real-device profiling.

All weapon and environment geometry is original procedural placeholder content.
