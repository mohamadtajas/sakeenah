import 'package:drift/drift.dart';

import '../audio/anasheed_catalog.dart';
import '../db/app_database.dart';

/// Saved anasheed playlists. Tracks keep their licence and landing URL so CC
/// BY attribution survives even when the row itself stays terse.
class AnasheedPlaylistRepository {
  AnasheedPlaylistRepository(this._db);

  final AppDatabase _db;

  Future<List<AnasheedPlaylist>> playlists() {
    return (_db.select(_db.anasheedPlaylists)..orderBy([
          (table) => OrderingTerm(expression: table.sortOrder),
          (table) => OrderingTerm(expression: table.id),
        ]))
        .get();
  }

  Future<AnasheedPlaylist?> playlist(int id) {
    return (_db.select(
      _db.anasheedPlaylists,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  Future<int> create(String name) async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(MAX(sort_order), -1) AS value FROM anasheed_playlists',
        )
        .getSingle();
    return _db
        .into(_db.anasheedPlaylists)
        .insert(
          AnasheedPlaylistsCompanion.insert(
            name: name,
            createdAt: DateTime.now(),
            sortOrder: row.read<int>('value') + 1,
          ),
        );
  }

  Future<void> rename(int id, String name) {
    return (_db.update(
      _db.anasheedPlaylists,
    )..where((table) => table.id.equals(id))).write(
      AnasheedPlaylistsCompanion(name: Value(name)),
    );
  }

  Future<void> delete(int id) {
    return (_db.delete(
      _db.anasheedPlaylists,
    )..where((table) => table.id.equals(id))).go();
  }

  Future<List<AnasheedPlaylistTrack>> tracks(int playlistId) {
    return (_db.select(_db.anasheedPlaylistTracks)..where(
          (table) => table.playlistId.equals(playlistId),
        )..orderBy([(table) => OrderingTerm(expression: table.position)]))
        .get();
  }

  Future<void> addTrack(int playlistId, AnasheedTrack track) async {
    await _db.transaction(() async {
      final next = await _nextPosition(playlistId);
      await _db
          .into(_db.anasheedPlaylistTracks)
          .insert(
            AnasheedPlaylistTracksCompanion.insert(
              playlistId: playlistId,
              position: next,
              trackId: track.id,
              title: track.title,
              creator: track.creator,
              licence: track.license,
              licenceVersion: track.licenseVersion,
              audioUrl: track.audioUrl,
              landingUrl: track.landingUrl,
              source: track.source,
              durationMs: Value(track.duration?.inMilliseconds ?? 0),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  Future<void> removeTrack(int id) async {
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.anasheedPlaylistTracks,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      if (row == null) return;
      await (_db.delete(
        _db.anasheedPlaylistTracks,
      )..where((table) => table.id.equals(id))).go();
      await _db.customStatement(
        'UPDATE anasheed_playlist_tracks SET position = position - 1 '
        'WHERE playlist_id = ? AND position > ?',
        [row.playlistId, row.position],
      );
    });
  }

  Future<void> move(int id, int position) async {
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.anasheedPlaylistTracks,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      if (row == null) return;
      final rows = await tracks(row.playlistId);
      final target = position.clamp(0, rows.length - 1);
      final ordered = rows.where((item) => item.id != id).toList()
        ..insert(target, row);
      for (var index = 0; index < ordered.length; index++) {
        await (_db.update(_db.anasheedPlaylistTracks)..where(
              (table) => table.id.equals(ordered[index].id),
            ))
            .write(AnasheedPlaylistTracksCompanion(position: Value(index)));
      }
    });
  }

  Future<int> _nextPosition(int playlistId) async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(MAX(position), -1) AS value FROM '
          'anasheed_playlist_tracks WHERE playlist_id = ?',
          variables: [Variable.withInt(playlistId)],
        )
        .getSingle();
    return row.read<int>('value') + 1;
  }
}
