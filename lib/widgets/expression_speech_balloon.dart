import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/chibi_state.dart';

/// Hand-drawn anime/manga comic speech balloon that displays ONLY drawn facial
/// expression marks (eyes, eyebrows, mouth, blush hatches, anger vein, spirals,
/// sparkles, sweat drops) with ZERO skull, head outline, hair, or model sprites!
///
/// Shown automatically whenever Melo is facing away (`135° Back-R`, `180° Back`,
/// or `225° Back-L`) and expresses an emotion or custom mouth combination.
class ExpressionSpeechBalloonPainter {
  const ExpressionSpeechBalloonPainter._();

  static const Color _ink = Color(0xFF3A2438);
  static const Color _bubbleFill = Color(0xFFFFFDFC);
  static const Color _bubbleRim = Color(0xFFEDE6FF);
  static const Color _blush = Color(0xFFFF7AA2);
  static const Color _mouthFill = Color(0xFFFF829C);
  static const Color _tongueFill = Color(0xFFFFB2C2);
  static const Color _gold = Color(0xFFFFC947);
  static const Color _lavender = Color(0xFF9B7BFF);
  static const Color _angryRed = Color(0xFFFF4D6D);
  static const Color _sweatBlue = Color(0xFF56CCF2);

  /// Paints a crisp hand-drawn comic speech balloon centered at [center] in
  /// `1024×1024` master canvas coordinates.
  ///
  /// When [tailPointsLeft] is true, the speech tail points down-left toward
  /// Melo's head (balloon sits on her upper-right); otherwise down-right.
  static void paint(
    Canvas canvas, {
    required Offset center,
    required ChibiExpression expression,
    required ChibiMouth mouth,
    required double t,
    double scale = 1.0,
    bool tailPointsLeft = true,
  }) {
    final effExpr =
        expression == ChibiExpression.auto ? ChibiExpression.calm : expression;
    final effMouth = _resolveMouth(effExpr, mouth);

    final floatY = math.sin(t * 3.6) * 6.0;
    final bool shakeExpr = effExpr == ChibiExpression.angry ||
        effExpr == ChibiExpression.shocked ||
        effExpr == ChibiExpression.panic;
    final shakeX = shakeExpr ? math.sin(t * 26.0) * 3.2 : 0.0;
    final tilt = math.sin(t * 2.1) * 0.032;

    canvas.save();
    canvas.translate(center.dx + shakeX, center.dy + floatY);
    canvas.rotate(tilt);
    canvas.scale(scale, scale);

    // 1. Hand-drawn comic speech balloon body + tapered tail (no head/skull!)
    const double rx = 122.0;
    const double ry = 88.0;
    final tailSign = tailPointsLeft ? -1.0 : 1.0;

    final balloonPath = _buildBalloonPath(rx, ry, tailSign);

    // Soft pastel drop shadow
    canvas.save();
    canvas.translate(4.0, 8.0);
    canvas.drawPath(
      balloonPath,
      Paint()..color = const Color(0x2A4B3475),
    );
    canvas.restore();

    // Cream-white fill + subtle lavender inner border + crisp dark-plum ink outline
    canvas.drawPath(balloonPath, Paint()..color = _bubbleFill);
    canvas.drawPath(
      balloonPath,
      Paint()
        ..color = _bubbleRim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      balloonPath,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 2. PURE DRAWN EXPRESSION MARKS ONLY (eyes, brows, mouth, comic emotion FX — NO skull/head!)
    _drawEyesAndFx(canvas, effExpr, t);
    _drawMouth(canvas, effMouth, t);

    canvas.restore();
  }

  static Path _buildBalloonPath(double rx, double ry, double tailSign) {
    // Smooth rounded speech cloud/oval with integrated comic tail pointing to head
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      const Radius.circular(62.0),
    );
    final base = Path()..addRRect(rrect);

    final tail = Path()
      ..moveTo(tailSign * (rx * 0.42), ry * 0.72)
      ..quadraticBezierTo(
        tailSign * (rx * 0.62),
        ry * 1.12,
        tailSign * (rx * 0.94),
        ry * 1.24,
      )
      ..quadraticBezierTo(
        tailSign * (rx * 0.46),
        ry * 1.06,
        tailSign * (rx * 0.14),
        ry * 0.88,
      )
      ..close();

    return Path.combine(PathOperation.union, base, tail);
  }

  static ChibiMouth _resolveMouth(ChibiExpression expr, ChibiMouth mouth) {
    if (mouth != ChibiMouth.auto) return mouth;
    return switch (expr) {
      ChibiExpression.calm || ChibiExpression.chill => ChibiMouth.catSmile,
      ChibiExpression.happy => ChibiMouth.happyOpen,
      ChibiExpression.winkBlep => ChibiMouth.blep,
      ChibiExpression.starryFang => ChibiMouth.fangGrin,
      ChibiExpression.smug => ChibiMouth.smug,
      ChibiExpression.pout => ChibiMouth.pout,
      ChibiExpression.yawn => ChibiMouth.yawn,
      ChibiExpression.panic => ChibiMouth.panicOpen,
      ChibiExpression.shocked => ChibiMouth.shocked,
      ChibiExpression.angry => ChibiMouth.angry,
      ChibiExpression.dizzy => ChibiMouth.wavy,
      ChibiExpression.sleepy => ChibiMouth.sleepy,
      ChibiExpression.auto => ChibiMouth.catSmile,
    };
  }

  static Paint _stroke(double w, {Color color = _ink}) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static void _drawBlushHatches(Canvas canvas, {double y = 4.0, double xOff = 68.0}) {
    final p = _stroke(4.2, color: _blush);
    for (final s in const [-1.0, 1.0]) {
      final cx = s * xOff;
      for (int i = -1; i <= 1; i++) {
        final dx = cx + i * 9.0;
        canvas.drawLine(Offset(dx + 3, y - 7), Offset(dx - 3, y + 7), p);
      }
    }
  }

  static void _drawFourPointStar(Canvas canvas, Offset c, double r, Color fill) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final rad = i.isEven ? r : r * 0.36;
      final pt = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(path, _stroke(4.2));
  }

  static void _drawEyesAndFx(Canvas canvas, ChibiExpression expr, double t) {
    const double eyeX = 44.0;
    const double eyeY = -16.0;
    final ink = _stroke(7.0);
    final brow = _stroke(5.2);

    switch (expr) {
      case ChibiExpression.happy:
        // Two joyful curved ^ ^ eyes + rosy blush hatches!
        for (final s in const [-1.0, 1.0]) {
          final p = Path()
            ..moveTo(s * eyeX - 20, eyeY + 8)
            ..quadraticBezierTo(s * eyeX, eyeY - 18, s * eyeX + 20, eyeY + 8);
          canvas.drawPath(p, ink);
        }
        _drawBlushHatches(canvas, y: 8.0);
        // Tiny joyful sparkle at top-right
        _drawFourPointStar(canvas, const Offset(82, -46), 11.0, _gold);

      case ChibiExpression.calm:
      case ChibiExpression.auto:
        // Soft drawn anime open eyes (dot/oval + lash arch) — pure expression marks!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          canvas.drawArc(
            Rect.fromCenter(center: Offset(cx, eyeY + 4), width: 34, height: 24),
            math.pi * 1.12,
            math.pi * 0.76,
            false,
            ink,
          );
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, eyeY + 3), width: 16, height: 22),
            Paint()..color = _ink,
          );
          canvas.drawCircle(
            Offset(cx - 3.5, eyeY - 3.5),
            4.2,
            Paint()..color = Colors.white,
          );
          // Gentle brow
          canvas.drawLine(Offset(cx - 12, eyeY - 24), Offset(cx + 12, eyeY - 26), brow);
        }
        _drawBlushHatches(canvas, y: 12.0, xOff: 66.0);

      case ChibiExpression.winkBlep:
        // Left cheeky > wink + right bright expressive eye + sparkle!
        final wink = Path()
          ..moveTo(-eyeX - 18, eyeY - 8)
          ..lineTo(-eyeX + 16, eyeY + 2)
          ..lineTo(-eyeX - 18, eyeY + 12);
        canvas.drawPath(wink, ink);

        // Right bright eye
        canvas.drawOval(
          Rect.fromCenter(center: Offset(eyeX, eyeY + 1), width: 20, height: 26),
          Paint()..color = _ink,
        );
        canvas.drawCircle(
          const Offset(eyeX - 4, eyeY - 6),
          5.0,
          Paint()..color = Colors.white,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(eyeX, eyeY - 22), width: 28, height: 14),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          brow,
        );
        _drawBlushHatches(canvas, y: 12.0);
        _drawFourPointStar(canvas, const Offset(-82, -44), 11.0, _gold);

      case ChibiExpression.starryFang:
        // Two sparkling 4-point star eyes ★ ★!
        final pulse = 1.0 + math.sin(t * 7.0) * 0.08;
        _drawFourPointStar(canvas, Offset(-eyeX, eyeY), 24.0 * pulse, _gold);
        _drawFourPointStar(canvas, Offset(eyeX, eyeY), 24.0 * pulse, _gold);
        _drawFourPointStar(canvas, const Offset(84, -48), 9.0, _lavender);
        _drawFourPointStar(canvas, const Offset(-84, -46), 8.0, _blush);
        _drawBlushHatches(canvas, y: 14.0);

      case ChibiExpression.smug:
      case ChibiExpression.chill:
        // Classic half-lidded slanty smug eyes + arched cheeky brows!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          // Flat heavy top lid
          canvas.drawLine(Offset(cx - 21, eyeY - 4), Offset(cx + 21, eyeY - 4), ink);
          // Half-visible lavender iris peeking under lid
          canvas.save();
          canvas.clipRect(Rect.fromLTRB(cx - 24, eyeY - 4, cx + 24, eyeY + 20));
          canvas.drawCircle(Offset(cx + 5, eyeY + 2), 11.5, Paint()..color = _lavender);
          canvas.drawCircle(Offset(cx + 5, eyeY + 2), 11.5, _stroke(4.5));
          canvas.drawCircle(Offset(cx + 6, eyeY + 2), 4.8, Paint()..color = _ink);
          canvas.drawCircle(Offset(cx + 1.5, eyeY - 1), 2.8, Paint()..color = Colors.white);
          canvas.restore();
          // Smug asymmetric brow
          final bPath = Path()
            ..moveTo(cx - 18, eyeY - 22 + (s < 0 ? 4 : -4))
            ..quadraticBezierTo(cx, eyeY - 30, cx + 18, eyeY - 22 - (s < 0 ? 4 : -2));
          canvas.drawPath(bPath, brow);
        }

      case ChibiExpression.pout:
        // Furrowed angled brows + round glossy eyes + puffed blush!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          canvas.drawCircle(Offset(cx, eyeY + 2), 13.0, Paint()..color = _ink);
          canvas.drawCircle(Offset(cx - 4, eyeY - 4), 4.5, Paint()..color = Colors.white);
          // Angled pout brow (sloping down toward center)
          canvas.drawLine(
            Offset(cx - s * 16, eyeY - 18),
            Offset(cx + s * 16, eyeY - 28),
            _stroke(5.8),
          );
        }
        _drawBlushHatches(canvas, y: 14.0, xOff: 68.0);

      case ChibiExpression.yawn:
        // Droopy closed curved eyelids + tiny sleepy tear drop!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          final p = Path()
            ..moveTo(cx - 19, eyeY)
            ..quadraticBezierTo(cx, eyeY + 14, cx + 19, eyeY);
          canvas.drawPath(p, ink);
          canvas.drawLine(
            Offset(cx - s * 14, eyeY - 22),
            Offset(cx + s * 14, eyeY - 15),
            brow,
          );
        }
        // Little sleepy tear droplet at right corner
        final tear = Path()
          ..moveTo(eyeX + 26, eyeY + 2)
          ..quadraticBezierTo(eyeX + 35, eyeY + 16, eyeX + 26, eyeY + 20)
          ..quadraticBezierTo(eyeX + 17, eyeY + 16, eyeX + 26, eyeY + 2)
          ..close();
        canvas.drawPath(tear, Paint()..color = _sweatBlue);
        canvas.drawPath(tear, _stroke(3.2));

      case ChibiExpression.panic:
        // Frantic > < squeezed eyes + big manga sweat drop!
        final left = Path()
          ..moveTo(-eyeX - 18, eyeY - 12)
          ..lineTo(-eyeX + 14, eyeY + 1)
          ..lineTo(-eyeX - 18, eyeY + 14);
        final right = Path()
          ..moveTo(eyeX + 18, eyeY - 12)
          ..lineTo(eyeX - 14, eyeY + 1)
          ..lineTo(eyeX + 18, eyeY + 14);
        canvas.drawPath(left, ink);
        canvas.drawPath(right, ink);
        // Anxious upturned brows
        canvas.drawLine(const Offset(-eyeX - 14, eyeY - 22), const Offset(-eyeX + 12, eyeY - 30), brow);
        canvas.drawLine(const Offset(eyeX + 14, eyeY - 22), const Offset(eyeX - 12, eyeY - 30), brow);
        // Manga sweat drop
        final drop = Path()
          ..moveTo(86, -54)
          ..quadraticBezierTo(100, -30, 86, -22)
          ..quadraticBezierTo(72, -30, 86, -54)
          ..close();
        canvas.drawPath(drop, Paint()..color = _sweatBlue);
        canvas.drawPath(drop, _stroke(3.8));

      case ChibiExpression.shocked:
        // Wide concentric shock-ring eyes ◎ ◎ + high surprised brows + !!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          canvas.drawCircle(Offset(cx, eyeY), 20.0, Paint()..color = Colors.white);
          canvas.drawCircle(Offset(cx, eyeY), 20.0, _stroke(5.8));
          canvas.drawCircle(Offset(cx, eyeY), 10.5, _stroke(3.4, color: _lavender));
          canvas.drawCircle(Offset(cx, eyeY), 4.2, Paint()..color = _ink);
          // High arched shocked brows
          final b = Path()
            ..moveTo(cx - 14, eyeY - 29)
            ..quadraticBezierTo(cx, eyeY - 40, cx + 14, eyeY - 29);
          canvas.drawPath(b, brow);
        }
        // Little shock exclamation lines on side!
        canvas.drawLine(const Offset(84, -48), const Offset(88, -22), _stroke(5.2, color: _angryRed));
        canvas.drawCircle(const Offset(89, -12), 3.4, Paint()..color = _angryRed);

      case ChibiExpression.angry:
        // Fierce V-angled angry brows + sharp glaring eyes + classic red anime anger vein 💢!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          // Glaring sharp eye
          canvas.drawLine(Offset(cx - 18, eyeY - 6 + (s > 0 ? 4 : -4)), Offset(cx + 18, eyeY - 6 - (s > 0 ? 4 : -4)), ink);
          canvas.drawCircle(Offset(cx, eyeY + 3), 9.0, Paint()..color = _ink);
          canvas.drawCircle(Offset(cx - 2.5, eyeY), 3.0, Paint()..color = Colors.white);
          // Fierce V-brows
          canvas.drawLine(
            Offset(cx - s * 20, eyeY - 12),
            Offset(cx + s * 18, eyeY - 28),
            _stroke(7.0),
          );
        }
        // Classic anime red anger cross-vein 💢!
        final vp = _stroke(5.2, color: _angryRed);
        const Offset vc = Offset(82, -46);
        final v1 = Path()
          ..moveTo(vc.dx - 11, vc.dy - 3)
          ..quadraticBezierTo(vc.dx - 3, vc.dy - 3, vc.dx - 3, vc.dy - 11);
        final v2 = Path()
          ..moveTo(vc.dx + 11, vc.dy - 3)
          ..quadraticBezierTo(vc.dx + 3, vc.dy - 3, vc.dx + 3, vc.dy - 11);
        final v3 = Path()
          ..moveTo(vc.dx - 11, vc.dy + 3)
          ..quadraticBezierTo(vc.dx - 3, vc.dy + 3, vc.dx - 3, vc.dy + 11);
        final v4 = Path()
          ..moveTo(vc.dx + 11, vc.dy + 3)
          ..quadraticBezierTo(vc.dx + 3, vc.dy + 3, vc.dx + 3, vc.dy + 11);
        canvas.drawPath(v1, vp);
        canvas.drawPath(v2, vp);
        canvas.drawPath(v3, vp);
        canvas.drawPath(v4, vp);

      case ChibiExpression.dizzy:
        // Swirling hand-drawn spiral eyes @ @!
        final spin = t * 5.0;
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          final sp = Path();
          for (int i = 0; i <= 36; i++) {
            final frac = i / 36.0;
            final ang = spin * s + frac * math.pi * 4.5;
            final rad = 2.0 + frac * 18.0;
            final px = cx + math.cos(ang) * rad;
            final py = eyeY + math.sin(ang) * rad;
            if (i == 0) {
              sp.moveTo(px, py);
            } else {
              sp.lineTo(px, py);
            }
          }
          canvas.drawPath(sp, _stroke(5.4));
        }

      case ChibiExpression.sleepy:
        // Peaceful closed curved lids ◡ ◡ + floating pastel z Z!
        for (final s in const [-1.0, 1.0]) {
          final cx = s * eyeX;
          final lid = Path()
            ..moveTo(cx - 19, eyeY - 2)
            ..quadraticBezierTo(cx, eyeY + 14, cx + 19, eyeY - 2);
          canvas.drawPath(lid, ink);
        }
        // Cute hand-drawn Z in corner
        final zp = _stroke(4.8, color: _lavender);
        final zBob = math.sin(t * 2.5) * 4.0;
        final zPath = Path()
          ..moveTo(72, -52 + zBob)
          ..lineTo(94, -52 + zBob)
          ..lineTo(72, -28 + zBob)
          ..lineTo(94, -28 + zBob);
        canvas.drawPath(zPath, zp);
    }
  }

  static void _drawMouth(Canvas canvas, ChibiMouth mouth, double t) {
    const double my = 32.0;
    final ink = _stroke(6.0);

    switch (mouth) {
      case ChibiMouth.catSmile:
      case ChibiMouth.auto:
        // Signature hand-drawn `:3` (ω) cat mouth!
        final p = Path()
          ..moveTo(-22, my - 4)
          ..quadraticBezierTo(-11, my + 12, 0, my - 2)
          ..quadraticBezierTo(11, my + 12, 22, my - 4);
        canvas.drawPath(p, ink);

      case ChibiMouth.happyOpen:
        // Cheerful open `D` anime laugh
        final p = Path()
          ..moveTo(-24, my - 8)
          ..lineTo(24, my - 8)
          ..quadraticBezierTo(20, my + 24, 0, my + 24)
          ..quadraticBezierTo(-20, my + 24, -24, my - 8)
          ..close();
        canvas.drawPath(p, Paint()..color = _mouthFill);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(0, my + 15), width: 26, height: 14),
          math.pi,
          math.pi,
          true,
          Paint()..color = _tongueFill,
        );
        canvas.drawPath(p, ink);

      case ChibiMouth.blep:
        // Playful `:P` sticking-out tongue!
        final line = Path()
          ..moveTo(-22, my - 4)
          ..quadraticBezierTo(0, my + 6, 22, my - 4);
        final tongue = Path()
          ..moveTo(-6, my + 1)
          ..quadraticBezierTo(-6, my + 24, 6, my + 24)
          ..quadraticBezierTo(16, my + 24, 15, my - 1)
          ..close();
        canvas.drawPath(tongue, Paint()..color = _mouthFill);
        canvas.drawPath(tongue, _stroke(5.0));
        canvas.drawPath(line, ink);

      case ChibiMouth.fangGrin:
        // Excited grin with cute white anime cat fang!
        final p = Path()
          ..moveTo(-24, my - 7)
          ..lineTo(24, my - 7)
          ..quadraticBezierTo(20, my + 22, 0, my + 22)
          ..quadraticBezierTo(-20, my + 22, -24, my - 7)
          ..close();
        canvas.drawPath(p, Paint()..color = _mouthFill);
        final fang = Path()
          ..moveTo(6, my - 7)
          ..lineTo(13, my + 6)
          ..lineTo(18, my - 7)
          ..close();
        canvas.drawPath(fang, Paint()..color = Colors.white);
        canvas.drawPath(p, ink);
        canvas.drawPath(fang, _stroke(3.6));

      case ChibiMouth.smug:
        // Crooked cheeky smirk!
        final p = Path()
          ..moveTo(-22, my + 4)
          ..quadraticBezierTo(4, my + 10, 24, my - 10);
        canvas.drawPath(p, ink);

      case ChibiMouth.pout:
        // Cute puffy pout curve ︵
        final p = Path()
          ..moveTo(-16, my + 6)
          ..quadraticBezierTo(0, my - 10, 16, my + 6);
        canvas.drawPath(p, ink);

      case ChibiMouth.oh:
        // Cute round `*o*` mouth!
        final r = Rect.fromCenter(center: Offset(0, my + 4), width: 22, height: 26);
        canvas.drawOval(r, Paint()..color = _mouthFill);
        canvas.drawOval(r, ink);

      case ChibiMouth.yawn:
        // Wide tall sleepy yawn!
        final r = Rect.fromCenter(center: Offset(0, my + 6), width: 28, height: 34);
        canvas.drawOval(r, Paint()..color = _mouthFill);
        canvas.drawOval(r, ink);

      case ChibiMouth.sleepy:
        // Tiny peaceful sleepy oval
        final r = Rect.fromCenter(center: Offset(0, my + 4), width: 14, height: 12);
        canvas.drawOval(r, Paint()..color = _tongueFill);
        canvas.drawOval(r, _stroke(4.8));

      case ChibiMouth.wavy:
        // Wobbly dizzy squiggle `~`
        final p = Path()
          ..moveTo(-24, my + 4)
          ..quadraticBezierTo(-12, my - 8, 0, my + 4)
          ..quadraticBezierTo(12, my + 16, 24, my + 4);
        canvas.drawPath(p, ink);

      case ChibiMouth.panicOpen:
        // Frantic trembling open mouth!
        final wobble = math.sin(t * 24.0) * 3.0;
        final r = Rect.fromCenter(
          center: Offset(0, my + 6),
          width: 34 + wobble,
          height: 28 - wobble * 0.5,
        );
        canvas.drawOval(r, Paint()..color = _mouthFill);
        canvas.drawOval(r, ink);

      case ChibiMouth.shocked:
        // Classic anime shocked `Д` / jagged gasp mouth!
        final p = Path()
          ..moveTo(-22, my + 16)
          ..quadraticBezierTo(-18, my - 12, 0, my - 12)
          ..quadraticBezierTo(18, my - 12, 22, my + 16)
          ..quadraticBezierTo(10, my + 8, 0, my + 14)
          ..quadraticBezierTo(-10, my + 8, -22, my + 16)
          ..close();
        canvas.drawPath(p, Paint()..color = _mouthFill);
        canvas.drawPath(p, ink);

      case ChibiMouth.angry:
        // Fierce angry shouting/grit mouth!
        final p = Path()
          ..moveTo(-24, my + 12)
          ..quadraticBezierTo(-14, my - 10, 0, my - 10)
          ..quadraticBezierTo(14, my - 10, 24, my + 12)
          ..lineTo(-24, my + 12)
          ..close();
        canvas.drawPath(p, Paint()..color = _mouthFill);
        // Crisp white clenched tooth line inside top
        canvas.drawLine(Offset(-14, my - 1), Offset(14, my - 1), _stroke(4.2, color: Colors.white));
        canvas.drawPath(p, ink);
    }
  }
}
