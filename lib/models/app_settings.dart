import 'dart:convert';
import 'chibi_state.dart';

/// Phone activity context mode (auto-detected via Android AccessibilityService
/// or manually overridden in Settings!).
enum AppContextMode {
  auto('auto', 'Auto Detect'),
  normal('normal', 'Normal Roam'),
  video('video', 'Watching Video'),
  game('game', 'Playing Game');

  const AppContextMode(this.key, this.label);
  final String key;
  final String label;

  static AppContextMode fromKey(String? key) {
    return AppContextMode.values.firstWhere(
      (e) => e.key == key,
      orElse: () => AppContextMode.auto,
    );
  }
}

/// Represents a single background music track (either built-in asset or user device file).
class BgmTrack {
  const BgmTrack({
    required this.id,
    required this.title,
    required this.source,
    required this.isAsset,
  });

  final String id;
  final String title;
  final String source;
  final bool isAsset;

  static const BgmTrack defaultChill = BgmTrack(
    id: 'builtin_chill_box',
    title: 'Melo Chill Box (Built-in)',
    source: 'audio/melo_chill_box.wav',
    isAsset: true,
  );

  static const BgmTrack defaultPop = BgmTrack(
    id: 'builtin_starlight_pop',
    title: 'Starlight Pop (Built-in)',
    source: 'audio/starlight_pop.wav',
    isAsset: true,
  );

  static const List<BgmTrack> builtInTracks = [defaultChill, defaultPop];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        'isAsset': isAsset,
      };

  factory BgmTrack.fromJson(Map<String, dynamic> json) {
    return BgmTrack(
      id: (json['id'] as String?) ?? defaultChill.id,
      title: (json['title'] as String?) ?? defaultChill.title,
      source: (json['source'] as String?) ?? defaultChill.source,
      isAsset: (json['isAsset'] as bool?) ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BgmTrack && other.id == id && other.source == source;

  @override
  int get hashCode => Object.hash(id, source);
}

/// Music screen state passed between Settings <-> Music screens and persisted locally.
class MusicSettings {
  const MusicSettings({
    this.isPlaying = false,
    this.volume = 0.65,
    this.allowMultipleTracks = false,
    this.playlist = const [BgmTrack.defaultChill],
    this.activeTrackIndex = 0,
    this.musicMood = MusicMoodSetting.auto,
  });

  final bool isPlaying;
  final double volume;
  final bool allowMultipleTracks;
  final List<BgmTrack> playlist;
  final int activeTrackIndex;
  final MusicMoodSetting musicMood;

  BgmTrack get activeTrack {
    if (playlist.isEmpty) return BgmTrack.defaultChill;
    final idx = activeTrackIndex.clamp(0, playlist.length - 1);
    return playlist[idx];
  }

  MusicSettings copyWith({
    bool? isPlaying,
    double? volume,
    bool? allowMultipleTracks,
    List<BgmTrack>? playlist,
    int? activeTrackIndex,
    MusicMoodSetting? musicMood,
  }) {
    final nextList = playlist ?? this.playlist;
    final safeList = nextList.isEmpty ? const [BgmTrack.defaultChill] : nextList;
    final nextIdx = (activeTrackIndex ?? this.activeTrackIndex)
        .clamp(0, safeList.length - 1);
    return MusicSettings(
      isPlaying: isPlaying ?? this.isPlaying,
      volume: (volume ?? this.volume).clamp(0.0, 1.0),
      allowMultipleTracks: allowMultipleTracks ?? this.allowMultipleTracks,
      playlist: safeList,
      activeTrackIndex: nextIdx,
      musicMood: musicMood ?? this.musicMood,
    );
  }

  String encodePlaylist() =>
      jsonEncode(playlist.map((t) => t.toJson()).toList());

  static List<BgmTrack> decodePlaylist(String? raw) {
    if (raw == null || raw.isEmpty) return const [BgmTrack.defaultChill];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(BgmTrack.fromJson)
          .toList();
      return parsed.isEmpty ? const [BgmTrack.defaultChill] : parsed;
    } catch (_) {
      return const [BgmTrack.defaultChill];
    }
  }
}

/// Complete persistent user settings passed cleanly across Home -> Settings -> Music!
class AppSettingsData {
  const AppSettingsData({
    this.characterName = 'Melo',
    this.characterVersion = '1.0',
    this.activityLevel = ActivityLevel.lively,
    this.sizePreset = ChibiSizePreset.normal,
    this.contextMode = AppContextMode.auto,
    this.music = const MusicSettings(),
  });

  final String characterName;
  final String characterVersion;
  final ActivityLevel activityLevel;
  final ChibiSizePreset sizePreset;
  final AppContextMode contextMode;
  final MusicSettings music;

  AppSettingsData copyWith({
    String? characterName,
    String? characterVersion,
    ActivityLevel? activityLevel,
    ChibiSizePreset? sizePreset,
    AppContextMode? contextMode,
    MusicSettings? music,
  }) {
    return AppSettingsData(
      characterName: characterName ?? this.characterName,
      characterVersion: characterVersion ?? this.characterVersion,
      activityLevel: activityLevel ?? this.activityLevel,
      sizePreset: sizePreset ?? this.sizePreset,
      contextMode: contextMode ?? this.contextMode,
      music: music ?? this.music,
    );
  }
}
