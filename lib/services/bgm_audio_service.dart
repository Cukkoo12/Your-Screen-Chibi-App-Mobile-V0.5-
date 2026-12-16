import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../models/app_settings.dart';

/// Singleton background music controller supporting built-in tracks,
/// custom user-selected device audio files, live volume adjustments,
/// and optional multi-track looping playlists.
class BgmAudioService {
  BgmAudioService._() {
    try {
      _completeSub = _player.onPlayerComplete.listen((_) {
        _handleTrackCompleted();
      });
    } catch (_) {}
  }

  static final BgmAudioService instance = BgmAudioService._();

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  MusicSettings _current = const MusicSettings();
  void Function(MusicSettings updated)? onSettingsChanged;

  MusicSettings get current => _current;

  Future<void> applySettings(MusicSettings next, {bool forceRestart = false}) async {
    final prevTrack = _current.activeTrack;
    final wasPlaying = _current.isPlaying;
    _current = next;

    try {
      await _player.setVolume(next.volume);
      final multiLoop = next.allowMultipleTracks && next.playlist.length > 1;
      await _player.setReleaseMode(
        multiLoop ? ReleaseMode.release : ReleaseMode.loop,
      );

      if (!next.isPlaying) {
        if (wasPlaying) {
          await _player.pause();
        }
        return;
      }

      final trackChanged = prevTrack != next.activeTrack;
      if (forceRestart || trackChanged || !wasPlaying) {
        final track = next.activeTrack;
        final source = track.isAsset
            ? AssetSource(track.source)
            : DeviceFileSource(track.source);
        await _player.stop();
        await _player.play(source, volume: next.volume);
      }
    } catch (_) {
      // Safe no-op in headless widget tests or missing audio file.
    }
  }

  Future<void> setVolume(double volume) async {
    _current = _current.copyWith(volume: volume);
    try {
      await _player.setVolume(_current.volume);
    } catch (_) {}
  }

  Future<void> playNext() async {
    if (_current.playlist.isEmpty) return;
    final nextIdx = (_current.activeTrackIndex + 1) % _current.playlist.length;
    final updated = _current.copyWith(
      activeTrackIndex: nextIdx,
      isPlaying: true,
    );
    await applySettings(updated, forceRestart: true);
    onSettingsChanged?.call(_current);
  }

  Future<void> stop() async {
    _current = _current.copyWith(isPlaying: false);
    try {
      await _player.stop();
    } catch (_) {}
  }

  void _handleTrackCompleted() {
    if (!_current.isPlaying) return;
    if (_current.allowMultipleTracks && _current.playlist.length > 1) {
      playNext();
    }
  }

  Future<void> dispose() async {
    await _completeSub?.cancel();
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
