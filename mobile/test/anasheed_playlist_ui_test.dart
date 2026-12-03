import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakeenah_mobile/data/app_services.dart';
import 'package:sakeenah_mobile/data/audio/anasheed_catalog.dart';
import 'package:sakeenah_mobile/data/audio/playback_controller.dart';
import 'package:sakeenah_mobile/data/db/app_database.dart';
import 'package:sakeenah_mobile/data/repositories/anasheed_playlist_repository.dart';
import 'package:sakeenah_mobile/data/worship/prayer_settings.dart';
import 'package:sakeenah_mobile/features/audio/anasheed_playlist_page.dart';
import 'package:sakeenah_mobile/l10n/app_localizations.dart';
import 'package:sakeenah_mobile/theme/sakeenah_theme.dart';

import 'support/fake_audio_engine.dart';

void main() {
  late AnasheedPlaylistRepository repository;
  late PlaybackController playback;

  setUpAll(() async {
    await AppServices.initialize(database: AppDatabase.memory());
    await AppServices.current.updatePrayerSettings(
      PrayerSettings.defaults().copyWith(configured: true),
    );
  });

  tearDownAll(AppServices.shutdown);

  setUp(() {
    repository = AppServices.current.anasheedPlaylists;
    playback = PlaybackController(FakeAudioEngine());
  });

  tearDown(() => playback.dispose());

  Future<int> seedPlaylist(String name) async {
    final id = await repository.create(name);
    for (final entry in const [('a', 'طلع البدر'), ('b', 'يا راحلين')]) {
      await repository.addTrack(
        id,
        AnasheedTrack(
          id: entry.$1,
          title: entry.$2,
          creator: 'فنان',
          license: 'cc0',
          licenseVersion: '1.0',
          audioUrl: 'https://archive.org/download/${entry.$1}.mp3',
          landingUrl: 'https://archive.org/details/${entry.$1}',
          source: 'archive_org',
          duration: const Duration(seconds: 90),
        ),
      );
    }
    return id;
  }

  Future<void> pumpPage(
    WidgetTester tester,
    int id, {
    String title = 'قائمة',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: SakeenahTheme.light(),
        home: AnasheedPlaylistPage(
          playlistId: id,
          title: title,
          repository: repository,
          playback: playback,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('play all starts the queue at the tapped row', (tester) async {
    final id = await seedPlaylist('قائمة');
    await pumpPage(tester, id);

    await tester.tap(find.byKey(const ValueKey('playlist-play-1')));
    await tester.pumpAndSettle();

    expect(playback.queue, hasLength(2));
    expect(playback.index, 1);
    expect(playback.current?.id, 'anasheed:b');
  });

  testWidgets('removing a row persists and updates the list', (tester) async {
    final id = await seedPlaylist('قائمة');
    await pumpPage(tester, id);

    await tester.tap(find.byKey(const ValueKey('playlist-remove-0')));
    await tester.pumpAndSettle();

    expect(await repository.tracks(id), hasLength(1));
    expect(find.text('يا راحلين'), findsOneWidget);
    expect(find.text('طلع البدر'), findsNothing);
  });

  testWidgets('delete stops a playing queue and pops the page', (tester) async {
    final id = await seedPlaylist('قائمة');
    await pumpPage(tester, id);
    await tester.tap(find.byKey(const ValueKey('playlist-play-0')));
    await tester.pumpAndSettle();
    expect(playback.current, isNotNull);

    await tester.tap(find.byKey(const ValueKey('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف القائمة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('playlist-confirm-delete')));
    await tester.pumpAndSettle();

    expect(playback.current, isNull);
    expect(await repository.playlist(id), isNull);
    expect(find.byType(AnasheedPlaylistPage), findsNothing);
  });

  testWidgets('a track row exposes its source', (tester) async {
    final id = await seedPlaylist('قائمة');
    await pumpPage(tester, id);

    expect(find.byKey(const ValueKey('playlist-source-0')), findsOneWidget);
  });

  testWidgets('renaming shows the new title', (tester) async {
    final id = await seedPlaylist('قائمة');
    await pumpPage(tester, id);

    await tester.tap(find.byKey(const ValueKey('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعادة تسمية'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('rename-field')),
      'المفضلة',
    );
    await tester.tap(find.byKey(const ValueKey('rename-save')));
    await tester.pumpAndSettle();

    expect(find.text('المفضلة'), findsOneWidget);
    expect((await repository.playlist(id))!.name, 'المفضلة');
  });
}
