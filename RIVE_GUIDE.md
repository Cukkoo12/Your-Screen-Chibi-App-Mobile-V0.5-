# Rive 2D Rigging Blueprint — Your Screen Chibi (`v1.0 Melo`)

Your Screen Chibi already has the **Rive (`0.14+`) high-FPS runtime** wired in!
Right now, the app runs a built-in 60 FPS articulated chibi rig so Melo walks, runs, hops, sits, blinks, and dances right away.
The **moment** you export your rigged character from **Rive** (`https://rive.app`) to:

```text
assets/chibis/v1/melo.riv
```

…the app automatically detects `melo.riv` and runs your Rive skeletal animation at **60–120 FPS** on both **Android** and **Windows PC**!

---

## 1. Artboard & Export Settings
- **Artboard Size:** `512 × 512 px` (square, transparent background — uncheck fill on the Artboard!)
- **Artboard Name:** `Melo`
- **State Machine Name:** `ChibiStateMachine`
- **Feet Grounding Rule (Important!):** Place the bottom of her shoes right near the **bottom edge of the Artboard (`y ≈ 495–505`)** so she stands cleanly on the phone's bottom bar (and later on top of PC app windows!) without floating.
- **Facing Direction:** Draw/rig her facing **Right** (the Flutter overlay flips her horizontally automatically when she walks left).

---

## 2. Recommended Body-Part Layers (Genshin Chibi Sticker Style)
If you draw her in Procreate, IbisPaint, Krita, or Photoshop (or draw vector shapes in Rive), split her into clean separate PNG layers with transparent backgrounds:

1. `pigtail_L` & `pigtail_R` (separate so they bounce with secondary bone lag!)
2. `ahoge` (top hair tuft — bounces when she hops!)
3. `hair_back`
4. `head_face` (blank face skin + rosy cheeks)
5. `eyes_open`, `eyes_blink`, `eyes_happy`, `eyes_sleepy`, `eyes_dizzy`, `eyes_held`
6. `mouth_smile`, `mouth_open`, `mouth_yawn`, `mouth_wavy`
7. `hair_front` + `music_clips` + `headphones_cat_ears`
8. `torso_hoodie` + `skirt`
9. `arm_L`, `arm_R`
10. `leg_L`, `leg_R` (each with sock + sneaker, pivot at the hip!)

---

## 3. Simple Bone Hierarchy (Beginner-Friendly)
In Rive's **Design** tab, build this tiny skeleton (about 10–12 bones total):
- `root` (at her hips)
  - `torso_bone` → `head_bone`
    - `pigtail_L_bone`, `pigtail_R_bone`, `ahoge_bone`
  - `arm_L_bone`, `arm_R_bone`
  - `leg_L_bone` (add a simple foot/ankle bone if you want toe-bend!)
  - `leg_R_bone`

> **Tip:** Keep her **idle** pose standing firmly like a human (both feet flat at the bottom, arms relaxed by her sides, subtle breathing + blink every ~3 seconds).

---

## 4. Exact State Machine Inputs (or ViewModel Properties)
Our Flutter code (`lib/widgets/rive_chibi_view.dart`) automatically updates **both** Rive Data Binding (ViewModel properties) and classic State Machine inputs using these exact names:

| Name | Type | Meaning |
|---|---|---|
| `isWalking` | Boolean | `true` while strolling across the screen |
| `isRunning` | Boolean | `true` while jogging/sprinting |
| `isSitting` | Boolean | `true` while sitting on the bottom bar |
| `isHeld` | Boolean | `true` while user holds & drags her (dangling legs!) |
| `isGrounded` | Boolean | `true` when standing/sitting on floor; `false` in air |
| `moodIndex` | Number | `0`=Idle, `1`=Walk, `2`=Run, `3`=Sit, `4`=Hop, `5`=Held, `6`=Falling, `7`=Happy, `8`=Music Chill, `9`=Music Upbeat, `10`=Music Hype, `11`=Dizzy, `12`=Sleepy, `13`=Charging |
| `onTap` | Trigger | Fired whenever you tap her |
| `onLand` | Trigger | Fired right when she lands from a hop or toss (squash-and-stretch!) |

---

## 5. Animations to Create First (Start with 5!)
You don't need all 14 animations on Day 1—start with these **5 timelines** and grow over time:
1. `idle` — grounded human stance, gentle breathing + eye blink
2. `walk` — 2-legged stride cycle + opposite arm swing + pigtail bounce
3. `run` — faster leaning stride
4. `held` — dangling legs + surprised `> <` face
5. `music_dance` — happy `^ ^` eyes + hand on headphones + rhythmic bounce

---

## 6. How to Add `melo.riv` (or Future `v2.0` Chibis!)
1. In Rive Editor, click **Export → Download → For newest runtime (`.riv`)**.
2. Save the file into:
   `C:\Users\Muhammed Emin\Documents\Project 1\assets\chibis\v1\melo.riv`
3. Press **Hot Restart** (`Ctrl+Shift+F5`) in VS Code!
4. Check the **High-FPS Rive Rig** card in the app—it will turn green and say **`Rive .riv Rig Active (60–120 FPS)`**!
