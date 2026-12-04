# MERCENARY — Android FPS (UZDoom)

MERCENARY is moving from the prototype Godot implementation to a native Android Doom-family engine build.

## Engine
- UZDoom / GZDoom-lineage native engine for Android.
- OpenTouch SDL2 Android host and native touch-control framework.
- Bundled Freedoom IWADs provide legally redistributable starter game content.
- Landscape gameplay and configurable on-screen controls.
- Android APK built with Gradle and JDK 17.

## Build
GitHub Actions checks out the Android engine source from
[ZandronumGT/GZDoom-Android-2026-prebuild](https://github.com/ZandronumGT/GZDoom-Android-2026-prebuild),
brands the launcher as MERCENARY, and builds the debug APK.

Open **Actions → MERCENARY Android APK (UZDoom)** and download the
**MERCENARY-UZDoom-Android** artifact after a successful run.

## Project direction
The initial engine build uses the open Freedoom campaigns to verify rendering, audio,
touch input and Android packaging. The next game-development phase will add an original
MERCENARY campaign/WAD, custom weapons, enemies, maps, HUD and visual effects.

## Licensing
The UZDoom/GZDoom engine and Android port contain GPL-licensed components.
Freedoom game data is open content. See the upstream repository and its bundled
license/attribution files before redistributing modified binaries or source.
