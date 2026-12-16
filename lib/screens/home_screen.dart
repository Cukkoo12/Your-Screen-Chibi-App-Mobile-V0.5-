import 'package:material_ui/material_ui.dart';
import '../models/app_settings.dart';
import '../models/chibi_character.dart';
import '../services/app_settings_store.dart';
import '../services/bgm_audio_service.dart';
import '../services/overlay_bridge.dart';
import '../widgets/rive_chibi_view.dart';
import 'animation_studio_screen.dart';
import 'music_screen.dart';
import 'settings_screen.dart';

/// Main Screen (Ana Ekran) for Your Screen Chibi:
/// Summons/dismisses Melo onto the phone screen, displays version & future
/// character slots, and navigates cleanly to Settings (Ayarlar), Music (Müzik),
/// and Animation Studio while passing & persisting [AppSettingsData].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final ChibiCharacterPack _pack = ChibiCharacterRegistry.activePack;

  bool _hasPermission = false;
  bool _hasHomeWatcher = false;
  bool _overlayRunning = false;
  bool _hasRiveFile = false;
  int _batteryLevel = 100;
  bool _isCharging = false;

  AppSettingsData _settings = const AppSettingsData();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initStateAsync();
  }

  Future<void> _initStateAsync() async {
    final loaded = await AppSettingsStore.load();
    if (mounted) {
      setState(() => _settings = loaded);
    }
    await BgmAudioService.instance.applySettings(loaded.music);
    await _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    final perm = await OverlayBridge.hasOverlayPermission();
    final watcher = await OverlayBridge.hasHomeWatcherPermission();
    final running = await OverlayBridge.isOverlayRunning();
    final bat = await OverlayBridge.getBatteryStatus();
    final riveExists = await RiveAssetProbe.hasRiveAsset(_pack.riveAsset);
    if (!mounted) return;
    setState(() {
      _hasPermission = perm;
      _hasHomeWatcher = watcher;
      _overlayRunning = running;
      _batteryLevel = bat.level;
      _isCharging = bat.isCharging;
      _hasRiveFile = riveExists;
    });
  }

  Future<void> _syncSettingsToOverlay(AppSettingsData data) async {
    await OverlayBridge.setMusicMood(data.music.musicMood.key);
    await OverlayBridge.setActivityLevel(data.activityLevel.key);
    await OverlayBridge.setChibiScale(data.sizePreset.scale);
    await OverlayBridge.setContextMode(data.contextMode.key);
  }

  Future<void> _toggleOverlay() async {
    if (_overlayRunning) {
      await OverlayBridge.stopOverlay();
      await _refreshStatus();
      return;
    }

    final perm = await OverlayBridge.hasOverlayPermission();
    if (!perm) {
      await OverlayBridge.requestOverlayPermission();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enable "Allow display over other apps" for Your Screen Chibi, then come back!',
          ),
        ),
      );
      return;
    }

    final started = await OverlayBridge.startOverlay();
    if (started && mounted) {
      setState(() => _overlayRunning = true);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      await _refreshStatus();
      await _syncSettingsToOverlay(_settings);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Melo is roaming on your screen! Tap "Go to Home Screen" to watch her explore.',
          ),
        ),
      );
    } else {
      await _refreshStatus();
    }
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.of(context).push<AppSettingsData>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          initialSettings: _settings,
          overlayRunning: _overlayRunning,
          hasHomeWatcher: _hasHomeWatcher,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _settings = updated);
      await AppSettingsStore.save(updated);
      if (_overlayRunning) {
        await _syncSettingsToOverlay(updated);
      }
    }
    await _refreshStatus();
  }

  Future<void> _openMusicDirect() async {
    final updatedMusic = await Navigator.of(context).push<MusicSettings>(
      MaterialPageRoute(
        builder: (_) => MusicScreen(
          initialMusic: _settings.music,
          overlayRunning: _overlayRunning,
        ),
      ),
    );
    if (updatedMusic != null && mounted) {
      final next = _settings.copyWith(music: updatedMusic);
      setState(() => _settings = next);
      await AppSettingsStore.save(next);
      if (_overlayRunning) {
        await OverlayBridge.setMusicMood(updatedMusic.musicMood.key);
      }
    }
  }

  Future<void> _toggleBgmPlayQuick() async {
    final nextMusic = _settings.music.copyWith(
      isPlaying: !_settings.music.isPlaying,
    );
    final next = _settings.copyWith(music: nextMusic);
    setState(() => _settings = next);
    await AppSettingsStore.saveMusic(nextMusic);
    await BgmAudioService.instance.applySettings(nextMusic);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3FF),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildMainScreenControlCard(),
            const SizedBox(height: 16),
            _buildSettingsAndMusicShortcutsCard(),
            const SizedBox(height: 16),
            _buildVersionsAndCharactersCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x227B68EE),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(_pack.logoAsset, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Screen Chibi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2D2246),
                ),
              ),
              Text(
                '${_pack.versionTag} · ${_pack.name}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7B6F99),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4DDF7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isCharging
                    ? Icons.bolt_rounded
                    : Icons.battery_charging_full_rounded,
                size: 16,
                color: _isCharging
                    ? const Color(0xFF00B4D8)
                    : const Color(0xFF6B53FF),
              ),
              const SizedBox(width: 4),
              Text(
                '$_batteryLevel%',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: Color(0xFF2D2246),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMainScreenControlCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _overlayRunning
              ? const [Color(0xFF6B53FF), Color(0xFF9378FF)]
              : const [Color(0xFFFFFFFF), Color(0xFFFDFBFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: _overlayRunning
              ? Colors.transparent
              : const Color(0xFFE4DDF7),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x185B42E8),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _overlayRunning
                      ? Colors.white.withValues(alpha: 0.22)
                      : const Color(0xFFF0ECFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _overlayRunning
                            ? const Color(0xFF69F0AE)
                            : const Color(0xFF9E94BA),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _overlayRunning
                          ? 'Active on Your Phone Screen'
                          : (_hasPermission
                              ? 'Ready to Summon'
                              : 'Overlay Permission Needed'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _overlayRunning
                            ? Colors.white
                            : const Color(0xFF473D63),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _overlayRunning
                ? 'Melo is roaming freely on your screen!'
                : 'Bring Melo to your Phone Screen',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: _overlayRunning ? Colors.white : const Color(0xFF2D2246),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '4-sided 60/120 FPS animations, customizable background music, limb-aware grab reactions, app-removal catch & trash, and video/game moods.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: _overlayRunning
                  ? Colors.white.withValues(alpha: 0.88)
                  : const Color(0xFF6B6285),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _toggleOverlay,
              icon: Icon(
                _overlayRunning
                    ? Icons.stop_circle_rounded
                    : Icons.auto_awesome_rounded,
              ),
              label: Text(
                _overlayRunning
                    ? 'Dismiss Melo from Screen'
                    : 'Summon Melo on Phone Screen',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _overlayRunning
                    ? Colors.white
                    : const Color(0xFF5B42E8),
                foregroundColor: _overlayRunning
                    ? const Color(0xFF5B42E8)
                    : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
          if (_overlayRunning) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => OverlayBridge.goToHomeScreen(),
                icon: const Icon(Icons.home_rounded, color: Colors.white),
                label: const Text(
                  'Go to Phone Home Screen',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AnimationStudioScreen(),
                  ),
                );
              },
              icon: Icon(
                Icons.science_rounded,
                color: _overlayRunning
                    ? Colors.white
                    : const Color(0xFF5B42E8),
              ),
              label: Text(
                'Open Animation & Hold-Zone Tester',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _overlayRunning
                      ? Colors.white
                      : const Color(0xFF5B42E8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsAndMusicShortcutsCard() {
    final music = _settings.music;
    final volPct = (music.volume * 100).round();

    return Column(
      children: [
        // Settings Screen Navigation Tile (Ana Ekran -> Ayarlar)
        _NavTileCard(
          icon: Icons.tune_rounded,
          accent: const Color(0xFF6B53FF),
          title: 'Settings (Ayarlar)',
          subtitle:
              'Size: ${_settings.sizePreset.label} · ${_settings.activityLevel.label} · ${_settings.contextMode.label}',
          onTap: _openSettings,
        ),
        const SizedBox(height: 12),
        // Music Screen Quick Tile (Ana Ekran -> Müzik) with live Play/Pause!
        _NavTileCard(
          icon: Icons.music_note_rounded,
          accent: const Color(0xFFFF6B9D),
          title: 'Background Music (Müzik)',
          subtitle:
              '${music.activeTrack.title} · $volPct%${music.allowMultipleTracks ? ' · Playlist (${music.playlist.length})' : ''}',
          trailing: IconButton(
            tooltip: music.isPlaying ? 'Pause BGM' : 'Play BGM',
            onPressed: _toggleBgmPlayQuick,
            icon: Icon(
              music.isPlaying
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_filled_rounded,
              color: const Color(0xFFFF6B9D),
              size: 32,
            ),
          ),
          onTap: _openMusicDirect,
        ),
      ],
    );
  }

  Widget _buildVersionsAndCharactersCard() {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '✨ Chibi Models & Version Info',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2D2246),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F2FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCD2FF)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(_pack.logoAsset, width: 46, height: 46),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_pack.versionTag} — ${_pack.name}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Color(0xFF2D2246),
                        ),
                      ),
                      Text(
                        _hasRiveFile
                            ? 'Rive 60–120 FPS Rig Active'
                            : '4-Side 60/120 FPS Mesh Rig Active',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B6285),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7FAEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A8F55),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Additional character models will arrive in upcoming versions (v2.0+)!',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text(
                'Add Character Model (Coming in v2.0)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF6B53FF),
                side: const BorderSide(color: Color(0xFFD5C8FF)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTileCard extends StatelessWidget {
  const _NavTileCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x102A1E47),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2D2246),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B6285),
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF8A7FA8),
            ),
          ],
        ),
      ),
    );
  }
}
