import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/chibi_state.dart';

/// Persistent device storage for character, behavior, context, and music settings.
class AppSettingsStore {
  static const _kActivityLevel = 'chibi_activity_level';
  static const _kSizePreset = 'chibi_size_preset';
  static const _kContextMode = 'chibi_context_mode';
  static const _kMusicPlaying = 'bgm_is_playing';
  static const _kMusicVolume = 'bgm_volume';
  static const _kMusicMulti = 'bgm_allow_multi';
  static const _kMusicPlaylist = 'bgm_playlist_json';
  static const _kMusicActiveIdx = 'bgm_active_index';
  static const _kMusicMood = 'bgm_mood';

  static Future<AppSettingsData> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final playlist = MusicSettings.decodePlaylist(
        prefs.getString(_kMusicPlaylist),
      );
      final activeIdx = (prefs.getInt(_kMusicActiveIdx) ?? 0)
          .clamp(0, playlist.length - 1);
      final music = MusicSettings(
        isPlaying: prefs.getBool(_kMusicPlaying) ?? false,
        volume: (prefs.getDouble(_kMusicVolume) ?? 0.65).clamp(0.0, 1.0),
        allowMultipleTracks: prefs.getBool(_kMusicMulti) ?? false,
        playlist: playlist,
        activeTrackIndex: activeIdx,
        musicMood: MusicMoodSetting.fromKey(prefs.getString(_kMusicMood)),
      );
      return AppSettingsData(
        activityLevel: ActivityLevel.fromKey(prefs.getString(_kActivityLevel)),
        sizePreset: ChibiSizePreset.fromKey(prefs.getString(_kSizePreset)),
        contextMode: AppContextMode.fromKey(prefs.getString(_kContextMode)),
        music: music,
      );
    } catch (_) {
      return const AppSettingsData();
    }
  }

  static Future<void> save(AppSettingsData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kActivityLevel, data.activityLevel.key);
      await prefs.setString(_kSizePreset, data.sizePreset.key);
      await prefs.setString(_kContextMode, data.contextMode.key);
      await saveMusic(data.music, prefs: prefs);
    } catch (_) {
      // Safe fallback in headless tests without SharedPreferences binding.
    }
  }

  static Future<void> saveMusic(
    MusicSettings music, {
    SharedPreferences? prefs,
  }) async {
    try {
      final store = prefs ?? await SharedPreferences.getInstance();
      await store.setBool(_kMusicPlaying, music.isPlaying);
      await store.setDouble(_kMusicVolume, music.volume);
      await store.setBool(_kMusicMulti, music.allowMultipleTracks);
      await store.setString(_kMusicPlaylist, music.encodePlaylist());
      await store.setInt(_kMusicActiveIdx, music.activeTrackIndex);
      await store.setString(_kMusicMood, music.musicMood.key);
    } catch (_) {}
  }
}
