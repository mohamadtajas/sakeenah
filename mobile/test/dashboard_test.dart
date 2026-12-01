import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakeenah_mobile/data/app_services.dart';
import 'package:sakeenah_mobile/data/db/app_database.dart';
import 'package:sakeenah_mobile/data/models/adhkar.dart' as domain;
import 'package:sakeenah_mobile/data/worship/adhkar_practice.dart';
import 'package:sakeenah_mobile/data/worship/prayer_settings.dart';
import 'package:sakeenah_mobile/features/dashboard/dashboard_extras.dart';
import 'package:sakeenah_mobile/features/dashboard/dashboard_page.dart';
import 'package:sakeenah_mobile/l10n/app_localizations.dart';
import 'package:sakeenah_mobile/theme/sakeenah_theme.dart';

void main() {
  setUpAll(() async {
    await AppServices.initialize(
      database: AppDatabase.memory(),
      bundle: _FileAssetBundle(),
    );
  });

  tearDownAll(AppServices.shutdown);

  setUp(() async {
    await AppServices.current.updatePrayerSettings(
      PrayerSettings.defaults(timezone: 'Asia/Riyadh'),
    );
    await AppServices.current.database
        .delete(AppServices.current.database.readerState)
        .go();
  });

  Future<void> pumpDashboard(
    WidgetTester tester, {
    DashboardReaderOpener? openReader,
  }) async {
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
        theme: SakeenahTheme.dark(),
        home: Scaffold(
          body: DashboardPage(
            onSelectTab: (_) {},
            clock: () => DateTime.utc(2026, 11, 26, 3),
            openReader: openReader,
          ),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('dashboard fits a narrow phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    expect(find.text('الصلاة القادمة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('shows the next prayer, times, streak and location hint', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    expect(find.text('الصلاة القادمة'), findsOneWidget);
    expect(find.text('الفجر'), findsWidgets);
    expect(find.text('مواقيت اليوم'), findsOneWidget);
    expect(find.textContaining('سلسلة الصلوات'), findsWidgets);
    expect(find.textContaining('لم يتم ضبط موقعك'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('prayer-2026-11-26-fajr')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('prayer-2026-11-26-isha')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a prayer logs it and updates the streak', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    await tester.tap(find.byKey(const ValueKey('prayer-2026-11-26-fajr')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
    final streak = await AppServices.current.prayerLog.streak('2026-11-26');
    expect(streak.todayCount, 1);
    expect(find.text('اليوم: 1 / 5'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('prayer-2026-11-26-fajr')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect((await AppServices.current.prayerLog.day('2026-11-26')).count, 0);
  });

  testWidgets('cannot log a prayer before its time', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);
    await tester.tap(find.byKey(const ValueKey('prayer-2026-11-26-dhuhr')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect((await AppServices.current.prayerLog.day('2026-11-26')).count, 0);
  });
  testWidgets('can mark the day excused and undo it', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    await tester.tap(find.text('احتساب اليوم معذورًا'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      (await AppServices.current.prayerLog.day('2026-11-26')).excused,
      isTrue,
    );
    expect(find.text('إلغاء عذر اليوم'), findsOneWidget);

    await tester.tap(find.text('إلغاء عذر اليوم'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      (await AppServices.current.prayerLog.day('2026-11-26')).excused,
      isFalse,
    );
  });

  testWidgets('shows daily ayah in the second row', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    final hero = tester.getTopLeft(
      find.byKey(const ValueKey('dashboard-prayer-hero')),
    );
    final ayah = tester.getTopLeft(
      find.byKey(const ValueKey('dashboard-daily-ayah')),
    );
    final prayers = tester.getTopLeft(
      find.byKey(const ValueKey('dashboard-prayer-card')),
    );
    expect(hero.dy, lessThan(ayah.dy));
    expect(ayah.dy, lessThan(prayers.dy));
    expect(find.textContaining('آية اليوم'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('dashboard-daily-ayah-label')),
      findsOneWidget,
    );
  });

  testWidgets('continue reading shows the saved position', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await AppServices.current.quranReader.savePosition(1, 4);
    await pumpDashboard(tester);

    expect(
      find.byKey(const ValueKey('dashboard-continue-reading')),
      findsOneWidget,
    );
    final label = tester.widget<Text>(
      find.byKey(const ValueKey('dashboard-continue-reading-label')),
    );
    expect(label.data, contains('4'));
  });

  testWidgets('refreshes continue reading after the reader closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await AppServices.current.quranReader.savePosition(1, 4);
    int? openedSurah;
    int? openedAyah;
    await pumpDashboard(
      tester,
      openReader: (context, {required surah, ayah}) async {
        openedSurah = surah;
        openedAyah = ayah;
        await AppServices.current.quranReader.savePosition(2, 255);
      },
    );

    await tester.tap(find.byKey(const ValueKey('dashboard-continue-reading')));
    await tester.pumpAndSettle();

    expect(openedSurah, 1);
    expect(openedAyah, 4);
    final label = tester.widget<Text>(
      find.byKey(const ValueKey('dashboard-continue-reading-label')),
    );
    expect(label.data, contains('255'));
  });

  testWidgets('adhkar snapshot fits small phones at 2x with progress', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const categories = [
      domain.AdhkarCategory(
        id: 'morning',
        title: 'أذكار الصباح',
        featured: true,
        itemCount: 24,
        streakKey: 'morning',
      ),
      domain.AdhkarCategory(
        id: 'evening',
        title: 'أذكار المساء',
        featured: true,
        itemCount: 22,
        streakKey: 'evening',
      ),
    ];
    const progress = {
      'morning': AdhkarCategoryProgress(
        completedItems: 24,
        totalItems: 24,
        completedRepeats: 358,
        totalRepeats: 358,
      ),
      'evening': AdhkarCategoryProgress(
        completedItems: 22,
        totalItems: 22,
        completedRepeats: 257,
        totalRepeats: 257,
      ),
    };
    const streak = AdhkarStreak(
      current: 12,
      best: 30,
      todayMorning: true,
      todayEvening: false,
    );

    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final width in const [320.0, 360.0]) {
        tester.view.physicalSize = Size(width, 640);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: SakeenahTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdhkarSnapshotCard(
                  categories: categories,
                  progress: progress,
                  streak: streak,
                  onOpen: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('omits continuation when there is no saved position', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpDashboard(tester);

    expect(
      find.byKey(const ValueKey('dashboard-continue-reading')),
      findsNothing,
    );
  });
}

class _FileAssetBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}
