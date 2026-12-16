# Your Screen Chibi (v0.5 — Pre-release)

Interactive, music-reactive floating 2D chibi companion (**Melo**) for Android built with **Flutter + native Kotlin overlay services**.

> **Status: `v0.5` (Work-in-Progress / Pre-release)**
> Core animations, overlay physics, context detection, and customization screens are working on physical Android devices, while fine-tuning, edge-case bug fixes, and further polish are still underway before `v1.0`.

---

## Implemented Features (v0.5)

- **8-Sided Seamless 2D Rig (`SpineMeshChibiRig` + `ArticulatedChibiRig`)**
  - Smooth 60/120 FPS animation across all 8 angles (`0° / 45° / 90° / 135° / 180° / 225° / 270° / 315°`) with human-anatomical turn limits and hand-drawn expression speech balloons for back-facing angles.
  - Randomized, context-aware eye + mouth expression mixing that stays locked across turns and while airborne.
- **Native Android Floating Overlay & Physics (`ChibiOverlayService.kt`)**
  - VSync-synced `Choreographer` motion loop (60/90/120 Hz) with zero-hop main-thread IPC.
  - **6-Zone Grab & Hold:** Grab Melo by her head, torso, hands, or legs (with 1:1 standing-to-held scale and limb-pinned dangling + motion-blur smears).
  - **Realistic Gravity, Slams & 4-Edge Phone-Turn Physics:**
    - Physical tilt/turn gravity detection (`TYPE_GRAVITY` with accelerometer fallback) works even when OS Auto-Rotate is OFF—Melo tumbles onto the new edge and performs all normal idles, walks, runs, hops, waves, and wooden-box sitting there.
    - 4-way directional shake matching (left/right wall splat -> glass slide -> floor crumple, roof bonk, or floor slam) and soft-keyboard launch-to-roof sequence.
  - **Grounded Autonomous Roaming:** Look-around idle, walk, run, hop, wave, and fetching/returning a wooden sitting box from the screen edge.
- **Context-Aware Companion Modes (`ChibiHomeScreenWatcherService.kt`)**
  - **Watching Video:** Fetches a grounded wooden platform from the screen edge, sits and watches with popcorn, and becomes touch-passthrough.
  - **Playing Game:** Presses a side-wall elevator button, rides the side-rail elevator plate up to mid-screen height, cheers you on, and becomes touch-passthrough.
  - **App Uninstall / Home-Screen Removal Cutscene:** Catches removed app icons mid-air, sweeps dust off, and dunks them into a trash can (ignoring All Apps drawer and Recents/"last used" screen).
- **3-Screen Control Hub (`Home` · `Settings` · `Music`)**
  - Overlay toggle, character scale & activity level controls, context mode selector, live Animation Studio preview, and custom background music playlist/volume controls.

---

## Known v0.5 Limitations / Work In Progress

- Physical phone-turn sensitivity, edge transitions, and multi-OEM launcher/Recents edge cases are still being tuned across devices.
- Desktop / Windows PC companion mode (`Phase 2`), additional character packs (`v2.0+`), and voice lines are planned for later versions.
- Release APK is currently signed with a development keystore pending final release packaging.

---

## Project Structure

- `lib/` — Flutter UI screens (`Home`, `Settings`, `Music`, `AnimationStudio`), overlay entrypoint (`overlay_entry.dart`), 8-direction Spine-2D mesh rig (`spine_mesh_rig.dart`), articulated limb-hold rig (`articulated_chibi_rig.dart`), cutscenes, and settings persistence.
- `android/app/src/main/kotlin/com/yourscreenchibi/your_screen_chibi/` — Native Android floating overlay service (`ChibiOverlayService.kt`), Accessibility home/context/keyboard watcher (`ChibiHomeScreenWatcherService.kt`), and Flutter bridge (`MainActivity.kt`).
- `assets/chibis/v1/` — Melo v1.0 8-direction rig sprites, expressions, props, and app launcher logo.
- `test/widget_test.dart` — Automated widget & kinematics test suite (18 tests).
- `SPEC.md` & `DIARY.md` — Project specification and development log.

---

## Running & Building

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
