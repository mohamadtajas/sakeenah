# Dashboard Enhancements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enrich the mobile dashboard with a daily ayah in the second row, continuation and adhkar progress cards, mirror the priority on desktop Home, bump to 0.6.0, refresh the remaining screenshots and finish the release follow-ups.

**Architecture:** Reuse the existing Quran, reader, playback and adhkar repositories. Add a small mobile dashboard-extras loader and presentation widgets; do not add schema, endpoints or background work. Desktop Home only reorders existing sections and adds a compact continue-reading card.

**Tech Stack:** Flutter/Material 3, Drift repositories, Svelte 5, Tailwind CSS, Tauri 2.

**Spec:** `docs/superpowers/specs/2026-12-01-dashboard-enhancements-design.md`

## Global Constraints

- Quran text is never edited; Amiri Quran line-height stays ≥ 2.0.
- Arabic is the default locale; English and RTL/LTR mirroring must keep working.
- Cards use 16 px radii, controls 12 px, semantic theme colours only.
- Dashboard extras must never block the prayer hero or prayer card.
- 320×640 at 2× text, light/dark, Arabic/English must remain overflow-free.
- Version becomes **0.6.0** everywhere.
- No Play Store publishing or release-signing keys.
- Merge PR #1 only after the enhanced build passes local tests and visual checks.

## Review Focus

- Missing daily ayah / reader position / playback / adhkar data must omit only that card, never crash the dashboard.
- The dashboard order must stay hero → daily ayah → prayers/streak → continuation → adhkar → shortcuts at every width.
- Continue reading must open the exact saved surah and ayah.
- Continue listening must reflect live player state and do nothing when no track is loaded.
- Daily ayah must remain identical to the Mushaf text and change with the local date.

---

### Task 1: Mobile dashboard extras and order

**Files:**
- Create: `mobile/lib/features/dashboard/dashboard_extras.dart`
- Modify: `mobile/lib/features/dashboard/dashboard_page.dart`
- Modify: `mobile/lib/l10n/app_ar.arb`, `mobile/lib/l10n/app_en.arb`
- Regenerate: `mobile/lib/l10n/app_localizations*.dart`
- Test: `mobile/test/dashboard_test.dart`

**Interfaces:**
- Consumes: `QuranRepository.ayahByOrdinal(int)`, `QuranRepository.surahByNumber(int)`, `QuranReaderRepository.position()`, `AdhkarRepository.categories({bool featuredOnly})`, `AdhkarPracticeRepository.allCategoryProgress(String)`, `AdhkarPracticeRepository.streak(String)`, `PlaybackController`.
- Produces:
  - `class DashboardExtras { final Ayah? dailyAyah; final Surah? dailySurah; final ReaderPosition? position; final String? positionSurahName; final Map<String, AdhkarCategoryProgress> adhkarProgress; final AdhkarStreak? adhkarStreak; }`
  - `Future<DashboardExtras> loadDashboardExtras(AppServices services, String dateKey)`
  - Widgets `DailyAyahCard`, `ContinuationSection`, `AdhkarSnapshotCard` with keys `dashboard-daily-ayah`, `dashboard-continue-reading`, `dashboard-continue-listening`, `dashboard-adhkar`, `dashboard-shortcuts`.

- [ ] **Step 1: Write the failing order/daily-ayah test**

Add to `mobile/test/dashboard_test.dart`:

```dart
testWidgets('shows daily ayah in the second row', (tester) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await pumpDashboard(tester);

  final hero = tester.getTopLeft(find.byKey(const ValueKey('dashboard-prayer-hero')));
  final ayah = tester.getTopLeft(find.byKey(const ValueKey('dashboard-daily-ayah')));
  final prayers = tester.getTopLeft(find.byKey(const ValueKey('dashboard-prayer-card')));
  expect(hero.dy, lessThan(ayah.dy));
  expect(ayah.dy, lessThan(prayers.dy));
  expect(find.textContaining('آية اليوم'), findsOneWidget);
  expect(find.textContaining('سورة'), findsWidgets);
});
```

- [ ] **Step 2: Run the focused test and confirm it fails**

Run: `cd mobile && flutter test test/dashboard_test.dart --plain-name "shows daily ayah in the second row" -r expanded`
Expected: FAIL because `dashboard-daily-ayah` / `dashboard-prayer-card` are absent.

- [ ] **Step 3: Implement the extras loader and cards**

In `dashboard_extras.dart`:

- `DashboardExtras` value class as above.
- `loadDashboardExtras` loads daily ayah via `dailyAyahOrdinal(dateKey)`, resolves surah name, reads `quranReader.position()` and resolves its surah, loads featured adhkar categories, `allCategoryProgress(dateKey)` and `adhkarPractice.streak(dateKey)`. Each nullable source is caught independently and omitted on failure.
- `DailyAyahCard` renders label `l10n.quranDailyAyah`, Amiri text at `1.3rem` with `height: 2.05`, surah/ayah label via `l10n.quranBookmarkAt`, tap opens `QuranReaderPage.surah`.
- `ContinuationSection` renders continue-reading and continue-listening cards only when present. Continue reading opens `QuranReaderPage.surah` at the saved ayah. Continue listening uses `ListenableBuilder` on `services.playback` and opens `PlayerPage`.
- `AdhkarSnapshotCard` shows morning and evening progress with `LinearProgressIndicator` and `l10n.adhkarMorning` / `adhkarEvening` / `adhkarTodayDone`; tap calls `onSelectTab(2)`.
- `_DashboardPageState` loads extras in `initState`, refreshes on resume and when `refreshToken` changes; guards with a token; inserts `DailyAyahCard` after `_PrayerHero`, gives the prayer card key `dashboard-prayer-card`, inserts `ContinuationSection` and `AdhkarSnapshotCard` before the shortcuts, and keys the shortcuts wrapper `dashboard-shortcuts`.

Add `refreshToken` to `DashboardPage` and bump it from `AppShell._select` when returning to index 0.

- [ ] **Step 4: Add the missing ARB strings and regenerate**

Keys: `dashboardContinueListening`, `dashboardAdhkarProgress` (Arabic/English). Reuse existing `quranDailyAyah`, `quranContinue`, `quranResumeAt`, `quranBookmarkAt`, `adhkarMorning`, `adhkarEvening`, `adhkarTodayDone`, `adhkarNotStarted`.

Run: `cd mobile && flutter gen-l10n`

- [ ] **Step 5: Add continue-reading and empty-state tests**

```dart
testWidgets('continue reading opens the saved position', (tester) async {
  await AppServices.current.quranReader.savePosition(1, 4);
  await pumpDashboard(tester);
  expect(find.byKey(const ValueKey('dashboard-continue-reading')), findsOneWidget);
  expect(find.textContaining('الفاتحة'), findsWidgets);
  await AppServices.current.quranReader.savePosition(1, 1);
});

testWidgets('omits continuation when there is no saved position', (tester) async {
  await pumpDashboard(tester);
  expect(find.byKey(const ValueKey('dashboard-continue-reading')), findsNothing);
});
```

Note: reset reader state between tests with `removeBookmark`/direct database cleanup if a prior test saved a position.

- [ ] **Step 6: Run the mobile dashboard and polish suites**

Run: `cd mobile && flutter test test/dashboard_test.dart test/polish_test.dart -r expanded`
Expected: PASS, no overflow at 320×640 @2×.

- [ ] **Step 7: Commit**

```bash
git add mobile/lib/features/dashboard mobile/lib/l10n mobile/lib/shell/app_shell.dart mobile/test/dashboard_test.dart
git commit -m "feat: enrich mobile dashboard with daily ayah and progress"
```

### Task 2: Desktop Home priority and continuation

**Files:**
- Modify: `src/lib/views/Home.svelte`
- Create: `src/lib/components/ContinueReading.svelte`
- Modify: `src/lib/i18n/dict.ts` if a new label is required
- Test: `npm run check`

**Interfaces:**
- Consumes: `reader.position`, `reader.surahs`, `nav.go("reader", surah, ayah)`, `player.current`, `recent`.
- Produces: no new public API; Home order and component only.

- [ ] **Step 1: Reorder Home**

Move `<DailyAyah />` directly after `<NextPrayer />`. Move the existing “Continue listening” `Section` (the `recent` list) directly after the daily ayah. Place `<AdhkarCards />` after the continuation section. Keep the hero and radio/reciter/station sections below.

- [ ] **Step 2: Add the continue-reading card**

Create `ContinueReading.svelte`:

- Derive `position` from `reader.position`, and `surah` from `reader.surahs`.
- Render nothing when either is missing.
- Show `i18n.t("quran.continue")`, `i18n.t("quran.resumeAt", { surah, ayah })` and a primary-soft pill.
- `onclick={() => nav.go("reader", position.surah, position.ayah)}`.
- Use existing card surface, radius and hover tokens.

Render it between the daily ayah and the recent list.

- [ ] **Step 3: Run desktop checks**

Run: `npm run check && npm run check:theme && npm run build`
Expected: 0 errors/warnings, theme valid, build success.

- [ ] **Step 4: Commit**

```bash
git add src/lib/views/Home.svelte src/lib/components/ContinueReading.svelte src/lib/i18n/dict.ts
git commit -m "feat: prioritise daily ayah and continuation on Home"
```

### Task 3: Version 0.6.0

**Files:**
- Modify: `mobile/pubspec.yaml`
- Modify: `package.json`, `package-lock.json`
- Modify: `src-tauri/tauri.conf.json`, `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock`
- Modify: `README.md` version reference

- [ ] **Step 1: Bump versions**

Set `version: 0.6.0+1` in `mobile/pubspec.yaml`; `"version": "0.6.0"` in `package.json`, `package-lock.json`, `src-tauri/tauri.conf.json`, `src-tauri/Cargo.toml`; update the `sakeenah` package entry in `Cargo.lock` to `0.6.0`; update README “0.5.1” reference.

- [ ] **Step 2: Refresh lockfiles**

Run: `npm install --package-lock-only`, `cd mobile && flutter pub get`, `cd src-tauri && cargo check`.
Expected: lockfiles consistent, no compile errors.

- [ ] **Step 3: Verify version surfaces**

Run: `cd mobile && flutter pub get && grep -n "version:" pubspec.yaml`, `node -p "require('./package.json').version"`.
Expected: `0.6.0` in both.

- [ ] **Step 4: Commit**

```bash
git add mobile/pubspec.yaml mobile/pubspec.lock package.json package-lock.json src-tauri/tauri.conf.json src-tauri/Cargo.toml src-tauri/Cargo.lock README.md
git commit -m "chore: bump version to 0.6.0"
```

### Task 4: Full verification and mobile screenshots

**Files:**
- Modify: `docs/screenshots/mobile/00-dashboard.png`
- Modify: `docs/screenshots/mobile/05-settings-light.png`
- Modify: `docs/screenshots/mobile/09-location-onboarding.png`
- Modify: `docs/screenshots/mobile/13-audio-offline.png`
- Modify: `docs/screenshots/mobile/15-downloads.png`

- [ ] **Step 1: Run mobile verification**

Run: `cd mobile && flutter analyze && flutter test -r compact`
Expected: 0 issues, all tests pass.

- [ ] **Step 2: Build and install**

Run: `cd mobile && flutter build apk --debug && flutter build apk --release`
Install the debug APK on the API 36 emulator with `adb install -r ...`.

- [ ] **Step 3: Capture the new dashboard and settings**

Capture 00-dashboard and 05-settings-light at 1080×2400. Confirm the new card order and version 0.6.0.

- [ ] **Step 4: Capture location onboarding**

Run `adb shell pm clear app.sakeenah.mobile`, relaunch, capture the onboarding sheet as 09-location-onboarding, then complete location setup (or use the manual city sheet).

- [ ] **Step 5: Capture offline audio**

Disable emulator data/Wi-Fi, open the Anasheed tab until the error state is visible, capture 13-audio-offline, then restore networking.

- [ ] **Step 6: Capture downloads**

Open the downloads manager state used by the Audio tab, capture 15-downloads, and verify the empty/downloading state is legible.

- [ ] **Step 7: Commit screenshots**

```bash
git add docs/screenshots/mobile
git commit -m "docs: refresh mobile screenshots for 0.6.0"
```

### Task 5: Desktop verification and installer lifecycle

**Files:**
- Modify: `docs/screenshots/home.png` and any desktop view changed by the Home reorder.

- [ ] **Step 1: Run desktop verification**

Run: `npm run check && npm run check:theme && npm run build`
Expected: clean.

- [ ] **Step 2: Build the unsigned installer**

Run: `npm run dist:unsigned`
Expected: `src-tauri/target/release/bundle/nsis/Sakeenah_0.6.0_x64-setup.exe`.

- [ ] **Step 3: Test install, launch, uninstall**

Run the installer silently or interactively, verify the shortcut/app launches and responds, then run the uninstaller and confirm removal. Record the paths and result.

- [ ] **Step 4: Refresh desktop Home screenshot**

Capture `docs/screenshots/home.png` at 1440×1000 in Arabic/light after the layout change, then commit with the installer-test note.

```bash
git add docs/screenshots/home.png
git commit -m "docs: refresh Home screenshot for 0.6.0"
```

### Task 6: Merge, release and clean up

**Files:**
- Modify release metadata only if needed.

- [ ] **Step 1: Final full gate**

Run:
`cd mobile && flutter analyze && flutter test`
`cd .. && npm run check && npm run check:theme && npm run build`
`git diff --check && git status --short`

- [ ] **Step 2: Push the branch and update PR #1**

Run `git push origin sanctuary-redesign`, wait for CI and Mobile workflows to pass.

- [ ] **Step 3: Merge PR #1**

Merge after the owner confirms the APK/dashboard. Use a merge commit so the release tag can point into `master`.

- [ ] **Step 4: Publish v0.6.0**

Create tag `v0.6.0` and a stable GitHub release with:
- `Sakeenah-0.6.0-release.apk`
- `Sakeenah_0.6.0_x64-setup-unsigned.exe`
- Release notes covering the dashboard, AR/EN, responsive shell and the unsigned/debug-signed caveat.

- [ ] **Step 5: Clean generated outputs**

Remove `mobile/build`, `mobile/.dart_tool`, `src-tauri/target`, and temporary screenshot/browser profiles. Keep the local 0.6.0 APK in Downloads and the GitHub release assets.

- [ ] **Step 6: Re-run the adhan diagnostic separately**

Do not fold the missing-adhan investigation into this release. Ask for the phone’s Notification health screenshot or ADB connection after the release.

## Self-Review

- Spec coverage: mobile order and cards (Task 1), desktop order (Task 2), version (Task 3), screenshots (Task 4), installer (Task 5), release/merge/cleanup (Task 6).
- No task changes notification scheduling or Quran text.
- Tests cover order, daily ayah presence, continue-reading presence/absence and 320×640 layout; desktop gets type/theme/build checks and visual verification.
- The release step is explicitly gated on owner confirmation of the enhanced APK.
