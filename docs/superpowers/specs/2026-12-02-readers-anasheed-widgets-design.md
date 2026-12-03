# Readers, CC anasheed playlists and responsive widgets — design

Date: 2026-12-02
Status: awaiting owner approval

## Intent

Three additions to the mobile app, all reachable from what already ships:

1. **More Quran readers.** The audio tab offers eight per-ayah reciters; readers keep asking for others. Widen the offline catalogue to every Arabic per-ayah recitation EveryAyah publishes, with a searchable picker and a remembered choice.
2. **A first anasheed playlist, CC only.** The anasheed tab can search openly licensed audio but cannot keep anything. Add saved playlists and seed one playlist of CC0/CC BY/PD recordings so the feature is usable on first launch without redistributing anyone's commercial catalogue.
3. **Responsive home-screen widgets.** The three Android widgets use fixed layouts. Make them adapt to their grid size and carry the most useful data: countdown, today's progress, Hijri date, streak.

Desktop is untouched: it already pulls 177 reciters from QuranicAudio and already has library playlists.

## Goals

- A reader picker with 47 entries (44 murattal/mujawwad editions of 44 reciters, plus 3 Warsh riwayah entries), grouped by style, searchable, and persisted.
- The chosen reciter still drives per-ayah playback and downloads exactly as today.
- One seeded playlist of openly licensed anasheed that plays through the existing `PlaybackController`, with per-track creator and licence kept intact.
- Users can save any Openverse result into a playlist they can reopen and play.
- Each widget renders a deliberate small and large layout, updates on resize, and shows a live countdown where it helps.

## Non-goals

- Local-file anasheed import (owner chose CC-only for this pass).
- Downloading or bundling commercial recordings (Hassan Haffar or others).
- Full-surah audio and mp3quran on mobile; desktop keeps that path.
- iOS widgets, desktop widgets, or new desktop playlists.
- New runtime dependencies.

## Anti-goals

- A reciter list that shows folders which 404 or lack ayahs.
- A playlist that silently drops licence or source information.
- Widgets that clip, overlap or show stale times after a resize.

## Constraints

- Flutter 3.50.1, Drift schema 4 with versioned migrations and generated-schema tests.
- Arabic is the default locale; every new string needs ar and en.
- Widgets are Kotlin `RemoteViews` (minSdk 26) driven by the existing JSON snapshot from `PrayerWidgetPublisher`.
- CC BY requires attribution, so the playlist keeps creator, licence and landing URL even though rows stay terse.

## Approaches considered

### Reciters

1. **Curated static list, expanded (chosen).** Bundle all Arabic per-ayah recitations from EveryAyah's published `recitations.js`, deduped by name+style at the highest bitrate. No network, deterministic, testable.
2. **Live catalogue from EveryAyah at runtime.** Fuller, but the endpoint can change, entries can rot, and a failed fetch leaves an empty picker.
3. **mp3quran full-surah API on mobile.** Matches desktop, but changes the playback model from per-ayah to per-surah and breaks downloads.

Pick 1: it keeps the per-ayah contract and works offline, which is the app's promise.

### Playlist storage

1. **Two Drift tables (chosen).** `anasheed_playlists` and `anasheed_playlist_tracks`, schema v5, ordering by position. Mirrors desktop's library model, survives concurrent writes, and lets the playlist grow.
2. **JSON blob in the existing `Settings` table.** No migration, but every edit rewrites the whole list and there is no ordering or referential integrity.
3. **Reuse the desktop library schema.** Not present in the mobile database; would import a large model for one feature.

Pick 1 with a `from4To5` migration step and regenerated schema snapshots.

### Playlist seed

1. **Bundled JSON, verified at build time (chosen).** `assets/data/anasheed_seed.json` with 8–10 Internet Archive items whose licence is CC0, Public Domain Mark or CC BY, each with creator, licence, source landing URL and direct audio URL. Seeded once into «أناشيد مختارة».
2. **Seed by querying Openverse on first launch.** Dynamic, but Openverse returns only two results for "nasheed" and needs a network round-trip before the tab is useful.
3. **Empty playlist.** Honest but does not demonstrate the feature.

Pick 1. A `tool/check_anasheed_seed.dart` script (run manually and in CI when the file changes) HEAD-checks every URL and asserts licence fields are present.

### Widget responsiveness

1. **Size-bucketed layouts (chosen).** Each provider reads `AppWidgetManager.getAppWidgetOptions` in `onAppWidgetOptionsChanged` and picks `widget_*_small`, `widget_*_medium` or `widget_*_large`. Works on minSdk 26; explicit control of what is cut.
2. **One layout with weights.** Less code, but text sizes and element counts cannot adapt meaningfully.
3. **`RemoteViews` size mapping (API 31+).** Modern but leaves API 26–30 with the fixed layout.

Pick 1, with a shared `WidgetSizing` helper mapping min width/height to a bucket.

## Design

### Reciter catalogue

- The source is EveryAyah's `recitations.js` pinned at the 2026-12-02 snapshot: 79 entries, excluding the 8 explicit translation folders (`English/`, `MultiLanguage/`, `translations/`) and the `Husary_Muallim_128kbps` teaching edition. That leaves 50 Arabic folders, deduped to **47 entries**:
  - 44 murattal/mujawwad editions (Abdul Basit, Husary and Minshawi appear as both murattal and mujawwad, so 41 people);
  - 3 Warsh riwayah entries (Abdul Basit, Ibrahim Al-Dosary, Yassin Al-Jazaery).
- Dedupe: same normalised display name + style → highest bitrate, with an explicit alias map for the one person the folder names split: `ahmed_ibn_ali_al_ajamy`, `Ahmed_ibn_Ali_al-Ajamy_*` (three folders) merge, and `Menshawi_32kbps` merges into `Minshawy_Murattal_128kbps`. The eight existing ids keep their folders so a saved default still resolves.
- Arabic names are authored for every entry (the source only carries English folder labels), using the forms already used in the app and the desktop EveryAyah provider where present.
- `QuranAudioCatalog` gains a `style` label (`مرتل`, `مجوّد`, `رواية ورش`) and keeps `bitrate`.
- `reciter(id)` and the per-ayah URL builder keep their signatures; a test asserts every id is unique, every folder builds `https://everyayah.com/data/<folder>/001001.mp3`, the list stays at 47, and the eight legacy ids resolve to the same folders.
- The bundled duration index is **not** extended: `player_page` already falls back to a HEAD request for unknown reciters, so whole-surah totals still resolve online. New reciters show ayah-level progress offline; this is recorded as a known limitation, not a blocker.
- Picker: a modal bottom sheet opened from the audio tab header. Search field filters by Arabic or English name; sections by style; current selection marked; picking one calls `setDefaultReciter` and restarts nothing (next play uses it). Empty search shows a count and the saved reciter.

### Playlists

- Tables: `AnasheedPlaylists(id, name, createdAt, sortOrder)` and `AnasheedPlaylistTracks(id, playlistId, position, trackId, title, creator, licence, licenceVersion, audioUrl, landingUrl, source, durationMs)` with a unique `(playlistId, trackId)` and a cascade delete.
- Repository `AnasheedPlaylistRepository`: `playlists()`, `tracks(playlistId)`, `create(name)`, `rename(id, name)`, `delete(id)` (cascades to tracks), `addTrack(playlistId, track)`, `removeTrack(id)`, `move(id, position)`, `ensureSeed()`.
- `ensureSeed()` runs after the existing content seed: if no playlist row exists and no `audio.anasheed.seeded` marker is set, insert the bundled playlist and set the marker, so a user who deletes it does not get it back.
- Playlist menu: rename and delete (delete asks for confirmation, and stops playback if the deleted playlist is the active queue).
- Seed tracks reuse `AnasheedTrack` fields; the JSON stores the same keys as Openverse (`title`, `creator`, `license`, `license_version`, `url`, `foreign_landing_url`, `source`, `duration`).
- UI: the anasheed tab shows «قوائم التشغيل» above the search results. Tapping a playlist opens a page: header with count and play-all, track rows with title, creator, duration, and a remove action. Search result rows gain an "add to playlist" action (sheet listing playlists plus "new playlist"). The playlist page shows a small licence/source line per track and links the source.
- Playback: play-all maps rows to `AudioTrack` with `surah: 0`, `ayah: position + 1`, `surahName: title`, `reciterName: creator`, and starts the queue at the tapped row.
- Credits page gains an "أناشيد" section listing the seed sources and licences.

### Widgets

Shared payload additions in `PrayerWidgetPublisher`: `next` (name, time, at), `today.done` count, `hijri` already present, and `adhkarStreak`. The adhkar streak is wired for real: `AdhkarPracticeRepository` is passed into the publisher from `AppServices` (optional constructor argument so existing tests keep compiling), and the payload carries its current count. No change to the JSON version key shape that existing widgets read.

- **Next prayer** (`resizeMode` horizontal|vertical, min 180×70dp):
  - small 2×1: label, prayer name, time, a compact «صليت» button, tap-to-open.
  - medium 4×1: same plus a `Chronometer` countdown (base = prayer instant, counts down, hidden after 0) and the Hijri date.
  - large 4×2: adds the five prayer rows with times and done ticks, plus "٣/٥".
  - The «صليت» action is kept at every size: it is the widget's only write action, calls the existing `handlePrayed`, and its tests stay.
- **Prayer times** (min 250×110dp):
  - small 4×2: today's remaining prayers only (up to three), next highlighted.
  - medium 4×3: all five with status.
  - large 4×4: all five plus Sunnah-free layout, progress bar and Hijri.
- **Streak** (min 110×110dp):
  - small 2×2: current streak number and today's five dots.
  - medium 3×3: adds best streak and Hijri.
  - large 4×4: adds adhkar streak when published.
- Each provider overrides `onAppWidgetOptionsChanged` and re-renders from the cached snapshot without re-reading the database; `updateAppWidget` only for affected ids.
- Time correctness: widget text uses the publisher's absolute instants; the chronometer uses the device clock, so a timezone change is handled by the next scheduled refresh.

## Verification

- Dart: catalogue invariants, playlist repository CRUD/order/cascade, seed idempotence, migration 4→5 test, publisher payload fields.
- Widget: `flutter analyze` plus `flutter build apk --debug`; the release CI already builds both APKs. A device check on the owner's phone for each widget at 2×1, 4×1, 4×2 and at 2× text.
- Seed: `tool/check_anasheed_seed.dart` verifies every URL responds and every track has a licence; run once before release.

## Builder check outcomes (settled here, not left to the build)

- **Reciter set pinned** at the 2026-12-02 `recitations.js` snapshot: 47 entries, translations and the Husary teaching edition excluded; the alias map covers the one split identity.
- **Arabic names** are authored as part of the catalogue work; no runtime lookup.
- **Duration index** stays as is; the existing HEAD fallback covers new reciters online.
- **Playlist rename/delete** are in scope, including stopping an active queue when its playlist is deleted.
- **«صليت»** is kept in every widget size; `handlePrayed` and its tests remain live.
- **Adhkar streak** is wired through `AppServices` into the publisher payload.

## Open questions

None. Seed tracks, icons and exact layout dimensions are the builder's call.

