# MERCENARY — Android FPS (Unity 6 URP)

MERCENARY is an original, offline, first-person military shooter for Android.

## Engine and rendering
- **Unity 6 (6000.0 LTS line) + Universal Render Pipeline (URP)**.
- Physically based materials, real-time lighting and shadows, post-processing-ready renderer.
- Snow, fog, particles, weapon animation and environment effects.
- Android landscape orientation with touch controls.
- Scalable quality presets for Snapdragon 680–685 / Helio G85–G99 and 4–6 GB RAM.

## Current project state
The project is migrating away from the experimental UZDoom build. Doom is no longer the game engine target.
The Unity project foundation and initial playable graybox are being added in stages. The first milestone is a
native Unity scene with first-person movement, mobile input hooks, a winter test environment and a scalable
URP configuration. Final APK publication happens only after the Unity Android build pipeline is configured.

## Build requirements
- Unity 6 editor with Android Build Support, Android SDK/NDK tools and OpenJDK.
- Universal Render Pipeline package (declared in `Packages/manifest.json`).
- The GitHub Actions Unity build requires a valid Unity Personal/Pro license activation configured
  as a repository secret; do not commit license files or credentials.

## Planned graphics presets
- **Low:** baked lighting, reduced shadows and particles, 30 FPS target.
- **Balanced:** selected real-time shadows, medium effects, 45/60 FPS target where supported.
- **High:** higher shadow resolution, richer particles and post effects, device permitting.

All game assets will be original or appropriately licensed; no Call of Duty game assets are included.
