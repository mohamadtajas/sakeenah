const _quranAyahCount = 6236;

/// A stable 1-based ayah ordinal for the day.
///
/// The rule is shared with the desktop app (`src-tauri/src/quran.rs`): the
/// ordinal advances by exactly one ayah per calendar day, so both apps show
/// the same ayah on the same date. `shared/daily-ayah-vectors.json` locks the
/// rule on both sides.
int dailyAyahOrdinal(String dateKey) {
  final parsed = DateTime.tryParse(dateKey);
  final date = parsed ?? DateTime.now();
  // Drop any time zone so the count is calendar days only.
  final daysSinceCe =
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(1, 1, 1)).inDays +
      1;
  return daysSinceCe % _quranAyahCount + 1;
}
