# Readers, CC anasheed playlists and responsive widgets — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 47 Quran reciters with a searchable picker, saved CC-licensed anasheed playlists seeded from Internet Archive, and size-aware Android home-screen widgets carrying richer prayer data.

**Architecture:** Everything stays inside the existing Flutter app: a static reciter catalogue, two new Drift tables at schema v5 behind a repository, a bundled seed asset, and Kotlin `RemoteViews` providers that pick a layout bucket from `AppWidgetManager` options. The widget JSON payload gains `next`, `progress` and `adhkarStreak`; existing keys are unchanged.

**Tech Stack:** Flutter 3.50.1, Drift 2.35 + drift_dev migrations, Android minSdk 26, `home_widget`, `just_audio`.

**Spec:** `docs/superpowers/specs/2026-12-02-readers-anasheed-widgets-design.md`

## Global Constraints

- Arabic is the default locale; every new user-facing string exists in `lib/l10n/app_ar.arb` and `app_en.arb`, generated with `flutter gen-l10n`.
- No new pub dependencies; no new Android permissions.
- The eight existing reciter ids and folders must keep working: `Alafasy_128kbps`, `Husary_128kbps`, `Minshawy_Murattal_128kbps`, `Abdul_Basit_Murattal_192kbps`, `Abdurrahmaan_As-Sudais_192kbps`, `Saood_ash-Shuraym_128kbps`, `MaherAlMuaiqly128kbps`, `Ghamadi_40kbps`.
- Drift schema goes 4 → 5 with a `from4To5` step; existing rows must survive and `migrationAndValidate` must pass to 5.
- Widget layouts must work at 2× text scale and both resize axes; no fixed text without `maxLines` + ellipsis.
- Licence metadata (creator, licence, version, landing URL) is stored and displayed for every anasheed track. No commercial catalogue is downloaded, bundled or streamed.
- Local Windows test runs need `flutter test --enable-impeller` (the bundled `material_ui` ink-sparkle shader ships Vulkan stages only); CI Linux does not.

## Review Focus

- A reciter whose EveryAyah folder is missing returns a 404 for some ayah: the player must surface the existing failed-load state and keep the queue recoverable, not hang or silently skip.
- Deleting the playlist that is currently playing: playback must stop cleanly and the UI must not reference a removed row.
- A malformed or missing `anasheed_seed.json`: the anasheed tab must still search and play, and playlist creation must still work.
- Resizing a widget or rotating the device: no clipped text, no overlapping rows, and the next-prayer countdown stays correct after the resize.
- Upgrading a phone from schema 4 with existing prayers/adhkar/bookmarks: no data loss and no failed migration.

---

### Task 1: Expand the reciter catalogue

**Files:**
- Modify: `mobile/lib/data/audio/quran_audio_catalog.dart`
- Test: `mobile/test/quran_audio_catalog_test.dart`

**Interfaces:**
- Consumes: `AudioReciter(id, name, englishName, style, bitrate)` from `mobile/lib/data/models/audio.dart`.
- Produces: `QuranAudioCatalog.reciters` with 47 entries; `AudioReciter` gains `String get matchText` (Arabic + English lowercased) for the picker filter.

- [ ] **Step 1: Write the failing test**

```dart
test('catalogue pins 47 entries with unique ids and valid URLs', () {
  final reciters = QuranAudioCatalog.reciters;
  expect(reciters, hasLength(47));
  expect(reciters.map((r) => r.id).toSet(), hasLength(47));
  for (final reciter in reciters) {
    expect(QuranAudioCatalog.ayahUrl(reciter.id, 1, 1),
        'https://everyayah.com/data/${reciter.id}/001001.mp3');
  }
});

test('legacy reciter ids keep their folders', () {
  for (final id in const [
    'Alafasy_128kbps', 'Husary_128kbps', 'Minshawy_Murattal_128kbps',
    'Abdul_Basit_Murattal_192kbps', 'Abdurrahmaan_As-Sudais_192kbps',
    'Saood_ash-Shuraym_128kbps', 'MaherAlMuaiqly128kbps', 'Ghamadi_40kbps',
  ]) {
    expect(QuranAudioCatalog.reciter(id), isNotNull, reason: id);
  }
});

test('one reciter is not listed twice', () {
  final counts = <String, int>{};
  for (final r in QuranAudioCatalog.reciters) {
    counts.update('${r.name}|${r.style}', (v) => v + 1, ifAbsent: () => 1);
  }
  expect(counts.values.where((v) => v > 1), isEmpty);
});
```

- [ ] **Step 2: Run it and watch it fail on the count**

Run: `flutter test test/quran_audio_catalog_test.dart`
Expected: FAIL `Expected: an object with length of <47>` (currently 8).

- [ ] **Step 3: Add the 39 missing entries**

Append `AudioReciter` literals for every folder below, with authored Arabic names, `style` set to `مرتل`, `مجوّد` or `رواية ورش`, and the bitrate parsed from the folder. Keep existing entries untouched.

```
Abdul_Basit_Mujawwad_128kbps، Husary_128kbps_Mujawwad، Minshawy_Mujawwad_192kbps،
Abdullaah_3awwaad_Al-Juhaynee_128kbps، Abdullah_Basfar_192kbps، Abdullah_Matroud_128kbps،
AbdulSamad_64kbps_QuranExplorer.Com، Abu_Bakr_Ash-Shaatree_128kbps، ahmed_ibn_ali_al_ajamy_128kbps،
Ahmed_Neana_128kbps، Akram_AlAlaqimy_128kbps، Ali_Hajjaj_AlSuesy_128kbps، Ali_Jaber_64kbps،
Ayman_Sowaid_64kbps، aziz_alili_128kbps، Fares_Abbad_64kbps، Hani_Rifai_192kbps، Hudhaify_128kbps،
Ibrahim_Akhdar_64kbps، Karim_Mansoori_40kbps، Khaalid_Abdullaah_al-Qahtaanee_192kbps،
khalefa_al_tunaiji_64kbps، mahmoud_ali_al_banna_32kbps، Menshawi_32kbps، Mohammad_al_Tablaway_128kbps،
Muhammad_AbdulKareem_128kbps، Muhammad_Ayyoub_128kbps، Muhammad_Jibreel_128kbps، Muhsin_Al_Qasim_192kbps،
Mustafa_Ismail_48kbps، Nasser_Alqatami_128kbps، Parhizgar_48kbps، Sahl_Yassin_128kbps،
Salaah_AbdulRahman_Bukhatir_128kbps، Salah_Al_Budair_128kbps، Yaser_Salamah_128kbps،
Yasser_Ad-Dussary_128kbps، warsh/warsh_Abdul_Basit_128kbps، warsh/warsh_ibrahim_aldosary_128kbps،
warsh/warsh_yassin_al_jazaery_64kbps
```

`Parhizgar_48kbps` is Persian: Arabic name `برهيزكار`, style `مرتل`. For every other entry use the standard Arabic form of the name (`أحمد نعينع`, `أكرم العلاقمي`, `علي حجاج السويسي`, `عبد الله المطرود`, `محمود علي البنا`, `محمد عبد الكريم`, `مصطفى إسماعيل`, `ناصر القطامي`, `ياسر سلامة`, `ياسر الدوسري`, `سهل ياسين`, `صلاح البدير`, `صلاح بوخاطر`, `سعد الغامدي`). Do not add reciters that are not in the list above.

Add `get matchText => '${name.toLowerCase()} ${englishName.toLowerCase()}'` to `AudioReciter`.

- [ ] **Step 4: Run the tests**

Run: `flutter test test/quran_audio_catalog_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/data/audio/quran_audio_catalog.dart mobile/lib/data/models/audio.dart mobile/test/quran_audio_catalog_test.dart
git commit -m "feat(mobile): expand the reciter catalogue to 47 readers"
```

---

### Task 2: Searchable reciter picker

**Files:**
- Create: `mobile/lib/features/audio/reciter_picker.dart`
- Modify: `mobile/lib/features/audio/audio_page.dart:370-395`
- Modify: `mobile/lib/l10n/app_ar.arb`, `mobile/lib/l10n/app_en.arb`
- Test: `mobile/test/audio_page_test.dart`

**Interfaces:**
- Consumes: `QuranAudioCatalog.reciters`, `AudioReciter.matchText`, `AppServices.setDefaultReciter(String)`.
- Produces: `Future<AudioReciter?> showReciterPicker(BuildContext context, {required AudioReciter selected, required AppLocalizations l10n})`.

- [ ] **Step 1: Write the failing widget test**

```dart
testWidgets('reciter picker filters and persists the choice', (tester) async {
  await pumpAudioPage(tester);
  await tester.tap(find.byKey(const ValueKey('audio-reciter-button')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('reciter-search')), 'sudais');
  await tester.pumpAndSettle();
  expect(find.text('عبد الرحمن السديس'), findsOneWidget);
  expect(find.text('مشاري العفاسي'), findsNothing);
  await tester.tap(find.text('عبد الرحمن السديس'));
  await tester.pumpAndSettle();
  expect(AppServices.current.defaultReciterId, 'Abdurrahmaan_As-Sudais_192kbps');
  expect(find.textContaining('عبد الرحمن السديس'), findsOneWidget);
});

testWidgets('a new reciter whose audio 404s surfaces the retry state', (tester) async {
  await pumpAudioPage(tester, engine: FailingEngine());
  await tester.tap(find.byKey(const ValueKey('audio-reciter-button')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('reciter-search')), 'warsh');
  await tester.pumpAndSettle();
  await tester.tap(find.text('إبراهيم الدوسري'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('audio-surah-1')));
  await tester.pumpAndSettle();
  expect(find.textContaining('تعذّر'), findsOneWidget);
  expect(find.byKey(const ValueKey('audio-retry')), findsOneWidget);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/audio_page_test.dart --plain-name "reciter picker filters" --enable-impeller`
Expected: FAIL `finder found nothing with key "audio-reciter-button"`.

- [ ] **Step 3: Build the picker and swap the dropdown**

`showReciterPicker` opens a `showModalBottomSheet(isScrollControlled: true)` with a `TextField` (`ValueKey('reciter-search')`), counts filtered entries, groups headers `l10n.audioReaderMurattal` / `audioReaderMujawwad` / `audioReaderWarsh`, and rows showing Arabic name + style chip. Tapping pops with the reciter.

In `audio_page.dart`, replace the `DropdownButtonFormField<AudioReciter>` with an `OutlinedButton` keyed `audio-reciter-button` showing `_reciter.name · _reciter.style`; on press:

```dart
final picked = await showReciterPicker(context, selected: _reciter, l10n: l10n);
if (picked == null || !mounted) return;
setState(() => _reciter = picked);
_services.setDefaultReciter(picked.id);
_downloads.refresh(picked, _surahs, replace: true);
```

Add the five ARB keys in both files (`audioReaderMurattal`, `audioReaderMujawwad`, `audioReaderWarsh`, `audioReaderCount` with `{count}` placeholder, `audioReaderSearchHint`), then `flutter gen-l10n`.

- [ ] **Step 4: Run the test and analyze**

Run: `flutter test test/audio_page_test.dart --enable-impeller` and `flutter analyze`
Expected: PASS, no issues.

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/features/audio/reciter_picker.dart mobile/lib/features/audio/audio_page.dart mobile/lib/l10n mobile/test/audio_page_test.dart
git commit -m "feat(mobile): add a searchable reciter picker"
```

---

### Task 3: Playlist tables, migration v5 and repository

**Files:**
- Modify: `mobile/lib/data/db/app_database.dart:85-187`
- Create: `mobile/lib/data/repositories/anasheed_playlist_repository.dart`
- Regenerate: `mobile/lib/data/db/app_database.g.dart`, `mobile/lib/data/db/schema_versions.dart`, `mobile/test/generated_migrations/`
- Test: `mobile/test/anasheed_playlist_repository_test.dart`, `mobile/test/database_test.dart`

**Interfaces:**
- Consumes: `AnasheedTrack` (`id`, `title`, `creator`, `license`, `licenseVersion`, `audioUrl`, `landingUrl`, `source`, `duration`).
- Produces:
  - Tables `AnasheedPlaylists(id, name, createdAt, sortOrder)` and `AnasheedPlaylistTracks(id, playlistId, position, trackId, title, creator, licence, licenceVersion, audioUrl, landingUrl, source, durationMs)`.
  - `class AnasheedPlaylistRepository(AppDatabase db)` with `Future<List<AnasheedPlaylist>> playlists()`, `Future<int> create(String name)`, `Future<void> rename(int id, String name)`, `Future<void> delete(int id)`, `Future<List<AnasheedPlaylistTrack>> tracks(int playlistId)`, `Future<void> addTrack(int playlistId, AnasheedTrack track)`, `Future<void> removeTrack(int id)`, `Future<void> move(int id, int position)` (return types are Drift's generated row classes).
- `AppServices` gains `final AnasheedPlaylistRepository anasheedPlaylists`, built from the same `AppDatabase`.
- Tests use one helper, defined in each new test file:

```dart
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
```

- [ ] **Step 1: Write the failing repository test**

```dart
test('playlists keep order, dedupe tracks and cascade on delete', () async {
  final db = AppDatabase.memory();
  addTearDown(db.close);
  final repo = AnasheedPlaylistRepository(db);

  final id = await repo.create('أناشيد مختارة');
  final track = anasheedTrackFixture(id: 'a', title: 'طلع البدر');
  await repo.addTrack(id, track);
  await repo.addTrack(id, track);
  await repo.addTrack(id, anasheedTrackFixture(id: 'b', title: 'يا راحلين'));

  final rows = await repo.tracks(id);
  expect(rows.map((r) => r.trackId), ['a', 'b']);
  expect(rows.map((r) => r.position), [0, 1]);

  await repo.delete(id);
  expect(await repo.playlists(), isEmpty);
  expect(await repo.tracks(id), isEmpty);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/anasheed_playlist_repository_test.dart`
Expected: FAIL `AnasheedPlaylistRepository isn't defined`.

- [ ] **Step 3: Add the tables, migration and repository**

Add both tables to `@DriftDatabase(tables: [...])`, set `schemaVersion => 5`, add:

```dart
from4To5: (m, schema) async {
  await m.createTable(schema.anasheedPlaylists);
  await m.createTable(schema.anasheedPlaylistTracks);
  await m.createIndex(schema.anasheedTracksPlaylist);
},
```

`anasheedPlaylistTracks.playlistId` uses `.references(AnasheedPlaylists, #id, onDelete: KeyAction.cascade)()`. `addTrack` inserts with `position = current max + 1` and `InsertMode.insertOrIgnore` on the unique `(playlistId, trackId)` index; `removeTrack` compacts positions; `move` swaps positions inside a transaction; `delete` relies on the cascade (foreign keys are already enabled in `beforeOpen`).

Regenerate:

```bash
cd mobile
dart run build_runner build --delete-conflicting-outputs
dart run drift_dev schema dump lib/data/db/app_database.dart test/generated_migrations
dart run drift_dev make-migrations
```

Update `test/generated_migrations/schema.dart` to export `schema_v5.dart` and change the four existing `migrateAndValidate(db, 4)` calls in `database_test.dart` to `5`.

- [ ] **Step 4: Add the upgrade test and run the suite**

```dart
test('v4 data survives the playlist migration', () async {
  final verifier = SchemaVerifier(GeneratedHelper());
  final db = await verifier.startAt(4);
  await verifier.migrateAndValidate(db, 5);
  expect(await db.select(db.prayerLogs).get(), isEmpty);
  expect(await db.select(db.anasheedPlaylists).get(), isEmpty);
});
```

Run: `flutter test test/anasheed_playlist_repository_test.dart test/database_test.dart --enable-impeller`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/data/db mobile/lib/data/repositories/anasheed_playlist_repository.dart mobile/test
git commit -m "feat(mobile): store anasheed playlists at schema v5"
```

---

### Task 4: CC seed playlist and its verifier

**Files:**
- Create: `mobile/assets/data/anasheed_seed.json`
- Create: `mobile/lib/data/audio/anasheed_seed.dart`
- Create: `mobile/tool/check_anasheed_seed.dart`
- Modify: `mobile/pubspec.yaml` (asset entry if `assets/data/` is not already declared)
- Modify: `mobile/lib/data/audio/anasheed_catalog.dart` (`licenseLabel` for `publicdomain`)
- Modify: `mobile/lib/data/repositories/anasheed_playlist_repository.dart` (`ensureSeed`)
- Test: `mobile/test/anasheed_seed_test.dart`

**Interfaces:**
- Consumes: `AnasheedTrack.fromJson`, `SettingsStore`, `AnasheedPlaylistRepository`.
- Produces: `class AnasheedSeed { final String name; final List<AnasheedTrack> tracks; static Future<AnasheedSeed?> load({AssetBundle? bundle}); }` and `Future<bool> AnasheedPlaylistRepository.ensureSeed({AssetBundle? bundle})`, guarded by `SettingsStore` key `audio.anasheed.seeded`.

- [ ] **Step 1: Write the failing seed tests**

```dart
test('seed file is valid, licensed and labelled', () async {
  final seed = await AnasheedSeed.load(bundle: rootBundle);
  expect(seed, isNotNull);
  expect(seed!.tracks, hasLength(8));
  for (final t in seed.tracks) {
    expect(t.audioUrl, startsWith('https://archive.org/download/'));
    expect(t.landingUrl, startsWith('https://archive.org/details/'));
    expect(['cc0', 'publicdomain', 'by'], contains(t.license));
    expect(t.creator, isNotEmpty);
    expect(t.licenseLabel, isNot(contains('UNKNOWN')));
  }
});

test('ensureSeed runs once and respects deletion', () async {
  final db = AppDatabase.memory();
  final repo = AnasheedPlaylistRepository(db);
  expect(await repo.ensureSeed(bundle: rootBundle), isTrue);
  expect((await repo.playlists()).single.name, 'أناشيد مختارة');
  await repo.delete((await repo.playlists()).single.id);
  expect(await repo.ensureSeed(bundle: rootBundle), isFalse);
  expect(await repo.playlists(), isEmpty);
});

test('an unknown licence never renders as a CC claim', () {
  expect(anasheedTrackFixture(id: 'x', license: 'unknown').licenseLabel, 'ترخيص غير محدد');
});

test('a malformed seed asset is ignored, not fatal', () async {
  final bundle = FakeBundle('{"tracks": [');
  expect(await AnasheedSeed.load(bundle: bundle), isNull);
  final db = AppDatabase.memory();
  final repo = AnasheedPlaylistRepository(db);
  expect(await repo.ensureSeed(bundle: bundle), isFalse);
  expect(await repo.playlists(), isEmpty);
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/anasheed_seed_test.dart`
Expected: FAIL `AnasheedSeed isn't defined`.

- [ ] **Step 3: Add the seed, loader and verifier**

Seed source items (all reached through `https://archive.org/metadata/<id>`, MP3 files verified):

| identifier | licence | tracks |
|---|---|---|
| `siri-wa-siri` | Public Domain Mark 1.0 | 1 |
| `shela-rakeb` | Public Domain Mark 1.0 | 1 |
| `Alosidi_nasheeds0949` | Public Domain Mark 1.0 | 3 |
| `baylisangroup-nasheed-collection-34` | Public Domain Mark 1.0 | 1 |
| `Ravdul_Jinan` | CC BY 3.0 | 1 |

Use `https://archive.org/download/<id>/<filename>` for `url`, with the filename URL-encoded exactly as the metadata reports it. Each entry carries `id: '<archive-id>:<slug>'`, title, creator, `license`, `license_version`, `source: 'archive_org'`, and `duration` in ms.

`AnasheedSeed.load` reads the asset, returns `null` on any decode or shape error (logged with `debugPrint`), and `ensureSeed` then seeds once and writes the marker. Extend `licenseLabel`: `cc0` → `CC0 1.0`, `publicdomain` → `Public Domain Mark 1.0`, `by`/`by-sa` unchanged, anything else → the localized `anasheedUnknownLicence` string.

`tool/check_anasheed_seed.dart` loads the JSON, issues a `HEAD` per URL with a 20 s timeout, prints `ok`/`FAIL <url> <status>`, and exits non-zero if any track fails or lacks a licence.

- [ ] **Step 4: Run the tests, then the verifier**

Run: `flutter test test/anasheed_seed_test.dart --enable-impeller`
Run: `dart run tool/check_anasheed_seed.dart`
Expected: PASS, and 8 `ok` lines.

- [ ] **Step 5: Commit**

```bash
git add mobile/assets/data/anasheed_seed.json mobile/lib/data/audio mobile/lib/data/repositories/anasheed_playlist_repository.dart mobile/tool/check_anasheed_seed.dart mobile/test/anasheed_seed_test.dart
git commit -m "feat(mobile): seed a CC-licensed anasheed playlist"
```

---

### Task 5: Playlists in the anasheed tab

**Files:**
- Create: `mobile/lib/features/audio/anasheed_playlist_sheet.dart`
- Modify: `mobile/lib/features/audio/audio_page.dart:530-735`
- Modify: `mobile/lib/l10n/app_ar.arb`, `mobile/lib/l10n/app_en.arb`
- Test: `mobile/test/anasheed_playlist_ui_test.dart`

**Interfaces:**
- Consumes: `AnasheedPlaylistRepository`, `AppServices.current.anasheedPlaylists`.
- Produces: `AnasheedPlaylistsSection` widget and `Future<void> showAddToPlaylistSheet(BuildContext, {required AnasheedTrack track, required AnasheedPlaylistRepository repository})`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('a search result can be saved to a new playlist', (tester) async {
  await pumpAnasheedTab(tester, source: FakeAnasheedSource([track]));
  await tester.tap(find.byKey(const ValueKey('anasheed-add-to-playlist-a')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('playlist-create')));
  await tester.enterText(find.byKey(const ValueKey('playlist-name')), 'المفضلة');
  await tester.tap(find.byKey(const ValueKey('playlist-save')));
  await tester.pumpAndSettle();
  expect(find.text('المفضلة'), findsOneWidget);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/anasheed_playlist_ui_test.dart --enable-impeller`
Expected: FAIL, no widget keyed `anasheed-add-to-playlist-a`.

- [ ] **Step 3: Implement the section and the add sheet**

Above the search field in `_buildAnasheed`, render a horizontally scrolling row of playlist chips (`ValueKey('anasheed-playlist-<id>')`) with a trailing new-playlist chip; tapping a chip opens the playlist page from Task 6. Each result row gains an `IconButton` keyed `anasheed-add-to-playlist-<track.id>` that opens a modal sheet listing playlists, a `TextButton` keyed `playlist-create` revealing a name field (`playlist-name`) and save button (`playlist-save`), and an `OutlinedButton` per playlist that adds the track and pops with a snackbar.

Add ARB keys: `anasheedPlaylistsTitle`, `anasheedNewPlaylist`, `anasheedPlaylistName`, `anasheedSave`, `anasheedAdded`. Call `flutter gen-l10n`.

- [ ] **Step 4: Run the test, then the whole audio suite**

Run: `flutter test test/anasheed_playlist_ui_test.dart test/anasheed_test.dart test/audio_page_test.dart --enable-impeller`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/features/audio mobile/lib/l10n mobile/test/anasheed_playlist_ui_test.dart
git commit -m "feat(mobile): save anasheed into playlists"
```

---

### Task 6: Playlist page — play, reorder, rename, delete

**Files:**
- Create: `mobile/lib/features/audio/anasheed_playlist_page.dart`
- Modify: `mobile/lib/features/audio/anasheed_playlist_sheet.dart` (navigation)
- Modify: `mobile/lib/l10n/app_ar.arb`, `mobile/lib/l10n/app_en.arb`
- Test: `mobile/test/anasheed_playlist_ui_test.dart`

**Interfaces:**
- Consumes: `AnasheedPlaylistRepository`, `PlaybackController.playQueue`, `AnasheedTrack.toAudioTrack`.
- Produces: `class AnasheedPlaylistPage extends StatefulWidget { const AnasheedPlaylistPage({super.key, required this.playlistId, required this.title, required this.repository, required this.playback}); }`

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('play all starts the queue at the tapped row', (tester) async {
  await pumpPlaylistPage(tester, tracks: [t1, t2]);
  await tester.tap(find.byKey(const ValueKey('playlist-play-1')));
  await tester.pumpAndSettle();
  expect(AppServices.current.playback.queue.length, 2);
  expect(AppServices.current.playback.index, 1);
});

testWidgets('delete stops a playing queue and pops', (tester) async {
  await pumpPlaylistPage(tester, tracks: [t1], playing: true);
  await tester.tap(find.byKey(const ValueKey('playlist-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('حذف القائمة'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('playlist-confirm-delete')));
  await tester.pumpAndSettle();
  expect(AppServices.current.playback.current, isNull);
  expect(find.byType(AnasheedPlaylistPage), findsNothing);
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/anasheed_playlist_ui_test.dart --plain-name "play all starts" --enable-impeller`
Expected: FAIL, `AnasheedPlaylistPage` undefined.

- [ ] **Step 3: Implement the page**

Header: title, track count, play-all button; `ReorderableListView` of rows with creator, duration, licence badge and a remove action; overflow menu with rename (dialog) and delete (confirm dialog keyed `playlist-confirm-delete`). On delete: if any queued track id is one of this playlist's `anasheed:<trackId>` ids, call `playback.stopAndClear()`; then `repository.delete(id)` and `Navigator.pop`.

Playing: `playback.playQueue([for (final (i, t) in tracks.indexed) t.toAudioTrack(i)], initialIndex: index)`. Each row shows `t.licenseLabel` and links `t.landingUrl` via `url_launcher` only if already used in the app; otherwise show the licence text without a link.

Add ARB keys: `anasheedPlayAll`, `anasheedRemove`, `anasheedRename`, `anasheedDelete`, `anasheedDeleteConfirm`, `anasheedDeleteBody`, `anasheedCancel`, `anasheedTrackCount({count})`.

- [ ] **Step 4: Run the tests**

Run: `flutter test test/anasheed_playlist_ui_test.dart --enable-impeller`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/features/audio/anasheed_playlist_page.dart mobile/lib/features/audio/anasheed_playlist_sheet.dart mobile/lib/l10n mobile/test/anasheed_playlist_ui_test.dart
git commit -m "feat(mobile): open, play and manage anasheed playlists"
```

---

### Task 7: Widget payload — next prayer, progress, adhkar streak

**Files:**
- Modify: `mobile/lib/data/widgets/prayer_widget_publisher.dart`
- Modify: `mobile/lib/data/app_services.dart:188-195, 226`
- Modify: `mobile/test/prayer_widgets_test.dart` construction helpers for the new optional repository
- Test: `mobile/test/prayer_widgets_test.dart`

**Interfaces:**
- Consumes: `AdhkarPracticeRepository.streak(String dateKey)`, existing `schedule.slotsForDate`.
- Produces: optional `AdhkarPracticeRepository? adhkarPractice` on `PrayerWidgetPublisher`; payload keys `next: {name, time, at}`, `progress: {done, total}`, `adhkarStreak: {current, best}`.

- [ ] **Step 1: Write the failing payload test**

```dart
test('payload carries the next prayer, progress and adhkar streak', () async {
  final publisher = publisherWith(clock: () => DateTime.utc(2026, 12, 3, 6));
  await publisher.refresh();
  final payload = jsonDecode(bridge.saved[PrayerWidgetPublisher.dataKey]!) as Map;
  expect(payload['next'], isNotNull);
  expect(payload['next']['name'], isA<String>());
  expect(payload['next']['at'], isA<int>());
  expect(payload['progress'], {'done': 0, 'total': 5});
  expect(payload['adhkarStreak']['current'], 2);
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/prayer_widgets_test.dart --plain-name "payload carries" --enable-impeller`
Expected: FAIL, `next` is null.

- [ ] **Step 3: Extend the publisher**

Compute `next` from the same slots used for `days` (first slot after `now`, skipping sunrise), `done` from the today map, and `adhkarStreak` from `adhkarPractice?.streak(todayKey)` (omit the key when the repository is null). Pass `adhkarPractice: adhkarPractice` where `AppServices` builds `PrayerWidgetPublisher`.

- [ ] **Step 4: Run the publisher tests**

Run: `flutter test test/prayer_widgets_test.dart --enable-impeller`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/lib/data/widgets/prayer_widget_publisher.dart mobile/lib/data/app_services.dart mobile/test/prayer_widgets_test.dart
git commit -m "feat(mobile): publish next prayer, progress and adhkar streak to widgets"
```

---

### Task 8: Next-prayer widget — size-aware layouts with countdown

**Files:**
- Create: `mobile/android/app/src/main/kotlin/app/sakeenah/mobile/widgets/WidgetSizing.kt`
- Create: `mobile/android/app/src/main/res/layout/widget_next_prayer_small.xml`, `_medium.xml`, `_large.xml`
- Modify: `mobile/android/app/src/main/kotlin/app/sakeenah/mobile/widgets/NextPrayerWidgetProvider.kt`
- Modify: `mobile/android/app/src/main/res/xml/widget_next_prayer_info.xml`
- Test: `mobile/test/android_manifest_test.dart` (asserts the provider and info XML stay declared/resizable)

**Interfaces:**
- Consumes: `WidgetData.read(prefs)` (add `next`, `progress` accessors), `WidgetIntents`.
- Produces: `enum class WidgetSize { small, medium, large }` and `object WidgetSizing { fun of(manager: AppWidgetManager, id: Int): WidgetSize }` where `large` needs minHeight ≥ 110dp and minWidth ≥ 250dp, `medium` minWidth ≥ 250dp, otherwise `small`.

- [ ] **Step 1: Write the failing test**

```dart
test('next prayer widget declares all three layouts and both resize axes', () {
  final info = File('android/app/src/main/res/xml/widget_next_prayer_info.xml').readAsStringSync();
  expect(info, contains('widget_next_prayer_small'));
  expect(info, contains('android:resizeMode="horizontal|vertical"'));
  expect(info, contains('android:minWidth="150dp"'));
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/android_manifest_test.dart --enable-impeller`
Expected: FAIL, no `widget_next_prayer_small`.

- [ ] **Step 3: Build the layouts and picker**

- small: label + name + time + compact «صليت» `ImageButton`/`TextView` with the same pending intent.
- medium: small plus a `Chronometer` (`android:id="@+id/next_countdown"`, `setCountDown(true)`, `setChronometer`/`setChronometerCountDown` guarded by `Build.VERSION.SDK_INT >= 24`) and the Hijri line.
- large: medium plus five rows (`next_row_1..5`) with name, time and a ✓ when done, and a `٣/٥` progress label.

Provider: `onUpdate` picks `layoutFor(WidgetSizing.of(...))`, sets tap/prayed pending intents per bucket, hides the button when no due prayer; `onAppWidgetOptionsChanged` calls the same render path for `appWidgetId`. Set `next_countdown` visibility to `GONE` when `at <= now`. Update `widget_next_prayer_info.xml`: `minWidth="150dp"`, `minHeight="60dp"`, `resizeMode="horizontal|vertical"`, `targetCellWidth="4"`, `targetCellHeight="1"`.

- [ ] **Step 4: Build and run the manifest test**

Run: `flutter build apk --debug` and `flutter test test/android_manifest_test.dart --enable-impeller`
Expected: build succeeds; test PASS.
On the owner's phone (or an emulator), add the widget at its small and large sizes, resize once in each direction, and set font scale to 2×: no clipped or overlapping text.

- [ ] **Step 5: Commit**

```bash
git add mobile/android/app/src/main mobile/test/android_manifest_test.dart
git commit -m "feat(android): size-aware next-prayer widget with countdown"
```

---

### Task 9: Prayer-times widget — remaining prayers when small

**Files:**
- Create: `mobile/android/app/src/main/res/layout/widget_prayer_times_small.xml`, `_large.xml`
- Modify: `mobile/android/app/src/main/kotlin/app/sakeenah/mobile/widgets/PrayerTimesWidgetProvider.kt`
- Modify: `mobile/android/app/src/main/res/xml/widget_prayer_times_info.xml`
- Test: `mobile/test/android_manifest_test.dart`

**Interfaces:**
- Consumes: `WidgetSizing`, `WidgetData.days`, `WidgetData.progress`.
- Produces: same provider behaviour, three buckets: small shows up to three remaining prayers and the next highlighted; medium keeps today's five; large adds the progress line and Hijri adjusted date.

- [ ] **Step 1: Write the failing test**

```dart
test('prayer times widget ships small and large layouts', () {
  final info = File('android/app/src/main/res/xml/widget_prayer_times_info.xml').readAsStringSync();
  expect(info, contains('widget_prayer_times_small'));
  expect(info, contains('android:minHeight="80dp"'));
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/android_manifest_test.dart --plain-name "prayer times widget ships" --enable-impeller`
Expected: FAIL.

- [ ] **Step 3: Implement**

`onUpdate` chooses `widget_prayer_times_small` when `WidgetSizing.of(...) == WidgetSize.small`, `widget_prayer_times` for medium and `widget_prayer_times_large` when large. Add `onAppWidgetOptionsChanged` to re-render. Small layout renders the first three rows whose `at >= now` (fall back to the first three of the day when all passed) and highlights the next one with `widget_gold`.

- [ ] **Step 4: Build and test**

Run: `flutter build apk --debug` and `flutter test test/android_manifest_test.dart --enable-impeller`
On the owner's phone (or an emulator), add the widget at its small and large sizes, resize once in each direction, and set font scale to 2x: no clipped or overlapping text.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/android/app/src/main mobile/test/android_manifest_test.dart
git commit -m "feat(android): responsive prayer-times widget"
```

---

### Task 10: Streak widget — small and large data

**Files:**
- Create: `mobile/android/app/src/main/res/layout/widget_streak_small.xml`, `_large.xml`
- Modify: `mobile/android/app/src/main/kotlin/app/sakeenah/mobile/widgets/StreakWidgetProvider.kt`
- Modify: `mobile/android/app/src/main/res/xml/widget_streak_info.xml`
- Test: `mobile/test/android_manifest_test.dart`

**Interfaces:**
- Consumes: `WidgetSizing`, `WidgetData.streak`, `WidgetData.adhkarStreak`.
- Produces: small shows current streak + today's five dots; medium adds best; large adds Hijri and adhkar streak (hidden when absent).

- [ ] **Step 1: Write the failing test**

```dart
test('streak widget declares small and large layouts', () {
  final info = File('android/app/src/main/res/xml/widget_streak_info.xml').readAsStringSync();
  expect(info, contains('widget_streak_small'));
  expect(info, contains('android:minWidth="110dp"'));
});
```

- [ ] **Step 2: Run and watch it fail**

Run: `flutter test test/android_manifest_test.dart --plain-name "streak widget declares" --enable-impeller`
Expected: FAIL.

- [ ] **Step 3: Implement**

Pick the layout in `onUpdate`, add `onAppWidgetOptionsChanged`, render dots as five `ImageView`s toggled from `streak.today` count, and hide the adhkar streak row when `adhkarStreak` is absent.

- [ ] **Step 4: Build and test**

Run: `flutter build apk --debug` and `flutter test test/android_manifest_test.dart --enable-impeller`
On the owner's phone (or an emulator), add the widget at its small and large sizes, resize once in each direction, and set font scale to 2x: no clipped or overlapping text.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mobile/android/app/src/main mobile/test/android_manifest_test.dart
git commit -m "feat(android): responsive streak widget"
```

---

### Task 11: Credits, docs, version 0.6.3 and release verification

**Files:**
- Modify: `mobile/lib/features/settings/credits_page.dart`
- Modify: `mobile/pubspec.yaml`, `package.json`, `package-lock.json`, `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock`, `src-tauri/tauri.conf.json`, `README.md`
- Regenerate: `mobile/lib/generated/app_version.g.dart`
- Test: existing suites

**Interfaces:**
- Consumes: `AnasheedSeed.name`, track creators.
- Produces: a credits block listing the five archive.org identifiers and their licences.

- [ ] **Step 1: Add the credits block + version bump**

Add the seed sources to the credits page under «الأناشيد». Bump every version to `0.6.3` / build `4`, then run `dart run tool/generate_version.dart` in `mobile/`.

- [ ] **Step 2: Run the full verification**

```bash
cd mobile
flutter gen-l10n
dart format lib test tool
flutter analyze
flutter test --enable-impeller
flutter build apk --release
cd ..
npm run check && npm run check:theme && npm run build
cargo test --manifest-path src-tauri/Cargo.toml --lib
```

Expected: analyze clean, all tests pass, release APK builds, desktop checks pass, Rust tests pass.

- [ ] **Step 3: Commit, merge, tag, publish**

```bash
git add -A
git commit -m "chore: release 0.6.3"
git push origin sanctuary-redesign
```

Open the PR, wait for CI, merge, tag `v0.6.3`, let the Release workflow build the signed installer, upload the CI APK as `Sakeenah-0.6.3-release.apk`, and check `latest.json` reports 0.6.3.

