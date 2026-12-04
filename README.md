# MERCENARY — Android FPS (Unity 6 URP)

MERCENARY is an original, offline, first-person military shooter for Android.

## Engine and graphics
- **Unity 6 + Universal Render Pipeline (URP)**; Doom is no longer the target engine.
- HDR-capable URP pipeline, soft directional lighting, real-time shadows and cinematic post-processing.
- Cold-weather test environment with snow particles, distance fog, concrete cover and metallic props.
- Device-scaled graphics presets: Low / Balanced / High.
- Landscape Android build target, ARM64, minimum Android 8.0.

## Playable prototype foundation
- First-person CharacterController movement with gravity and jump.
- Mobile left virtual joystick, right-side touch camera, sprint, jump and fire buttons.
- Hitscan rifle prototype, firing cadence, recoil/sway animation and damageable training targets.
- Automated winter range scene generation for reproducible builds.

## Repository layout
- `Assets/Scripts/Player` — player movement and mobile touch controls.
- `Assets/Scripts/Combat` — weapon firing, recoil motion and target health.
- `Assets/Scripts/Settings` — adaptive mobile quality settings.
- `Assets/Editor` — URP setup, winter test scene generator and Android build entry point.
- `Packages/manifest.json` — URP 17, Input System, Timeline and UI packages.

## Android APK build
The manual GitHub Actions workflow is **Actions → MERCENARY Unity Android Build → Run workflow**.
It uses Unity Builder and uploads `MERCENARY-Unity-Android`.

Before running it, configure a valid Unity Personal/Pro license in repository
Settings → Secrets and variables → Actions as `UNITY_LICENSE`. The license is not stored
in this repository. The first APK build has not yet been verified.

## Planned next milestones
- Replace the blockout rifle with original detailed weapon models and animation clips.
- Add enemy AI, combat encounters, objectives, sound design and mission progression.
- Build original winter/industrial maps with optimized PBR materials and effects.
- Add an in-game graphics menu and persistent touch-control editor.

All game assets will be original or appropriately licensed; no Call of Duty game assets are included.


## Weapon prototype update

The current first-person weapon prototype now uses an original modular modern assault-rifle silhouette assembled from separate receiver, handguard, barrel, muzzle brake, adjustable stock, magazine, grip, optic, sights and accessory rails. It is a procedural placeholder model, not a final production weapon asset.

Weapon handling includes:
- Hold-to-aim touch control with smooth camera FOV zoom and weapon alignment.
- Recoil kick with positional and rotational recovery.
- Movement bob, idle sway and a lowered/tilted sprint pose.
- Reload pose feedback and ammo-state HUD.
- Automatic reload when the magazine runs dry and reserve ammunition remains.

The visual direction is modern cinematic military FPS handling, taking broad inspiration from contemporary Call of Duty-era presentation while keeping the weapon design original. Final mesh detail, hand animations, reload choreography, audio, VFX and optimization still require in-engine testing and iteration.
