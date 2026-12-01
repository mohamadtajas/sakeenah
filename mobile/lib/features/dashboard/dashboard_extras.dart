import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../data/models/adhkar.dart';
import '../../data/models/quran.dart';
import '../../data/models/quran_reader.dart';
import '../../data/worship/adhkar_practice.dart';
import '../../data/worship/daily_ayah.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/sakeenah_theme.dart';
import '../audio/player_page.dart';
import '../quran/quran_reader_page.dart';

/// Everything the dashboard loads beyond the prayer schedule.
///
/// Each section is optional: a failed Quran, reader or adhkar read removes
/// that card instead of blocking the rest of the dashboard.
class DashboardExtras {
  const DashboardExtras({
    this.dailyAyah,
    this.dailySurah,
    this.position,
    this.positionSurahName,
    this.adhkarCategories = const [],
    this.adhkarProgress = const {},
    this.adhkarStreak,
  });

  final Ayah? dailyAyah;
  final Surah? dailySurah;
  final ReaderPosition? position;
  final String? positionSurahName;
  final List<AdhkarCategory> adhkarCategories;
  final Map<String, AdhkarCategoryProgress> adhkarProgress;
  final AdhkarStreak? adhkarStreak;
}

Future<DashboardExtras> loadDashboardExtras(
  AppServices services,
  String dateKey,
) async {
  Ayah? dailyAyah;
  Surah? dailySurah;
  try {
    dailyAyah = await services.quran.ayahByOrdinal(dailyAyahOrdinal(dateKey));
    if (dailyAyah != null) {
      dailySurah = await services.quran.surahByNumber(dailyAyah.surah);
    }
  } catch (_) {
    // The daily card is optional.
  }

  ReaderPosition? position;
  String? positionSurahName;
  try {
    position = await services.quranReader.position();
    if (position != null) {
      positionSurahName = (await services.quran.surahByNumber(position.surah))
          ?.name;
    }
  } catch (_) {
    // The continuation card is optional.
  }

  var categories = const <AdhkarCategory>[];
  var progress = const <String, AdhkarCategoryProgress>{};
  AdhkarStreak? streak;
  try {
    categories = (await services.adhkar.categories(featuredOnly: true))
        .where((category) => category.hasStreak)
        .toList(growable: false);
  } catch (_) {
    categories = const [];
  }
  if (categories.isNotEmpty) {
    try {
      progress = await services.adhkarPractice.allCategoryProgress(dateKey);
      streak = await services.adhkarPractice.streak(dateKey);
    } catch (_) {
      // Progress without reliable data would look like zero progress.
      categories = const [];
    }
  }

  return DashboardExtras(
    dailyAyah: dailyAyah,
    dailySurah: dailySurah,
    position: position,
    positionSurahName: positionSurahName,
    adhkarCategories: categories,
    adhkarProgress: progress,
    adhkarStreak: streak,
  );
}

class DailyAyahCard extends StatelessWidget {
  const DailyAyahCard({
    super.key,
    required this.ayah,
    required this.surah,
    required this.onOpen,
  });

  final Ayah ayah;
  final Surah? surah;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('dashboard-daily-ayah'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    l10n.quranDailyAyah,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 17,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ayah.text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: SakeenahTheme.quran(
                  Theme.of(context).textTheme.bodyLarge!,
                  size: 21,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.quranBookmarkAt(surah?.name ?? '', ayah.number),
                key: const ValueKey('dashboard-daily-ayah-label'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    super.key,
    required this.position,
    required this.surahName,
    required this.onOpen,
  });

  final ReaderPosition position;
  final String? surahName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('dashboard-continue-reading'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  size: 19,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranContinue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.quranResumeAt(surahName ?? '', position.ayah),
                      key: const ValueKey('dashboard-continue-reading-label'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContinueListeningCard extends StatelessWidget {
  const ContinueListeningCard({
    super.key,
    required this.services,
    required this.onOpen,
  });

  final AppServices services;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: services.playback,
      builder: (context, _) {
        final track = services.playback.current;
        if (track == null) return const SizedBox.shrink();
        return Card(
          key: const ValueKey('dashboard-continue-listening'),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      size: 19,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.dashboardContinueListening,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${track.subtitle} · ${track.reciterName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: services.playback.playing
                        ? l10n.audioPause
                        : l10n.audioPlay,
                    onPressed: services.playback.toggle,
                    icon: Icon(
                      services.playback.playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ContinuationSection extends StatelessWidget {
  const ContinuationSection({
    super.key,
    required this.reading,
    required this.listening,
  });

  final Widget? reading;
  final Widget? listening;

  @override
  Widget build(BuildContext context) {
    final children = [?reading, ?listening];
    if (children.isEmpty) return const SizedBox.shrink();
    if (children.length == 1) return children.single;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final stack = constraints.maxWidth < 420 || scale > 1.3;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [children[0], const SizedBox(height: 10), children[1]],
          );
        }
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class AdhkarSnapshotCard extends StatelessWidget {
  const AdhkarSnapshotCard({
    super.key,
    required this.categories,
    required this.progress,
    required this.streak,
    required this.onOpen,
  });

  final List<AdhkarCategory> categories;
  final Map<String, AdhkarCategoryProgress> progress;
  final AdhkarStreak? streak;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final rows = <Widget>[];
    for (final category in categories) {
      final current = progress[category.id];
      final fraction = current?.fraction ?? 0;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.streakKey == 'evening'
                          ? l10n.adhkarEvening
                          : l10n.adhkarMorning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.adhkarCategoryProgress(
                        current?.completedItems ?? 0,
                        category.itemCount,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 9,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${(fraction * 100).round()}%',
                    style: TextStyle(
                      fontSize: 9,
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 4,
                  color: current?.complete == true
                      ? scheme.primary
                      : scheme.secondary,
                  backgroundColor: scheme.outlineVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('dashboard-adhkar'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.nights_stay_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      l10n.dashboardAdhkarProgress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  if (streak != null && streak!.current > 0) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.adhkarStreakCount(streak!.current),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: scheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              ...rows,
            ],
          ),
        ),
      ),
    );
  }
}

typedef DashboardReaderOpener = Future<void> Function(
  BuildContext context, {
  required int surah,
  int? ayah,
});

/// Opens the saved reader position and completes when the reader is popped.
Future<void> openDashboardReader(
  BuildContext context, {
  required int surah,
  int? ayah,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => QuranReaderPage.surah(surah: surah, initialAyah: ayah),
    ),
  );
}

void openDashboardPlayer(BuildContext context, AppServices services) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlayerPage(playback: services.playback),
    ),
  );
}
