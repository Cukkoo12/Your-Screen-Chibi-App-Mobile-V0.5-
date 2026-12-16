import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;
import '../models/chibi_character.dart';
import '../models/chibi_state.dart';

/// Checks whether a `.riv` file exists in the app's asset bundle so the UI and
/// overlay know whether to run the Rive skeletal rig or the built-in 60 FPS rig.
class RiveAssetProbe {
  static final Map<String, bool> _cache = {};
  static bool _nativeInitialized = false;

  static Future<bool> hasRiveAsset(String assetPath) async {
    final cached = _cache[assetPath];
    if (cached != null) return cached;
    try {
      await rootBundle.load(assetPath);
      _cache[assetPath] = true;
      return true;
    } catch (_) {
      _cache[assetPath] = false;
      return false;
    }
  }

  static Future<bool> ensureRiveNativeReady() async {
    if (_nativeInitialized) return true;
    try {
      _nativeInitialized = await rive.RiveNative.init();
      return _nativeInitialized;
    } catch (_) {
      return false;
    }
  }
}

/// High-FPS Rive 2D skeletal rig renderer (using Rive Flutter 0.14+).
///
/// Automatically binds our live character state to BOTH Rive Data Binding
/// properties (if exported in the `.riv` ViewModel) AND State Machine inputs,
/// following the exact names documented in `RIVE_GUIDE.md`.
class RiveChibiView extends StatefulWidget {
  const RiveChibiView({
    super.key,
    required this.pack,
    required this.mood,
    required this.size,
    required this.facingRight,
    required this.tapTrigger,
    required this.landTrigger,
  });

  final ChibiCharacterPack pack;
  final ChibiMood mood;
  final double size;
  final bool facingRight;
  final int tapTrigger;
  final int landTrigger;

  @override
  State<RiveChibiView> createState() => _RiveChibiViewState();
}

class _RiveChibiViewState extends State<RiveChibiView> {
  rive.FileLoader? _fileLoader;
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstance? _vmi;

  @override
  void initState() {
    super.initState();
    _initLoader();
  }

  Future<void> _initLoader() async {
    await RiveAssetProbe.ensureRiveNativeReady();
    if (!mounted) return;
    setState(() {
      _fileLoader = rive.FileLoader.fromAsset(
        widget.pack.riveAsset,
        // Factory.flutter renders directly into Flutter's transparent overlay
        // canvas for crisp alpha transparency on Android & Windows.
        riveFactory: rive.Factory.flutter,
      );
    });
  }

  @override
  void didUpdateWidget(covariant RiveChibiView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pack.riveAsset != widget.pack.riveAsset) {
      _controller = null;
      _vmi = null;
      _fileLoader?.dispose();
      _fileLoader = null;
      _initLoader();
      return;
    }
    _syncInputs(
      fireTap: widget.tapTrigger != oldWidget.tapTrigger,
      fireLand: widget.landTrigger != oldWidget.landTrigger,
    );
  }

  @override
  void dispose() {
    _fileLoader?.dispose();
    super.dispose();
  }

  void _onRiveLoaded(rive.RiveLoaded state) {
    _controller = state.controller;
    // Try binding default ViewModelInstance if the artist used Rive Data Binding
    try {
      _vmi = state.controller.dataBind(const rive.AutoBind());
    } catch (_) {
      _vmi = null;
    }
    _syncInputs(fireTap: false, fireLand: false);
  }

  void _syncInputs({required bool fireTap, required bool fireLand}) {
    final sm = _controller?.stateMachine;
    if (sm == null) return;

    final isWalking = widget.mood == ChibiMood.walking;
    final isRunning = widget.mood == ChibiMood.running;
    final isSitting = widget.mood == ChibiMood.sitting;
    final isHeld = widget.mood == ChibiMood.held;
    final isFalling =
        widget.mood == ChibiMood.falling || widget.mood == ChibiMood.hopping;
    final isGrounded = !isHeld && !isFalling;
    final moodNum = widget.mood.riveIndex.toDouble();

    // 1. Modern Rive Data Binding (ViewModelInstance)
    final vmi = _vmi;
    if (vmi != null) {
      vmi.boolean('isWalking')?.value = isWalking;
      vmi.boolean('isRunning')?.value = isRunning;
      vmi.boolean('isSitting')?.value = isSitting;
      vmi.boolean('isHeld')?.value = isHeld;
      vmi.boolean('isGrounded')?.value = isGrounded;
      vmi.number('moodIndex')?.value = moodNum;
      if (fireTap) vmi.trigger('onTap')?.trigger();
      if (fireLand) vmi.trigger('onLand')?.trigger();
    }

    // 2. Classic Rive State Machine Inputs (for tutorials using SM Inputs)
    // ignore: deprecated_member_use
    sm.boolean('isWalking')?.value = isWalking;
    // ignore: deprecated_member_use
    sm.boolean('isRunning')?.value = isRunning;
    // ignore: deprecated_member_use
    sm.boolean('isSitting')?.value = isSitting;
    // ignore: deprecated_member_use
    sm.boolean('isHeld')?.value = isHeld;
    // ignore: deprecated_member_use
    sm.boolean('isGrounded')?.value = isGrounded;
    // ignore: deprecated_member_use
    sm.number('moodIndex')?.value = moodNum;
    if (fireTap) {
      // ignore: deprecated_member_use
      sm.trigger('onTap')?.fire();
    }
    if (fireLand) {
      // ignore: deprecated_member_use
      sm.trigger('onLand')?.fire();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loader = _fileLoader;
    if (loader == null) {
      return SizedBox(width: widget.size, height: widget.size);
    }

    final artboardSel = widget.pack.riveArtboard != null
        ? rive.ArtboardNamed(widget.pack.riveArtboard!)
        : const rive.ArtboardDefault();

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(
          widget.facingRight ? 1.0 : -1.0,
          1.0,
          1.0,
        ),
        child: rive.RiveWidgetBuilder(
          fileLoader: loader,
          artboardSelector: artboardSel,
          stateMachineSelector: rive.StateMachineNamed(
            widget.pack.riveStateMachine,
          ),
          onLoaded: _onRiveLoaded,
          builder: (context, state) {
            return switch (state) {
              rive.RiveLoaded() => rive.RiveWidget(
                  controller: state.controller,
                  fit: rive.Fit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              _ => const SizedBox.shrink(),
            };
          },
        ),
      ),
    );
  }
}
