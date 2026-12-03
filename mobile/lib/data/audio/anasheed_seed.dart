import 'dart:convert';

import 'package:flutter/services.dart';

import 'anasheed_catalog.dart';

/// The bundled CC-licensed playlist seeded on first launch.
class AnasheedSeed {
  const AnasheedSeed({required this.name, required this.tracks});

  final String name;
  final List<AnasheedTrack> tracks;

  static const assetPath = 'assets/data/anasheed_seed.json';

  /// Returns null when the asset is missing or malformed; the anasheed tab
  /// keeps working without a seeded playlist.
  static Future<AnasheedSeed?> load({AssetBundle? bundle}) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final name = (decoded['name'] as String?)?.trim();
      final list = decoded['tracks'];
      if (name == null || name.isEmpty || list is! List) return null;
      final tracks = <AnasheedTrack>[];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final track = AnasheedTrack.fromJson(item);
        if (track.audioUrl.isEmpty || track.title.isEmpty) continue;
        tracks.add(track);
      }
      if (tracks.isEmpty) return null;
      return AnasheedSeed(name: name, tracks: tracks);
    } catch (_) {
      return null;
    }
  }
}
