import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah_mobile/data/audio/anasheed_catalog.dart';
import 'package:sakeenah_mobile/data/audio/anasheed_seed.dart';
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

class _FakeBundle extends AssetBundle {
  _FakeBundle(this.body);

  final String body;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(body)));

  @override
  Future<String> loadString(String key, {bool cache = true}) async => body;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seed file is valid, licensed and labelled', () async {
    final seed = await AnasheedSeed.load(bundle: rootBundle);

    expect(seed, isNotNull);
    expect(seed!.tracks, hasLength(8));
    for (final track in seed.tracks) {
      expect(track.audioUrl, startsWith('https://archive.org/download/'));
      expect(track.landingUrl, startsWith('https://archive.org/details/'));
      expect(['cc0', 'publicdomain', 'by'], contains(track.license));
      expect(track.creator, isNotEmpty);
      expect(track.licenseLabel, isNot(contains('UNKNOWN')));
      expect(track.title, isNotEmpty);
    }
  });

  test('ensureSeed runs once and respects deletion', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = AnasheedPlaylistRepository(db);

    expect(await repo.ensureSeed(bundle: rootBundle), isTrue);
    final seeded = (await repo.playlists()).single;
    expect(seeded.name, 'أناشيد مختارة');
    expect(await repo.tracks(seeded.id), hasLength(8));

    await repo.delete(seeded.id);

    expect(await repo.ensureSeed(bundle: rootBundle), isFalse);
    expect(await repo.playlists(), isEmpty);
  });

  test('an unknown licence never renders as a CC claim', () {
    expect(
      anasheedTrackFixture(id: 'x', license: 'unknown').licenseLabel,
      'ترخيص غير محدد',
    );
  });

  test('a malformed seed asset is ignored, not fatal', () async {
    final bundle = _FakeBundle('{"tracks": [');
    expect(await AnasheedSeed.load(bundle: bundle), isNull);

    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = AnasheedPlaylistRepository(db);

    expect(await repo.ensureSeed(bundle: bundle), isFalse);
    expect(await repo.playlists(), isEmpty);
  });
}
