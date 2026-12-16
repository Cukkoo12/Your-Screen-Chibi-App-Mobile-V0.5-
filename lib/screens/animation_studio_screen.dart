import 'package:material_ui/material_ui.dart';
import '../models/chibi_character.dart';
import '../models/chibi_state.dart';
import '../widgets/articulated_chibi_rig.dart';
import '../widgets/chibi_avatar.dart';
import '../widgets/cutscene_stage.dart';
import '../widgets/spine_mesh_rig.dart';

/// Interactive 60–120 FPS Animation & Hold-Zone Tester for v1.0 Melo.
///
/// Lets you test every smooth multi-beat animation (Standing Idle, Front-Hand
/// Wave, Walk, Run, Sit, Hop, Music, Dizzy, Sleepy) AND physically press & hold
/// directly on Melo's Left Hand, Right Hand, Left Leg, Right Leg, Head, or
/// Hoodie to experience zone-aware cartoon flailing & upside-down leg physics!
class AnimationStudioScreen extends StatefulWidget {
  const AnimationStudioScreen({super.key});

  @override
  State<AnimationStudioScreen> createState() => _AnimationStudioScreenState();
}

class _AnimationStudioScreenState extends State<AnimationStudioScreen> {
  final ChibiCharacterPack _pack = ChibiCharacterRegistry.activePack;

  ChibiMood _selectedMood = ChibiMood.idle;
  ChibiExpression _selectedExpression = ChibiExpression.auto;
  ChibiMouth _selectedMouth = ChibiMouth.auto;
  HoldZone _lockedHoldZone = HoldZone.none;
  HoldZone _liveDragZone = HoldZone.none;
  bool _isDragging = false;
  bool _facingRight = true;
  bool _showZoneOverlay = false;
  bool _playingTrashCutscene = false;
  int _cutsceneRunId = 0;
  double _cutsceneStartX = 0.28;
  double _cutsceneAppX = 0.40;
  bool _showSpineMesh4Dir = false;
  ChibiDirection _meshDirection = ChibiDirection.front0;
  SpineMeshPreset _meshPreset = SpineMeshPreset.mergedRest;
  bool _showMeshWireframe = false;

  Offset _dragOffset = Offset.zero;
  double _dragTilt = 0.0;
  int _squashTrigger = 0;

  ChibiMood get _effectiveMood =>
      (_isDragging || _lockedHoldZone != HoldZone.none)
          ? ChibiMood.held
          : _selectedMood;

  HoldZone get _effectiveHoldZone =>
      _isDragging ? _liveDragZone : _lockedHoldZone;

  String? get _speechBubble {
    if (_effectiveMood == ChibiMood.waving) return 'Hi there! 👋';
    if (_effectiveMood == ChibiMood.held) {
      return switch (_effectiveHoldZone) {
        HoldZone.leftHand => 'Hey! My left hand!! 💦',
        HoldZone.rightHand => 'Hey! My right hand!! 💦',
        HoldZone.leftLeg => 'Whoa! Upside down!! 💦',
        HoldZone.rightLeg => 'Whoa! Upside down!! 💦',
        HoldZone.head => 'Eek! My ears!!',
        _ => 'Put me down~! 💦',
      };
    }
    return null;
  }

  void _selectMood(ChibiMood mood) {
    setState(() {
      _playingTrashCutscene = false;
      _showSpineMesh4Dir = false;
      _selectedMood = mood;
      _lockedHoldZone = HoldZone.none;
      _dragOffset = Offset.zero;
      _dragTilt = 0.0;
    });
  }

  void _selectHoldPreset(HoldZone zone) {
    setState(() {
      _playingTrashCutscene = false;
      _showSpineMesh4Dir = false;
      _lockedHoldZone = zone;
      _selectedMood = ChibiMood.held;
      _dragOffset = const Offset(0, -18);
      _dragTilt = 0.0;
    });
  }

  void _playAppTrashCutscene({double startX = 0.28, double appX = 0.40}) {
    setState(() {
      _playingTrashCutscene = true;
      _showSpineMesh4Dir = false;
      _cutsceneStartX = startX;
      _cutsceneAppX = appX;
      _cutsceneRunId++;
      _lockedHoldZone = HoldZone.none;
      _isDragging = false;
      _dragOffset = Offset.zero;
      _dragTilt = 0.0;
    });
  }

  void _selectMeshView({
    ChibiDirection? direction,
    SpineMeshPreset? preset,
    bool? wireframe,
  }) {
    setState(() {
      _showSpineMesh4Dir = true;
      _playingTrashCutscene = false;
      _lockedHoldZone = HoldZone.none;
      _isDragging = false;
      if (direction != null) _meshDirection = direction;
      if (preset != null) _meshPreset = preset;
      if (wireframe != null) _showMeshWireframe = wireframe;
    });
  }

  void _onGrabStart(Offset localPos, Size avatarBox) {
    const double chibiSize = 200.0;
    // Map touch into exact inner rig coordinates (accounting for ChibiAvatar padding!)
    final rigLeft = chibiSize * 0.12;
    final rigTop = chibiSize * 0.32 - 4.0;
    final nx = ((localPos.dx - rigLeft) / chibiSize).clamp(0.0, 1.0);
    final ny = ((localPos.dy - rigTop) / chibiSize).clamp(0.0, 1.0);
    final zone = HoldZone.fromNormalizedLocalPoint(
      nx,
      ny,
      facingRight: _facingRight,
    );
    // Lock the exact pinned held limb (especially upside-down left/right leg!)
    // directly beneath the user's finger instead of leaving the leg floating above!
    final anchor = ArticulatedChibiRig.heldAnchorLocalOffset(
      zone,
      chibiSize,
      facingRight: _facingRight,
    );
    final pinDelta = localPos - anchor;
    setState(() {
      _isDragging = true;
      _liveDragZone = zone;
      _lockedHoldZone = HoldZone.none;
      _dragOffset = Offset(
        pinDelta.dx.clamp(-110.0, 110.0),
        pinDelta.dy.clamp(-90.0, 110.0),
      );
      _dragTilt = 0.0;
    });
  }

  void _onGrabUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset = Offset(
        (_dragOffset.dx + details.delta.dx).clamp(-110.0, 110.0),
        (_dragOffset.dy + details.delta.dy).clamp(-90.0, 110.0),
      );
      _dragTilt = (-details.delta.dx * 0.032).clamp(-0.46, 0.46);
    });
  }

  void _onGrabEnd() {
    setState(() {
      _isDragging = false;
      _liveDragZone = HoldZone.none;
      _dragOffset = Offset.zero;
      _dragTilt = 0.0;
      _squashTrigger++;
      if (_selectedMood == ChibiMood.held) {
        _selectedMood = ChibiMood.idle;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const double chibiSize = 200.0;
    const avatarBox = Size(chibiSize * 1.24, chibiSize * 1.32);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Melo Animation & Hold Lab',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Color(0xFF2D2246),
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle 8-Side Spine Mesh Model',
            onPressed: () => setState(() {
              _showSpineMesh4Dir = !_showSpineMesh4Dir;
              if (_showSpineMesh4Dir) {
                _playingTrashCutscene = false;
                _lockedHoldZone = HoldZone.none;
              }
            }),
            icon: Icon(
              Icons.view_in_ar_rounded,
              color: _showSpineMesh4Dir
                  ? const Color(0xFF0EA5E9)
                  : const Color(0xFF5B42E8),
            ),
          ),
          IconButton(
            tooltip: 'Flip Facing Direction',
            onPressed: () => setState(() => _facingRight = !_facingRight),
            icon: const Icon(Icons.flip_rounded, color: Color(0xFF5B42E8)),
          ),
          IconButton(
            tooltip: 'Toggle Grab Zones Guide',
            onPressed: () => setState(() => _showZoneOverlay = !_showZoneOverlay),
            icon: Icon(
              _showZoneOverlay
                  ? Icons.grid_on_rounded
                  : Icons.grid_off_rounded,
              color: const Color(0xFF5B42E8),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            // Interactive Stage Card
            Container(
              height: 360,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFEEE9FF), Color(0xFFFFF4FA)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFFD5C8FF), width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14473766),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle studio floor line
                  Positioned(
                    bottom: 34,
                    left: 36,
                    right: 36,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            const Color(0xFF7C63FF).withValues(alpha: 0.25),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Live status badge at top
                  Positioned(
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD5C8FF)),
                      ),
                      child: Text(
                        _playingTrashCutscene
                            ? 'Cutscene: Shake → Fall → Catch → Sweep → Trash!'
                            : (_showSpineMesh4Dir
                                ? 'Spine Mesh 8-Side: ${_meshDirection.label} • ${_meshPreset.label}'
                                : (_effectiveMood == ChibiMood.held
                                    ? 'Grabbed: ${_effectiveHoldZone.label} (Drag to swing!)'
                                    : 'Press & hold Melo\'s hand, leg, head, or hoodie!')),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF3E2D59),
                        ),
                      ),
                    ),
                  ),

                  // Either Live 6-Beat App-Delete Cutscene OR Draggable Interactive Melo!
                  if (_playingTrashCutscene)
                    Positioned.fill(
                      child: CutsceneStage(
                        key: ValueKey('studio_trash_$_cutsceneRunId'),
                        pack: _pack,
                        type: CutsceneType.appUninstall,
                        startNormalizedX: _cutsceneStartX,
                        appName: 'Old App',
                        startAppNormalizedX: _cutsceneAppX,
                        startAppNormalizedY: 0.20,
                        chibiSize: 112.0,
                        compactStage: true,
                        onComplete: (_) {
                          if (!mounted) return;
                          setState(() {
                            _playingTrashCutscene = false;
                            _selectedMood = ChibiMood.idle;
                          });
                        },
                      ),
                    )
                  else if (_showSpineMesh4Dir)
                    Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: SpineMeshChibiRig(
                        direction: _meshDirection,
                        preset: _meshPreset,
                        size: 270,
                        showMeshOverlay: _showMeshWireframe,
                        expressionOverride: _selectedExpression,
                        mouthOverride: _selectedMouth,
                      ),
                    )
                  else
                    AnimatedContainer(
                    duration: _isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    transform: Matrix4.translationValues(
                      _dragOffset.dx,
                      _dragOffset.dy + 16,
                      0,
                    ),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanDown: (d) => _onGrabStart(d.localPosition, avatarBox),
                      onPanUpdate: _onGrabUpdate,
                      onPanEnd: (_) => _onGrabEnd(),
                      onPanCancel: _onGrabEnd,
                      child: SizedBox(
                        width: avatarBox.width,
                        height: avatarBox.height,
                        child: Stack(
                          children: [
                            ChibiAvatar(
                              pack: _pack,
                              mood: _effectiveMood,
                              holdZone: _effectiveHoldZone,
                              expressionOverride: _selectedExpression,
                              mouthOverride: _selectedMouth,
                              size: chibiSize,
                              facingRight: _facingRight,
                              dragTilt: _dragTilt,
                              squashTrigger: _squashTrigger,
                              speechBubble: _speechBubble,
                            ),
                            if (_showZoneOverlay)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _HoldZoneGuidePainter(
                                      facingRight: _facingRight,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Always-visible 8-Side Standing & Sitting Turnaround HUD right at the bottom of the stage!
                  if (!_playingTrashCutscene)
                    Positioned(
                      bottom: 8,
                      left: 10,
                      right: 10,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _StageAnglePill(
                              label: 'Auto 8-Side',
                              selected: !_showSpineMesh4Dir &&
                                  _effectiveMood == ChibiMood.idle,
                              onTap: () => _selectMood(ChibiMood.idle),
                            ),
                            const SizedBox(width: 6),
                            _StageAnglePill(
                              label: '🔄 Turn',
                              selected: _showSpineMesh4Dir &&
                                  _meshPreset == SpineMeshPreset.humanTurnAround,
                              onTap: () => _selectMeshView(
                                preset: SpineMeshPreset.humanTurnAround,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StageAnglePill(
                              label: _showSpineMesh4Dir &&
                                      _meshPreset == SpineMeshPreset.cozySit
                                  ? '🪑 Sit: ON'
                                  : '🪑 Sit',
                              selected: _showSpineMesh4Dir &&
                                  _meshPreset == SpineMeshPreset.cozySit,
                              onTap: () => _selectMeshView(
                                preset: _meshPreset == SpineMeshPreset.cozySit
                                    ? SpineMeshPreset.bouncyIdle
                                    : SpineMeshPreset.cozySit,
                              ),
                            ),
                            for (final dir in ChibiDirection.values) ...[
                              const SizedBox(width: 6),
                              _StageAnglePill(
                                label: '${dir.degrees}°',
                                selected: _showSpineMesh4Dir &&
                                    _meshDirection == dir,
                                onTap: () => _selectMeshView(
                                  direction: dir,
                                  preset: _meshPreset == SpineMeshPreset.mergedRest
                                      ? SpineMeshPreset.bouncyIdle
                                      : _meshPreset,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Full Physical Cutscene Preview!
            _StudioSection(
              title: '🗑️ App Delete / Front-Screen Removal Cutscene',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StudioChip(
                    label: _playingTrashCutscene && _cutsceneAppX < 0.55
                        ? 'Replay: Shake → Catch → Sweep → Trash!'
                        : 'Play: App Shake → Catch → Sweep → Trash!',
                    selected: _playingTrashCutscene && _cutsceneAppX < 0.55,
                    accent: const Color(0xFFFF5C8A),
                    onTap: () => _playAppTrashCutscene(startX: 0.28, appX: 0.40),
                  ),
                  _StudioChip(
                    label: 'Far Run Catch → Center Trash!',
                    selected: _playingTrashCutscene && _cutsceneAppX >= 0.55,
                    accent: const Color(0xFFF97316),
                    onTap: () => _playAppTrashCutscene(startX: 0.16, appX: 0.80),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Smooth Animations section
            _StudioSection(
              title: '✨ Smooth Animations',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StudioChip(
                    label: 'Standing Idle (8-Side 14.4s)',
                    selected: !_playingTrashCutscene &&
                        !_showSpineMesh4Dir &&
                        _effectiveMood == ChibiMood.idle,
                    onTap: () => _selectMood(ChibiMood.idle),
                  ),
                  _StudioChip(
                    label: 'Wave Hand (Front!)',
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.waving,
                    accent: const Color(0xFFFF6B8B),
                    onTap: () => _selectMood(ChibiMood.waving),
                  ),
                  _StudioChip(
                    label: 'Walk',
                    selected: _effectiveMood == ChibiMood.walking,
                    onTap: () => _selectMood(ChibiMood.walking),
                  ),
                  _StudioChip(
                    label: 'Run',
                    selected: _effectiveMood == ChibiMood.running,
                    onTap: () => _selectMood(ChibiMood.running),
                  ),
                  _StudioChip(
                    label: 'Hop',
                    selected: _effectiveMood == ChibiMood.hopping,
                    onTap: () => _selectMood(ChibiMood.hopping),
                  ),
                  _StudioChip(
                    label: 'Sit Cozy (9.6s)',
                    accent: const Color(0xFF8B5CF6),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.sitting,
                    onTap: () => _selectMood(ChibiMood.sitting),
                  ),
                  _StudioChip(
                    label: 'Lay Back Lounge (10.5s)',
                    accent: const Color(0xFFA855F7),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.lounging,
                    onTap: () => _selectMood(ChibiMood.lounging),
                  ),
                  _StudioChip(
                    label: 'Music Jam',
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.musicUpbeat,
                    onTap: () => _selectMood(ChibiMood.musicUpbeat),
                  ),
                  _StudioChip(
                    label: 'Dizzy',
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.dizzy,
                    onTap: () => _selectMood(ChibiMood.dizzy),
                  ),
                  _StudioChip(
                    label: 'Sleepy',
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.sleepy,
                    onTap: () => _selectMood(ChibiMood.sleepy),
                  ),
                  _StudioChip(
                    label: 'Watch Video 🎬',
                    accent: const Color(0xFF0EA5E9),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.watchingVideo,
                    onTap: () => _selectMood(ChibiMood.watchingVideo),
                  ),
                  _StudioChip(
                    label: 'Cheer Game 🎮',
                    accent: const Color(0xFFEC4899),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.cheeringGame,
                    onTap: () => _selectMood(ChibiMood.cheeringGame),
                  ),
                  _StudioChip(
                    label: 'Elevator Ride 🛗',
                    accent: const Color(0xFF06B6D4),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.ridingElevator,
                    onTap: () => _selectMood(ChibiMood.ridingElevator),
                  ),
                  _StudioChip(
                    label: 'Angry Stomp 💢',
                    accent: const Color(0xFFEF4444),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.angry,
                    onTap: () => _selectMood(ChibiMood.angry),
                  ),
                  _StudioChip(
                    label: 'Ground Splat >.<',
                    accent: const Color(0xFFF59E0B),
                    selected: !_playingTrashCutscene &&
                        _effectiveMood == ChibiMood.groundSplat,
                    onTap: () => _selectMood(ChibiMood.groundSplat),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Live Facial Expressions (Eyes & Brows) + Independent Mouth Mixer!
            _StudioSection(
              title: '😊 Eyes & Facial Expressions',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ChibiExpression.values.map((expr) {
                  return _StudioChip(
                    label: expr.label,
                    accent: const Color(0xFFEC4899),
                    selected: _selectedExpression == expr,
                    onTap: () => setState(() {
                      _playingTrashCutscene = false;
                      _selectedExpression = expr;
                    }),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 14),

            _StudioSection(
              title: '👄 Mouth Expressions (Mix with Any Eyes!)',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ChibiMouth.values.map((mouth) {
                  return _StudioChip(
                    label: mouth.label,
                    accent: const Color(0xFFF43F5E),
                    selected: _selectedMouth == mouth,
                    onTap: () => setState(() {
                      _playingTrashCutscene = false;
                      _selectedMouth = mouth;
                    }),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 14),

            // Direct Hold-Zone Presets (hands-free testing!)
            _StudioSection(
              title: '✋ Cartoon Hold-By-Part Presets',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StudioChip(
                    label: 'Hold Left Hand',
                    accent: const Color(0xFF0EA5E9),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.leftHand,
                    onTap: () => _selectHoldPreset(HoldZone.leftHand),
                  ),
                  _StudioChip(
                    label: 'Hold Right Hand',
                    accent: const Color(0xFF0EA5E9),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.rightHand,
                    onTap: () => _selectHoldPreset(HoldZone.rightHand),
                  ),
                  _StudioChip(
                    label: 'Hold Left Leg (Upside Down!)',
                    accent: const Color(0xFFF97316),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.leftLeg,
                    onTap: () => _selectHoldPreset(HoldZone.leftLeg),
                  ),
                  _StudioChip(
                    label: 'Hold Right Leg (Upside Down!)',
                    accent: const Color(0xFFF97316),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.rightLeg,
                    onTap: () => _selectHoldPreset(HoldZone.rightLeg),
                  ),
                  _StudioChip(
                    label: 'Hold Head / Ears',
                    accent: const Color(0xFF8B5CF6),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.head,
                    onTap: () => _selectHoldPreset(HoldZone.head),
                  ),
                  _StudioChip(
                    label: 'Hold Hoodie',
                    accent: const Color(0xFF8B5CF6),
                    selected: _effectiveMood == ChibiMood.held &&
                        _effectiveHoldZone == HoldZone.torso,
                    onTap: () => _selectHoldPreset(HoldZone.torso),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 8-Side Seamless Standing & Sitting Mesh Rig Lab!
            _StudioSection(
              title: '🦴 8-Side Standing & Sitting Rig (Spine 2D Engine)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ChibiDirection.values.map((dir) {
                      return _StudioChip(
                        label: dir.label,
                        accent: const Color(0xFF0EA5E9),
                        selected: _showSpineMesh4Dir && _meshDirection == dir,
                        onTap: () => _selectMeshView(direction: dir),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...SpineMeshPreset.values.map((p) {
                        return _StudioChip(
                          label: p.label,
                          accent: const Color(0xFF10B981),
                          selected: _showSpineMesh4Dir && _meshPreset == p,
                          onTap: () => _selectMeshView(preset: p),
                        );
                      }),
                      _StudioChip(
                        label: _showMeshWireframe
                            ? 'Mesh Wireframe: ON'
                            : 'Mesh Wireframe: OFF',
                        accent: const Color(0xFF06B6D4),
                        selected: _showSpineMesh4Dir && _showMeshWireframe,
                        onTap: () => _selectMeshView(
                          wireframe: !_showMeshWireframe,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageAnglePill extends StatelessWidget {
  const _StageAnglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF0EA5E9)
              : Colors.white.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFF0284C7)
                : const Color(0xFFD5C8FF),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF3E2D59),
          ),
        ),
      ),
    );
  }
}

class _StudioSection extends StatelessWidget {
  const _StudioSection({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9E2FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D2246),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _StudioChip extends StatelessWidget {
  const _StudioChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = const Color(0xFF7C63FF),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : const Color(0xFF3E2D59),
        ),
      ),
      selected: selected,
      selectedColor: accent,
      backgroundColor: accent.withValues(alpha: 0.12),
      side: BorderSide.none,
      onSelected: (_) => onTap(),
    );
  }
}

class _HoldZoneGuidePainter extends CustomPainter {
  const _HoldZoneGuidePainter({required this.facingRight});
  final bool facingRight;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = const Color(0x887C63FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final yHead = size.height * 0.50;
    final yLegs = size.height * 0.77;
    final xL = size.width * (facingRight ? 0.39 : 0.61);
    final xR = size.width * (facingRight ? 0.61 : 0.39);
    final xMid = size.width * 0.50;

    canvas.drawRect(Offset.zero & size, border);
    canvas.drawLine(Offset(0, yHead), Offset(size.width, yHead), border);
    canvas.drawLine(Offset(0, yLegs), Offset(size.width, yLegs), border);
    canvas.drawLine(Offset(xL, yHead), Offset(xL, yLegs), border);
    canvas.drawLine(Offset(xR, yHead), Offset(xR, yLegs), border);
    canvas.drawLine(Offset(xMid, yLegs), Offset(xMid, size.height), border);
  }

  @override
  bool shouldRepaint(covariant _HoldZoneGuidePainter oldDelegate) =>
      oldDelegate.facingRight != facingRight;
}
