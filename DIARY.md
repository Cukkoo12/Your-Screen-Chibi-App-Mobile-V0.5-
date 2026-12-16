# Your Screen Chibi — Project Development Diary

> **App Name:** Your Screen Chibi (`your_screen_chibi`)
> **Project Concept:** Interactive, music-reactive floating mobile & desktop companion built with **Flutter**.
> - **Phase 1 (Android Phone):** Floating overlay over wallpaper & apps, hold/drag/toss physics, music-driven moods, shake & battery/charging reactions, falling uninstalled-app catch & trash can animation, and "jump → fail → drag platform from off-screen → climb".
> - **Phase 2 (Windows PC):** Same shared Flutter character engine + 5-second mouse freeze, climbing real open app windows, clicking apps, and playfully dragging the mouse cursor.

---

## Day 1 — 2026-12-04

- **Goal:** Pick a unique, useful project idea for school + CV, set up the development environment, and generate the starter Flutter project.
- **What we did:**
  - Finalized the **Your Screen Chibi** concept and locked in Phase 1 (Android) & Phase 2 (Windows PC) features.
  - Set up the workspace in `C:\Users\Muhammed Emin\Documents\Project 1` and started `DIARY.md`.
  - Verified existing tools (**VS Code**, **VS Code Flutter extension**, **Android Studio**, **Android SDK**, and emulator **`Medium_Phone_API_37.0`**).
  - Installed **MinGit 2.56.1** (portable Git via `winget`) and **Flutter 3.50.1 (stable)** in `C:\src\flutter` (added to User `PATH`).
  - Installed Android SDK **cmdline-tools (latest)** into Android SDK.
  - Configured a space-free NTFS junction `C:\Android\Sdk` → `C:\Users\Muhammed Emin\AppData\Local\Android\Sdk` and verified **`[√] Flutter`** and **`[√] Android toolchain`** with `flutter doctor`.
  - Created the starter Flutter project **`your_screen_chibi`** (`com.yourscreenchibi`) inside `C:\Users\Muhammed Emin\Documents\Project 1`.
  - Built the **Android Floating Overlay & Native System Bridge** (`ChibiOverlayService.kt`, `MainActivity.kt`, `AndroidManifest.xml`):
    - Transparent `FlutterTextureView` running a dedicated Dart `overlayMain()` entrypoint right on top of the wallpaper and other apps.
    - Raw-coordinate **Hold, Drag, Dangle & Toss** with 60fps gravity, wall bounces, and autonomous bottom-edge strolling.
    - Live **Accelerometer Shake** listener (dizzy reaction), **Battery & Charging** monitor (sleepy pillow / charging spark), **System Music** detection (`AudioManager.isMusicActive`), and real **App Uninstall Catcher** (`ACTION_PACKAGE_REMOVED` + cached launcher app icons).
  - Built the **Shared Flutter Chibi Engine & Control Hub** (`lib/`):
    - Modular **Versioned Character Pack Registry** (`lib/models/chibi_character.dart`) ready to swap chibi + app logo on every new version (`v1.0 Melo`, planned `v2.0`…).
    - Animated `ChibiAvatar` renderer (`lib/widgets/chibi_avatar.dart`) with breathing, walk bounce, dangle sway, squash-and-stretch, music notes, dizzy stars, sleepy pillow + `Zzz`, and charging sparks.
    - Full-screen transparent `CutsceneStage` (`lib/widgets/cutscene_stage.dart`) with both signature animations: **Deleted App Catch → Trash Can Dunk** and **Jump → Fail → Drag Platform from Off-Screen → Climb**.
    - Control Hub & Interactive Preview Playground (`lib/screens/home_screen.dart`).
  - Created our **Genshin-sticker-style v1 Chibi ("Melo")** transparent PNG stickers (`chibi_idle.png`, `chibi_music.png`, `chibi_sleepy.png`, `chibi_dizzy.png`) and set her as the **v1 Android App Logo** (`app_logo.png` + all `mipmap-*/ic_launcher.png` densities).
  - Verified cleanly: `flutter analyze` (**0 issues**), `flutter test` (**all passed**), built `app-debug.apk`, installed on **`Medium_Phone_API_37.0`**, and visually confirmed Melo floating & strolling transparently over the Android Home Screen wallpaper!
  - **Evening Architecture Upgrade (Rive High-FPS Rig + Controls-Only Hub + Active Grounded Roaming):**
    - Installed official **`rive: ^0.14.11`** (`rive_native`) runtime for native **60–120 FPS** 2D skeletal animations and created `lib/widgets/rive_chibi_view.dart` supporting both Rive Data Binding (ViewModels) and State Machine inputs.
    - Built a **60–120 FPS Grounded Articulated 2D Rig** (`lib/widgets/articulated_chibi_rig.dart`) with planted human sneakers, real alternating walking/running leg strides, opposite arm swings, natural blinking eyes, and bouncy secondary pigtail/ahoge motion as our live bridge until `assets/chibis/v1/melo.riv` is exported from Rive Editor.
    - Upgraded `ChibiOverlayService.kt` with grounded floor positioning and a lively autonomous roaming brain (`walk`, `run`, `hop`, `sit`, curious `idle` turns) plus live **Activity Energy** (`Chill` / `Lively` / `Super Active`) and **Chibi Size** (`Compact` / `Normal` / `Big`) controls.
    - Refactored `lib/screens/home_screen.dart` into a clean **Controls-Only Hub** (removed the trapped in-app preview box and added a one-tap **Go to Phone Home Screen** button).
    - Wrote a beginner-friendly step-by-step rigging guide at `RIVE_GUIDE.md`.
    - Verified `flutter analyze` (**0 issues**), `flutter test` (**passed**), built the Rive-ready APK cleanly, and verified grounded Melo actively walking & turning across the Android Home Screen!
  - **Final `v1.0 Melo` Genshin-Style Art & Illustrated 60–120 FPS Skeletal Rig:**
    - Iterated on Melo's character design against official Genshin Impact *Paimon's Paintings* (Navia) sticker references to nail sleek, non-chubby anime chibi anatomy, crisp dark charcoal ink lineart, sharp winged-lash amethyst-gold eyes, and zero nose dot—fused with original Melo's cat-ear headphones, music hairclips, sky-blue & cream hoodie, navy pleated skirt, white sneakers, and `:3` smile.
    - Sliced Melo into 12 aligned `512×512` transparent rigged PNG parts in `assets/chibis/v1/rig/` (`head_idle`, `head_blink`, `head_music`, `head_sleepy`, `head_dizzy`, `head_held`, `torso`, relaxed `arm_l` & `arm_r` for true normal idle, bonus `arm_l_thumbsup` for happy/charging reactions, `leg_l`, `leg_r`) and updated `app_logo.png` + all 5 Android `mipmap-*/ic_launcher.png` icons.
    - Upgraded `lib/widgets/articulated_chibi_rig.dart` to animate these real Genshin-shaded PNG parts around anatomical pivots (`_neckPivot`, `_leftShoulderPivot`, `_rightShoulderPivot`, `_leftHipPivot`, `_rightHipPivot`) at 60–120 FPS with `gaplessPlayback: true`.
    - Verified cleanly: `flutter analyze` (**0 issues**), `flutter test` (**passed**), rebuilt `app-debug.apk`, and captured live Android Home Screen walking screenshots showing Melo striding across the bottom bar and the updated `v1.0` app icon in the Android dock!
- **What I learned:**
  - Why Flutter lets us share our character brain, physics, and animations across Android and Windows.
  - How Android `WindowManager` overlays (`TYPE_APPLICATION_OVERLAY` + `FlutterTextureView(isOpaque = false)`) let Flutter draw transparently over other apps while keeping touches outside the chibi pass-through.
  - How Flutter communicates with native Android Kotlin via `MethodChannel` and runs a second UI via `@pragma('vm:entry-point') void overlayMain()`.
  - Why 2D skeletal rigging with **Rive** (bones + State Machines / ViewModel Data Binding) delivers silky 60–120 FPS grounded human movement compared to bouncing a static PNG sticker.
  - How `flutter doctor` checks each platform toolchain, and why Android SDK / Dart Pub Cache paths should avoid spaces on Windows (solved cleanly using Windows directory junctions `mklink /J`).
- **Blockers / Fixes:**
  - Standard Git installer required a UAC admin prompt → switched to official portable `Git.MinGit` via `winget`.
  - Flutter zip download reset once on Wi-Fi → resumed cleanly with `curl -C -` auto-retry.
  - `flutter doctor` flagged missing `cmdline-tools` and a space in the Windows username path (`Muhammed Emin`) → installed `cmdline-tools;latest` and linked `C:\Android\Sdk`.
  - Flutter 3.50 deprecated `package:flutter/material.dart` in favor of `package:material_ui/material_ui.dart` → updated all imports to get **0 analyzer issues**.
  - Gradle tried to download `gradle-9.5.0-all` while `gradle-9.6.0-bin` was already cached → updated `gradle-wrapper.properties` to reuse `gradle-9.6.0-bin`.
  - New Android `sdkmanager.bat` split `ndk;28.2.13676358` on `;` → installed `ndk/28.2.13676358` directly via `android.exe`.
  - Fixed a double-touch intercept bug in `ChibiOverlayService` and an async start-status race condition in `HomeScreen`.
  - `rive_native` setup script broke on the space in `Muhammed Emin` inside `%LOCALAPPDATA%\Pub\Cache` → linked a space-free `C:\PubCache` NTFS junction (`PUB_CACHE=C:\PubCache`), fixing `rive_native` Android native setup cleanly.
- **Next step:**
  1. Open **Rive** (`https://rive.app`) and follow `RIVE_GUIDE.md` to rig your Genshin-sticker-style chibi (`Melo`) with 2D bones & export `assets/chibis/v1/melo.riv`!
  2. Test the new Controls-Only Hub + grounded roaming Melo in VS Code (`F5` on `Medium_Phone_API_37.0`) and tune her walking speed, hops, or extra animations.
  3. Enable Windows **Developer Mode** (`start ms-settings:developers`) whenever you're ready to start **Phase 2 (Windows PC)** with open-app window climbing & 5-second dwell-click!
