import 'dart:math' as math;
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import '../models/chibi_character.dart';
import '../models/chibi_state.dart';
import 'chibi_avatar.dart';
import 'spine_mesh_rig.dart';

/// Full-screen (or embedded studio) transparent animated stage for Your Screen
/// Chibi's signature 4-side Spine-mesh physical cutscenes:
///   1. App Delete / Front-Screen Remove:
///      App Shakes -> Melo Walks or Runs (based on distance!) -> Little Crouch
///      Catch -> Multi-Step Turn Around (Back -> Side -> Front, never instant!)
///      -> Holds on Stomach & Cleans with One Hand -> Grabs with Both Hands on
///      Stomach as Center Trash Can Pops Up -> Turns, Walks & Throws It In!
///   2. High Target -> Jump & Fail -> Drag Platform from Off-Screen -> Climb!
class CutsceneStage extends StatefulWidget {
  /// Returns true when Melo should RUN (far distance >= 22% screen width)
  /// instead of WALK (close distance < 22% screen width) to catch the app.
  static bool shouldRunForDistance(double startNormX, double appNormX) =>
      (appNormX - startNormX).abs() >= 0.22;
  const CutsceneStage({
    super.key,
    required this.pack,
    required this.type,
    required this.startNormalizedX,
    required this.onComplete,
    this.appName = 'Old App',
    this.appIconBytes,
    this.startAppNormalizedX = 0.44,
    this.startAppNormalizedY = 0.20,
    this.targetLabel = 'High Note!',
    this.targetNormalizedX = 0.54,
    this.targetNormalizedY = 0.30,
    this.chibiSize = 112.0,
    this.compactStage = false,
  });

  final ChibiCharacterPack pack;
  final CutsceneType type;
  final double startNormalizedX;
  final void Function(double endNormalizedX) onComplete;

  final String appName;
  final Uint8List? appIconBytes;
  final double startAppNormalizedX;
  final double startAppNormalizedY;
  final String targetLabel;
  final double targetNormalizedX;
  final double targetNormalizedY;
  final double chibiSize;
  final bool compactStage;

  @override
  State<CutsceneStage> createState() => _CutsceneStageState();
}

class _CutsceneStageState extends State<CutsceneStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final durationMs = widget.type == CutsceneType.appUninstall ? 6800 : 6200;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: durationMs),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          final endX = widget.type == CutsceneType.appUninstall
              ? (widget.startAppNormalizedX <= 0.50 ? 0.34 : 0.66)
              : widget.targetNormalizedX.clamp(0.2, 0.8);
          widget.onComplete(endX);
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final p = _controller.value;
            if (widget.type == CutsceneType.appUninstall) {
              return _buildAppUninstallScene(w, h, p);
            }
            return _buildPlatformClimbScene(w, h, p);
          },
        );
      },
    );
  }

  /// Scene 1: 7-Beat 4-Side Seamless Spine-Mesh Cinema Sequence
  ///   Beat 1 (0.00–0.13): App shakes vigorously; Melo turns toward app direction
  ///   Beat 2 (0.13–0.24): App falls; Melo WALKS (close) or RUNS (far) in side-profile!
  ///   Beat 3 (0.24–0.32): Little crouch catch (`180° Back`) + sparkle burst!
  ///   Beat 4 (0.32–0.40): Smooth multi-step turn (`Back 180° → Side → Front 0°`) — NEVER instant!
  ///   Beat 5 (0.40–0.56): Holds app ON HER STOMACH & cleans it with one hand (dust puffs!)
  ///   Beat 6 (0.56–0.67): Grabs with BOTH hands on stomach + Trash Can pops in MIDDLE (`x=0.50`) + turns to face bin!
  ///   Beat 7 (0.67–1.00): Walks carrying app on stomach → throws into center bin → lid CLANKS shut → turns to Front!
  Widget _buildAppUninstallScene(double w, double h, double p) {
    final chibiSize = widget.chibiSize;
    final boxW = chibiSize * 1.24;
    final boxH = chibiSize * 1.32;
    final bottomPad = widget.compactStage ? 16.0 : 40.0;
    final floorY =
        (h - boxH - bottomPad).clamp(h * 0.34, (h - boxH).clamp(0.0, h));

    final startChibiX = (w * widget.startNormalizedX)
        .clamp(chibiSize * 0.58, (w - chibiSize * 0.58).clamp(chibiSize * 0.58, w));
    final dropX = (w * widget.startAppNormalizedX)
        .clamp(chibiSize * 0.62, (w - chibiSize * 0.62).clamp(chibiSize * 0.62, w));
    final appStartY = (h * widget.startAppNormalizedY)
        .clamp(22.0, (floorY - chibiSize * 0.68).clamp(24.0, h * 0.36));

    // Distance-adaptive locomotion: RUN if far (>= 22% width), WALK if close!
    final bool shouldRun = CutsceneStage.shouldRunForDistance(
      widget.startNormalizedX,
      widget.startAppNormalizedX,
    );
    final bool approachGoingRight = dropX >= startChibiX;
    final ChibiDirection approachSideDir =
        approachGoingRight ? ChibiDirection.right90 : ChibiDirection.left270;

    // Trash can ALWAYS appears cleanly in the HORIZONTAL MIDDLE of the screen!
    final trashSize = chibiSize * 0.94;
    final trashCenterX = w * 0.50;
    final trashTop = floorY + boxH - trashSize * 0.90;

    // Stand neatly beside the middle trash can (on whichever side Melo caught from!)
    final bool catchLeftOfCenter = dropX <= trashCenterX;
    final ChibiDirection faceTrashDir =
        catchLeftOfCenter ? ChibiDirection.right90 : ChibiDirection.left270;
    final double standBesideTrashX = catchLeftOfCenter
        ? (trashCenterX - chibiSize * 0.78).clamp(chibiSize * 0.55, trashCenterX - 58.0)
        : (trashCenterX + chibiSize * 0.78).clamp(trashCenterX + 58.0, w - chibiSize * 0.55);

    double chibiX = startChibiX;
    double chibiY = floorY;
    ChibiDirection activeDir = ChibiDirection.front0;
    SpineMeshPreset activePreset = SpineMeshPreset.bouncyIdle;
    double turnScaleX = 1.0;
    double rigPhase = p * 6.8;
    String? speech;

    double appX = dropX;
    double appY = appStartY;
    double appAngle = 0.0;
    double appScale = 1.0;
    bool showApp = true;
    bool appInsideBinLayer = false;
    bool appOnStomachLayer = false;

    double shakeIntensity = 0.0;
    double fallStreakOpacity = 0.0;
    double catchBurstProgress = 0.0;
    bool showSweepVfx = false;
    double sweepProgress = 0.0;

    bool showTrash = false;
    double trashScaleX = 1.0;
    double trashScaleY = 1.0;
    double trashTilt = 0.0;
    double lidAngleRad = 0.0;
    double clankProgress = 0.0;

    // Helper: lower-stomach world coordinates (keeps shoulders cleanly visible above full-size app!)
    double stomachWorldY(double cY) => cY + boxH - chibiSize * 0.33;

    if (p < 0.13) {
      // === BEAT 1: APP SHAKES ON SCREEN; MELO TURNS TOWARD IT ===
      final k = p / 0.13;
      chibiX = startChibiX;
      final turnPath = ChibiTurnPlanner.buildTurnPath(
        ChibiDirection.front0,
        approachSideDir,
      );
      final sampled = ChibiTurnPlanner.sampleTurn(
        turnPath,
        ((k - 0.35) / 0.55).clamp(0.0, 1.0),
      );
      activeDir = sampled.direction;
      turnScaleX = sampled.scaleX;
      activePreset = SpineMeshPreset.bouncyIdle;
      speech = k < 0.42 ? 'Huh?!' : 'It\'s shaking!!';

      shakeIntensity = 0.45 + 0.55 * k;
      final amp = 3.5 + 8.5 * k;
      appX = dropX + math.sin(k * math.pi * 18.0) * amp;
      appY = appStartY + math.cos(k * math.pi * 14.0) * (amp * 0.34);
      appAngle = math.sin(k * math.pi * 18.0) * (0.14 + 0.18 * k);
    } else if (p < 0.24) {
      // === BEAT 2: APP FALLS; MELO WALKS (CLOSE) OR RUNS (FAR) IN SIDE PROFILE ===
      final k = (p - 0.13) / 0.11;
      final moveK = Curves.easeInOutCubic.transform(k);
      // Stop right beside dropX so her raised forward-reaching hands meet the falling app cleanly mid-air!
      final reachSign = approachSideDir == ChibiDirection.right90 ? 1.0 : -1.0;
      final catchStandX = dropX - reachSign * chibiSize * 0.13;
      chibiX = _lerp(startChibiX, catchStandX, moveK);
      activeDir = approachSideDir;
      if (k > 0.78) {
        // As the app gets super close, immediately begin rotating arms UPWARD into mid-air catch!
        activePreset = SpineMeshPreset.crouchCatch;
        rigPhase = ((k - 0.78) / 0.22) * 0.28;
      } else {
        activePreset = shouldRun
            ? SpineMeshPreset.seamlessRun
            : SpineMeshPreset.seamlessWalk;
        rigPhase = k * (shouldRun ? 1.85 : 1.35);
      }
      speech = shouldRun ? 'Coming!! 💨' : 'Gotcha~';

      final midAirHandsY = floorY + boxH - chibiSize * 0.56;
      appX = dropX;
      appY = _lerp(appStartY, midAirHandsY, k * k);
      appAngle = 0.14 + k * 1.9;
      fallStreakOpacity = math.sin(k * math.pi).clamp(0.0, 1.0);
    } else if (p < 0.33) {
      // === BEAT 3: ARMS ROTATED HIGH UPWARD CATCH MID-AIR -> BRING APP STRAIGHT DOWN ONTO FRONT -> PIVOT TO 180° BACK! ===
      final k = (p - 0.24) / 0.09;
      final reachSign = approachSideDir == ChibiDirection.right90 ? 1.0 : -1.0;
      final catchStandX = dropX - reachSign * chibiSize * 0.14;
      final pullDownK = Curves.easeInOutCubic.transform(((k - 0.34) / 0.38).clamp(0.0, 1.0));
      chibiX = _lerp(catchStandX, dropX, pullDownK);

      // Phase A (k < 0.72): Stay in side profile while catching mid-air (k < 0.34) AND pulling hands
      //   STRAIGHT DOWN onto her front/stomach with a cute little crouch (0.34..0.72)!
      // Phase B (0.72..1.00): Once app & hands are tucked down on her front, step smoothly into 180° Back
      //   (arms stay tucked DOWN & INWARD behind torso holding app on her front — NEVER splaying out to sides!).
      if (k < 0.72) {
        activeDir = approachSideDir;
        activePreset = SpineMeshPreset.crouchCatch;
        rigPhase = 0.28 + (k / 0.72) * 0.72; // reaches 1.0 (hands fully down on stomach!) before turning back
      } else {
        final step = ChibiTurnPlanner.sampleTurn(
          ChibiTurnPlanner.buildTurnPath(approachSideDir, ChibiDirection.back180),
          (k - 0.72) / 0.28,
        );
        activeDir = step.direction;
        turnScaleX = step.scaleX;
        activePreset = SpineMeshPreset.stomachCarryBoth;
        rigPhase = (k - 0.72) * 0.8;
      }
      speech = 'Caught it! ✨';

      final midAirHandsY = floorY + boxH - chibiSize * 0.58;
      appX = _lerp(dropX, chibiX, pullDownK);
      appY = _lerp(midAirHandsY, stomachWorldY(floorY), pullDownK);
      appAngle = _lerp(0.18, 0.0, k);
      appScale = 1.0; // Keep full home-screen icon size so it feels weighty in her hands!
      // App stays cleanly in front of her hands as she brings it down to her stomach, then is hidden
      // behind her body once she turns away (`135° / 180° / 225°`, held snugly on her front)!
      appOnStomachLayer = (k >= 0.72 && !activeDir.isBackFacing);
      showApp = !activeDir.isBackFacing;
      catchBurstProgress = ((k - 0.06) / 0.58).clamp(0.0, 1.0);
    } else if (p < 0.41) {
      // === BEAT 4: SMOOTH MULTI-STEP TURN AROUND (BACK 180° → SIDE → FRONT 0°!) ===
      final k = (p - 0.33) / 0.08;
      chibiX = dropX;
      final turnPath = ChibiTurnPlanner.buildTurnPath(
        ChibiDirection.back180,
        ChibiDirection.front0,
        preferRight: catchLeftOfCenter,
      );
      final sampled = ChibiTurnPlanner.sampleTurn(turnPath, k);
      activeDir = sampled.direction;
      turnScaleX = sampled.scaleX;
      activePreset = SpineMeshPreset.stomachCarryBoth;
      rigPhase = k * 0.6;
      speech = 'Caught it! ✨';

      appScale = 1.0;
      appAngle = -0.04;
      appOnStomachLayer = !activeDir.isBackFacing;
      showApp = appOnStomachLayer;
      appX = chibiX;
      appY = stomachWorldY(floorY);
    } else if (p < 0.56) {
      // === BEAT 5: HOLDS ON STOMACH (NOT AIR!) & CLEANS WITH ONE HAND ===
      final k = (p - 0.41) / 0.15;
      chibiX = dropX;
      activeDir = ChibiDirection.front0;
      activePreset = SpineMeshPreset.stomachClean;
      rigPhase = k;
      speech = k < 0.72 ? 'Brush, brush~ ✨' : 'Nice & clean~';

      final strokeWave = math.sin(k * math.pi * 6.0);
      appAngle = -0.03 + strokeWave * 0.09;
      appScale = 1.0;
      appOnStomachLayer = true;
      showApp = true;
      appX = chibiX;
      appY = stomachWorldY(floorY);
      showSweepVfx = true;
      sweepProgress = k;
    } else if (p < 0.67) {
      // === BEAT 6: GRAB WITH BOTH HANDS ON STOMACH + TRASH CAN APPEARS IN MIDDLE + TURN ===
      final k = (p - 0.56) / 0.11;
      chibiX = dropX;
      activePreset = SpineMeshPreset.stomachCarryBoth;
      rigPhase = k * 0.8;
      speech = k < 0.45 ? 'Got it tight~' : 'To the bin!';

      // Pop pastel trash can up cleanly in the HORIZONTAL MIDDLE (x = 0.50)!
      showTrash = true;
      final popK = Curves.easeOutBack.transform((k / 0.55).clamp(0.0, 1.0));
      trashScaleX = popK.clamp(0.05, 1.15);
      trashScaleY = popK.clamp(0.05, 1.15);

      // Smoothly turn 0° Front -> 90° Right (or 270° Left) toward center trash can!
      final turnToBin = ChibiTurnPlanner.buildTurnPath(
        ChibiDirection.front0,
        faceTrashDir,
      );
      final sampled = ChibiTurnPlanner.sampleTurn(
        turnToBin,
        ((k - 0.30) / 0.65).clamp(0.0, 1.0),
      );
      activeDir = sampled.direction;
      turnScaleX = sampled.scaleX;

      appScale = 1.0;
      appAngle = 0.02;
      appOnStomachLayer = true;
      showApp = true;
      appX = chibiX;
      appY = stomachWorldY(floorY);
    } else if (p < 0.79) {
      // === BEAT 7A: WALK TO CENTER TRASH CAN STILL HOLDING APP WITH BOTH HANDS ON STOMACH ===
      final k = (p - 0.67) / 0.12;
      final walkK = Curves.easeInOutCubic.transform(k);
      chibiX = _lerp(dropX, standBesideTrashX, walkK);
      activeDir = faceTrashDir;
      activePreset = SpineMeshPreset.stomachWalkCarry;
      rigPhase = k * 1.45;
      speech = k < 0.52 ? 'Oof... heavy~' : 'Into the bin~';

      showTrash = true;
      // Lid begins popping open as she approaches the middle trash can!
      final openK = Curves.easeOutBack.transform(((k - 0.55) / 0.45).clamp(0.0, 1.0));
      lidAngleRad = (catchLeftOfCenter ? 1.84 : -1.84) * openK;

      appScale = 1.0;
      appAngle = math.sin(k * math.pi * 4.0) * 0.09;
      appOnStomachLayer = true;
      showApp = true;
      appX = chibiX;
      appY = stomachWorldY(floorY);
    } else if (p < 0.92) {
      // === BEAT 7B: TWO-HAND THROW FROM STOMACH INTO CENTER TRASH CAN + CLANK! ===
      final k = (p - 0.79) / 0.13;
      chibiX = standBesideTrashX;
      activeDir = faceTrashDir;
      showTrash = true;
      final openDirSign = catchLeftOfCenter ? 1.0 : -1.0;

      if (k < 0.66) {
        final tossK = k / 0.66;
        activePreset = SpineMeshPreset.throwTrash;
        rigPhase = tossK;
        lidAngleRad = 1.84 * openDirSign;
        speech = tossK < 0.45 ? 'Hup~!' : 'Plop!';

        final rimX = trashCenterX;
        final rimY = trashTop + trashSize * 0.28;
        final insideY = trashTop + trashSize * 0.66;
        final startThrowX = chibiX + (catchLeftOfCenter ? chibiSize * 0.20 : -chibiSize * 0.20);
        final startThrowY = stomachWorldY(floorY);

        if (tossK < 0.28) {
          // Heavy wind-up crouch dip holding the full-size app before heaving it in!
          final dip = math.sin((tossK / 0.28) * math.pi * 0.5);
          appX = chibiX;
          appY = startThrowY + dip * 8.0;
          appAngle = -openDirSign * (dip * 0.10);
          appScale = 1.0;
          appOnStomachLayer = true;
          appInsideBinLayer = false;
          showApp = true;
        } else if (tossK < 0.64) {
          final arcK = Curves.easeOutQuad.transform((tossK - 0.28) / 0.36);
          appX = _lerp(startThrowX, rimX, arcK);
          appY = _lerp(startThrowY + 8.0, rimY, arcK) -
              math.sin(arcK * math.pi) * (chibiSize * 0.32);
          appAngle = openDirSign * (arcK * 0.55);
          appScale = 1.0;
          appInsideBinLayer = false;
          showApp = true;
        } else {
          final dropK = Curves.easeInQuad.transform((tossK - 0.64) / 0.36);
          appX = rimX;
          appY = _lerp(rimY, insideY, dropK);
          appAngle = openDirSign * (0.55 + dropK * 0.35);
          appScale = _lerp(1.0, 0.86, dropK);
          appInsideBinLayer = true;
          showApp = dropK < 0.92;
        }
      } else {
        final shutK = (k - 0.66) / 0.34;
        activePreset = SpineMeshPreset.bouncyIdle;
        rigPhase = shutK;
        showApp = false;
        final closeK = Curves.easeInCubic.transform((shutK / 0.52).clamp(0.0, 1.0));
        lidAngleRad = _lerp(1.84 * openDirSign, 0.0, closeK);

        if (shutK >= 0.50) {
          final impactK = ((shutK - 0.50) / 0.50).clamp(0.0, 1.0);
          final sq = math.sin(impactK * math.pi);
          trashScaleX = 1.0 + sq * 0.18;
          trashScaleY = 1.0 - sq * 0.16;
          trashTilt = math.sin(impactK * math.pi * 3.0) * 0.11 * (1.0 - impactK);
          clankProgress = impactK;
          speech = 'CLANK! ✨';
        } else {
          speech = 'Plop!';
        }
      }
    } else {
      // === BEAT 7C: SMOOTH TURN BACK TO 0° FRONT + PROUD HOP & CENTER BIN EXITS ===
      final k = (p - 0.92) / 0.08;
      chibiX = standBesideTrashX;
      chibiY = floorY - math.sin(k * math.pi * 2.0).abs() * 12.0;
      final backFront = ChibiTurnPlanner.sampleTurn(
        ChibiTurnPlanner.buildTurnPath(faceTrashDir, ChibiDirection.front0),
        (k / 0.55).clamp(0.0, 1.0),
      );
      activeDir = backFront.direction;
      turnScaleX = backFront.scaleX;
      activePreset = SpineMeshPreset.stretchyWave;
      rigPhase = k * 0.5;
      speech = 'All clean! ♥';
      showApp = false;

      final exitK = Curves.easeInBack.transform(((k - 0.15) / 0.85).clamp(0.0, 1.0));
      final shrink = (1.0 - exitK).clamp(0.0, 1.0);
      showTrash = shrink > 0.04;
      trashScaleX = shrink;
      trashScaleY = shrink;
    }

    final badgePx = (chibiSize * 0.36).clamp(36.0, 46.0);
    final rawBadge = Transform.scale(
      scale: appScale,
      child: Transform.rotate(
        angle: appAngle,
        child: _FallingAppBadge(
          size: badgePx,
          label: widget.appName,
          iconBytes: widget.appIconBytes,
        ),
      ),
    );
    final appWidget = Positioned(
      left: appX - badgePx / 2,
      top: appY - badgePx / 2,
      child: rawBadge,
    );

    final trashLeft = trashCenterX - trashSize / 2;

    Widget wrapTrashTransform(Widget child) {
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..rotateZ(trashTilt)
          ..scaleByDouble(trashScaleX, trashScaleY, 1.0, 1.0),
        child: child,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. TRASH CAN BACK (CENTER OF SCREEN x = 0.50, behind dropping app!)
        if (showTrash)
          Positioned(
            left: trashLeft,
            top: trashTop,
            width: trashSize,
            height: trashSize,
            child: wrapTrashTransform(
              Image.asset(
                'assets/chibis/v1/rig/prop_trash_back.png',
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),

        // 2. APP ICON DROPPING INSIDE CENTER BIN (true 2.5D depth behind front rim!)
        if (showApp && appInsideBinLayer) appWidget,

        // 3. TRASH CAN FRONT BODY & RIM (occludes app icon as it enters!)
        if (showTrash)
          Positioned(
            left: trashLeft,
            top: trashTop,
            width: trashSize,
            height: trashSize,
            child: wrapTrashTransform(
              Image.asset(
                'assets/chibis/v1/rig/prop_trash_front.png',
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),

        // 4. TRASH CAN HINGED LID (exact rivet pivot at (736, 404) in 1024x1024!)
        if (showTrash)
          Positioned(
            left: trashLeft,
            top: trashTop,
            width: trashSize,
            height: trashSize,
            child: wrapTrashTransform(
              Transform(
                alignment: Alignment(catchLeftOfCenter ? 0.4375 : -0.4375, -0.2109),
                transform: Matrix4.rotationZ(lidAngleRad),
                child: Image.asset(
                  'assets/chibis/v1/rig/prop_trash_lid.png',
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),

        // 5. MELO 4-SIDE SPINE-MESH CHARACTER (with stomach-held app layered cleanly behind sweeping/wrapping hand!)
        Positioned(
          left: chibiX - boxW * 0.5,
          top: chibiY,
          width: boxW,
          height: boxH,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Ground contact shadow directly beneath her sneakers
              Positioned(
                bottom: 2,
                child: Container(
                  width: chibiSize * 0.54,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              Positioned(
                bottom: 4,
                child: SpineMeshChibiRig(
                  direction: activeDir,
                  preset: activePreset,
                  size: chibiSize,
                  turnScaleX: turnScaleX,
                  phaseOverride: rigPhase,
                  expressionOverride: p < 0.13
                      ? ChibiExpression.shocked
                      : ChibiExpression.auto,
                  stomachProp: (showApp && appOnStomachLayer) ? rawBadge : null,
                ),
              ),
              if (speech.isNotEmpty)
                Positioned(
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF472549),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      speech,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3A2D54),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // 6. FALLING SPEED STREAKS (Beat 2)
        if (fallStreakOpacity > 0.05)
          Positioned(
            left: appX - badgePx * 0.65,
            top: appY - badgePx * 1.45,
            width: badgePx * 1.3,
            height: badgePx * 1.2,
            child: IgnorePointer(
              child: Opacity(
                opacity: fallStreakOpacity * 0.85,
                child: CustomPaint(painter: _FallStreaksPainter()),
              ),
            ),
          ),

        // 7. FREE / FALLING / THROWN APP ICON (Outside stomach & outside bin!)
        if (showApp && !appInsideBinLayer && !appOnStomachLayer) appWidget,

        // 8. CARTOON SHAKE VIBRATION BRACKETS (Beat 1)
        if (shakeIntensity > 0.05)
          Positioned(
            left: appX - badgePx * 0.95,
            top: appY - badgePx * 0.85,
            width: badgePx * 1.9,
            height: badgePx * 1.7,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ShakeRipplesPainter(intensity: shakeIntensity),
              ),
            ),
          ),

        // 9. CROUCH CATCH SPARKLE BURST (Beat 3)
        if (catchBurstProgress > 0.01)
          Positioned(
            left: appX - badgePx * 1.2,
            top: appY - badgePx * 1.2,
            width: badgePx * 2.4,
            height: badgePx * 2.4,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CatchSparkleBurstPainter(progress: catchBurstProgress),
              ),
            ),
          ),

        // 10. ONE-HAND STOMACH SWEEP ARCS & DUST PUFFS (Beat 5)
        if (showSweepVfx)
          Positioned(
            left: appX - badgePx * 1.1,
            top: appY - badgePx * 0.95,
            width: badgePx * 2.4,
            height: badgePx * 1.9,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SweepDustPuffsPainter(progress: sweepProgress),
              ),
            ),
          ),

        // 11. CENTER TRASH LID CLANK SPARKLE BURST (Beat 7B)
        if (clankProgress > 0.01 && showTrash)
          Positioned(
            left: trashCenterX - trashSize * 0.55,
            top: trashTop - trashSize * 0.14,
            width: trashSize * 1.1,
            height: trashSize * 0.6,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ClankPopPainter(progress: clankProgress),
              ),
            ),
          ),
      ],
    );
  }

  /// Scene 2: High target spawns -> Chibi jumps & fails -> runs off-screen ->
  /// drags wooden step-platform in -> climbs flush on top -> reaches target ->
  /// hops down and pushes the wooden platform ALL THE WAY BACK off-screen!
  Widget _buildPlatformClimbScene(double w, double h, double p) {
    final chibiSize = widget.chibiSize;
    final floorY = h - 185;
    final targetX = (w * widget.targetNormalizedX).clamp(95.0, w - 95.0);
    final targetY = (h * widget.targetNormalizedY).clamp(90.0, floorY - 140);
    const crateWidth = 96.0;
    const crateHeight = 72.0;

    // Align crate top EXACTLY with Melo's sneaker line so she stands solidly on it (never floating!)
    final sneakerLineOffset = chibiSize * 1.32 - 6.0;
    final crateY = floorY + sneakerLineOffset - crateHeight;

    double chibiX = w * widget.startNormalizedX;
    double chibiY = floorY;
    bool facingRight = true;
    ChibiMood mood = ChibiMood.walking;
    String? speech;

    double crateX = -140;
    bool targetGrabbed = false;

    if (p < 0.12) {
      final k = Curves.easeInOut.transform((p / 0.12).clamp(0.0, 1.0));
      chibiX = _lerp(w * widget.startNormalizedX, targetX, k);
      facingRight = targetX >= w * widget.startNormalizedX;
      speech = 'Ooh! Up there!';
    } else if (p < 0.25) {
      final k = ((p - 0.12) / 0.13).clamp(0.0, 1.0);
      chibiX = targetX;
      final jumpWave = math.sin(k * math.pi * 2).abs();
      chibiY = floorY - jumpWave * 64;
      mood = ChibiMood.hopping;
      speech = k < 0.5 ? 'Hup!' : 'Too high! 💦';
    } else if (p < 0.37) {
      final k = Curves.easeIn.transform(((p - 0.25) / 0.12).clamp(0.0, 1.0));
      chibiX = _lerp(targetX, -65, k);
      facingRight = false;
      mood = ChibiMood.running;
      speech = 'Wait here!';
    } else if (p < 0.54) {
      final k = Curves.easeOutCubic.transform(((p - 0.37) / 0.17).clamp(0.0, 1.0));
      crateX = _lerp(-130, targetX - crateWidth / 2, k);
      chibiX = crateX - 26;
      facingRight = true;
      mood = ChibiMood.walking;
      speech = 'Heave-ho! 📦';
    } else if (p < 0.64) {
      final k = ((p - 0.54) / 0.10).clamp(0.0, 1.0);
      crateX = targetX - crateWidth / 2;
      chibiX = _lerp(crateX - 26, targetX, k);
      chibiY = _lerp(floorY, floorY - crateHeight, k) -
          math.sin(k * math.pi) * 38;
      facingRight = true;
      mood = ChibiMood.hopping;
      speech = 'Climb!';
    } else if (p < 0.76) {
      final k = ((p - 0.64) / 0.12).clamp(0.0, 1.0);
      crateX = targetX - crateWidth / 2;
      chibiX = targetX;
      final peakY = (targetY + 12).clamp(40.0, floorY - crateHeight - 40);
      chibiY = _lerp(
        floorY - crateHeight,
        peakY,
        math.sin(k * math.pi),
      );
      targetGrabbed = k >= 0.45;
      mood = ChibiMood.happy;
      speech = targetGrabbed ? 'Got it! ✨' : 'Almost...!';
    } else if (p < 0.84) {
      // Hop neatly down to the right side of the crate to push it back off-screen!
      final k = ((p - 0.76) / 0.08).clamp(0.0, 1.0);
      crateX = targetX - crateWidth / 2;
      chibiX = _lerp(targetX, crateX + crateWidth + 24, k);
      chibiY = _lerp(floorY - crateHeight, floorY, Curves.easeIn.transform(k)) -
          math.sin(k * math.pi) * 26;
      facingRight = false;
      targetGrabbed = true;
      mood = ChibiMood.hopping;
      speech = 'All done! ♪';
    } else if (p < 0.95) {
      // Push / drag the wooden platform ALL THE WAY BACK off-screen (clean up prop!)
      final k = Curves.easeInOutCubic.transform(((p - 0.84) / 0.11).clamp(0.0, 1.0));
      crateX = _lerp(targetX - crateWidth / 2, -140, k);
      chibiX = crateX + crateWidth + 24;
      chibiY = floorY;
      facingRight = false;
      targetGrabbed = true;
      mood = ChibiMood.walking;
      speech = 'Putting it back~ 📦';
    } else {
      // Walk happily back onto screen after storing the crate away!
      final k = Curves.easeOutCubic.transform(((p - 0.95) / 0.05).clamp(0.0, 1.0));
      crateX = -140;
      chibiX = _lerp(-16, targetX.clamp(95.0, w - 95.0) * 0.6 + 60, k);
      chibiY = floorY;
      facingRight = true;
      targetGrabbed = true;
      mood = ChibiMood.happy;
      speech = 'Yay! 🎵';
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!targetGrabbed)
          Positioned(
            left: targetX - 30,
            top: targetY + math.sin(p * 18) * 6,
            child: _HighTargetBadge(label: widget.targetLabel),
          ),
        if (crateX > -135)
          Positioned(
            left: crateX,
            top: crateY,
            child: const _WoodenPlatformCrate(
              width: crateWidth,
              height: crateHeight,
            ),
          ),
        Positioned(
          left: chibiX - chibiSize * 0.62,
          top: chibiY,
          child: ChibiAvatar(
            pack: widget.pack,
            mood: mood,
            size: chibiSize,
            facingRight: facingRight,
            speechBubble: speech,
          ),
        ),
      ],
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _FallingAppBadge extends StatelessWidget {
  const _FallingAppBadge({
    required this.size,
    required this.label,
    this.iconBytes,
  });

  final double size;
  final String label;
  final Uint8List? iconBytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: const Color(0xFF382438), width: 2.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x38281A38),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.20),
        child: iconBytes != null
            ? Image.memory(iconBytes!, fit: BoxFit.cover)
            : Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF88B5), Color(0xFF9378FF)],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.apps_rounded,
                      color: Colors.white,
                      size: size * 0.56,
                    ),
                    Positioned(
                      bottom: 2,
                      left: 3,
                      right: 3,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Cartoon shake vibration arcs around the loosening app icon (Beat 1).
class _ShakeRipplesPainter extends CustomPainter {
  const _ShakeRipplesPainter({required this.intensity});
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final pInk = Paint()
      ..color = const Color(0xFF382438).withValues(alpha: (0.72 * intensity).clamp(0.0, 0.9))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final pPink = Paint()
      ..color = const Color(0xFFFF6B9D).withValues(alpha: (0.78 * intensity).clamp(0.0, 0.95))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final cy = size.height * 0.5;
    // Left twin shake brackets
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.22, cy), width: 16, height: size.height * 0.44),
      2.25,
      1.78,
      false,
      pInk,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.13, cy), width: 16, height: size.height * 0.56),
      2.35,
      1.58,
      false,
      pPink,
    );
    // Right twin shake brackets
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.78, cy), width: 16, height: size.height * 0.44),
      -0.89,
      1.78,
      false,
      pInk,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.87, cy), width: 16, height: size.height * 0.56),
      -0.79,
      1.58,
      false,
      pPink,
    );
  }

  @override
  bool shouldRepaint(covariant _ShakeRipplesPainter oldDelegate) =>
      oldDelegate.intensity != intensity;
}

/// Subtle anime vertical speed lines trailing behind the falling app (Beat 2).
class _FallStreaksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = const Color(0xBBFFFFFF)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    final p2 = Paint()
      ..color = const Color(0x997C63FF)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.24, size.height * 0.16),
      Offset(size.width * 0.24, size.height * 0.90),
      p2,
    );
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.04),
      Offset(size.width * 0.50, size.height * 0.96),
      p1,
    );
    canvas.drawLine(
      Offset(size.width * 0.76, size.height * 0.22),
      Offset(size.width * 0.76, size.height * 0.88),
      p2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Golden-pastel sparkle burst ring on Mid-Air Catch (Beat 3).
class _CatchSparkleBurstPainter extends CustomPainter {
  const _CatchSparkleBurstPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * (0.18 + 0.30 * progress);

    final ring = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: alpha * 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (4.0 * (1.0 - progress * 0.7)).clamp(1.0, 4.0);
    canvas.drawCircle(c, r, ring);

    final rayPaint = Paint()
      ..color = const Color(0xFFFF7EB3).withValues(alpha: alpha * 0.92)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 8; i++) {
      final a = i * (math.pi / 4.0) + 0.25;
      final p0 = Offset(c.dx + math.cos(a) * (r * 0.72), c.dy + math.sin(a) * (r * 0.72));
      final p1 = Offset(c.dx + math.cos(a) * (r * 1.18), c.dy + math.sin(a) * (r * 1.18));
      canvas.drawLine(p0, p1, rayPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CatchSparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Curved cartoon brush-swish arcs & flying pastel dust puffs during One-Hand Sweep (Beat 4).
class _SweepDustPuffsPainter extends CustomPainter {
  const _SweepDustPuffsPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // 3 rhythmic sweep bursts synced with Melo's sweeping arm
    final strokeLocal = (progress * 3.0) % 1.0;
    final swishAlpha = math.sin(strokeLocal * math.pi).clamp(0.0, 1.0);

    // 1. Curved cartoon sweep-whoosh arcs right across the app icon!
    final swishPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: swishAlpha * 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round;
    final swishInk = Paint()
      ..color = const Color(0xFF6B4E8A).withValues(alpha: swishAlpha * 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final arcRect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.16,
      size.width * 0.44,
      size.height * 0.56,
    );
    canvas.drawArc(arcRect, -0.75 + strokeLocal * 0.35, 1.25, false, swishPaint);
    canvas.drawArc(arcRect.inflate(6), -0.60 + strokeLocal * 0.35, 1.05, false, swishInk);

    // 2. Three fluffy 3-lobe cartoon pastel dust clouds puffing away to the right!
    final dustOut = Paint();
    final dustIn = Paint();

    for (int i = 0; i < 3; i++) {
      final phase = ((strokeLocal + i * 0.22) % 1.0);
      final fade = (1.0 - phase).clamp(0.0, 1.0);
      final cx = size.width * (0.44 + phase * 0.46);
      final cy = size.height * (0.28 + i * 0.22 - phase * 0.10);
      final rad = (6.0 + i * 1.6) * (0.75 + phase * 0.55);

      dustOut.color = const Color(0xFF6B5388).withValues(alpha: fade * 0.62);
      dustIn.color = const Color(0xFFFDF8FF).withValues(alpha: fade * 0.96);

      // Pass 1: Soft outer cloud silhouette
      canvas.drawCircle(Offset(cx, cy), rad + 1.6, dustOut);
      canvas.drawCircle(Offset(cx - rad * 0.65, cy + rad * 0.2), rad * 0.72 + 1.6, dustOut);
      canvas.drawCircle(Offset(cx + rad * 0.62, cy + rad * 0.18), rad * 0.68 + 1.6, dustOut);
      // Pass 2: Clean fluffy bright fill on top (zero internal circle lines!)
      canvas.drawCircle(Offset(cx, cy), rad, dustIn);
      canvas.drawCircle(Offset(cx - rad * 0.65, cy + rad * 0.2), rad * 0.72, dustIn);
      canvas.drawCircle(Offset(cx + rad * 0.62, cy + rad * 0.18), rad * 0.68, dustIn);
    }

    // 3. Cute golden clean-sparkle stars popping off the freshly brushed app!
    final starPaint = Paint()
      ..color = const Color(0xFFFFC845).withValues(alpha: swishAlpha * 0.95)
      ..style = PaintingStyle.fill;
    _drawStar(
      canvas,
      Offset(size.width * (0.56 + strokeLocal * 0.18), size.height * (0.20 - strokeLocal * 0.08)),
      6.5,
      starPaint,
    );
    _drawStar(
      canvas,
      Offset(size.width * (0.64 + strokeLocal * 0.22), size.height * 0.68),
      5.0,
      starPaint,
    );
  }

  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SweepDustPuffsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Cartoon impact burst when the trash can lid clanks shut (Beat 5).
class _ClankPopPainter extends CustomPainter {
  const _ClankPopPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final cx = size.width * 0.5;
    final cy = size.height * 0.72;
    final paint = Paint()
      ..color = const Color(0xFFFFB703).withValues(alpha: alpha)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 5; i++) {
      final angle = -math.pi * 0.85 + i * (math.pi * 0.70 / 4.0);
      final r0 = 10.0 + progress * 12.0;
      final r1 = 22.0 + progress * 24.0;
      canvas.drawLine(
        Offset(cx + math.cos(angle) * r0, cy + math.sin(angle) * r0),
        Offset(cx + math.cos(angle) * r1, cy + math.sin(angle) * r1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ClankPopPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _WoodenPlatformCrate extends StatelessWidget {
  const _WoodenPlatformCrate({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3C382), Color(0xFFC98A4B)],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF5A371E), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: width - 16,
              height: 4,
              color: const Color(0xFF7B4D28),
            ),
          ),
          Center(
            child: Container(
              width: 4,
              height: height - 16,
              color: const Color(0xFF7B4D28),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighTargetBadge extends StatelessWidget {
  const _HighTargetBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD86F), Color(0xFFFF9F68)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF4A3059), width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55FFB84D),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.music_note_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
