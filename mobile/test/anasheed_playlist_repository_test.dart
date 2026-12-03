import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah_mobile/data/audio/anasheed_catalog.dart';
import 'package:sakeenah_mobile/data/db/app_database.dart';
import 'package:sakeenah_mobile/data/repositories/anasheed_playlist_repository.dart';

AnasheedTrack anasheedTrackFixture({
  required String id,
  String title = 'نشيد',
  String creator = 'فنان',
  String license = 'cc0',
  String licenseVersion = '1.0',
}) => AnasheedTrack(
  id: id,
  title: title,
  creator: creator,
  license: license,
  licenseVersion: licenseVersion,
  audioUrl: 'https://archive.org/download/$id/$id.mp3',
  landingUrl: 'https://archive.org/details/$id',
  source: 'archive_org',
  duration: const Duration(seconds: 120),
);

void main() {
  late AppDatabase db;
  late AnasheedPlaylistRepository repo;

  setUp(() {
    db = AppDatabase.memory();
    repo = AnasheedPlaylistRepository(db);
  });

  tearDown(() => db.close());

  test('playlists keep order, dedupe tracks and cascade on delete', () async {
    final id = await repo.create('أناشيد مختارة');
    final track = anasheedTrackFixture(id: 'a', title: 'طلع البدر');
    await repo.addTrack(id, track);
    await repo.addTrack(id, track);
    await repo.addTrack(id, anasheedTrackFixture(id: 'b', title: 'يا راحلين'));

    final rows = await repo.tracks(id);
    expect(rows.map((row) => row.trackId), ['a', 'b']);
    expect(rows.map((row) => row.position), [0, 1]);
    expect(rows.first.creator, 'فنان');
    expect(rows.first.licence, 'cc0');

    await repo.delete(id);
    expect(await repo.playlists(), isEmpty);
    expect(await repo.tracks(id), isEmpty);
  });

  test('removing a track compacts the remaining positions', () async {
    final id = await repo.create('قائمة');
    for (final name in ['a', 'b', 'c']) {
      await repo.addTrack(id, anasheedTrackFixture(id: name));
    }
    final middle = (await repo.tracks(id))[1];

    await repo.removeTrack(middle.id);

    final rows = await repo.tracks(id);
    expect(rows.map((row) => row.trackId), ['a', 'c']);
    expect(rows.map((row) => row.position), [0, 1]);
  });

  test('moving a track reorders without gaps', () async {
    final id = await repo.create('قائمة');
    for (final name in ['a', 'b', 'c']) {
      await repo.addTrack(id, anasheedTrackFixture(id: name));
    }
    final first = (await repo.tracks(id)).first;

    await repo.move(first.id, 2);

    final rows = await repo.tracks(id);
    expect(rows.map((row) => row.trackId), ['b', 'c', 'a']);
    expect(rows.map((row) => row.position), [0, 1, 2]);
  });

  test('renaming keeps the playlist and its tracks', () async {
    final id = await repo.create('قائمة');
    await repo.addTrack(id, anasheedTrackFixture(id: 'a'));

    await repo.rename(id, 'المفضلة');

    expect((await repo.playlists()).single.name, 'المفضلة');
    expect(await repo.tracks(id), hasLength(1));
  });

  test('new playlists sort after older ones', () async {
    await repo.create('الأولى');
    await repo.create('الثانية');

    expect(
      (await repo.playlists()).map((playlist) => playlist.name),
      ['الأولى', 'الثانية'],
    );
  });
}
