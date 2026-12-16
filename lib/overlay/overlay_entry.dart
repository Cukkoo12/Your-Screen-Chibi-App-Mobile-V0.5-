import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/chibi_character.dart';
import '../models/chibi_state.dart';
import '../widgets/chibi_avatar.dart';
import '../widgets/cutscene_stage.dart';
import '../widgets/elevator_dock_stage.dart';

/// Launches the transparent floating Flutter widget rendered by
/// Android's ChibiOverlayService directly on the phone's main screen & apps.
void runOverlayApp() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _OverlayChibiHost(),
    ),
  );
}

class _OverlayChibiHost extends StatefulWidget {
  const _OverlayChibiHost();

  @override
  State<_OverlayChibiHost> createState() => _OverlayChibiHostState();
}

class _OverlayChibiHostState extends State<_OverlayChibiHost> {
  static const MethodChannel _channel = MethodChannel(
    'com.yourscreenchibi/overlay',
  );

  final ChibiCharacterPack _pack = ChibiCharacterRegistry.activePack;
  final math.Random _rng = math.Random();

  // Live grounded locomotion & interaction state
  String _behavior = 'idle'; // idle (4-Side Look) | walk (90°/270°) | run (90°/270°) | sit | hop | wave
  bool _isHeld = false;
  HoldZone _holdZone = HoldZone.none;
  bool _isFalling = false;
  bool _airborneFromUserRelease = false;
  double _lastReleaseSpeed = 0.0;
  bool _facingRight = true;
  double _dragTilt = 0.0;
  double _scale = 1.0;
  int _gravityQuarterTurns = 0; // 0=Bottom, 1=Left, 2=Top, 3=Right (physical phone tilt!)
  int _squashTrigger = 0;
  int _tapTrigger = 0;

  MusicMoodSetting _musicSetting = MusicMoodSetting.auto;
  bool _systemMusicPlaying = false;
  bool _isCharging = false;
  bool _manualChargingDemo = false;
  bool _manualLowBatteryDemo = false;

  // Phone activity context state (Video Watching / Game Cheering)
  String _contextSetting = 'auto'; // auto | normal | video | game
  String _detectedAppContext = 'normal'; // normal | video | game

  // Context-aware randomized expression + independent mouth state:
  // Naturally mixes eyes/brows with different compatible mouth expressions on user
  // actions (tap, grab, toss/airborne, land, shake, music, video/game) & roaming,
  // and keeps BOTH locked across 0° Front, 90° Right, 270° Left, AND while airborne!
  ChibiExpression _activeExpression = ChibiExpression.calm;
  ChibiMouth _activeMouth = ChibiMouth.catSmile;

  // Annoyance / Anger buildup when tapped repeatedly or shaken back & forth while held!
  final List<DateTime> _recentTaps = [];
  final List<DateTime> _recentDragFlips = [];
  int _lastDragVxSign = 0;
  bool _isAngry = false;

  bool _isDizzy = false;
  bool _isGroundSplat = false;
  bool _isRoofSplat = false;
  bool _isFallingSplat = false;
  bool _isWallSplat = false;
  bool _isWallSlide = false;
  bool _isWallSlideCrumple = false;
  bool _isHappyTap = false;
  bool _isWavingTrigger = false;
  String? _speechBubble;

  Timer? _dizzyTimer;
  Timer? _splatTimer;
  Timer? _angryTimer;
  Timer? _tapTimer;
  Timer? _waveTimer;
  Timer? _speechTimer;
  Timer? _expressionCycleTimer;

  // Cutscene (Stage Mode) state
  CutsceneType _activeCutscene = CutsceneType.none;
  double _cutsceneStartX = 0.5;
  String _uninstalledAppName = 'Old App';
  Uint8List? _uninstalledAppIcon;
  double _uninstalledAppStartX = 0.44;
  double _uninstalledAppStartY = 0.20;
  String _targetLabel = 'High Note!';
  double _targetNormX = 0.52;
  double _targetNormY = 0.30;

  // Ground-level side-rail elevator dock state (press button -> run back -> plate slides out -> step on)
  bool _elevatorDockActive = false;
  bool _elevatorEdgeLeft = true;
  String _elevatorDockPhase = 'press_button';
  double _elevatorDockProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler(_handleNativeCall);
    _setFace(_pickRandom(const [
      ChibiExpression.calm,
      ChibiExpression.happy,
      ChibiExpression.winkBlep,
      ChibiExpression.starryFang,
      ChibiExpression.smug,
    ]));
    _scheduleNextRoamExpression();
  }

  @override
  void dispose() {
    _dizzyTimer?.cancel();
    _splatTimer?.cancel();
    _angryTimer?.cancel();
    _tapTimer?.cancel();
    _waveTimer?.cancel();
    _speechTimer?.cancel();
    _expressionCycleTimer?.cancel();
    super.dispose();
  }

  String get _effectiveAppContext =>
      _contextSetting == 'auto' ? _detectedAppContext : _contextSetting;

  void _triggerAngryBurst(String speech, {int durationMs = 3600}) {
    _angryTimer?.cancel();
    _isAngry = true;
    _setFace(
      ChibiExpression.angry,
      mouthPool: const [
        ChibiMouth.angry,
        ChibiMouth.angry,
        ChibiMouth.pout,
        ChibiMouth.panicOpen,
      ],
    );
    _showSpeech(speech, seconds: 3);
    _angryTimer = Timer(Duration(milliseconds: durationMs), () {
      if (!mounted) return;
      setState(() => _isAngry = false);
      if (!_isHeld && !_isFalling) {
        _scheduleNextRoamExpression(delayMs: 2200);
      }
    });
  }

  T _pickRandom<T>(List<T> pool) => pool[_rng.nextInt(pool.length)];

  /// Sets an eye/brow expression paired with a randomized compatible mouth expression!
  void _setFace(ChibiExpression expr, {List<ChibiMouth>? mouthPool}) {
    _activeExpression = expr;
    final pool = mouthPool ?? expr.compatibleMouths;
    _activeMouth = _pickRandom(pool);
  }

  /// Schedules the next natural randomized roaming expression & mouth mix.
  /// Never interrupts while held, airborne, dizzy, or in an active tap/cutscene reaction!
  void _scheduleNextRoamExpression({int? delayMs}) {
    _expressionCycleTimer?.cancel();
    final ms = delayMs ?? (3800 + _rng.nextInt(3800)); // 3.8s–7.6s natural variety
    _expressionCycleTimer = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      if (_isHeld ||
          _isFalling ||
          _isDizzy ||
          _isAngry ||
          _isHappyTap ||
          _activeCutscene != CutsceneType.none) {
        // Keep BOTH eye expression AND mouth locked while held, angry, or airborne!
        _scheduleNextRoamExpression(delayMs: 1400);
        return;
      }
      setState(() {
        // 30% chance: keep current eyes and playfully switch to another compatible mouth!
        if (_rng.nextDouble() < 0.30 && _activeExpression != ChibiExpression.auto) {
          _activeMouth = _pickRandom(_activeExpression.compatibleMouths);
        } else {
          _setFace(_pickContextualRoamExpression());
        }
      });
      _scheduleNextRoamExpression();
    });
  }

  ChibiExpression _pickContextualRoamExpression() {
    if (_isAngry) return ChibiExpression.angry;
    if (_manualLowBatteryDemo) return ChibiExpression.sleepy;
    if (_manualChargingDemo) return ChibiExpression.starryFang;
    if (_effectiveAppContext == 'video') {
      return _pickRandom(const [
        ChibiExpression.calm,
        ChibiExpression.starryFang,
        ChibiExpression.happy,
        ChibiExpression.chill,
        ChibiExpression.winkBlep,
      ]);
    }
    if (_effectiveAppContext == 'game') {
      return _pickRandom(const [
        ChibiExpression.starryFang,
        ChibiExpression.happy,
        ChibiExpression.winkBlep,
        ChibiExpression.smug,
      ]);
    }
    if (_systemMusicPlaying ||
        _musicSetting == MusicMoodSetting.upbeat ||
        _musicSetting == MusicMoodSetting.hype ||
        _musicSetting == MusicMoodSetting.chill) {
      return _pickRandom(const [
        ChibiExpression.starryFang,
        ChibiExpression.happy,
        ChibiExpression.winkBlep,
        ChibiExpression.smug,
        ChibiExpression.chill,
      ]);
    }
    if (_behavior == 'sit') {
      return _pickRandom(const [
        ChibiExpression.calm,
        ChibiExpression.chill,
        ChibiExpression.smug,
        ChibiExpression.winkBlep,
        ChibiExpression.yawn,
        ChibiExpression.happy,
      ]);
    }
    if (_behavior == 'wave') {
      return _pickRandom(const [
        ChibiExpression.happy,
        ChibiExpression.winkBlep,
        ChibiExpression.starryFang,
      ]);
    }
    if (_behavior == 'run') {
      return _pickRandom(const [
        ChibiExpression.happy,
        ChibiExpression.starryFang,
        ChibiExpression.smug,
        ChibiExpression.winkBlep,
        ChibiExpression.calm,
      ]);
    }
    // Natural roaming & 4-side looking around (also works seamlessly on 90° Right & 270° Left!)
    return _pickRandom(const [
      ChibiExpression.calm,
      ChibiExpression.calm,
      ChibiExpression.happy,
      ChibiExpression.happy,
      ChibiExpression.winkBlep,
      ChibiExpression.smug,
      ChibiExpression.starryFang,
      ChibiExpression.chill,
      ChibiExpression.pout,
      ChibiExpression.yawn,
    ]);
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    final args = call.arguments as Map<dynamic, dynamic>?;
    switch (call.method) {
      case 'onBehaviorState':
        final nextBehavior = (args?['behavior'] as String?) ?? 'idle';
        final nextFacing = (args?['facingRight'] as bool?) ?? true;
        final behaviorChanged = nextBehavior != _behavior;
        setState(() {
          _behavior = nextBehavior;
          _facingRight = nextFacing;
          if (_behavior == 'hop') {
            _isFalling = true;
            _airborneFromUserRelease = false;
            // Keep her active eye+mouth expression throughout the entire airborne hop!
            if (_activeExpression == ChibiExpression.auto && !_isHeld && !_isDizzy) {
              _setFace(_pickRandom(const [
                ChibiExpression.happy,
                ChibiExpression.starryFang,
                ChibiExpression.winkBlep,
              ]));
            }
          } else if (behaviorChanged && !_isHeld && !_isFalling && !_isDizzy && !_isHappyTap) {
            // Keep eye+mouth expression seamlessly across 90°/270° turns; occasionally refresh on new behavior!
            if (_rng.nextDouble() < 0.45) {
              _setFace(_pickContextualRoamExpression());
            }
          }
        });
      case 'onScale':
        setState(() {
          _scale = (args?['scale'] as num?)?.toDouble() ?? 1.0;
        });
      case 'onActivityLevel':
        final level = (args?['level'] as String?) ?? 'lively';
        setState(() {
          _setFace(
            level == 'hyper'
                ? ChibiExpression.starryFang
                : (level == 'chill' ? ChibiExpression.chill : ChibiExpression.happy),
          );
          _showSpeech(
            level == 'hyper'
                ? 'Zoomies! ⚡'
                : (level == 'chill' ? 'Relaxing~' : 'Let\'s roam!'),
          );
        });
        _scheduleNextRoamExpression(delayMs: 3200);
      case 'onDragState':
        final held = (args?['held'] as bool?) ?? false;
        final vx = (args?['vx'] as num?)?.toDouble() ?? 0.0;
        final zoneKey = args?['holdZone'] as String?;
        final parsedZone = held ? HoldZone.fromKey(zoneKey) : HoldZone.none;
        final wasHeld = _isHeld;
        setState(() {
          _isHeld = held;
          _holdZone = parsedZone;
          _isFalling = !held;
          _dragTilt = held ? (-vx * 0.022).clamp(-0.45, 0.45) : 0.0;

          if (held && !wasHeld) {
            // User grabbed Melo -> randomized eyes + mouth reaction based on grabbed body part!
            _splatTimer?.cancel();
            if (_isGroundSplat ||
                _isRoofSplat ||
                _isFallingSplat ||
                _isWallSplat ||
                _isWallSlide ||
                _isWallSlideCrumple) {
              _isGroundSplat = false;
              _isRoofSplat = false;
              _isFallingSplat = false;
              _isWallSplat = false;
              _isWallSlide = false;
              _isWallSlideCrumple = false;
              _channel.invokeMethod('setPausedForMood', {'paused': false});
            }
            _airborneFromUserRelease = false;
            _recentDragFlips.clear();
            _lastDragVxSign = 0;
            _expressionCycleTimer?.cancel();
            final grabbedExpr = switch (parsedZone) {
              HoldZone.leftLeg || HoldZone.rightLeg => _pickRandom(const [
                  ChibiExpression.panic,
                  ChibiExpression.shocked,
                  ChibiExpression.angry,
                ]),
              HoldZone.head => _pickRandom(const [
                  ChibiExpression.shocked,
                  ChibiExpression.angry,
                  ChibiExpression.pout,
                  ChibiExpression.panic,
                ]),
              _ => _pickRandom(const [
                  ChibiExpression.panic,
                  ChibiExpression.panic,
                  ChibiExpression.shocked,
                  ChibiExpression.angry,
                ]),
            };
            _setFace(grabbedExpr);
            final line = switch (_activeExpression) {
              ChibiExpression.angry => 'Hey!! Put me down!! 💢',
              ChibiExpression.shocked => 'W-Whoa?!',
              _ => switch (parsedZone) {
                  HoldZone.leftHand || HoldZone.rightHand => 'Hey! My hand!! 💦',
                  HoldZone.leftLeg || HoldZone.rightLeg => 'Whoa! Upside down!! 💦',
                  HoldZone.head => 'Eek! My ears!!',
                  _ => 'Put me down~! 💦',
                },
            };
            _showSpeech(line);
          } else if (held && wasHeld) {
            // Track vigorous shaking while held -> triggers Angry reaction (Scenario #5 / K6)!
            final sign = vx > 12.0 ? 1 : (vx < -12.0 ? -1 : 0);
            if (sign != 0 && _lastDragVxSign != 0 && sign != _lastDragVxSign) {
              final now = DateTime.now();
              _recentDragFlips.add(now);
              _recentDragFlips.removeWhere(
                (ts) => now.difference(ts).inMilliseconds > 1800,
              );
              if (_recentDragFlips.length >= 4 && !_isAngry) {
                _recentDragFlips.clear();
                _triggerAngryBurst('Hey!! Stop shaking me!! 💢', durationMs: 4200);
              }
            }
            if (sign != 0) _lastDragVxSign = sign;
          } else if (!held && wasHeld) {
            // While held she can show any emotion; once falling/flying up or down,
            // switch strictly to ONLY `>.<` (panic) or `@_@` (dizzy)!
            _airborneFromUserRelease = true;
            _lastReleaseSpeed = vx.abs();
            _recentDragFlips.clear();
            _lastDragVxSign = 0;
            _expressionCycleTimer?.cancel();
            _setFace(
              _pickRandom(const [
                ChibiExpression.panic,
                ChibiExpression.dizzy,
              ]),
              mouthPool: const [
                ChibiMouth.wavy,
                ChibiMouth.panicOpen,
              ],
            );
          }
        });
      case 'onWave':
        _waveTimer?.cancel();
        setState(() {
          _isWavingTrigger = true;
          _setFace(_pickRandom(const [
            ChibiExpression.happy,
            ChibiExpression.winkBlep,
            ChibiExpression.starryFang,
          ]));
          _showSpeech('Hi there! 👋', seconds: 3);
        });
        _waveTimer = Timer(const Duration(milliseconds: 4100), () {
          if (mounted) {
            setState(() => _isWavingTrigger = false);
            _scheduleNextRoamExpression();
          }
        });
      case 'onLanded':
        final landedAfterRelease = _airborneFromUserRelease;
        final hardToss = _lastReleaseSpeed > 750.0;
        setState(() {
          _isFalling = false;
          _isFallingSplat = false;
          _isRoofSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isHeld = false;
          _holdZone = HoldZone.none;
          _airborneFromUserRelease = false;
          _lastReleaseSpeed = 0.0;
          if (_behavior == 'hop') _behavior = 'idle';
          _squashTrigger++;

          if (landedAfterRelease) {
            // Expressive randomized eyes + mouth reaction after being dropped/tossed!
            _setFace(
              hardToss
                  ? _pickRandom(const [
                      ChibiExpression.angry,
                      ChibiExpression.dizzy,
                      ChibiExpression.shocked,
                      ChibiExpression.pout,
                    ])
                  : _pickRandom(const [
                      ChibiExpression.pout,
                      ChibiExpression.smug,
                      ChibiExpression.winkBlep,
                      ChibiExpression.happy,
                    ]),
            );
            if (_activeExpression == ChibiExpression.angry) {
              _showSpeech('Hey! Watch it!! 💢', seconds: 2);
            } else if (_activeExpression == ChibiExpression.pout) {
              _showSpeech('Hmph~!', seconds: 2);
            }
          }
        });
        _scheduleNextRoamExpression(delayMs: landedAfterRelease ? 2800 : 3800);
      case 'onTap':
        _tapTimer?.cancel();
        final now = DateTime.now();
        _recentTaps.add(now);
        _recentTaps.removeWhere(
          (ts) => now.difference(ts).inMilliseconds > 4000,
        );
        if (_recentTaps.length >= 4) {
          // Repeated rapid poking makes Melo genuinely angry (Scenario #5 / K6)!
          _recentTaps.clear();
          setState(() {
            _isHappyTap = false;
            _tapTrigger++;
            _squashTrigger++;
            _triggerAngryBurst('Hey!! Stop poking me!! 💢');
          });
          break;
        }
        final tapExpr = _pickRandom(const [
          ChibiExpression.happy,
          ChibiExpression.winkBlep,
          ChibiExpression.starryFang,
          ChibiExpression.smug,
          ChibiExpression.shocked,
          ChibiExpression.pout,
          ChibiExpression.calm,
        ]);
        setState(() {
          _isHappyTap = true;
          _setFace(tapExpr);
          _tapTrigger++;
          _squashTrigger++;
          final tapSpeech = switch (_activeMouth) {
            ChibiMouth.blep => 'Blep~ :P',
            ChibiMouth.fangGrin => 'Heheh~ ★',
            ChibiMouth.pout => 'Hmph~!',
            ChibiMouth.shocked || ChibiMouth.oh => 'Ooh?!',
            ChibiMouth.smug => 'Heheh~',
            _ => switch (tapExpr) {
                ChibiExpression.shocked => 'Eek?!',
                ChibiExpression.starryFang => 'Ooh! ★',
                _ => 'Hehe~ ♪',
              },
          };
          _showSpeech(tapSpeech);
        });
        _tapTimer = Timer(const Duration(milliseconds: 1600), () {
          if (mounted) {
            setState(() => _isHappyTap = false);
            _scheduleNextRoamExpression(delayMs: 2600);
          }
        });
      case 'onAirborneTumble':
        final reason = (args?['reason'] as String?) ?? 'shake';
        final vx = (args?['vx'] as num?)?.toDouble() ?? 0.0;
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isDizzy = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isFalling = true;
          _behavior = 'tumble';
          _dragTilt = (-vx * 0.0005).clamp(-0.42, 0.42);
          _expressionCycleTimer?.cancel();
          _setFace(
            _pickRandom(const [
              ChibiExpression.panic,
              ChibiExpression.dizzy,
            ]),
            mouthPool: const [
              ChibiMouth.wavy,
              ChibiMouth.panicOpen,
            ],
          );
          _showSpeech(
            switch (reason) {
              'rotation' => 'Whoa!! Screen flipped!! >.<',
              'keyboard' => 'Eek!! Keyboard!! >.<',
              'keyboard_drop' => 'Whoa!! Falling!! >.<',
              'wall_fling' => 'Waaah!! Across!! >.<',
              _ => _activeExpression == ChibiExpression.dizzy
                  ? 'Spinning!! @_@'
                  : 'Waaah!! >.<',
            },
            seconds: 2,
          );
        });
      case 'onRoofSplat':
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isDizzy = false;
          _isFalling = false;
          _isGroundSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isRoofSplat = true;
          _squashTrigger++;
          _setFace(ChibiExpression.panic, mouthPool: const [ChibiMouth.wavy]);
          _showSpeech('BONK!! >.<', seconds: 2);
        });
      case 'onFallingSplat':
        final preserveFace = (args?['preserveExpression'] as bool?) ?? false;
        final reason = (args?['reason'] as String?) ?? '';
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isDizzy = false;
          _isFalling = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isFallingSplat = true;
          if (!preserveFace ||
              (_activeExpression != ChibiExpression.panic &&
                  _activeExpression != ChibiExpression.dizzy)) {
            _setFace(
              _pickRandom(const [
                ChibiExpression.panic,
                ChibiExpression.dizzy,
              ]),
              mouthPool: const [ChibiMouth.wavy, ChibiMouth.panicOpen],
            );
            if (!preserveFace) {
              _showSpeech(
                switch (reason) {
                  'rotation' || 'gravity_turn' => 'Whoa!! Gravity flipped!! >.<',
                  'keyboard_drop' => 'Whoa!! Falling!! >.<',
                  'shake' => _activeExpression == ChibiExpression.dizzy
                      ? 'So dizzy!! @_@'
                      : 'Waaah!! >.<',
                  _ => 'Waaah!! >.<',
                },
                seconds: 2,
              );
            }
          }
        });
      case 'onGroundSplat':
        final reason = (args?['reason'] as String?) ?? 'slam';
        final durationMs = (args?['durationMs'] as num?)?.toInt() ?? 2600;
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        // After keyboard roof-bonk -> fall -> floor slam, always land in classic dizzy (@_@)!
        final useDizzy = reason == 'keyboard'
            ? true
            : (reason == 'shake' ? _rng.nextDouble() < 0.62 : _rng.nextBool());
        setState(() {
          _isFalling = false;
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isDizzy = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isGroundSplat = true;
          _airborneFromUserRelease = false;
          _lastReleaseSpeed = 0.0;
          _dragTilt = 0.0;
          _behavior = 'idle';
          _squashTrigger++;
          if (useDizzy) {
            _setFace(ChibiExpression.dizzy, mouthPool: const [ChibiMouth.wavy]);
            _showSpeech(
              _pickRandom(const ['So dizzy~ @_@', 'Spinning~ @_@', 'Whoa~ @_@']),
              seconds: 3,
            );
          } else {
            _setFace(
              ChibiExpression.panic,
              mouthPool: const [ChibiMouth.wavy, ChibiMouth.pout],
            );
            _showSpeech(
              _pickRandom(const ['Ow~ >.<', 'Oof!! >.<', 'Ouch~ >.<']),
              seconds: 3,
            );
          }
        });
        _channel.invokeMethod('setPausedForMood', {'paused': true});
        _splatTimer = Timer(Duration(milliseconds: durationMs), () {
          if (!mounted) return;
          setState(() {
            _isGroundSplat = false;
            _setFace(_pickRandom(const [
              ChibiExpression.pout,
              ChibiExpression.angry,
              ChibiExpression.calm,
            ]));
          });
          _channel.invokeMethod('setPausedForMood', {'paused': false});
          _scheduleNextRoamExpression(delayMs: 2600);
        });
      case 'onWallSplat':
        final sideLeft = (args?['sideLeft'] as bool?) ?? false;
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isFalling = false;
          _isDizzy = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isWallSplat = true;
          _facingRight = !sideLeft; // pressed face-first into the wall she slammed!
          _squashTrigger++;
          _setFace(ChibiExpression.panic, mouthPool: const [ChibiMouth.wavy]);
          _showSpeech(
            _pickRandom(const ['SPLAT!! >.<', 'BONK!! >.<', 'Smushed!! >.<']),
            seconds: 2,
          );
        });
      case 'onWallSlide':
        final sideLeft = (args?['sideLeft'] as bool?) ?? false;
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isFalling = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlideCrumple = false;
          _isWallSlide = true;
          _facingRight = !sideLeft;
          _setFace(
            _rng.nextBool() ? ChibiExpression.panic : ChibiExpression.dizzy,
            mouthPool: const [ChibiMouth.wavy],
          );
          _showSpeech(
            _pickRandom(const ['Squeak... >.<', 'Slipping~ >.<', 'Slowly falling~']),
            seconds: 3,
          );
        });
      case 'onWallSlideCrumple':
        final sideLeft = (args?['sideLeft'] as bool?) ?? false;
        final durationMs = (args?['durationMs'] as num?)?.toInt() ?? 3000;
        _splatTimer?.cancel();
        _dizzyTimer?.cancel();
        setState(() {
          _isHeld = false;
          _holdZone = HoldZone.none;
          _isFalling = false;
          _isDizzy = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = true;
          _airborneFromUserRelease = false;
          _lastReleaseSpeed = 0.0;
          _dragTilt = 0.0;
          _behavior = 'idle';
          // Back leans against the wall she slid down; splayed legs extend into the open screen!
          _facingRight = sideLeft;
          _squashTrigger++;
          if (_rng.nextDouble() < 0.6) {
            _setFace(ChibiExpression.dizzy, mouthPool: const [ChibiMouth.wavy]);
            _showSpeech(
              _pickRandom(const ['Slumped... @_@', 'Haaah... @_@', 'My soul left~ @_@']),
              seconds: 3,
            );
          } else {
            _setFace(ChibiExpression.panic, mouthPool: const [ChibiMouth.wavy]);
            _showSpeech(
              _pickRandom(const ['Slid all the way~ >.<', 'Oof... tired~ >.<']),
              seconds: 3,
            );
          }
        });
        _channel.invokeMethod('setPausedForMood', {'paused': true});
        _splatTimer = Timer(Duration(milliseconds: durationMs), () {
          if (!mounted) return;
          setState(() {
            _isWallSlideCrumple = false;
            _setFace(_pickRandom(const [
              ChibiExpression.pout,
              ChibiExpression.angry,
              ChibiExpression.calm,
            ]));
          });
          _channel.invokeMethod('setPausedForMood', {'paused': false});
          _scheduleNextRoamExpression(delayMs: 2600);
        });
      case 'onShake':
        _dizzyTimer?.cancel();
        setState(() {
          _isDizzy = true;
          _setFace(ChibiExpression.dizzy);
          _showSpeech('So dizzy~ @.@', seconds: 3);
        });
        _channel.invokeMethod('setPausedForMood', {'paused': true});
        _dizzyTimer = Timer(const Duration(milliseconds: 3400), () {
          if (!mounted) return;
          setState(() {
            _isDizzy = false;
            _setFace(_pickRandom(const [
              ChibiExpression.angry,
              ChibiExpression.pout,
              ChibiExpression.shocked,
            ]));
          });
          _channel.invokeMethod('setPausedForMood', {'paused': false});
          _scheduleNextRoamExpression(delayMs: 2600);
        });
      case 'onBattery':
        final level = (args?['level'] as num?)?.toInt() ?? 100;
        final charging = (args?['isCharging'] as bool?) ?? false;
        final isDemo = (args?['isDemo'] as bool?) ?? false;
        final wasCharging = _isCharging;
        setState(() {
          _isCharging = charging;
          if (isDemo) {
            _manualChargingDemo = charging;
            _manualLowBatteryDemo = !charging && level <= 20;
            if (charging) {
              _setFace(ChibiExpression.starryFang);
            } else if (level <= 20) {
              _setFace(ChibiExpression.sleepy);
            }
          }
          if (charging && !wasCharging && isDemo) {
            _showSpeech('Power UP! ⚡', seconds: 3);
          } else if (level <= 20 && !charging && isDemo) {
            _showSpeech('Sleepy... Zzz', seconds: 3);
          }
        });
      case 'onSystemMusic':
        final playing = (args?['isPlaying'] as bool?) ?? false;
        setState(() {
          _systemMusicPlaying = playing;
          if (playing && _musicSetting == MusicMoodSetting.auto) {
            _setFace(_pickRandom(const [
              ChibiExpression.starryFang,
              ChibiExpression.happy,
              ChibiExpression.winkBlep,
            ]));
            _showSpeech('Jamming! 🎵');
          }
        });
      case 'setMusicMood':
        final moodKey = args?['mood'] as String?;
        final parsed = MusicMoodSetting.fromKey(moodKey);
        setState(() {
          _musicSetting = parsed;
          _setFace(_pickContextualRoamExpression());
          _showSpeech('Mood: ${parsed.label}');
        });
      case 'setContextMode':
        final mode = (args?['mode'] as String?) ?? 'auto';
        setState(() {
          _contextSetting = mode;
          _applyContextReaction();
        });
      case 'onAppContext':
        final detected = (args?['context'] as String?) ?? 'normal';
        if (detected != _detectedAppContext) {
          setState(() {
            _detectedAppContext = detected;
            if (_contextSetting == 'auto') {
              _applyContextReaction();
            }
          });
        }
      case 'onElevatorDock':
        final active = (args?['active'] as bool?) ?? false;
        final edgeLeft = (args?['edgeLeft'] as bool?) ?? _elevatorEdgeLeft;
        final phase = (args?['phase'] as String?) ?? 'press_button';
        final progress = (args?['progress'] as num?)?.toDouble() ?? 0.0;
        final phaseChanged = !_elevatorDockActive || _elevatorDockPhase != phase;
        setState(() {
          _elevatorDockActive = active;
          _elevatorEdgeLeft = edgeLeft;
          _elevatorDockPhase = phase;
          _elevatorDockProgress = progress.clamp(0.0, 1.0);
          if (active && phaseChanged) {
            if (phase == 'press_button') {
              _showSpeech('Beep! ♪', seconds: 2);
            } else if (phase == 'step_on') {
              _showSpeech('Going up~ ✨', seconds: 2);
            }
          }
        });
      case 'onGravityOrientation':
        final qt = ((args?['quarterTurns'] as num?)?.toInt() ?? 0) % 4;
        if (qt != _gravityQuarterTurns) {
          _splatTimer?.cancel();
          _dizzyTimer?.cancel();
          setState(() {
            _gravityQuarterTurns = qt;
            _isGroundSplat = false;
            _isRoofSplat = false;
            _isWallSplat = false;
            _isWallSlide = false;
            _isWallSlideCrumple = false;
            _isDizzy = false;
          });
        }
      case 'resetMood':
        _dizzyTimer?.cancel();
        _splatTimer?.cancel();
        _angryTimer?.cancel();
        setState(() {
          _gravityQuarterTurns = 0;
          _isDizzy = false;
          _isGroundSplat = false;
          _isRoofSplat = false;
          _isFallingSplat = false;
          _isWallSplat = false;
          _isWallSlide = false;
          _isWallSlideCrumple = false;
          _isAngry = false;
          _isCharging = false;
          _manualChargingDemo = false;
          _manualLowBatteryDemo = false;
          _elevatorDockActive = false;
          _contextSetting = 'auto';
          _musicSetting = MusicMoodSetting.auto;
          _setFace(_pickContextualRoamExpression());
          _behavior = 'idle';
          _showSpeech('Ready to roam! ✨');
        });
        _channel.invokeMethod('setPausedForMood', {'paused': false});
        _scheduleNextRoamExpression();
      case 'onCutscene':
        final typeStr = args?['type'] as String? ?? '';
        final startX = (args?['startNormalizedX'] as num?)?.toDouble() ?? 0.5;
        setState(() {
          _cutsceneStartX = startX;
          if (typeStr == 'app_uninstall') {
            _uninstalledAppName = (args?['appName'] as String?) ?? 'Old App';
            final rawBytes = args?['iconBytes'];
            _uninstalledAppIcon = rawBytes is Uint8List ? rawBytes : null;
            _uninstalledAppStartX =
                (args?['startAppNormX'] as num?)?.toDouble() ?? 0.44;
            _uninstalledAppStartY =
                (args?['startAppNormY'] as num?)?.toDouble() ?? 0.20;
            _activeCutscene = CutsceneType.appUninstall;
          } else if (typeStr == 'platform_climb') {
            _targetLabel = (args?['targetLabel'] as String?) ?? 'High Note!';
            _targetNormX =
                (args?['targetNormalizedX'] as num?)?.toDouble() ?? 0.52;
            _targetNormY =
                (args?['targetNormalizedY'] as num?)?.toDouble() ?? 0.30;
            _activeCutscene = CutsceneType.platformClimb;
          }
        });
    }
    return true;
  }

  void _showSpeech(String text, {int seconds = 2}) {
    _speechTimer?.cancel();
    _speechBubble = text;
    _speechTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) setState(() => _speechBubble = null);
    });
  }

  void _applyContextReaction() {
    final ctx = _effectiveAppContext;
    if (ctx == 'video') {
      _setFace(
        _pickRandom(const [
          ChibiExpression.calm,
          ChibiExpression.starryFang,
          ChibiExpression.happy,
        ]),
      );
      _showSpeech(
        _pickRandom(const [
          'Ooh~ watching! 🍿',
          'Good part! 🎬',
          'Shh~ movie time!',
        ]),
        seconds: 3,
      );
    } else if (ctx == 'game') {
      _setFace(
        _pickRandom(const [
          ChibiExpression.starryFang,
          ChibiExpression.happy,
          ChibiExpression.winkBlep,
        ]),
      );
      _showSpeech(
        _pickRandom(const [
          'You got this!! ⭐',
          'Let\'s gooo!! 💪',
          'Nice play! 💜',
          'GG!! 🏆',
        ]),
        seconds: 3,
      );
    } else {
      _setFace(_pickContextualRoamExpression());
    }
  }

  ChibiMood _resolveMood() {
    if (_isHeld) return ChibiMood.held;
    if (_isRoofSplat) return ChibiMood.roofSplat;
    if (_isWallSplat) return ChibiMood.wallSplat;
    if (_isWallSlide) return ChibiMood.wallSlide;
    if (_isFallingSplat) return ChibiMood.fallingSplat;
    if (_isFalling) {
      return _behavior == 'hop' ? ChibiMood.hopping : ChibiMood.flying;
    }
    if (_isWallSlideCrumple) return ChibiMood.wallSlideCrumple;
    if (_isGroundSplat) return ChibiMood.groundSplat;
    if (_isDizzy) return ChibiMood.dizzy;
    if (_isAngry) return ChibiMood.angry;
    if (_isWavingTrigger || _behavior == 'wave') return ChibiMood.waving;
    if (_isHappyTap) return ChibiMood.happy;
    if (_manualLowBatteryDemo) return ChibiMood.sleepy;
    if (_manualChargingDemo) return ChibiMood.charging;

    // Live side-rail elevator transitions (button press, ride up/down, or legacy carry)!
    if (_behavior == 'elevator_press') return ChibiMood.pressingElevatorButton;
    if (_behavior == 'elevator_ride') return ChibiMood.ridingElevator;
    if (_behavior == 'carry_wood') return ChibiMood.carryingPlatform;
    if (_behavior == 'carry_box') return ChibiMood.carryingBox;
    if (_behavior == 'fetch_run') return ChibiMood.running;

    // Context-aware 120°-150° Seated Video Watching & Gaming Morale Support (on Wooden Platform!)
    if (_effectiveAppContext == 'video') return ChibiMood.watchingVideo;
    if (_effectiveAppContext == 'game') return ChibiMood.cheeringGame;

    // Active 4-side movement (90° Right / 270° Left walk & run!)
    if (_behavior == 'run') return ChibiMood.running;
    if (_behavior == 'walk') return ChibiMood.walking;

    switch (_musicSetting) {
      case MusicMoodSetting.chill:
        return ChibiMood.musicChill;
      case MusicMoodSetting.upbeat:
        return ChibiMood.musicUpbeat;
      case MusicMoodSetting.hype:
        return ChibiMood.musicHype;
      case MusicMoodSetting.quiet:
        return _behavior == 'sit' ? ChibiMood.sitting : ChibiMood.idle;
      case MusicMoodSetting.auto:
        if (_systemMusicPlaying) return ChibiMood.musicUpbeat;
        return _behavior == 'sit' ? ChibiMood.sitting : ChibiMood.idle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _activeCutscene != CutsceneType.none
          ? CutsceneStage(
              pack: _pack,
              type: _activeCutscene,
              startNormalizedX: _cutsceneStartX,
              appName: _uninstalledAppName,
              appIconBytes: _uninstalledAppIcon,
              startAppNormalizedX: _uninstalledAppStartX,
              startAppNormalizedY: _uninstalledAppStartY,
              targetLabel: _targetLabel,
              targetNormalizedX: _targetNormX,
              targetNormalizedY: _targetNormY,
              onComplete: (endNormX) {
                setState(() {
                  _activeCutscene = CutsceneType.none;
                  _isHeld = false;
                  _isFalling = false;
                  _holdZone = HoldZone.none;
                  _isDizzy = false;
                  _behavior = 'idle';
                  _setFace(_pickRandom(const [
                    ChibiExpression.happy,
                    ChibiExpression.winkBlep,
                    ChibiExpression.smug,
                  ]));
                });
                _scheduleNextRoamExpression();
                _channel.invokeMethod('finishCutscene', {
                  'endNormalizedX': endNormX,
                });
              },
            )
          : _elevatorDockActive
              ? Align(
                  alignment: Alignment.bottomCenter,
                  child: ElevatorDockStage(
                    edgeLeft: _elevatorEdgeLeft,
                    phase: _elevatorDockPhase,
                    progress: _elevatorDockProgress,
                    scale: _scale,
                    expressionOverride: _activeExpression,
                    mouthOverride: _activeMouth,
                    speechBubble: _speechBubble,
                  ),
                )
              : RotatedBox(
                  quarterTurns: _gravityQuarterTurns,
                  child: Align(
                    // Anchor right to the active physical gravity edge so her sneakers stand firmly!
                    alignment: Alignment.bottomCenter,
                    child: ChibiAvatar(
                      pack: _pack,
                      mood: _resolveMood(),
                      holdZone: _holdZone,
                      expressionOverride: _activeExpression,
                      mouthOverride: _activeMouth,
                      size: 112 * _scale,
                      facingRight: _facingRight,
                      dragTilt: _dragTilt,
                      squashTrigger: _squashTrigger,
                      tapTrigger: _tapTrigger,
                      speechBubble: _speechBubble,
                    ),
                  ),
                ),
    );
  }
}
