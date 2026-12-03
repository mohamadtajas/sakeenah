import '../models/audio.dart';

abstract final class QuranAudioCatalog {
  static const provider = 'everyayah';
  static const baseUrl = 'https://everyayah.com/data';

  /// Every Arabic per-ayah recitation EveryAyah publishes as of 2026-12-02,
  /// deduped to one folder per reciter and style (highest bitrate wins).
  /// Translation folders and the Husary teaching edition are excluded.
  static const reciters = <AudioReciter>[
    AudioReciter(
      id: 'Alafasy_128kbps',
      name: 'مشاري العفاسي',
      englishName: 'Mishary Alafasy',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Husary_128kbps',
      name: 'محمود خليل الحصري',
      englishName: 'Mahmoud Al-Husary',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Minshawy_Murattal_128kbps',
      name: 'محمد صديق المنشاوي',
      englishName: 'Al-Minshawi',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Abdul_Basit_Murattal_192kbps',
      name: 'عبد الباسط عبد الصمد',
      englishName: 'Abdul Basit',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'Abdurrahmaan_As-Sudais_192kbps',
      name: 'عبد الرحمن السديس',
      englishName: 'Abdurrahman As-Sudais',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'Saood_ash-Shuraym_128kbps',
      name: 'سعود الشريم',
      englishName: 'Saud Ash-Shuraym',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'MaherAlMuaiqly128kbps',
      name: 'ماهر المعيقلي',
      englishName: 'Maher Al-Muaiqly',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Ghamadi_40kbps',
      name: 'سعد الغامدي',
      englishName: 'Saad Al-Ghamdi',
      style: 'مرتل',
      bitrate: 40,
    ),
    AudioReciter(
      id: 'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
      name: 'عبد الله عواد الجهني',
      englishName: 'Abdullah Awad Al-Juhani',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Abdullah_Basfar_192kbps',
      name: 'عبد الله بصفر',
      englishName: 'Abdullah Basfar',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'Abdullah_Matroud_128kbps',
      name: 'عبد الله المطرود',
      englishName: 'Abdullah Matroud',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'AbdulSamad_64kbps_QuranExplorer.Com',
      name: 'عبد الصمد',
      englishName: 'Abdul Samad',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'Abu_Bakr_Ash-Shaatree_128kbps',
      name: 'أبو بكر الشاطري',
      englishName: 'Abu Bakr Ash-Shaatree',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'ahmed_ibn_ali_al_ajamy_128kbps',
      name: 'أحمد بن علي العجمي',
      englishName: 'Ahmed ibn Ali Al-Ajamy',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Ahmed_Neana_128kbps',
      name: 'أحمد نعينع',
      englishName: 'Ahmed Neana',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Akram_AlAlaqimy_128kbps',
      name: 'أكرم العلاقمي',
      englishName: 'Akram Al-Alaqimy',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Ali_Hajjaj_AlSuesy_128kbps',
      name: 'علي حجاج السويسي',
      englishName: 'Ali Hajjaj Al-Suesy',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Ali_Jaber_64kbps',
      name: 'علي جابر',
      englishName: 'Ali Jaber',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'Ayman_Sowaid_64kbps',
      name: 'أيمن سويد',
      englishName: 'Ayman Sowaid',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'aziz_alili_128kbps',
      name: 'عزيز عليلي',
      englishName: 'Aziz Alili',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Fares_Abbad_64kbps',
      name: 'فارس عباد',
      englishName: 'Fares Abbad',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'Hani_Rifai_192kbps',
      name: 'هاني الرفاعي',
      englishName: 'Hani Rifai',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'Hudhaify_128kbps',
      name: 'علي الحذيفي',
      englishName: 'Ali Al-Hudhaify',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Ibrahim_Akhdar_64kbps',
      name: 'إبراهيم الأخضر',
      englishName: 'Ibrahim Al-Akhdar',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'Karim_Mansoori_40kbps',
      name: 'كريم منصوري',
      englishName: 'Karim Mansoori',
      style: 'مرتل',
      bitrate: 40,
    ),
    AudioReciter(
      id: 'Khaalid_Abdullaah_al-Qahtaanee_192kbps',
      name: 'خالد القحطاني',
      englishName: 'Khalid Al-Qahtani',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'khalefa_al_tunaiji_64kbps',
      name: 'خليفة التونجي',
      englishName: 'Khalefa Al-Tunaiji',
      style: 'مرتل',
      bitrate: 64,
    ),
    AudioReciter(
      id: 'mahmoud_ali_al_banna_32kbps',
      name: 'محمود علي البنا',
      englishName: 'Mahmoud Ali Al-Banna',
      style: 'مرتل',
      bitrate: 32,
    ),
    AudioReciter(
      id: 'Mohammad_al_Tablaway_128kbps',
      name: 'محمد الطبلاوي',
      englishName: 'Mohammad Al-Tablaway',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Muhammad_AbdulKareem_128kbps',
      name: 'محمد عبد الكريم',
      englishName: 'Muhammad AbdulKareem',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Muhammad_Ayyoub_128kbps',
      name: 'محمد أيوب',
      englishName: 'Muhammad Ayyoub',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Muhammad_Jibreel_128kbps',
      name: 'محمد جبريل',
      englishName: 'Muhammad Jibreel',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Muhsin_Al_Qasim_192kbps',
      name: 'محسن القاسم',
      englishName: 'Muhsin Al-Qasim',
      style: 'مرتل',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'Mustafa_Ismail_48kbps',
      name: 'مصطفى إسماعيل',
      englishName: 'Mustafa Ismail',
      style: 'مرتل',
      bitrate: 48,
    ),
    AudioReciter(
      id: 'Nasser_Alqatami_128kbps',
      name: 'ناصر القطامي',
      englishName: 'Nasser Al-Qatami',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Parhizgar_48kbps',
      name: 'برهيزكار',
      englishName: 'Parhizgar',
      style: 'مرتل',
      bitrate: 48,
    ),
    AudioReciter(
      id: 'Sahl_Yassin_128kbps',
      name: 'سهل ياسين',
      englishName: 'Sahl Yassin',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Salaah_AbdulRahman_Bukhatir_128kbps',
      name: 'صلاح بوخاطر',
      englishName: 'Salah Bukhatir',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Salah_Al_Budair_128kbps',
      name: 'صلاح البدير',
      englishName: 'Salah Al-Budair',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Yaser_Salamah_128kbps',
      name: 'ياسر سلامة',
      englishName: 'Yaser Salamah',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Yasser_Ad-Dussary_128kbps',
      name: 'ياسر الدوسري',
      englishName: 'Yasser Al-Dossari',
      style: 'مرتل',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Abdul_Basit_Mujawwad_128kbps',
      name: 'عبد الباسط عبد الصمد',
      englishName: 'Abdul Basit (Mujawwad)',
      style: 'مجوّد',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Husary_128kbps_Mujawwad',
      name: 'محمود خليل الحصري',
      englishName: 'Mahmoud Al-Husary (Mujawwad)',
      style: 'مجوّد',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'Minshawy_Mujawwad_192kbps',
      name: 'محمد صديق المنشاوي',
      englishName: 'Al-Minshawi (Mujawwad)',
      style: 'مجوّد',
      bitrate: 192,
    ),
    AudioReciter(
      id: 'warsh/warsh_Abdul_Basit_128kbps',
      name: 'عبد الباسط عبد الصمد (ورش)',
      englishName: 'Abdul Basit (Warsh)',
      style: 'رواية ورش',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'warsh/warsh_ibrahim_aldosary_128kbps',
      name: 'إبراهيم الدوسري (ورش)',
      englishName: 'Ibrahim Al-Dosary (Warsh)',
      style: 'رواية ورش',
      bitrate: 128,
    ),
    AudioReciter(
      id: 'warsh/warsh_yassin_al_jazaery_64kbps',
      name: 'ياسين الجزائري (ورش)',
      englishName: 'Yassin Al-Jazaery (Warsh)',
      style: 'رواية ورش',
      bitrate: 64,
    ),
  ];

  static AudioReciter? reciter(String id) {
    for (final reciter in reciters) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }

  static String ayahUrl(String reciterId, int surah, int ayah) {
    final surahPart = surah.toString().padLeft(3, '0');
    final ayahPart = ayah.toString().padLeft(3, '0');
    return '$baseUrl/$reciterId/$surahPart$ayahPart.mp3';
  }

  static List<AudioTrack> surahQueue({
    required AudioReciter reciter,
    required int surah,
    required String surahName,
    required int ayahCount,
  }) => [
    for (var ayah = 1; ayah <= ayahCount; ayah++)
      AudioTrack(
        id: '${reciter.id}:${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}',
        reciterId: reciter.id,
        reciterName: reciter.name,
        surah: surah,
        ayah: ayah,
        surahName: surahName,
        url: ayahUrl(reciter.id, surah, ayah),
      ),
  ];
}
