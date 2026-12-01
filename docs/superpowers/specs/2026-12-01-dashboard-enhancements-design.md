# Dashboard enhancement pass — design

Date: 2026-12-01
Status: approved by owner (default order)

## Intent

Make the first screen answer the questions a returning user actually has: what is the next prayer, what is today’s ayah, how am I doing with prayers/adhkar, and where did I stop reading or listening.

The current mobile dashboard is next-prayer hero → today’s prayer card → three feature cards. It has no daily ayah, continue-reading or continue-listening. Desktop Home already has a daily ayah card, but it sits below the adhkar cards.

## Goals

- Mobile dashboard order: prayer hero → daily ayah → today’s prayers + streak → continue reading/listening → adhkar progress → quick shortcuts.
- Daily ayah is a full-width card in row two, with the Uthmani text, surah/ayah label and a tap target that opens the reader.
- Add useful continuation and progress detail without making the dashboard feel like a second Worship page.
- Mirror the same emphasis on desktop Home where it makes sense, without duplicating the dedicated Worship page.
- Preserve offline-first behavior, Quran text, prayer calculations, streak logic and notification behavior.
- Bump the product version to 0.6.0.
- Refresh the remaining older mobile screenshots and finish the release follow-ups.

## Non-goals

- No new database schema or content changes.
- No changes to prayer-time calculations, adhan scheduling or notification permissions.
- No new account, sync or cloud features.
- No Play Store publishing or release-signing setup.
- No redesign of the bottom navigation or desktop sidebar.

## Constraints

- Mobile supports Arabic RTL and English LTR, light/dark, 320–900 logical widths and 2× text.
- Amiri Quran text stays at line-height ≥ 2.0.
- Every dashboard card must degrade cleanly when its data is missing or still loading.
- All cards use existing semantic theme tokens and 16 px card / 12 px control radii.

## Approaches considered

1. **Reorder only.** Move the existing feature cards and add no new data. Smallest change, but does not add the detail the owner asked for.
2. **Richer dashboard, reuse existing repositories (chosen).** Add daily ayah, reader position, current playback and adhkar progress cards using existing services; keep the prayer card and shortcuts. Desktop Home only reorders and adds continuation, avoiding duplicate prayer logging.
3. **Full dashboard rebuild with new aggregate endpoint.** More control, but unnecessary for a local-first app and risks touching data/behavior.

Approach 2 is chosen: it adds the requested information without new storage or architecture.

## Mobile design

1. **Next-prayer hero** — unchanged: next prayer, countdown, hijri date, streak, qibla shortcut.
2. **Daily ayah card** — full width. Label “آية اليوم / Ayah of the day”, Amiri Quran text at ~1.25–1.35 rem with line-height 2.05, surah and ayah label, subtle “open in Mushaf” affordance. Data: `quran.ayahByOrdinal(dailyAyahOrdinal(localDateKey(now)))`. Tap opens `QuranReaderPage.surah` at that ayah.
3. **Today’s prayers + streak** — existing card, unchanged content and actions.
4. **Continuation strip** — two compact cards when both exist:
   - **Continue reading**: reader position (surah name + ayah), opens the reader at that position.
   - **Continue listening**: current playback track (title + reciter/subtitle), play/pause and open-player actions; hidden when nothing is loaded.
   If only one exists it spans the row; if neither exists the section is omitted.
5. **Adhkar snapshot** — morning/evening progress bars with percent or “done”, plus the adhkar streak. Tap opens the Adhkar tab. Uses existing adhkar categories and practice repository.
6. **Quick shortcuts** — the existing Quran, Adhkar and Audio feature cards, kept at the bottom.

Loading rules: prayer content renders immediately; extra cards load independently and are omitted while unavailable, so a slow Quran/adhkar read never blocks the hero. The dashboard refreshes extras when it resumes and when reader/playback state changes.

## Desktop design

Home order becomes:

1. Next prayer
2. Daily ayah
3. Continue listening / recent
4. Adhkar cards
5. Hero and the existing radio/reciter/station sections

Desktop does not get a duplicate prayer-log card; the dedicated Prayer page remains the place for logging.

## Version and release

- Bump mobile, desktop package and Tauri versions to 0.6.0.
- Update the preview/prerelease notes and rebuild the APK and unsigned Windows installer.
- Refresh mobile screenshots 09 (location onboarding), 13 (offline audio error) and 15 (downloads).
- Test install/uninstall of the Windows NSIS installer.
- After verification and owner approval, merge PR #1 and publish the stable 0.6.0 release.
- Clean generated build outputs and caches after the release.

## Testing

- Widget tests assert the dashboard order, daily ayah card, empty/loaded continuation states and adhkar snapshot.
- Existing 320×640 @2× layout matrix must still pass in Arabic/English and light/dark.
- `flutter analyze`, full `flutter test`, debug/release APK builds.
- `npm run check`, `npm run check:theme`, `npm run build`, unsigned Tauri bundle and native launch.
- Visual check at 1080×2400, 1024 and 1440.
- Re-capture the three remaining mobile screenshots only after their states are verified.

## Separate open item

The missing adhan notifications are still under investigation and are not changed by this dashboard pass. They need the phone’s Notification health values or an ADB connection.
