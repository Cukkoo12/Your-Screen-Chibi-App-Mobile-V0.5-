import 'package:material_ui/material_ui.dart';
import '../models/app_settings.dart';
import '../models/chibi_state.dart';
import '../services/app_settings_store.dart';
import '../services/overlay_bridge.dart';
import 'music_screen.dart';

/// Dedicated Settings Screen (Ayarlar):
/// Receives active [AppSettingsData] from [HomeScreen], lets the user customize
/// Melo's activity level, chibi size, video/game context mode, live triggers,
/// and navigate to [MusicScreen] (passing [MusicSettings] forward and receiving
/// updates back), returning the full updated [AppSettingsData] to [HomeScreen].
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.initialSettings,
    required this.overlayRunning,
    required this.hasHomeWatcher,
  });

  final AppSettingsData initialSettings;
  final bool overlayRunning;
  final bool hasHomeWatcher;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettingsData _settings;
  late bool _hasHomeWatcher;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    _hasHomeWatcher = widget.hasHomeWatcher;
  }

  Future<void> _saveSettings(AppSettingsData next) async {
    setState(() => _settings = next);
    await AppSettingsStore.save(next);
  }

  Future<void> _selectActivityLevel(ActivityLevel level) async {
    await _saveSettings(_settings.copyWith(activityLevel: level));
    if (widget.overlayRunning) {
      await OverlayBridge.setActivityLevel(level.key);
    }
  }

  Future<void> _selectSizePreset(ChibiSizePreset preset) async {
    await _saveSettings(_settings.copyWith(sizePreset: preset));
    if (widget.overlayRunning) {
      await OverlayBridge.setChibiScale(preset.scale);
    }
  }

  Future<void> _selectContextMode(AppContextMode mode) async {
    await _saveSettings(_settings.copyWith(contextMode: mode));
    if (widget.overlayRunning) {
      await OverlayBridge.setContextMode(mode.key);
    }
  }

  Future<void> _openMusicScreen() async {
    final updatedMusic = await Navigator.of(context).push<MusicSettings>(
      MaterialPageRoute(
        builder: (_) => MusicScreen(
          initialMusic: _settings.music,
          overlayRunning: widget.overlayRunning,
        ),
      ),
    );
    if (updatedMusic != null && mounted) {
      await _saveSettings(_settings.copyWith(music: updatedMusic));
    }
  }

  Future<void> _triggerLiveAction(
    String action, {
    bool jumpToHome = false,
  }) async {
    if (!widget.overlayRunning) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Summon Melo on your screen first to trigger live actions!'),
        ),
      );
      return;
    }
    if (jumpToHome) {
      await OverlayBridge.goToHomeScreen();
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
    await OverlayBridge.triggerDemo(action);
  }

  void _popWithResult() {
    Navigator.of(context).pop(_settings);
  }

  @override
  Widget build(BuildContext context) {
    final music = _settings.music;
    final volumePct = (music.volume * 100).round();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popWithResult();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F3FF),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF2D2246)),
            onPressed: _popWithResult,
          ),
          title: Text(
            'Settings · ${_settings.characterName} v${_settings.characterVersion}',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D2246),
              fontSize: 18,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
            children: [
              // 1. Movement & Chibi Size Card
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🏃 Movement & Chibi Size',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Activity Energy',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF473D63),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ActivityLevel.values.map((level) {
                        final selected = _settings.activityLevel == level;
                        return ChoiceChip(
                          label: Text(
                            level.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF473D63),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFF6B53FF),
                          backgroundColor: const Color(0xFFF3EEFF),
                          showCheckmark: false,
                          onSelected: (_) => _selectActivityLevel(level),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Chibi Size',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF473D63),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ChibiSizePreset.values.map((preset) {
                        final selected = _settings.sizePreset == preset;
                        return ChoiceChip(
                          label: Text(
                            preset.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF473D63),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFFFF6B9D),
                          backgroundColor: const Color(0xFFFFF0F6),
                          showCheckmark: false,
                          onSelected: (_) => _selectSizePreset(preset),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Music Settings Entry Card (Settings -> Music with Data Flow!)
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎵 Background Music & Playlist',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Track: ${music.activeTrack.title} · Volume: $volumePct%'
                      '${music.allowMultipleTracks ? ' · ${music.playlist.length} tracks' : ''}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B6285),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _openMusicScreen,
                        icon: const Icon(Icons.queue_music_rounded),
                        label: const Text(
                          'Open Music Settings',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6B53FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. Video Watching & Gaming Context Mode Card
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎬 Video & Game Activity Mode',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'In Auto Detect mode, Melo watches along during video apps and cheers you on during games. You can also test or lock a mode manually here.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6B6285)),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppContextMode.values.map((mode) {
                        final selected = _settings.contextMode == mode;
                        return ChoiceChip(
                          label: Text(
                            mode.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF473D63),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFF0EA5E9),
                          backgroundColor: const Color(0xFFEDF8FF),
                          showCheckmark: false,
                          onSelected: (_) => _selectContextMode(mode),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4. Main-Screen Live Triggers + Watcher Status
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✨ Main-Screen Live Triggers',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Preview Melo\'s animations directly on your phone screen.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6B6285)),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ActionChipButton(
                          icon: Icons.threesixty_rounded,
                          label: '4-Side Look Around',
                          color: const Color(0xFF0EA5E9),
                          onTap: () => _triggerLiveAction('look_around'),
                        ),
                        _ActionChipButton(
                          icon: Icons.waving_hand_rounded,
                          label: 'Wave! (Front)',
                          color: const Color(0xFFFF6B8B),
                          onTap: () => _triggerLiveAction('wave'),
                        ),
                        _ActionChipButton(
                          icon: Icons.event_seat_rounded,
                          label: 'Cozy Sit (Side)',
                          color: const Color(0xFF8B5CF6),
                          onTap: () => _triggerLiveAction('sit'),
                        ),
                        _ActionChipButton(
                          icon: Icons.arrow_upward_rounded,
                          label: 'Hop!',
                          color: const Color(0xFF2E9E6E),
                          onTap: () => _triggerLiveAction('hop'),
                        ),
                        _ActionChipButton(
                          icon: Icons.vibration_rounded,
                          label: 'Shake (Dizzy)',
                          color: const Color(0xFFF0983A),
                          onTap: () => _triggerLiveAction('shake'),
                        ),
                        _ActionChipButton(
                          icon: Icons.keyboard_alt_rounded,
                          label: 'Keyboard Slam',
                          color: const Color(0xFFEC4899),
                          onTap: () => _triggerLiveAction('keyboard_slam'),
                        ),
                        _ActionChipButton(
                          icon: Icons.delete_sweep_rounded,
                          label: 'App Shake → Catch → Sweep → Trash',
                          color: const Color(0xFFE0577B),
                          onTap: () => _triggerLiveAction(
                            'app_uninstall',
                            jumpToHome: true,
                          ),
                        ),
                        _ActionChipButton(
                          icon: Icons.stairs_rounded,
                          label: 'Jump → Drag Platform → Climb',
                          color: const Color(0xFF6A58E8),
                          onTap: () => _triggerLiveAction(
                            'platform_climb',
                            jumpToHome: true,
                          ),
                        ),
                        _ActionChipButton(
                          icon: Icons.refresh_rounded,
                          label: 'Resume Roaming',
                          color: const Color(0xFF5D5475),
                          onTap: () => _triggerLiveAction('reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        await OverlayBridge.requestHomeWatcherPermission();
                        final enabled =
                            await OverlayBridge.hasHomeWatcherPermission();
                        if (mounted) setState(() => _hasHomeWatcher = enabled);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _hasHomeWatcher
                              ? const Color(0xFFECFBF2)
                              : const Color(0xFFFFF5EB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasHomeWatcher
                                ? const Color(0xFF6FD09C)
                                : const Color(0xFFF3B778),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _hasHomeWatcher
                                  ? Icons.check_circle_rounded
                                  : Icons.accessibility_new_rounded,
                              color: _hasHomeWatcher
                                  ? const Color(0xFF1E8E5A)
                                  : const Color(0xFFD97706),
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _hasHomeWatcher
                                        ? 'Home & Video/Game Watcher Active'
                                        : 'Enable Home & Activity Watcher',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: _hasHomeWatcher
                                          ? const Color(0xFF145A38)
                                          : const Color(0xFF92400E),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Detects front-screen shortcut removals plus video & game apps automatically.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF5E5673),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF7B68EE),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x102A1E47),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: Color(0xFF2D2246),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
