import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/chibi_state.dart';
import 'spine_mesh_rig.dart';

/// Ground-level side-edge dock stage for Melo's physical elevator plate sequence:
///   1. `press_button`  : Stands beside the screen edge and pushes the glowing wall button.
///   2. `step_back`     : Runs inward away from the wall as the flat elevator plate slides
///                        out from the screen edge along the ground behind her.
///   3. `step_on`       : Turns back, runs to the plate, and hops cleanly onto the deck.
///   4. `step_off`      : (Exit) Hops cleanly off the lowered plate back onto the ground.
///   5. `retract_plate` : (Exit) Watches as the empty elevator plate slides back into the wall.
///
/// Horizontal & vertical coordinates match [SpineMeshPreset.rideElevatorStand]
/// down to 0.0 px so the handoff from ground dock (`256dp`) to rising elevator
/// (`146dp`) has zero visible snap or jump.
class ElevatorDockStage extends StatelessWidget {
  const ElevatorDockStage({
    super.key,
    required this.edgeLeft,
    required this.phase,
    required this.progress,
    this.scale = 1.0,
    this.expressionOverride = ChibiExpression.auto,
    this.mouthOverride = ChibiMouth.auto,
    this.speechBubble,
  });

  /// Logical dock width (in dp at `scale == 1.0`) matching `ChibiOverlayService.kt`.
  static const double dockWidthDp = 256.0;
  static const double dockHeightDp = 160.0;
  static const double plateSeatEdgeDistDp = 73.0;

  final bool edgeLeft;
  final String phase; // press_button | step_back | step_on | step_off | retract_plate
  final double progress; // 0.0 .. 1.0
  final double scale;
  final ChibiExpression expressionOverride;
  final ChibiMouth mouthOverride;
  final String? speechBubble;

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final rigSize = 112.0 * scale;
    final dockW = dockWidthDp * scale;
    final dockH = dockHeightDp * scale;
    final baseBottom = 4.0 * scale;
    final plateStandLiftPx = (68.0 / 1024.0) * rigSize;
    final plateBottomPx = baseBottom - (82.0 / 1024.0) * rigSize;

    // Direction facing toward the docked edge vs inward toward the screen center
    final ChibiDirection towardEdgeDir =
        edgeLeft ? ChibiDirection.left270 : ChibiDirection.right90;
    final ChibiDirection awayFromEdgeDir =
        edgeLeft ? ChibiDirection.right90 : ChibiDirection.left270;

    // Evaluate phase kinematics
    double meloEdgeDistDp = plateSeatEdgeDistDp;
    double meloLiftPx = 0.0;
    ChibiDirection meloDir = towardEdgeDir;
    SpineMeshPreset meloPreset = SpineMeshPreset.bouncyIdle;
    double? rigPhase;

    bool showButton = false;
    bool buttonPressed = false;
    double buttonPulse = 0.0;
    double buttonOpacity = 1.0;

    bool showPlate = false;
    double plateEdgeDistDp = -62.0;

    switch (phase) {
      case 'press_button':
        showButton = true;
        // Brief step from 73dp (roam stop) -> 54dp right in front of the wall call button
        final stepK = Curves.easeOutCubic.transform((p / 0.25).clamp(0.0, 1.0));
        meloEdgeDistDp = _lerp(plateSeatEdgeDistDp, 54.0, stepK);
        meloDir = towardEdgeDir;
        meloPreset = SpineMeshPreset.pressElevatorButton;
        rigPhase = p;
        buttonPressed = p >= 0.34 && p < 0.85;
        buttonPulse = (p >= 0.34 && p < 0.72)
            ? ((p - 0.34) / 0.38).clamp(0.0, 1.0)
            : 0.0;

      case 'step_back':
        showButton = true;
        buttonPressed = true;
        buttonOpacity = (1.0 - (p / 0.55)).clamp(0.0, 1.0);
        showPlate = true;
        // Melo runs inward (54dp -> 186dp) to clear space while the plate slides out from the wall!
        final runK = Curves.easeInOutCubic.transform(p);
        meloEdgeDistDp = _lerp(54.0, 186.0, runK);
        meloDir = awayFromEdgeDir;
        meloPreset = SpineMeshPreset.seamlessRun;
        rigPhase = p * 2.2;
        final slideK = Curves.easeOutCubic.transform(((p - 0.14) / 0.86).clamp(0.0, 1.0));
        plateEdgeDistDp = _lerp(-62.0, plateSeatEdgeDistDp, slideK);

      case 'step_on':
        showPlate = true;
        plateEdgeDistDp = plateSeatEdgeDistDp;
        if (p < 0.52) {
          // Run back toward the extended elevator plate (186dp -> 124dp)
          final k = Curves.easeInOutCubic.transform(p / 0.52);
          meloEdgeDistDp = _lerp(186.0, 124.0, k);
          meloLiftPx = 0.0;
          meloDir = towardEdgeDir;
          meloPreset = SpineMeshPreset.seamlessRun;
          rigPhase = (p / 0.52) * 1.4;
        } else if (p < 0.86) {
          // Hop cleanly UP onto the elevator plate deck (124dp -> 73dp)!
          final k = (p - 0.52) / 0.34;
          final ease = Curves.easeInOutCubic.transform(k);
          meloEdgeDistDp = _lerp(124.0, plateSeatEdgeDistDp, ease);
          meloLiftPx = _lerp(0.0, plateStandLiftPx, ease) +
              math.sin(k * math.pi) * (20.0 * scale);
          meloDir = towardEdgeDir;
          meloPreset = SpineMeshPreset.happyHop;
          rigPhase = k * 0.9;
        } else {
          // Land firmly on top of the plate facing screen center (ready to ride up!)
          meloEdgeDistDp = plateSeatEdgeDistDp;
          meloLiftPx = plateStandLiftPx;
          meloDir = awayFromEdgeDir;
          meloPreset = SpineMeshPreset.bouncyIdle;
          rigPhase = (p - 0.86) * 2.0;
        }

      case 'step_off':
        showPlate = true;
        plateEdgeDistDp = plateSeatEdgeDistDp;
        if (p < 0.58) {
          // Hop cleanly off the lowered elevator plate onto the ground (73dp -> 140dp)
          final k = p / 0.58;
          final ease = Curves.easeInOutCubic.transform(k);
          meloEdgeDistDp = _lerp(plateSeatEdgeDistDp, 140.0, ease);
          meloLiftPx = _lerp(plateStandLiftPx, 0.0, ease) +
              math.sin(k * math.pi) * (16.0 * scale);
          meloDir = awayFromEdgeDir;
          meloPreset = SpineMeshPreset.happyHop;
          rigPhase = k * 0.9;
        } else {
          // Walk a couple of steps clear so the plate can retract cleanly (140dp -> 178dp)
          final k = Curves.easeOutCubic.transform((p - 0.58) / 0.42);
          meloEdgeDistDp = _lerp(140.0, 178.0, k);
          meloLiftPx = 0.0;
          meloDir = awayFromEdgeDir;
          meloPreset = SpineMeshPreset.seamlessWalk;
          rigPhase = k * 1.1;
        }

      case 'retract_plate':
      default:
        showPlate = true;
        meloEdgeDistDp = 178.0;
        meloLiftPx = 0.0;
        meloDir = p < 0.72 ? towardEdgeDir : ChibiDirection.front0;
        meloPreset = SpineMeshPreset.bouncyIdle;
        rigPhase = p * 1.4;
        final retK = Curves.easeInCubic.transform(p);
        plateEdgeDistDp = _lerp(plateSeatEdgeDistDp, -64.0, retK);
    }

    double centerToLeftPx(double edgeDistDp, double itemW) {
      final centerX = edgeLeft
          ? (edgeDistDp * scale)
          : (dockW - edgeDistDp * scale);
      return centerX - itemW * 0.5;
    }

    final plateLeftPx = centerToLeftPx(plateEdgeDistDp, rigSize);
    final meloLeftPx = centerToLeftPx(meloEdgeDistDp, rigSize);

    return ClipRect(
      child: SizedBox(
        width: dockW,
        height: dockH,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // 1. Wall-mounted elevator call button panel right on the screen edge
            if (showButton && buttonOpacity > 0.02)
              Positioned(
                left: edgeLeft ? 0.0 : null,
                right: edgeLeft ? null : 0.0,
                bottom: baseBottom + (33.0 * scale),
                child: Opacity(
                  opacity: buttonOpacity,
                  child: CustomPaint(
                    size: Size(22.0 * scale, 36.0 * scale),
                    painter: _EdgeWallButtonPainter(
                      edgeLeft: edgeLeft,
                      pressed: buttonPressed,
                      pulse: buttonPulse,
                    ),
                  ),
                ),
              ),

            // 2. Ground contact shadow under Melo
            Positioned(
              left: centerToLeftPx(meloEdgeDistDp, rigSize * 0.48),
              bottom: 2.0 * scale + (meloLiftPx > 2.0 ? plateStandLiftPx * 0.65 : 0.0),
              child: Container(
                width: rigSize * 0.48,
                height: 7.0 * scale,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(
                    alpha: meloLiftPx > plateStandLiftPx + 2.0 ? 0.10 : 0.18,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),

            // 3. Sliding sleek mechanical side-rail elevator plate emerging from screen edge!
            if (showPlate)
              Positioned(
                left: plateLeftPx,
                bottom: plateBottomPx,
                width: rigSize,
                height: rigSize,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    edgeLeft ? 1.0 : -1.0,
                    1.0,
                    1.0,
                  ),
                  child: Image.asset(
                    'assets/chibis/v1/rig_4dir/dir_000_front/prop_elevator_plate.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),

            // 4. Melo running, pressing, stepping & hopping onto the elevator plate!
            Positioned(
              left: meloLeftPx,
              bottom: baseBottom + meloLiftPx,
              width: rigSize,
              height: rigSize,
              child: SpineMeshChibiRig(
                direction: meloDir,
                preset: meloPreset,
                size: rigSize,
                phaseOverride: rigPhase,
                expressionOverride: expressionOverride,
                mouthOverride: mouthOverride,
                showBuiltInWallButton: false,
              ),
            ),

            // 5. Optional crisp speech bubble above Melo
            if (speechBubble != null && speechBubble!.isNotEmpty)
              Positioned(
                left: centerToLeftPx(meloEdgeDistDp, 118.0 * scale)
                    .clamp(4.0, (dockW - 122.0 * scale).clamp(4.0, dockW)),
                top: 2.0,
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
                    speechBubble!,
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
    );
  }
}

class _EdgeWallButtonPainter extends CustomPainter {
  const _EdgeWallButtonPainter({
    required this.edgeLeft,
    required this.pressed,
    required this.pulse,
  });

  final bool edgeLeft;
  final bool pressed;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Paint()
      ..color = const Color(0xFF483452)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;

    final panelW = w * 0.58;
    final panelLeft = edgeLeft ? 1.5 : (w - panelW - 1.5);
    final panelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(panelLeft, 4, panelW, h - 8),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      panelRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF6F0FF), Color(0xFFC5BFE6)],
        ).createShader(panelRect.outerRect),
    );
    canvas.drawRRect(panelRect, outline);

    // Up arrow icon
    final ax = panelLeft + panelW * 0.5;
    final arrow = Path()
      ..moveTo(ax, 10)
      ..lineTo(ax + 4.5, 18)
      ..lineTo(ax - 4.5, 18)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()..color = pressed ? const Color(0xFF38D9FF) : const Color(0xFF8B82B8),
    );

    // Protruding circular/pill button cap
    final protrude = pressed ? 2.5 : 7.5;
    final capLeft = edgeLeft
        ? (panelLeft + panelW - 2.0)
        : (panelLeft - protrude + 2.0);
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(capLeft, h * 0.54, protrude + 2.5, h * 0.28),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      capRect,
      Paint()..color = pressed ? const Color(0xFF5CEBFF) : const Color(0xFFFF88B8),
    );
    canvas.drawRRect(capRect, outline);

    if (pulse > 0.01) {
      final cx = edgeLeft ? (capLeft + protrude) : capLeft;
      final cy = h * 0.68;
      final r = 4.0 + pulse * 14.0;
      final alpha = ((1.0 - pulse) * 230).round().clamp(0, 255);
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Color.fromARGB(alpha, 92, 236, 255)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EdgeWallButtonPainter oldDelegate) {
    return oldDelegate.edgeLeft != edgeLeft ||
        oldDelegate.pressed != pressed ||
        oldDelegate.pulse != pulse;
  }
}
