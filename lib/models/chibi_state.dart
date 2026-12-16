/// Live animation / emotional mood of Your Screen Chibi.
/// Indices map 1-to-1 to the `moodIndex` number input in Rive!
enum ChibiMood {
  idle(0),
  walking(1),
  running(2),
  sitting(3),
  hopping(4),
  held(5),
  falling(6),
  happy(7),
  musicChill(8),
  musicUpbeat(9),
  musicHype(10),
  dizzy(11),
  sleepy(12),
  charging(13),
  waving(14),
  watchingUp(15),
  catchingAir(16),
  sweepingApp(17),
  placingTrash(18),
  lounging(19),
  watchingVideo(20),
  cheeringGame(21),
  angry(22),
  carryingPlatform(23),
  pressingElevatorButton(24),
  ridingElevator(25),
  groundSplat(26),
  roofSplat(27),
  fallingSplat(28),
  wallSplat(29),
  wallSlide(30),
  wallSlideCrumple(31),
  flying(32),
  carryingBox(33);

  const ChibiMood(this.riveIndex);
  final int riveIndex;
}

/// Optional facial expression override (for Animation Studio preview or reactions).
/// When set to [auto], [ArticulatedChibiRig] choreographs eyes, brows, mouths,
/// and extra rosy blush automatically for every mood & multi-beat idle cycle!
enum ChibiExpression {
  auto('auto', 'Auto'),
  calm('calm', 'Calm (:3)'),
  happy('happy', 'Happy (:D)'),
  winkBlep('wink_blep', 'Wink + Blep (:P)'),
  starryFang('starry_fang', 'Starry + Fang ★'),
  smug('smug', 'Smug Smirk'),
  pout('pout', 'Puffy Pout'),
  yawn('yawn', 'Cozy Yawn'),
  chill('chill', 'Half-Lid Chill'),
  panic('panic', 'Panic (> <)'),
  shocked('shocked', 'Shocked (⊙口⊙)'),
  angry('angry', 'Angry (💢)'),
  dizzy('dizzy', 'Dizzy (@_@)'),
  sleepy('sleepy', 'Sleepy');

  const ChibiExpression(this.key, this.label);
  final String key;
  final String label;

  /// Curated compatible mouth variations for this eye/brow expression so Melo
  /// naturally mixes expressions with different mouths across 0°, 90°, 270°, and airborne!
  List<ChibiMouth> get compatibleMouths => switch (this) {
        ChibiExpression.calm => const [
            ChibiMouth.catSmile,
            ChibiMouth.catSmile,
            ChibiMouth.happyOpen,
            ChibiMouth.blep,
            ChibiMouth.oh,
            ChibiMouth.smug,
            ChibiMouth.pout,
            ChibiMouth.fangGrin,
          ],
        ChibiExpression.happy => const [
            ChibiMouth.happyOpen,
            ChibiMouth.happyOpen,
            ChibiMouth.catSmile,
            ChibiMouth.blep,
            ChibiMouth.fangGrin,
            ChibiMouth.oh,
          ],
        ChibiExpression.winkBlep => const [
            ChibiMouth.blep,
            ChibiMouth.blep,
            ChibiMouth.happyOpen,
            ChibiMouth.fangGrin,
            ChibiMouth.catSmile,
            ChibiMouth.smug,
          ],
        ChibiExpression.starryFang => const [
            ChibiMouth.fangGrin,
            ChibiMouth.fangGrin,
            ChibiMouth.happyOpen,
            ChibiMouth.oh,
            ChibiMouth.catSmile,
            ChibiMouth.blep,
          ],
        ChibiExpression.smug => const [
            ChibiMouth.smug,
            ChibiMouth.smug,
            ChibiMouth.catSmile,
            ChibiMouth.blep,
            ChibiMouth.fangGrin,
            ChibiMouth.pout,
          ],
        ChibiExpression.pout => const [
            ChibiMouth.pout,
            ChibiMouth.pout,
            ChibiMouth.wavy,
            ChibiMouth.oh,
            ChibiMouth.angry,
          ],
        ChibiExpression.yawn => const [
            ChibiMouth.yawn,
            ChibiMouth.yawn,
            ChibiMouth.sleepy,
            ChibiMouth.oh,
          ],
        ChibiExpression.chill => const [
            ChibiMouth.catSmile,
            ChibiMouth.smug,
            ChibiMouth.pout,
            ChibiMouth.blep,
            ChibiMouth.yawn,
            ChibiMouth.sleepy,
          ],
        ChibiExpression.panic => const [
            ChibiMouth.panicOpen,
            ChibiMouth.panicOpen,
            ChibiMouth.wavy,
            ChibiMouth.shocked,
            ChibiMouth.oh,
            ChibiMouth.pout,
          ],
        ChibiExpression.shocked => const [
            ChibiMouth.shocked,
            ChibiMouth.shocked,
            ChibiMouth.oh,
            ChibiMouth.wavy,
            ChibiMouth.panicOpen,
          ],
        ChibiExpression.angry => const [
            ChibiMouth.angry,
            ChibiMouth.angry,
            ChibiMouth.pout,
            ChibiMouth.wavy,
            ChibiMouth.panicOpen,
            ChibiMouth.fangGrin,
          ],
        ChibiExpression.dizzy => const [
            ChibiMouth.wavy,
            ChibiMouth.wavy,
            ChibiMouth.oh,
            ChibiMouth.panicOpen,
            ChibiMouth.blep,
          ],
        ChibiExpression.sleepy => const [
            ChibiMouth.sleepy,
            ChibiMouth.sleepy,
            ChibiMouth.yawn,
            ChibiMouth.oh,
            ChibiMouth.catSmile,
          ],
        ChibiExpression.auto => const [ChibiMouth.auto],
      };
}

/// Independent mouth expression override that mixes cleanly with any [ChibiExpression]
/// across 0° Front, 90° Right, 270° Left, held, and airborne states!
enum ChibiMouth {
  auto('auto', 'Auto'),
  catSmile('cat_smile', 'Cat (:3)'),
  happyOpen('happy_open', 'Happy (:D)'),
  blep('blep', 'Blep (:P)'),
  fangGrin('fang_grin', 'Fang Grin'),
  smug('smug', 'Smirk'),
  pout('pout', 'Pout'),
  oh('oh', 'Small O (:o)'),
  yawn('yawn', 'Yawn'),
  sleepy('sleepy', 'Sleepy'),
  wavy('wavy', 'Wavy (~~~)'),
  panicOpen('panic_open', 'Panic Shout'),
  shocked('shocked', 'Shocked (口)'),
  angry('angry', 'Angry Shout');

  const ChibiMouth(this.key, this.label);
  final String key;
  final String label;

  static ChibiMouth fromKey(String? key) {
    return ChibiMouth.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ChibiMouth.auto,
    );
  }
}

/// Which anatomical body part the user grabbed when holding/dragging Melo.
/// Drives zone-aware cartoon physics (single-hand dangle + frantic kick,
/// upside-down leg dangle + wild arm flail, head scruff lift, etc.).
enum HoldZone {
  none('none', 'Not Held'),
  head('head', 'Head / Ears'),
  torso('torso', 'Hoodie'),
  leftHand('left_hand', 'Left Hand'),
  rightHand('right_hand', 'Right Hand'),
  leftLeg('left_leg', 'Left Leg'),
  rightLeg('right_leg', 'Right Leg');

  const HoldZone(this.key, this.label);
  final String key;
  final String label;

  bool get isInverted => this == HoldZone.leftLeg || this == HoldZone.rightLeg;

  static HoldZone fromKey(String? key) {
    return HoldZone.values.firstWhere(
      (e) => e.key == key,
      orElse: () => HoldZone.torso,
    );
  }

  /// Maps a normalized local touch point (`nx`, `ny` in `0.0..1.0` inside the
  /// character's bounding box) to the grabbed body part, accounting for whether
  /// Melo is mirrored (`facingRight == false`).
  static HoldZone fromNormalizedLocalPoint(
    double nx,
    double ny, {
    required bool facingRight,
  }) {
    final x = (facingRight ? nx : (1.0 - nx)).clamp(0.0, 1.0);
    final y = ny.clamp(0.0, 1.0);

    if (y < 0.50) {
      return HoldZone.head;
    }
    if (y >= 0.77) {
      return x < 0.50 ? HoldZone.leftLeg : HoldZone.rightLeg;
    }
    if (x < 0.39) {
      return HoldZone.leftHand;
    }
    if (x > 0.61) {
      return HoldZone.rightHand;
    }
    return HoldZone.torso;
  }
}

/// User-selectable music reactivity mode.
enum MusicMoodSetting {
  auto('auto', 'Auto Music'),
  chill('chill', 'Chill'),
  upbeat('upbeat', 'Upbeat'),
  hype('hype', 'Hype'),
  quiet('quiet', 'Quiet');

  const MusicMoodSetting(this.key, this.label);
  final String key;
  final String label;

  static MusicMoodSetting fromKey(String? key) {
    return MusicMoodSetting.values.firstWhere(
      (e) => e.key == key,
      orElse: () => MusicMoodSetting.auto,
    );
  }
}

/// Controls how actively Melo roams, runs, and hops across the main screen.
enum ActivityLevel {
  chill('chill', 'Chill'),
  lively('lively', 'Lively'),
  hyper('hyper', 'Super Active');

  const ActivityLevel(this.key, this.label);
  final String key;
  final String label;

  static ActivityLevel fromKey(String? key) {
    return ActivityLevel.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ActivityLevel.lively,
    );
  }
}

/// Chibi overlay size presets.
enum ChibiSizePreset {
  compact('compact', 'Compact', 0.85),
  normal('normal', 'Normal', 1.0),
  big('big', 'Big', 1.22);

  const ChibiSizePreset(this.key, this.label, this.scale);
  final String key;
  final String label;
  final double scale;

  static ChibiSizePreset fromKey(String? key) {
    return ChibiSizePreset.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ChibiSizePreset.normal,
    );
  }
}

/// Full-screen physical animations (cutscenes).
enum CutsceneType {
  none,
  appUninstall,
  platformClimb,
}
