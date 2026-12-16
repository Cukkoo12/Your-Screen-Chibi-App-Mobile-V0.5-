/// Represents a versioned Chibi Character Pack.
/// Each app version can introduce a new chibi character, a high-FPS Rive rig
/// (`.riv`), and a matching app logo.
class ChibiCharacterPack {
  const ChibiCharacterPack({
    required this.id,
    required this.versionTag,
    required this.name,
    required this.title,
    required this.logoAsset,
    required this.riveAsset,
    required this.riveStateMachine,
    required this.accentHex,
    this.riveArtboard,
    this.fallbackSpriteAsset = 'assets/chibis/v1/chibi_idle.png',
  });

  final String id;
  final String versionTag;
  final String name;
  final String title;
  final String logoAsset;

  /// Path to the exported Rive 2D skeletal rig (e.g. `assets/chibis/v1/melo.riv`).
  /// When present, Your Screen Chibi automatically runs this `.riv` at 60–120 FPS!
  final String riveAsset;
  final String? riveArtboard;
  final String riveStateMachine;
  final int accentHex;
  final String fallbackSpriteAsset;
}

/// Central registry of all Chibi versions.
/// To add v2.0 later: export `assets/chibis/v2/<name>.riv` + `app_logo.png`
/// and register one entry here!
class ChibiCharacterRegistry {
  static const ChibiCharacterPack v1 = ChibiCharacterPack(
    id: 'v1_melo',
    versionTag: 'v1.0',
    name: 'Melo',
    title: 'Genshin-Style Melody Chibi',
    logoAsset: 'assets/chibis/v1/app_logo.png',
    riveAsset: 'assets/chibis/v1/melo.riv',
    riveArtboard: 'Melo',
    riveStateMachine: 'ChibiStateMachine',
    accentHex: 0xFF8B7BFF,
  );

  static const List<ChibiCharacterPack> allPacks = [v1];

  static ChibiCharacterPack get activePack => v1;
}
