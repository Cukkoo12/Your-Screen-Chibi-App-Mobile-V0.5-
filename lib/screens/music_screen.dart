import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_settings.dart';
import '../models/chibi_state.dart';
import '../services/app_settings_store.dart';
import '../services/bgm_audio_service.dart';
import '../services/overlay_bridge.dart';

/// Dedicated Music Screen (Müzik):
/// Receives active [MusicSettings] from Settings / Home, lets the user swap or
/// add custom background music from device storage (or built-in tracks), adjust
/// live volume, toggle multi-track playlists, pick Melo's music mood, persists
/// all choices locally, and returns updated [MusicSettings] to the caller!
class MusicScreen extends StatefulWidget {
  const MusicScreen({
    super.key,
    required this.initialMusic,
    required this.overlayRunning,
  });

  final MusicSettings initialMusic;
  final bool overlayRunning;

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  late MusicSettings _music;

  @override
  void initState() {
    super.initState();
    _music = widget.initialMusic;
    BgmAudioService.instance.onSettingsChanged = (updated) {
      if (!mounted) return;
      setState(() => _music = updated);
      AppSettingsStore.saveMusic(updated);
    };
  }

  @override
  void dispose() {
    BgmAudioService.instance.onSettingsChanged = null;
    super.dispose();
  }

  Future<void> _updateMusic(
    MusicSettings next, {
    bool forceRestart = false,
  }) async {
    setState(() => _music = next);
    await AppSettingsStore.saveMusic(next);
    await BgmAudioService.instance.applySettings(
      next,
      forceRestart: forceRestart,
    );
    if (widget.overlayRunning) {
      await OverlayBridge.setMusicMood(next.musicMood.key);
    }
  }

  Future<void> _pickDeviceMusic() async {
    try {
      final List<PlatformFile> files;
      if (_music.allowMultipleTracks) {
        files = await FilePicker.pickFiles(type: FileType.audio);
      } else {
        final single = await FilePicker.pickFile(type: FileType.audio);
        files = single != null ? [single] : const [];
      }
      if (files.isEmpty) return;

      final picked = <BgmTrack>[];
      for (final f in files) {
        final path = f.path;
        if (path == null || path.isEmpty) continue;
        final cleanTitle = f.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        picked.add(
          BgmTrack(
            id: 'user_${path.hashCode}',
            title: cleanTitle.isEmpty ? 'Custom Track' : cleanTitle,
            source: path,
            isAsset: false,
          ),
        );
      }
      if (picked.isEmpty) return;
      await _addOrReplaceTracks(picked);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open device audio picker on this device.'),
        ),
      );
    }
  }

  Future<void> _addOrReplaceTracks(List<BgmTrack> incoming) async {
    if (_music.allowMultipleTracks) {
      final updatedList = List<BgmTrack>.from(_music.playlist);
      for (final track in incoming) {
        if (!updatedList.contains(track)) {
          updatedList.add(track);
        }
      }
      final nextIdx = updatedList.indexOf(incoming.first);
      await _updateMusic(
        _music.copyWith(
          playlist: updatedList,
          activeTrackIndex: nextIdx >= 0 ? nextIdx : 0,
          isPlaying: true,
        ),
        forceRestart: true,
      );
    } else {
      await _updateMusic(
        _music.copyWith(
          playlist: [incoming.first],
          activeTrackIndex: 0,
          isPlaying: true,
        ),
        forceRestart: true,
      );
    }
  }

  Future<void> _toggleMultiTrack(bool allowMulti) async {
    final trimmedList = allowMulti
        ? _music.playlist
        : <BgmTrack>[_music.activeTrack];
    await _updateMusic(
      _music.copyWith(
        allowMultipleTracks: allowMulti,
        playlist: trimmedList,
        activeTrackIndex: allowMulti ? _music.activeTrackIndex : 0,
      ),
    );
  }

  Future<void> _removeTrackAt(int index) async {
    if (_music.playlist.length <= 1) return;
    final updated = List<BgmTrack>.from(_music.playlist)..removeAt(index);
    final nextIdx = _music.activeTrackIndex >= updated.length
        ? updated.length - 1
        : _music.activeTrackIndex;
    await _updateMusic(
      _music.copyWith(playlist: updated, activeTrackIndex: nextIdx),
      forceRestart: index == _music.activeTrackIndex && _music.isPlaying,
    );
  }

  void _popWithResult() {
    Navigator.of(context).pop(_music);
  }

  @override
  Widget build(BuildContext context) {
    final activeTrack = _music.activeTrack;
    final volumePct = (_music.volume * 100).round();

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
          title: const Text(
            'Background Music',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D2246),
              fontSize: 19,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
            children: [
              // 1. Now Playing & Transport Controls Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6B53FF), Color(0xFF9C7DFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x286B53FF),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _music.isPlaying
                                ? Icons.music_note_rounded
                                : Icons.music_off_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _music.isPlaying ? 'Now Playing' : 'Paused',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              Text(
                                activeTrack.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: _music.isPlaying ? 'Pause' : 'Play',
                          onPressed: () => _updateMusic(
                            _music.copyWith(isPlaying: !_music.isPlaying),
                          ),
                          icon: Icon(
                            _music.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                        if (_music.allowMultipleTracks &&
                            _music.playlist.length > 1)
                          IconButton(
                            tooltip: 'Next Track',
                            onPressed: () => BgmAudioService.instance.playNext(),
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Volume Control Row
                    Row(
                      children: [
                        Icon(
                          volumePct == 0
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        Expanded(
                          child: Slider(
                            value: _music.volume,
                            min: 0.0,
                            max: 1.0,
                            activeColor: Colors.white,
                            inactiveColor: Colors.white.withValues(alpha: 0.32),
                            onChanged: (v) {
                              setState(() => _music = _music.copyWith(volume: v));
                              BgmAudioService.instance.setVolume(v);
                            },
                            onChangeEnd: (v) {
                              AppSettingsStore.saveMusic(
                                _music.copyWith(volume: v),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 42,
                          child: Text(
                            '$volumePct%',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Replace / Add Music & Multi-Track Toggle Card
              _MusicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎧 Choose or Add Background Music',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Replace the built-in track with your own music file, or enable multi-track mode to queue several songs.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6B6285)),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Allow Multiple Tracks (Playlist)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: Color(0xFF2D2246),
                        ),
                      ),
                      subtitle: Text(
                        _music.allowMultipleTracks
                            ? 'Adding music appends to your playlist and loops every track.'
                            : 'Single-track mode: selecting a track replaces the active music.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B6285),
                        ),
                      ),
                      activeThumbColor: const Color(0xFF6B53FF),
                      value: _music.allowMultipleTracks,
                      onChanged: _toggleMultiTrack,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _pickDeviceMusic,
                        icon: const Icon(Icons.folder_open_rounded),
                        label: Text(
                          _music.allowMultipleTracks
                              ? 'Add Music File(s) from Phone'
                              : 'Pick Music File from Phone',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B42E8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Built-in Tracks',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF473D63),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BgmTrack.builtInTracks.map((track) {
                        final isCurrent = _music.activeTrack == track;
                        return ChoiceChip(
                          label: Text(
                            track.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: isCurrent
                                  ? Colors.white
                                  : const Color(0xFF3E345A),
                            ),
                          ),
                          selected: isCurrent,
                          selectedColor: const Color(0xFF6B53FF),
                          backgroundColor: const Color(0xFFF3EEFF),
                          showCheckmark: false,
                          onSelected: (_) => _addOrReplaceTracks([track]),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. Active Playlist Card
              _MusicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _music.allowMultipleTracks
                          ? '📃 Active Playlist (${_music.playlist.length})'
                          : '🎵 Selected Track',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...List.generate(_music.playlist.length, (i) {
                      final track = _music.playlist[i];
                      final isSelected = i == _music.activeTrackIndex;
                      return Material(
                        color: isSelected
                            ? const Color(0xFFEEE9FF)
                            : const Color(0xFFF8F6FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF6B53FF)
                                : const Color(0xFFE4DDF7),
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            track.isAsset
                                ? Icons.library_music_rounded
                                : Icons.audio_file_rounded,
                            color: isSelected
                                ? const Color(0xFF5B42E8)
                                : const Color(0xFF7B7296),
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: isSelected
                                  ? const Color(0xFF2D2246)
                                  : const Color(0xFF544B6E),
                            ),
                          ),
                          subtitle: Text(
                            track.isAsset ? 'Built-in audio' : 'Device file',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isSelected && _music.isPlaying)
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Color(0xFF5B42E8),
                                  size: 20,
                                ),
                              if (_music.playlist.length > 1)
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Color(0xFF8B7CA8),
                                  ),
                                  onPressed: () => _removeTrackAt(i),
                                ),
                            ],
                          ),
                          onTap: () => _updateMusic(
                            _music.copyWith(
                              activeTrackIndex: i,
                              isPlaying: true,
                            ),
                            forceRestart: true,
                          ),
                        ),
                      );
                    }).expand((w) => [w, const SizedBox(height: 8)]),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4. Chibi Music Reaction Mood
              _MusicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✨ Melo Music Reaction Mood',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2246),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Controls how Melo dances and reacts while background or phone music plays.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6B6285)),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MusicMoodSetting.values.map((setting) {
                        final selected = _music.musicMood == setting;
                        return ChoiceChip(
                          label: Text(
                            setting.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF473D63),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFF7B68EE),
                          backgroundColor: const Color(0xFFF3EEFF),
                          showCheckmark: false,
                          onSelected: (_) => _updateMusic(
                            _music.copyWith(musicMood: setting),
                          ),
                        );
                      }).toList(),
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

class _MusicCard extends StatelessWidget {
  const _MusicCard({required this.child});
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
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}
