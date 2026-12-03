import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah_mobile/data/audio/quran_audio_catalog.dart';

void main() {
  test('catalog has curated reciters and stable EveryAyah URLs', () {
    expect(QuranAudioCatalog.reciters, isNotEmpty);
    final reciter = QuranAudioCatalog.reciter('Alafasy_128kbps');
    expect(reciter, isNotNull);

    final queue = QuranAudioCatalog.surahQueue(
      reciter: reciter!,
      surah: 1,
      surahName: 'الفاتحة',
      ayahCount: 7,
    );
    expect(queue, hasLength(7));
    expect(queue.first.surah, 1);
    expect(queue.first.ayah, 1);
    expect(
      queue.first.url,
      'https://everyayah.com/data/Alafasy_128kbps/001001.mp3',
    );
    expect(queue.last.url, endsWith('/001007.mp3'));
    expect(queue.first.reciterName, reciter.name);
  });

  test('unknown reciters are rejected', () {
    expect(QuranAudioCatalog.reciter('missing'), isNull);
  });

  test('catalogue pins only reciters whose folder can play', () {
    final reciters = QuranAudioCatalog.reciters;
    expect(reciters, hasLength(45));
    expect(reciters.map((reciter) => reciter.id).toSet(), hasLength(45));
    // Empty and partial EveryAyah folders were removed after review.
    expect(QuranAudioCatalog.reciter('Ibrahim_Akhdar_64kbps'), isNull);
    expect(QuranAudioCatalog.reciter('Mustafa_Ismail_48kbps'), isNull);
    // Abdul Basit's Warsh folder is Warsh-numbered, so a Hafs ayah queue 404s.
    expect(
      QuranAudioCatalog.reciter('warsh/warsh_Abdul_Basit_128kbps'),
      isNull,
    );
    expect(QuranAudioCatalog.reciter('Ibrahim_Akhdar_32kbps'), isNotNull);
    for (final reciter in reciters) {
      expect(
        QuranAudioCatalog.ayahUrl(reciter.id, 1, 1),
        'https://everyayah.com/data/${reciter.id}/001001.mp3',
      );
    }
  });

  test('legacy reciter ids keep their folders', () {
    for (final id in const [
      'Alafasy_128kbps',
      'Husary_128kbps',
      'Minshawy_Murattal_128kbps',
      'Abdul_Basit_Murattal_192kbps',
      'Abdurrahmaan_As-Sudais_192kbps',
      'Saood_ash-Shuraym_128kbps',
      'MaherAlMuaiqly128kbps',
      'Ghamadi_40kbps',
    ]) {
      expect(QuranAudioCatalog.reciter(id), isNotNull, reason: id);
    }
  });

  test('one reciter is not listed twice', () {
    final counts = <String, int>{};
    for (final reciter in QuranAudioCatalog.reciters) {
      counts.update(
        '${reciter.name}|${reciter.style}',
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    expect(counts.values.where((value) => value > 1), isEmpty);
  });

  test('every entry carries Arabic and English names and a style', () {
    for (final reciter in QuranAudioCatalog.reciters) {
      expect(
        RegExp(r'[\u0600-\u06FF]').hasMatch(reciter.name),
        isTrue,
        reason: reciter.id,
      );
      expect(reciter.englishName, isNotEmpty, reason: reciter.id);
      expect(['مرتل', 'مجوّد', 'رواية ورش'], contains(reciter.style));
      expect(reciter.matchText, contains(reciter.englishName.toLowerCase()));
    }
  });
}
