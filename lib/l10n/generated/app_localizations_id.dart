// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Lumora Studio';

  @override
  String get languageTitle => 'Pilih bahasa';

  @override
  String get languageIntro =>
      'Gunakan Lumora dalam bahasa pilihanmu. Kamu bisa mengubahnya kapan saja di Pengaturan.';

  @override
  String get english => 'English';

  @override
  String get indonesian => 'Bahasa Indonesia';

  @override
  String get nextAction => 'Lanjut';

  @override
  String get skipAction => 'Lewati';

  @override
  String get closeAction => 'Tutup';

  @override
  String get backAction => 'Kembali';

  @override
  String get startCreating => 'Mulai berkarya';

  @override
  String get welcomeTitle => 'Kreativitasmu. Caramu.';

  @override
  String get welcomeIntro =>
      'Jelajahi ruang kreatif offline untuk fotografi, desain, video, dan audio. Alat penyuntingan dan preset sedang dikembangkan.';

  @override
  String get welcomePrivacy => 'Mulai sebagai tamu tanpa akun.';

  @override
  String get languageSetting => 'Bahasa';

  @override
  String get onboardingPresetTitle => 'Temukan titik awalmu';

  @override
  String get onboardingPresetBody =>
      'Preset terkurasi dirancang sebagai titik awal untuk warna, nuansa, dan gaya. Kamu akan bisa meninjau hasilnya dan menyesuaikannya dengan karyamu.';

  @override
  String get onboardingWorkflowTitle => 'Dari impor hingga ekspor';

  @override
  String get onboardingWorkflowBody =>
      'Begini alur penyuntingan ketika alat kreatif tersedia.';

  @override
  String get workflowImport => 'Impor media';

  @override
  String get workflowPreset => 'Pilih preset';

  @override
  String get workflowAdjust => 'Tinjau dan sesuaikan';

  @override
  String get workflowExport => 'Ekspor dan bagikan';

  @override
  String get onboardingPrivacyTitle => 'Berkarya dengan caramu';

  @override
  String get onboardingPrivacyBody =>
      'Jelajahi sebagai tamu, bahkan saat offline. Alat penyuntingan dirancang untuk memproses media di perangkatmu tanpa mewajibkan pemrosesan cloud.';

  @override
  String get permissionTitle => 'Akses media';

  @override
  String get permissionBody =>
      'Lumora tidak meminta apa pun di awal. Saat kamu mengimpor, pemilih Android hanya membagikan foto yang kamu pilih.';

  @override
  String onboardingStep(int current, int total) {
    return 'Langkah $current dari $total';
  }

  @override
  String get loadingPreferences => 'Membuka ruang kerjamu…';

  @override
  String get startupErrorTitle => 'Preferensimu tidak bisa dimuat';

  @override
  String get startupErrorBody =>
      'Coba lagi atau buka ruang kerja tamu dengan setelan bawaan untuk sesi ini. Preferensi yang tersimpan akan tetap ada di perangkat ini.';

  @override
  String get retryAction => 'Coba lagi';

  @override
  String get recoveryAction => 'Lanjut untuk sesi ini';

  @override
  String get saveError =>
      'Perubahan tidak bisa disimpan. Coba ulangi tindakanmu.';

  @override
  String get recoverySession => 'Perubahan dalam sesi ini tidak akan disimpan.';

  @override
  String get workspaceNav => 'Ruang kerja';

  @override
  String get studiosNav => 'Studio';

  @override
  String get settingsNav => 'Pengaturan';

  @override
  String get workspaceTitle => 'Ruang kreatifmu';

  @override
  String get workspaceIntro =>
      'Jelajahi studio khusus untuk fotografi, desain, video, dan audio.';

  @override
  String get exploreStudios => 'Jelajahi studio';

  @override
  String get guestWorkspace => 'Ruang kerja tamu';

  @override
  String get guestWorkspaceInfo =>
      'Jelajahi direktori studio secara offline tanpa akun.';

  @override
  String get guestProfile => 'Profil tamu';

  @override
  String get guestProfileInfo =>
      'Kamu menggunakan Lumora di perangkat ini sebagai tamu.';

  @override
  String get appearance => 'Tampilan';

  @override
  String get matchDevice => 'Ikuti perangkat';

  @override
  String get lightMode => 'Terang';

  @override
  String get darkMode => 'Gelap';

  @override
  String get privacySection => 'Privasi dan izin';

  @override
  String get profilePrivacy =>
      'Preferensi tamu tersimpan di perangkat ini. Ruang kerja ini dapat digunakan secara offline.';

  @override
  String get replayOnboarding => 'Ulangi panduan awal';

  @override
  String get openSourceLicenses => 'Lisensi sumber terbuka';

  @override
  String get applicationInfo => 'Tentang Lumora Studio';

  @override
  String get applicationDescription =>
      'Ruang kreatif offline dengan direktori studio yang sedang dikembangkan.';

  @override
  String get creativeStudios => 'Studio kreatif';

  @override
  String get creativeStudiosIntro =>
      'Lihat alat yang sedang dikembangkan untuk Lumora Studio.';

  @override
  String get searchStudios => 'Cari studio';

  @override
  String get clearSearch => 'Hapus pencarian';

  @override
  String get resetSearch => 'Atur ulang pencarian';

  @override
  String get noStudios => 'Tidak ada studio yang cocok';

  @override
  String get searchHint => 'Coba nama studio atau topik seperti fotografi.';

  @override
  String get available => 'Tersedia';

  @override
  String get inDevelopment => 'Dalam pengembangan';

  @override
  String get exportAction => 'Ekspor';

  @override
  String get comparisonLabel => 'Pratinjau sebelum dan sesudah';

  @override
  String get revealOriginal => 'Tampilkan bagian asli';

  @override
  String sliderValue(Object label, Object value) {
    return '$label, $value';
  }

  @override
  String get photoName => 'Studio Foto';

  @override
  String get photoDescription =>
      'Atur warna, cahaya, dan detail untuk foto sehari-hari.';

  @override
  String get productName => 'Studio Produk';

  @override
  String get productDescription =>
      'Siapkan foto produk yang rapi untuk katalog dan etalase.';

  @override
  String get socialName => 'Studio Media Sosial';

  @override
  String get socialDescription =>
      'Tata letak untuk postingan, story, dan sampul.';

  @override
  String get campaignName => 'Studio Kampanye';

  @override
  String get campaignDescription =>
      'Siapkan aset kampanye yang selaras dalam berbagai ukuran.';

  @override
  String get videoName => 'Studio Video';

  @override
  String get videoDescription => 'Potong, susun, dan ekspor klip video.';

  @override
  String get audioName => 'Studio Audio';

  @override
  String get audioDescription => 'Bersihkan dan olah rekaman suara.';

  @override
  String get portraitName => 'Studio Potret';

  @override
  String get portraitDescription => 'Poles potret dan buat foto profil.';

  @override
  String get interiorName => 'Studio Interior';

  @override
  String get interiorDescription =>
      'Seimbangkan cahaya dan warna pada foto ruangan.';

  @override
  String get foodName => 'Studio Kuliner';

  @override
  String get foodDescription => 'Olah foto makanan dan tata letak menu.';

  @override
  String get automotiveName => 'Studio Otomotif';

  @override
  String get automotiveDescription =>
      'Siapkan foto kendaraan, iklan, dan tata letak ruang pamer.';

  @override
  String get fashionName => 'Studio Fesyen';

  @override
  String get fashionDescription => 'Susun lookbook dan tampilkan koleksi.';

  @override
  String get brandingName => 'Studio Identitas Merek';

  @override
  String get brandingDescription =>
      'Terapkan identitas visual pada perlengkapan kantor dan mockup.';

  @override
  String get realEstateName => 'Studio Properti';

  @override
  String get realEstateDescription =>
      'Siapkan foto properti dan brosur pemasaran.';

  @override
  String get homeNav => 'Beranda';

  @override
  String get projectsNav => 'Proyek';

  @override
  String get profileNav => 'Profil';

  @override
  String get globalSearch => 'Pencarian global';

  @override
  String get searchDiscovery => 'Cari studio, preset, dan koleksi';

  @override
  String get searchDiscoveryIntro => 'Temukan studio, preset, atau koleksi.';

  @override
  String get noDiscovery => 'Tidak ada hasil yang cocok';

  @override
  String get noDiscoveryBody =>
      'Coba nama studio, kategori preset, atau judul koleksi.';

  @override
  String get homeHeadline => 'Temukan gaya berikutnya.';

  @override
  String get homeIntro =>
      'Jelajahi studio kreatif dan pilihan inspirasi preset.';

  @override
  String get exploreCollection => 'Jelajahi koleksi';

  @override
  String get quickCreate => 'Buat Cepat';

  @override
  String get photoShortcut => 'Foto';

  @override
  String get productShortcut => 'Produk';

  @override
  String get socialShortcut => 'Sosial';

  @override
  String get videoShortcut => 'Video';

  @override
  String get discoverStudios => 'Temukan Studio';

  @override
  String get presetExplorer => 'Jelajahi Preset';

  @override
  String get presetsLabel => 'Preset';

  @override
  String get presetCollections => 'Koleksi Preset';

  @override
  String get curatedCollections => 'Koleksi Pilihan';

  @override
  String get browseCollections => 'Lihat koleksi';

  @override
  String get browsePresets => 'Lihat preset';

  @override
  String get recentProjects => 'Proyek Terbaru';

  @override
  String get noProjects => 'Belum ada proyek';

  @override
  String get noProjectsBody =>
      'Impor foto untuk memulai. Editan tersimpan otomatis di sini, hanya di perangkat ini.';

  @override
  String get allCategories => 'Semua';

  @override
  String get studioCategoryPhoto => 'Fotografi';

  @override
  String get studioCategoryBusiness => 'Bisnis';

  @override
  String get studioCategoryDesign => 'Desain';

  @override
  String get studioCategoryMedia => 'Media';

  @override
  String get studioCategories => 'Kategori studio';

  @override
  String get presetCategoriesLabel => 'Kategori preset';

  @override
  String get studioGuide => 'Kemampuan yang direncanakan';

  @override
  String get studioMedia => 'Media dan keluaran yang direncanakan';

  @override
  String get studioInput => 'Masukan';

  @override
  String get studioOutput => 'Keluaran';

  @override
  String get studioDisabled =>
      'Alat penyuntingan untuk studio ini sedang dikembangkan. Kamu bisa menelusuri koleksi preset terkait.';

  @override
  String get mediaImage => 'Gambar';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaText => 'Teks';

  @override
  String get mediaVector => 'Vektor';

  @override
  String get relatedCollections => 'Koleksi terkait';

  @override
  String get relatedPresets => 'Preset terkait';

  @override
  String get illustrativePreview => 'Pratinjau ilustratif';

  @override
  String get presetDisabled =>
      'Mesin pemrosesan sedang dikembangkan. Foto ini menggambarkan nuansa yang direncanakan.';

  @override
  String get studioIllustration => 'Gambar ilustratif studio';

  @override
  String get applyPreset => 'Terapkan preset';

  @override
  String get compatibleStudio => 'Studio yang sesuai';

  @override
  String get searchPresets => 'Cari preset';

  @override
  String get emptyPresets => 'Tidak ada preset yang cocok';

  @override
  String get emptyPresetsBody => 'Coba kata kunci atau kategori lain.';

  @override
  String get presetCatalogIntro =>
      'Jelajahi ilustrasi gaya untuk alat yang sedang dikembangkan.';

  @override
  String get favorites => 'Favorit';

  @override
  String get addFavorite => 'Simpan ke favorit';

  @override
  String get removeFavorite => 'Hapus dari favorit';

  @override
  String get emptyFavorites => 'Belum ada favorit';

  @override
  String get emptyFavoritesBody =>
      'Simpan preset agar bisa menemukannya lagi di sini.';

  @override
  String get favoriteSaveError => 'Favorit tidak bisa diperbarui. Coba lagi.';

  @override
  String get artGlacier => 'Pegunungan bersalju di atas sungai glasial';

  @override
  String get artFilm => 'Jalan kota dengan warna film yang hangat';

  @override
  String get artSunset => 'Teras Mediterania dalam cahaya keemasan';

  @override
  String get artCafe => 'Meja kafe bernuansa krem dan persik';

  @override
  String get artNight => 'Jalan kota yang basah pada malam hari';

  @override
  String get artMeadow => 'Padang rumput berkabut dengan kolam tenang';

  @override
  String get artPerfume => 'Botol parfum amber di atas batu kapur';

  @override
  String get artTrain => 'Kereta berbelok di antara bangunan';

  @override
  String get artFlowers => 'Bunga gading dan cincin pernikahan';

  @override
  String get artMono => 'Arsitektur beton dalam hitam putih';

  @override
  String get artFood => 'Bahan makanan berwarna-warni di atas meja';

  @override
  String get artCar => 'Mobil grafit di garasi beton';

  @override
  String get artIce => 'Pemain ski di atas danau biru dan puncak bersalju';

  @override
  String get artStudioTable => 'Kamera dan foto di atas meja studio';

  @override
  String get categoryCinematic => 'Sinematik';

  @override
  String get categoryGlacierBlue => 'Glacier Blue';

  @override
  String get categoryKorean => 'Estetika Korea';

  @override
  String get categoryAnalog => 'Film Analog';

  @override
  String get categoryVintage => 'Vintage';

  @override
  String get categoryLuxury => 'Mewah';

  @override
  String get categoryMoody => 'Gelap dan Dramatis';

  @override
  String get categoryNatural => 'Natural';

  @override
  String get categoryTravel => 'Perjalanan';

  @override
  String get categoryWedding => 'Pernikahan';

  @override
  String get categoryFood => 'Kuliner';

  @override
  String get categoryAutomotive => 'Otomotif';

  @override
  String get categoryMonochrome => 'Monokrom';

  @override
  String get collectionGlacierName => 'Glacier Collection';

  @override
  String get collectionGlacierDescription =>
      'Biru danau yang sejuk, cahaya yang jernih, dan langit musim dingin.';

  @override
  String get presetGlacialLightName => 'Glacial Light';

  @override
  String get presetGlacialLightDescription =>
      'Nuansa musim dingin yang jernih dengan air sejuk dan sorotan bersih.';

  @override
  String get presetAlpineAirName => 'Alpine Air';

  @override
  String get presetAlpineAirDescription =>
      'Tampilan terang dan lapang untuk lanskap dan ruang.';

  @override
  String get collectionGoldenHourName => 'Golden Hour';

  @override
  String get collectionGoldenHourDescription =>
      'Cahaya keemasan untuk kisah luar ruang dan sore hari.';

  @override
  String get presetAmberTerraceName => 'Amber Terrace';

  @override
  String get presetAmberTerraceDescription =>
      'Cahaya sore, warna kulit hangat, dan bayangan lembut.';

  @override
  String get presetLastSunName => 'Last Sun';

  @override
  String get presetLastSunDescription =>
      'Cahaya jingga lembut dengan warna tanah yang kalem.';

  @override
  String get collectionAnalogStoriesName => 'Analog Stories';

  @override
  String get collectionAnalogStoriesDescription =>
      'Tekstur grain dan kehangatan foto film sehari-hari.';

  @override
  String get presetContactPrintName => 'Contact Print';

  @override
  String get presetContactPrintDescription =>
      'Grain halus dan warna tengah hangat yang terinspirasi cetakan film.';

  @override
  String get presetPaperFadeName => 'Paper Fade';

  @override
  String get presetPaperFadeDescription =>
      'Hitam yang memudar dengan kesan cetakan nostalgia.';

  @override
  String get collectionSoftSeoulName => 'Soft Seoul';

  @override
  String get collectionSoftSeoulDescription =>
      'Cahaya lembut dan warna pastel untuk momen tenang.';

  @override
  String get presetLinenLightName => 'Linen Light';

  @override
  String get presetLinenLightDescription =>
      'Nuansa krem lembut untuk gambar keseharian.';

  @override
  String get presetPeachMilkName => 'Peach Milk';

  @override
  String get presetPeachMilkDescription =>
      'Sorotan warna persik yang lembut dan kontras rendah.';

  @override
  String get collectionAfterDarkName => 'After Dark';

  @override
  String get collectionAfterDarkDescription =>
      'Pemandangan malam dengan pantulan dan bayangan pekat.';

  @override
  String get presetNeonRainName => 'Neon Rain';

  @override
  String get presetNeonRainDescription =>
      'Pantulan permukaan basah dan warna malam yang redup.';

  @override
  String get presetNightDialogueName => 'Night Dialogue';

  @override
  String get presetNightDialogueDescription =>
      'Karakter suara yang direncanakan untuk rekaman vokal jarak dekat.';

  @override
  String get collectionNaturalEssentialsName => 'Natural Essentials';

  @override
  String get collectionNaturalEssentialsDescription =>
      'Warna alami dan cahaya siang yang lembut.';

  @override
  String get presetSoftMeadowName => 'Soft Meadow';

  @override
  String get presetSoftMeadowDescription =>
      'Hijau lembut dan cahaya siang yang alami.';

  @override
  String get presetDaylightBalanceName => 'Daylight Balance';

  @override
  String get presetDaylightBalanceDescription =>
      'Sorotan seimbang dan warna putih netral.';

  @override
  String get collectionLuxuryEditorialName => 'Luxury Editorial';

  @override
  String get collectionLuxuryEditorialDescription =>
      'Nuansa tenang dan bayangan terarah untuk produk dan merek.';

  @override
  String get presetAmberGlassName => 'Amber Glass';

  @override
  String get presetAmberGlassDescription =>
      'Sorotan hangat dan bayangan cokelat yang pekat.';

  @override
  String get presetStoneAndLightName => 'Stone & Light';

  @override
  String get presetStoneAndLightDescription =>
      'Warna netral hangat dengan bayangan terarah.';

  @override
  String get collectionUrbanCinemaName => 'Urban Cinema';

  @override
  String get collectionUrbanCinemaDescription =>
      'Cahaya terarah dan warna natural untuk kisah perkotaan.';

  @override
  String get presetCityFrameName => 'City Frame';

  @override
  String get presetCityFrameDescription =>
      'Cahaya siang keemasan dengan bayangan perkotaan yang sejuk.';

  @override
  String get presetBluePlatformName => 'Blue Platform';

  @override
  String get presetBluePlatformDescription =>
      'Palet sejuk yang kalem untuk kampanye perkotaan.';

  @override
  String get collectionWeddingMemoriesName => 'Wedding Memories';

  @override
  String get collectionWeddingMemoriesDescription =>
      'Sorotan gading dan warna lembut untuk perayaan.';

  @override
  String get presetIvoryVowsName => 'Ivory Vows';

  @override
  String get presetIvoryVowsDescription =>
      'Detail lapang dengan kehangatan lembut untuk perayaan.';

  @override
  String get presetSilkBouquetName => 'Silk Bouquet';

  @override
  String get presetSilkBouquetDescription =>
      'Putih lembut dan detail tekstil yang halus.';

  @override
  String get collectionMonoNoirName => 'Mono Noir';

  @override
  String get collectionMonoNoirDescription =>
      'Hitam putih tegas untuk arsitektur dan potret.';

  @override
  String get presetConcreteStudyName => 'Concrete Study';

  @override
  String get presetConcreteStudyDescription =>
      'Kontras geometris yang tajam dan hitam pekat.';

  @override
  String get presetSilverGrainName => 'Silver Grain';

  @override
  String get presetSilverGrainDescription =>
      'Tekstur monokrom halus dan sorotan yang lebih lembut.';

  @override
  String get collectionFoodEditorialName => 'Food Editorial';

  @override
  String get collectionFoodEditorialDescription =>
      'Tekstur alami dan warna bahan yang hidup di cahaya siang.';

  @override
  String get presetMarketTableName => 'Market Table';

  @override
  String get presetMarketTableDescription =>
      'Warna bahan yang alami dengan putih yang terang.';

  @override
  String get presetHerbAndSaltName => 'Herb & Salt';

  @override
  String get presetHerbAndSaltDescription =>
      'Hijau segar dan tekstur jelas di bawah cahaya lembut.';

  @override
  String get collectionAutomotiveSignatureName => 'Automotive Signature';

  @override
  String get collectionAutomotiveSignatureDescription =>
      'Pantulan tegas dan warna terkendali untuk foto kendaraan.';

  @override
  String get presetGraphiteDriveName => 'Graphite Drive';

  @override
  String get presetGraphiteDriveDescription =>
      'Pantulan abu kebiruan dan nuansa grafit yang redup.';

  @override
  String get presetShowroomSteelName => 'Showroom Steel';

  @override
  String get presetShowroomSteelDescription =>
      'Tepi bersih dan sorotan metalik yang terkendali.';

  @override
  String get photoCapabilities =>
      'Atur cahaya dan warna, perjelas detail, serta tinjau preset foto sebelum menerapkannya.';

  @override
  String get productCapabilities =>
      'Siapkan latar bersih dan pembingkaian yang konsisten untuk katalog dan etalase.';

  @override
  String get socialCapabilities =>
      'Susun foto dan teks untuk postingan, story, dan sampul sesuai format tiap platform.';

  @override
  String get campaignCapabilities =>
      'Buat aset yang selaras dan gunakan ulang tata letak dalam berbagai ukuran kampanye.';

  @override
  String get videoCapabilities =>
      'Potong, belah, dan susun klip, krop dan putar gambar, atur volume, pilih format, lalu ekspor MP4.';

  @override
  String get audioCapabilities =>
      'Bersihkan rekaman, sesuaikan karakter suara, dan seimbangkan level audio.';

  @override
  String get portraitCapabilities =>
      'Sesuaikan warna kulit, lembutkan bayangan yang mengganggu, dan bingkai foto profil.';

  @override
  String get interiorCapabilities =>
      'Seimbangkan pencahayaan campuran dan jaga warna material pada foto ruangan.';

  @override
  String get foodCapabilities =>
      'Jaga warna dan detail bahan, lalu siapkan gambar untuk tata letak menu.';

  @override
  String get automotiveCapabilities =>
      'Kendalikan pantulan dan warna, lalu siapkan foto kendaraan untuk iklan.';

  @override
  String get fashionCapabilities =>
      'Susun lookbook dan jaga konsistensi warna di seluruh koleksi.';

  @override
  String get brandingCapabilities =>
      'Terapkan identitas visual yang konsisten pada perlengkapan kantor dan mockup merek.';

  @override
  String get realEstateCapabilities =>
      'Seimbangkan pencahayaan pada foto properti dan susun untuk brosur pemasaran.';

  @override
  String get earlyAccess => 'Akses awal';

  @override
  String get photoEarlyAccess => 'Akses awal: impor dan pratinjau';

  @override
  String get photoEarlyAccessBody =>
      'Impor foto, lalu potong, putar, dan balik tanpa mengubah aslinya. Preset, penyesuaian, penyimpanan, dan ekspor sedang dikembangkan.';

  @override
  String get importPhotoAction => 'Impor foto';

  @override
  String get importTitle => 'Tambahkan foto';

  @override
  String importIntro(String size) {
    return 'JPEG, PNG, atau WebP hingga $size. Lumora menyunting salinan pribadi, jadi foto aslimu tetap utuh.';
  }

  @override
  String get importGallery => 'Galeri foto';

  @override
  String get importGalleryBody =>
      'Pemilih foto Android hanya membagikan foto yang kamu pilih.';

  @override
  String get importFiles => 'File';

  @override
  String get importFilesBody =>
      'Telusuri penyimpanan perangkat dan penyedia dokumen lain.';

  @override
  String get importPrivacyTitle => 'Tetap di perangkat ini';

  @override
  String get importPrivacyBody =>
      'Tidak perlu izin penyimpanan. Foto tidak pernah diunggah, dan salinan pribadinya dihapus saat kamu menutup editor.';

  @override
  String get importInProgress => 'Menyalin fotomu…';

  @override
  String get cancelAction => 'Batal';

  @override
  String get importCancelled => 'Impor dibatalkan. Tidak ada yang diubah.';

  @override
  String get chooseAnotherPhoto => 'Pilih foto lain';

  @override
  String get errorUnsupportedTitle => 'Format ini belum didukung';

  @override
  String get errorUnsupportedBody =>
      'Pilih foto JPEG, PNG, atau WebP. HEIC, GIF, dan format lain belum didukung.';

  @override
  String get errorInvalidTitle => 'File ini bukan gambar yang bisa dibaca';

  @override
  String get errorInvalidBody =>
      'Lumora tidak dapat membaca data gambarnya. Pilih foto lain.';

  @override
  String get errorCorruptedTitle => 'Foto ini tampak rusak';

  @override
  String get errorCorruptedBody =>
      'File tampaknya tidak lengkap atau rusak. Coba salinan lain dari foto tersebut.';

  @override
  String get errorPermissionTitle => 'Akses ditolak';

  @override
  String get errorPermissionBody =>
      'Aplikasi yang menyimpan foto ini tidak mengizinkan Lumora membacanya. Pilih foto lagi, atau ambil dari lokasi lain.';

  @override
  String get errorInaccessibleTitle => 'Foto ini tidak tersedia';

  @override
  String get errorInaccessibleBody =>
      'Foto mungkin sudah dipindahkan, dihapus, atau berada di drive yang sedang offline. Pilih lagi.';

  @override
  String get errorStorageTitle => 'Penyimpanan tidak cukup';

  @override
  String get errorStorageBody =>
      'Kosongkan sebagian ruang di perangkat ini, lalu coba lagi.';

  @override
  String get errorFileTooLargeTitle => 'File ini terlalu besar';

  @override
  String errorFileTooLargeBody(String size) {
    return 'Pilih foto yang lebih kecil dari $size.';
  }

  @override
  String get errorDimensionsTitle => 'Foto ini memiliki terlalu banyak piksel';

  @override
  String errorDimensionsBody(int megapixels, int pngMegapixels, String edge) {
    return 'Lumora mendukung hingga $megapixels megapiksel ($pngMegapixels untuk PNG) dan $edge piksel per sisi.';
  }

  @override
  String get errorPreviewTitle => 'Pratinjau tidak dapat dibuat';

  @override
  String get errorPreviewBody =>
      'Foto berhasil dibaca tetapi tidak dapat didekode untuk ditampilkan. Coba foto lain.';

  @override
  String get errorInterruptedTitle => 'Impor terhenti';

  @override
  String get errorInterruptedBody =>
      'Pembacaan foto berhenti sebelum selesai. Coba lagi.';

  @override
  String get errorPickerTitle => 'Pemilih foto tidak tersedia';

  @override
  String get errorPickerBody =>
      'Perangkat ini tidak memiliki aplikasi untuk membuka foto. Coba File.';

  @override
  String get errorProcessingTitle => 'Foto tidak dapat diimpor';

  @override
  String get errorProcessingBody => 'Foto aslimu tidak diubah. Coba lagi.';

  @override
  String get previewTitle => 'Detail foto';

  @override
  String get untitledPhoto => 'Foto tanpa nama';

  @override
  String get previewImageLabel => 'Foto yang diimpor';

  @override
  String get metaDimensions => 'Dimensi';

  @override
  String get metaFormat => 'Format';

  @override
  String get metaSize => 'Ukuran file';

  @override
  String get metaOrientation => 'Orientasi';

  @override
  String dimensionsValue(String width, String height) {
    return '$width × $height px';
  }

  @override
  String get orientationCorrected => 'Dikoreksi dari metadata kamera';

  @override
  String get openWorkspace => 'Buka di ruang kerja';

  @override
  String get replacePhoto => 'Ganti foto';

  @override
  String get privateCopyNote =>
      'Penyuntingan memakai salinan pribadi. File asli tetap tidak berubah.';

  @override
  String get undoAction => 'Urungkan';

  @override
  String undoNamed(String operation) {
    return 'Urungkan $operation';
  }

  @override
  String get redoAction => 'Ulangi';

  @override
  String redoNamed(String operation) {
    return 'Ulangi $operation';
  }

  @override
  String get nothingToUndo => 'Tidak ada yang bisa diurungkan';

  @override
  String get nothingToRedo => 'Tidak ada yang bisa diulangi';

  @override
  String get fullScreenPreview => 'Pratinjau layar penuh';

  @override
  String get exitFullScreen => 'Keluar dari pratinjau layar penuh';

  @override
  String get exportUnavailable =>
      'Ekspor memerlukan penyimpanan proyek, yang belum tersedia saat ini';

  @override
  String get editorTools => 'Alat penyuntingan';

  @override
  String get toolPresets => 'Preset';

  @override
  String get toolLight => 'Cahaya';

  @override
  String get toolColor => 'Warna';

  @override
  String get toolEffects => 'Efek';

  @override
  String get toolDetail => 'Detail';

  @override
  String get toolCrop => 'Potong';

  @override
  String get toolUnavailable =>
      'Penajaman dan pengurangan derau hadir di pembaruan berikutnya';

  @override
  String get rotateAction => 'Putar 90°';

  @override
  String get flipHorizontalAction => 'Balik horizontal';

  @override
  String get flipVerticalAction => 'Balik vertikal';

  @override
  String get resetGeometry => 'Atur ulang';

  @override
  String get resetGeometryHint => 'Atur ulang potongan, rotasi, dan pembalikan';

  @override
  String get cropAction => 'Potong';

  @override
  String get aspectRatioAction => 'Rasio aspek';

  @override
  String get aspectOriginal => 'Asli';

  @override
  String get aspectFree => 'Bebas';

  @override
  String cropOutput(String width, String height) {
    return 'Hasil $width × $height px';
  }

  @override
  String get cropFrameLabel => 'Bingkai potong';

  @override
  String get cropFrameHint =>
      'Seret sudut untuk mengubah ukuran atau seret bagian dalam untuk memindahkan. Opsi rasio aspek memberi potongan yang presisi.';

  @override
  String get zoomFit => 'Paskan ke layar';

  @override
  String get zoomActual => 'Ukuran asli';

  @override
  String zoomLevel(String percent) {
    return 'Zoom $percent';
  }

  @override
  String get canvasLabel =>
      'Kanvas foto. Cubit untuk zoom, seret untuk menggeser, ketuk dua kali untuk memperbesar atau memperkecil.';

  @override
  String get presetBrowseIntro =>
      'Ketuk preset untuk menerapkannya. Pratinjau menampilkan tiap preset pada fotomu.';

  @override
  String get discardTitle => 'Buang suntinganmu?';

  @override
  String get discardBody =>
      'Potongan, penyesuaian, dan preset tidak disimpan. Foto aslimu tetap tidak berubah.';

  @override
  String get discardAction => 'Buang';

  @override
  String get keepEditing => 'Lanjut menyunting';

  @override
  String get sessionDiscarded =>
      'Suntingan dibuang. Foto aslimu tidak berubah.';

  @override
  String get availablePhotoStudio => 'Tersedia di Photo Studio';

  @override
  String get availablePartial => 'Sebagian preset tersedia di Photo Studio';

  @override
  String get presetAvailableBody =>
      'Impor foto untuk menerapkan preset ini di Photo Studio. Foto ini menggambarkan nuansanya; hasilnya bergantung pada fotomu.';

  @override
  String get usePresetInPhotoStudio => 'Gunakan di Photo Studio';

  @override
  String get adjExposure => 'Eksposur';

  @override
  String get adjContrast => 'Kontras';

  @override
  String get adjHighlights => 'Sorotan';

  @override
  String get adjShadows => 'Area gelap';

  @override
  String get adjWhites => 'Putih';

  @override
  String get adjBlacks => 'Hitam';

  @override
  String get adjTemperature => 'Suhu';

  @override
  String get adjTint => 'Rona';

  @override
  String get adjVibrance => 'Vibransi';

  @override
  String get adjSaturation => 'Saturasi';

  @override
  String get adjVignette => 'Vinyet';

  @override
  String get adjFade => 'Pudar';

  @override
  String get adjGrain => 'Butiran';

  @override
  String get groupCurve => 'Kurva';

  @override
  String get groupColorMix => 'Campuran warna';

  @override
  String get basicSection => 'Dasar';

  @override
  String get bandRed => 'Merah';

  @override
  String get bandOrange => 'Oranye';

  @override
  String get bandYellow => 'Kuning';

  @override
  String get bandGreen => 'Hijau';

  @override
  String get bandAqua => 'Toska';

  @override
  String get bandBlue => 'Biru';

  @override
  String get bandPurple => 'Ungu';

  @override
  String get bandMagenta => 'Magenta';

  @override
  String get hslHue => 'Corak';

  @override
  String get hslLuminance => 'Luminans';

  @override
  String get colorRange => 'Rentang warna';

  @override
  String get curveAll => 'Semua kanal';

  @override
  String get curveChannel => 'Kanal kurva';

  @override
  String get curveEditorLabel =>
      'Kurva nada. Seret titik, ketuk grafik untuk menambah titik, atau pilih titik lalu gunakan slider.';

  @override
  String curvePoint(int index, int count) {
    return 'Titik $index dari $count';
  }

  @override
  String get curveInput => 'Masukan';

  @override
  String get curveOutput => 'Keluaran';

  @override
  String get addPoint => 'Tambah titik';

  @override
  String get removePoint => 'Hapus titik';

  @override
  String get previousPoint => 'Titik sebelumnya';

  @override
  String get nextPoint => 'Titik berikutnya';

  @override
  String resetNamed(String name) {
    return 'Atur ulang $name';
  }

  @override
  String get resetAdjustments => 'Atur ulang semua penyesuaian';

  @override
  String setValueTitle(String name) {
    return 'Atur $name';
  }

  @override
  String valueRange(String min, String max) {
    return 'Masukkan nilai dari $min sampai $max';
  }

  @override
  String get valueEditHint => 'Ketik nilai';

  @override
  String get applyValue => 'Atur';

  @override
  String get autoEnhance => 'Perbaikan otomatis';

  @override
  String get autoEnhanceHint =>
      'Mengatur cahaya dan warna dari nada foto ini. Urungkan untuk membatalkan.';

  @override
  String get autoEnhanceApplied => 'Perbaikan otomatis diterapkan';

  @override
  String get histogramLabel => 'Histogram hasil suntingan di area potongan';

  @override
  String histogramSummary(String black, String white) {
    return '$black% hitam pekat, $white% putih penuh';
  }

  @override
  String get histogramPending => 'Mengukur nada';

  @override
  String get compareHold => 'Tahan untuk melihat foto asli';

  @override
  String get showingOriginal => 'Menampilkan foto asli';

  @override
  String get splitView => 'Sebelum dan sesudah berdampingan';

  @override
  String get beforeLabel => 'Sebelum';

  @override
  String get afterLabel => 'Sesudah';

  @override
  String get splitPosition => 'Posisi pembatas';

  @override
  String get previewUpdating => 'Memperbarui pratinjau';

  @override
  String get previewEngineFailed =>
      'Penyesuaian tidak dapat dimulai di perangkat ini. Potong tetap berfungsi.';

  @override
  String get presetOriginal => 'Asli';

  @override
  String get presetIntensity => 'Intensitas';

  @override
  String get presetCategoryAll => 'Semua';

  @override
  String get presetCategoryCustom => 'Milikmu';

  @override
  String get presetCategories => 'Kelompok preset';

  @override
  String get presetPreviewNote =>
      'Pratinjau menampilkan tiap preset pada fotomu.';

  @override
  String get presetsLoadFailed =>
      'Preset tidak dapat dimuat. Cahaya, warna, dan efek tetap berfungsi.';

  @override
  String get presetLoading => 'Merender pratinjau';

  @override
  String get savePreset => 'Simpan sebagai preset';

  @override
  String get savePresetHint => 'Sesuaikan foto terlebih dahulu';

  @override
  String get presetName => 'Nama preset';

  @override
  String get presetNameDefault => 'Tampilanku';

  @override
  String get presetNameRequired => 'Masukkan nama';

  @override
  String get presetIncludes => 'Sertakan';

  @override
  String get presetPrivacyNote =>
      'Potongan, rotasi, dan fotomu tidak pernah disimpan dalam preset. Preset tetap di perangkat ini.';

  @override
  String presetSaved(String name) {
    return '$name disimpan';
  }

  @override
  String get presetSaveFailed => 'Preset tidak dapat disimpan. Coba lagi.';

  @override
  String get presetSaveAction => 'Simpan';

  @override
  String get manageCustomPresets => 'Kelola presetmu';

  @override
  String get renameAction => 'Ganti nama';

  @override
  String get duplicateAction => 'Duplikat';

  @override
  String get deleteAction => 'Hapus';

  @override
  String presetActions(String name) {
    return 'Tindakan untuk $name';
  }

  @override
  String get renamePresetTitle => 'Ganti nama preset';

  @override
  String deletePresetTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get deletePresetBody =>
      'Preset akan dihapus dari perangkat ini. Suntinganmu saat ini tetap seperti sekarang.';

  @override
  String get customPresetsEmpty => 'Preset yang kamu simpan muncul di sini.';

  @override
  String get customPresetsSkipped =>
      'Beberapa preset tersimpan tidak dapat dibaca dan dilewati.';

  @override
  String get customPresetsReadOnly =>
      'Preset disimpan oleh versi Lumora yang lebih baru dan tidak dapat diubah di sini.';

  @override
  String get customPresetsUnavailable =>
      'Preset tersimpanmu tidak dapat dibuka saat ini. Penyimpanan dijeda agar preset tetap aman.';

  @override
  String get customPresetsActionFailed =>
      'Presetmu tidak dapat diperbarui. Coba lagi.';

  @override
  String get opLook => 'preset';

  @override
  String get opLookIntensity => 'intensitas preset';

  @override
  String get opLookRemoved => 'penghapusan preset';

  @override
  String get opLight => 'cahaya';

  @override
  String get opCurve => 'kurva';

  @override
  String get opColor => 'warna';

  @override
  String get opColorMix => 'campuran warna';

  @override
  String get opEffects => 'efek';

  @override
  String get opAutoEnhance => 'perbaikan otomatis';

  @override
  String get opReset => 'atur ulang';

  @override
  String get saveStatusIdle => 'Belum disimpan';

  @override
  String get saveStatusUnsaved => 'Perubahan belum disimpan';

  @override
  String get saveStatusSaving => 'Menyimpan…';

  @override
  String get saveStatusSaved => 'Tersimpan';

  @override
  String get saveStatusFailed => 'Gagal menyimpan';

  @override
  String get retrySaveAction => 'Coba simpan lagi';

  @override
  String get savedToProjects => 'Tersimpan di Proyek';

  @override
  String get leaveUnsavedTitle => 'Editan terakhir belum tersimpan';

  @override
  String get leaveUnsavedBody =>
      'Lumora gagal menyimpan editan terakhir. Jika keluar sekarang, proyek tetap memakai versi terakhir yang tersimpan.';

  @override
  String get leaveUnsavedNewBody =>
      'Lumora gagal menyimpan foto ini sebagai proyek. Jika keluar sekarang, editan akan hilang. Foto asli tetap utuh.';

  @override
  String get leaveWithoutSaving => 'Keluar tanpa menyimpan';

  @override
  String get exportNeedsSave =>
      'Ekspor memerlukan proyek yang tersimpan. Lumora gagal menyimpan, jadi coba lagi.';

  @override
  String get newProject => 'Proyek baru';

  @override
  String get projectsLoading => 'Memuat proyek';

  @override
  String get projectsLoadFailedTitle => 'Proyek gagal dimuat';

  @override
  String get projectsLoadFailedBody =>
      'Lumora tidak dapat membaca folder proyek. Tidak ada yang diubah atau dihapus.';

  @override
  String get searchProjects => 'Cari proyek';

  @override
  String get noProjectMatches => 'Tidak ada proyek yang cocok';

  @override
  String get noProjectMatchesBody => 'Coba nama lain atau hapus pencarian.';

  @override
  String get sortProjects => 'Urutkan proyek';

  @override
  String get sortModified => 'Terakhir diedit';

  @override
  String get sortCreated => 'Tanggal dibuat';

  @override
  String get sortName => 'Nama';

  @override
  String sortedBy(String order) {
    return 'Urutan: $order';
  }

  @override
  String get gridView => 'Tampilan petak';

  @override
  String get listView => 'Tampilan daftar';

  @override
  String projectEdited(String when) {
    return 'Diedit $when';
  }

  @override
  String get projectSourceMissing => 'Salinan asli hilang';

  @override
  String projectActionsFor(String title) {
    return 'Tindakan lain untuk $title';
  }

  @override
  String get openAction => 'Buka';

  @override
  String get projectDetails => 'Detail';

  @override
  String get renameProject => 'Ganti nama proyek';

  @override
  String get projectName => 'Nama proyek';

  @override
  String get projectNameRequired => 'Masukkan nama proyek.';

  @override
  String projectCopyTitle(String title) {
    return 'Salinan $title';
  }

  @override
  String get projectDuplicated => 'Proyek diduplikasi';

  @override
  String get projectDeleted => 'Proyek dihapus';

  @override
  String get projectActionFailed => 'Tindakan gagal. Tidak ada yang diubah.';

  @override
  String get projectOpenFailed =>
      'Proyek ini tidak dapat dibuka. Salinan pribadinya mungkin rusak.';

  @override
  String deleteProjectTitle(String title) {
    return 'Hapus “$title”?';
  }

  @override
  String get deleteProjectBody =>
      'Proyek dan salinan pribadinya akan dihapus dari Lumora. Foto dan video di galeri serta file yang sudah diekspor atau dibagikan tetap ada.';

  @override
  String get detailCreated => 'Dibuat';

  @override
  String get detailModified => 'Terakhir diedit';

  @override
  String get detailOriginal => 'Asli';

  @override
  String get detailLastExport => 'Ekspor terakhir';

  @override
  String get detailNever => 'Belum pernah diekspor';

  @override
  String get detailExports => 'Ekspor tercatat';

  @override
  String get projectPrivateNote =>
      'Lumora menyimpan salinan pribadi foto asli di dalam aplikasi. Foto di galeri tidak pernah diubah.';

  @override
  String damagedProjectsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyek tidak dapat dibuka',
    );
    return '$_temp0';
  }

  @override
  String get damagedProjectsBody =>
      'Lumora tidak mengubah file ini. Anda dapat menghapusnya untuk mengosongkan ruang.';

  @override
  String get damagedProjectName => 'proyek rusak ini';

  @override
  String get damageUnreadable => 'File proyek tidak dapat dibaca';

  @override
  String get damageInvalid => 'File proyek rusak';

  @override
  String get damageNewerVersion =>
      'Dibuat dengan versi Lumora yang lebih baru. Perbarui aplikasi untuk membukanya.';

  @override
  String seeAllProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lihat semua $count proyek',
    );
    return '$_temp0';
  }

  @override
  String get recoveryTitle => 'Lanjutkan editan Anda';

  @override
  String recoveryBody(String title) {
    return '“$title” sedang terbuka saat Lumora tertutup. Editan terakhir yang tersimpan tetap ada.';
  }

  @override
  String get recoveryOpen => 'Buka proyek';

  @override
  String get dismissAction => 'Tutup';

  @override
  String get storageTitle => 'Penyimpanan';

  @override
  String get storageMeasuring => 'Mengukur penyimpanan';

  @override
  String get storageFailedTitle => 'Penyimpanan tidak dapat diukur';

  @override
  String get storageFailedBody =>
      'Lumora tidak dapat membaca foldernya. Tidak ada yang diubah.';

  @override
  String storageProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proyek',
      zero: 'Belum ada proyek',
    );
    return '$_temp0';
  }

  @override
  String get storageOriginals => 'Salinan pribadi foto asli';

  @override
  String get storageOriginalsNote =>
      'Diperlukan untuk mengedit dan mengekspor ulang dalam resolusi penuh.';

  @override
  String get storageThumbnails => 'Gambar mini';

  @override
  String get storageProjectData => 'Data editan';

  @override
  String get storageTemporaryExports => 'File ekspor sementara';

  @override
  String get storageTemporaryExportsNote =>
      'Disimpan untuk berbagi. Lumora menghapusnya sehari setelah ekspor.';

  @override
  String get clearExportsAction => 'Hapus file sementara';

  @override
  String get clearExportsTitle => 'Hapus file ekspor sementara?';

  @override
  String get clearExportsBody =>
      'Salinan yang tersimpan di galeri dan proyek Anda tetap ada. Berbagi yang masih berlangsung mungkin terhenti.';

  @override
  String get clearAction => 'Hapus';

  @override
  String get exportsCleared => 'File ekspor sementara dihapus';

  @override
  String get storageDeleteNote =>
      'Untuk mengosongkan lebih banyak ruang, hapus proyek yang tidak diperlukan. Menghapus proyek tidak pernah menghapus foto dari galeri.';

  @override
  String get exportTitle => 'Ekspor';

  @override
  String get exportChecking => 'Memeriksa memori…';

  @override
  String get exportFileName => 'Nama file';

  @override
  String exportFileNameHelp(String name) {
    return 'Disimpan sebagai $name';
  }

  @override
  String get exportFormat => 'Format';

  @override
  String get formatJpegHelp =>
      'File lebih kecil untuk dibagikan. Tanpa transparansi.';

  @override
  String get formatPngHelp =>
      'Tanpa kehilangan kualitas dan mendukung transparansi. File lebih besar.';

  @override
  String get exportQuality => 'Kualitas JPEG';

  @override
  String exportQualityValue(int quality) {
    return 'Kualitas $quality dari 100';
  }

  @override
  String get exportSocialSize => 'Ukuran media sosial';

  @override
  String get socialNone => 'Pertahankan potongan saya';

  @override
  String get socialSquare => 'Post persegi';

  @override
  String get socialPortrait => 'Post potret';

  @override
  String get socialStory => 'Story';

  @override
  String get socialLandscape => 'Lanskap';

  @override
  String get socialPortraitPhoto => 'Potret 3:4';

  @override
  String get socialMarketplace => 'Listing marketplace';

  @override
  String get fitFill => 'Isi bingkai';

  @override
  String get fitPad => 'Tampilkan seluruh foto';

  @override
  String get fitFillHelp =>
      'Foto menutupi bingkai. Tepi di luar bingkai terpotong; geser posisi untuk memilih bagian yang tampil.';

  @override
  String get fitPadHelp =>
      'Seluruh foto muat di dalam bingkai, sisanya diisi warna latar.';

  @override
  String get positionHorizontal => 'Posisi horizontal';

  @override
  String get positionVertical => 'Posisi vertikal';

  @override
  String get exportResolution => 'Ukuran';

  @override
  String resolutionOriginal(String edge) {
    return 'Asli ($edge px)';
  }

  @override
  String resolutionLongEdge(String edge) {
    return '$edge px';
  }

  @override
  String get resolutionCustom => 'Kustom';

  @override
  String get resolutionCustomLabel => 'Sisi terpanjang';

  @override
  String exportCustomSizeError(String min, String max) {
    return 'Masukkan ukuran $min sampai $max px.';
  }

  @override
  String get exportBackground => 'Latar';

  @override
  String get backgroundWhite => 'Putih';

  @override
  String get backgroundBlack => 'Hitam';

  @override
  String get backgroundTransparent => 'Transparan';

  @override
  String get backgroundJpegNote =>
      'JPEG tidak dapat menyimpan transparansi. Pilih PNG untuk mempertahankannya.';

  @override
  String get exportPrivacyTitle => 'Isi file';

  @override
  String get exportPrivacyBody =>
      'Hanya gambar yang sudah diedit. Lokasi, detail kamera, dan metadata lain dari foto asli tidak disalin, dan rotasi diterapkan langsung ke piksel.';

  @override
  String pixelSize(String width, String height) {
    return '$width × $height px';
  }

  @override
  String compositionPreview(String size) {
    return 'Pratinjau ekspor, $size';
  }

  @override
  String get exportUpscaledNote =>
      'Ukuran ini memperbesar foto melebihi piksel aslinya, jadi hasilnya mungkin kurang tajam.';

  @override
  String get exportMemoryTitle => 'Ukuran penuh butuh lebih banyak memori';

  @override
  String exportMemoryBody(
    String width,
    String height,
    String needed,
    String available,
    String safe,
  ) {
    return 'Ekspor $width × $height px membutuhkan sekitar $needed memori, sedangkan yang aman dipakai saat ini sekitar $available. Lumora dapat mengekspor dengan sisi terpanjang $safe px.';
  }

  @override
  String exportMemoryNoOptionBody(String width, String height) {
    return 'Ekspor $width × $height px membutuhkan memori lebih banyak dari yang tersedia saat ini. Tutup aplikasi lain atau pilih ukuran lebih kecil, lalu coba lagi.';
  }

  @override
  String exportAtSize(String edge) {
    return 'Ekspor $edge px';
  }

  @override
  String get stagePreparing => 'Menyiapkan';

  @override
  String get stageDecoding => 'Membaca foto asli';

  @override
  String get stageRendering => 'Menerapkan editan';

  @override
  String get stageEncoding => 'Menyusun file';

  @override
  String get stageFinalizing => 'Menyelesaikan';

  @override
  String get stageCompleted => 'Ekspor selesai';

  @override
  String get stageFailed => 'Ekspor gagal';

  @override
  String get exportCancelling => 'Membatalkan…';

  @override
  String get exportCancelled =>
      'Ekspor dibatalkan. Tidak ada file yang dibuat.';

  @override
  String get exportErrorMissingSource =>
      'Salinan pribadi foto asli untuk proyek ini hilang, jadi tidak dapat diekspor.';

  @override
  String get exportErrorStorage =>
      'Ruang penyimpanan tidak cukup untuk ekspor ini. Kosongkan ruang atau pilih ukuran lebih kecil.';

  @override
  String get exportErrorMemory =>
      'Ekspor ini membutuhkan memori lebih dari yang tersedia. Pilih ukuran lebih kecil.';

  @override
  String get exportErrorDecode => 'Foto asli tidak dapat dibaca.';

  @override
  String get exportErrorEncode =>
      'Gambar tidak dapat disusun. Coba format lain.';

  @override
  String get exportErrorUnsupported =>
      'Format ini tidak tersedia di perangkat ini.';

  @override
  String get exportErrorGeneric =>
      'Ekspor gagal. Tidak ada yang disimpan. Coba lagi.';

  @override
  String get exportDoneTitle => 'Ekspor siap';

  @override
  String get exportReady => 'Selesai dirender dan siap';

  @override
  String exportedImageLabel(String name) {
    return 'Gambar hasil ekspor $name';
  }

  @override
  String get exportPreviewUnavailable => 'Pratinjau tidak tersedia';

  @override
  String get saveToGallery => 'Simpan ke galeri';

  @override
  String get gallerySaving => 'Menyimpan ke galeri…';

  @override
  String get gallerySavedShort => 'Tersimpan di galeri';

  @override
  String get gallerySaved => 'Tersimpan di Pictures/Lumora pada galeri';

  @override
  String get galleryFailed =>
      'Gagal menyimpan ke galeri. File hasil ekspor masih ada; coba lagi.';

  @override
  String get galleryUnsupported =>
      'Menyimpan ke galeri memerlukan Android 10 atau lebih baru. File tetap dapat dibagikan.';

  @override
  String get shareAction => 'Bagikan';

  @override
  String get shareNote =>
      'Membuka menu berbagi Android. Anda yang memilih aplikasi dan penerimanya.';

  @override
  String get shareSheetOpened => 'Menu berbagi dibuka';

  @override
  String get shareFailed => 'Menu berbagi gagal dibuka. Coba lagi.';

  @override
  String get continueEditing => 'Lanjut mengedit';

  @override
  String get backToProjects => 'Kembali ke proyek';

  @override
  String get exportTemporaryNote =>
      'File ini disimpan di Lumora selama sehari agar dapat dibagikan. Simpan ke galeri untuk menyimpannya.';

  @override
  String get projectMissingTitle => 'Proyek tidak ditemukan';

  @override
  String get projectMissingBody => 'Proyek mungkin sudah dihapus.';

  @override
  String get productStudioTitle => 'Studio Produk';

  @override
  String get productUntitled => 'Produk tanpa judul';

  @override
  String get productPreparing => 'Menyiapkan produkmu';

  @override
  String get productOpenFailedTitle => 'Produk ini tidak dapat dibuka';

  @override
  String get productOpenFailedBody =>
      'Lumora tidak dapat membaca gambar. Foto aslimu tetap tidak berubah. Kembali dan pilih lagi.';

  @override
  String get productEarlyAccessBody =>
      'Hapus latar secara manual, letakkan produk di atas warna, gradasi, atau gambarmu sendiri, lalu ekspor PNG transparan atau JPEG. Semuanya berjalan di perangkat ini.';

  @override
  String get productToolRemove => 'Hapus';

  @override
  String get productToolBackground => 'Latar';

  @override
  String get productToolTransform => 'Posisi';

  @override
  String get productToolShadow => 'Bayangan produk';

  @override
  String get productToolAdjust => 'Sesuaikan';

  @override
  String get productToolTemplates => 'Templat';

  @override
  String get productOpMask => 'sapuan kuas';

  @override
  String get productOpMaskReset => 'reset masker';

  @override
  String get productOpTemplate => 'templat';

  @override
  String get productOpReset => 'reset';

  @override
  String get productReset => 'Reset';

  @override
  String get productMaskCanvasLabel => 'Potongan produk';

  @override
  String get productMaskCanvasHint =>
      'Seret dengan satu jari untuk menyapukan kuas. Gunakan dua jari untuk zoom dan menggeser.';

  @override
  String get productCanvasLabel => 'Komposisi produk';

  @override
  String get productTransformHint =>
      'Seret untuk memindahkan produk. Gunakan dua jari untuk mengubah ukuran dan memutar.';

  @override
  String get productCompare => 'Tampilkan asli';

  @override
  String get productZoomIn => 'Perbesar';

  @override
  String get productZoomOut => 'Perkecil';

  @override
  String get productBrushErase => 'Hapus';

  @override
  String get productBrushRestore => 'Pulihkan';

  @override
  String get productBrushSize => 'Ukuran kuas';

  @override
  String get productBrushSoftness => 'Kelembutan tepi';

  @override
  String get productBrushHint =>
      'Hapus menghilangkan latar. Pulihkan mengembalikan bagian dari foto asli.';

  @override
  String get productMaskHistoryFull =>
      'Sapuan ini tidak ditambahkan. Urungkan satu langkah atau reset masker, lalu coba lagi.';

  @override
  String get productResetMask => 'Reset masker';

  @override
  String get productStartedFromAlpha =>
      'Gambar ini sudah transparan, jadi potongannya menjadi titik awal.';

  @override
  String get productAutoRemovalTitle => 'Penghapusan latar otomatis';

  @override
  String get productAutoRemovalUnavailable =>
      'Belum tersedia di versi ini. Lumora belum menyertakan model di perangkat yang berlisensi, dan tidak pernah mengunggah fotomu. Gunakan Hapus dan Pulihkan.';

  @override
  String get productBackgroundColor => 'Warna';

  @override
  String get productBackgroundGradient => 'Gradasi';

  @override
  String get productBackgroundImage => 'Gambar';

  @override
  String get productTransparentNote =>
      'Area transparan tetap transparan pada ekspor PNG.';

  @override
  String productColorSwatch(String hex) {
    return 'Warna $hex';
  }

  @override
  String get productCustomColor => 'Warna hex';

  @override
  String get productHexError => 'Masukkan warna seperti #1579E6.';

  @override
  String get productGradientStart => 'Warna awal';

  @override
  String get productGradientEnd => 'Warna akhir';

  @override
  String get productGradientDirection => 'Arah';

  @override
  String get productGradientVertical => 'Atas ke bawah';

  @override
  String get productGradientHorizontal => 'Kiri ke kanan';

  @override
  String get productReplaceImage => 'Pilih gambar';

  @override
  String get productResetPosition => 'Reset posisi';

  @override
  String get productImageBackgroundNote =>
      'Lumora menyimpan salinan pribadi gambar ini di proyek. Gambar aslimu tetap tidak berubah.';

  @override
  String get productBackgroundMissing =>
      'Gambar latar tidak ditemukan. Pilih gambar lain di Latar.';

  @override
  String get productBackgroundImportFailed =>
      'Gambar itu tidak dapat dipakai sebagai latar. Coba gambar lain.';

  @override
  String get productPreviewFailed =>
      'Pratinjau tidak dapat diperbarui. Suntinganmu tetap tersimpan.';

  @override
  String get productCanvasSize => 'Ukuran kanvas';

  @override
  String productTemplateSize(int width, int height) {
    return 'Templat $width × $height';
  }

  @override
  String get productHorizontalPosition => 'Posisi horizontal';

  @override
  String get productVerticalPosition => 'Posisi vertikal';

  @override
  String get productScale => 'Ukuran';

  @override
  String get productRotation => 'Rotasi';

  @override
  String get productCenter => 'Tengahkan';

  @override
  String get productFit => 'Sesuaikan kanvas';

  @override
  String get productTransformNote =>
      'Produk mempertahankan proporsinya dan menempel ke garis tengah saat diseret.';

  @override
  String get productShadowOpacity => 'Opasitas';

  @override
  String get productShadowSoftness => 'Kelembutan';

  @override
  String get productShadowOffsetX => 'Geser horizontal';

  @override
  String get productShadowOffsetY => 'Geser vertikal';

  @override
  String get productShadowNote =>
      'Bayangan produk mengikuti garis luar objek. Ini tidak meniru pencahayaan nyata.';

  @override
  String get productAdjustNote =>
      'Perubahan hanya berlaku untuk produk, bukan latar.';

  @override
  String get productTemplatesNote =>
      'Pratinjau menampilkan produkmu sendiri. Ketuk templat untuk menerapkan kanvas, latar, posisi, dan bayangannya.';

  @override
  String productTemplateApplied(String name) {
    return 'Berdasarkan $name';
  }

  @override
  String productTemplateAppliedModified(String name) {
    return 'Berdasarkan $name, dengan perubahanmu';
  }

  @override
  String get productResetToTemplate => 'Kembalikan ke templat';

  @override
  String get templateCleanCommerce => 'Komersial Bersih';

  @override
  String get templateLuxuryNoir => 'Mewah Gelap';

  @override
  String get templateGlacierProduct => 'Gletser';

  @override
  String get templateSoftPastel => 'Pastel Lembut';

  @override
  String get templateNaturalEssence => 'Esensi Alami';

  @override
  String get templateMinimalStudio => 'Studio Minimal';

  @override
  String get templatePremiumBeauty => 'Kecantikan Premium';

  @override
  String get templateFoodCatalog => 'Katalog Makanan';

  @override
  String get templateModernTechnology => 'Teknologi Modern';

  @override
  String get templateFashionCatalog => 'Katalog Fesyen';

  @override
  String get templateWarmLifestyle => 'Gaya Hidup Hangat';

  @override
  String get templateBoldCampaign => 'Kampanye Berani';

  @override
  String get productDiscardBody =>
      'Suntingan produkmu belum disimpan. Foto aslimu tetap tidak berubah.';

  @override
  String get productLeaveUnsavedNewBody =>
      'Lumora tidak dapat menyimpan produk ini sebagai proyek. Jika keluar sekarang, suntinganmu hilang. Foto aslimu tetap tidak berubah.';

  @override
  String get productMaskUnreadable =>
      'Berkas masker proyek ini tidak dapat dibaca, jadi tidak dapat diekspor. Buka proyek untuk memulai masker baru.';

  @override
  String get productMaskDamagedTitle => 'Masker tidak dapat dibaca';

  @override
  String get productMaskDamagedBody =>
      'Potongan tersimpan untuk proyek ini hilang atau rusak. Kamu dapat memulai masker baru; berkas yang rusak baru diganti setelah suntingan berikutnya. Foto asli dan pengaturan komposisimu tetap tidak berubah.';

  @override
  String get productMaskDamagedAction => 'Mulai masker baru';

  @override
  String get productPngNote => 'PNG tanpa kehilangan kualitas.';

  @override
  String get productPngTransparentNote => 'PNG mempertahankan area transparan.';

  @override
  String get productJpegNote =>
      'JPEG tidak dapat menyimpan transparansi. Area transparan diisi dengan warna yang kamu pilih.';

  @override
  String get productFlattenColor => 'Isi area transparan dengan';

  @override
  String productExportCanvasSize(String size) {
    return 'Kanvas · $size';
  }

  @override
  String productExportDoubleSize(String size) {
    return 'Ganda · $size';
  }

  @override
  String productExportOutput(String size, String memory) {
    return 'Hasil $size. Membutuhkan sekitar $memory memori.';
  }

  @override
  String get productExportUpscaled =>
      'Pada ukuran ini produk diperbesar melebihi piksel aslinya, jadi mungkin tampak kurang tajam.';

  @override
  String get productExportPrivacy =>
      'Dirender dari foto aslimu, bukan pratinjau. Lokasi, detail kamera, dan metadata lain tidak disalin.';

  @override
  String get productExportPreviewLabel => 'Pratinjau komposisi tersimpan';

  @override
  String get studioProductBadge => 'Produk';

  @override
  String get designIntro =>
      'Mulai dari foto, templat, atau kanvas kosong, lalu ekspor PNG atau JPEG di perangkat ini.';

  @override
  String get designSize => 'Ukuran kanvas';

  @override
  String get designText => 'Tambah teks';

  @override
  String get designEdit => 'Edit teks';

  @override
  String get designShape => 'Tambah persegi panjang';

  @override
  String get designImage => 'Tambah gambar';

  @override
  String get designLayers => 'Lapisan';

  @override
  String get designUp => 'Majukan';

  @override
  String get designDown => 'Mundurkan';

  @override
  String get designPan => 'Geser dan perbesar';

  @override
  String get designMove => 'Geser lapisan';

  @override
  String get designBrand => 'Kit Merek';

  @override
  String get designCreate => 'Merek baru';

  @override
  String get designName => 'Nama merek';

  @override
  String get designColors =>
      'Palet (2–8 warna heksadesimal, pisahkan dengan spasi)';

  @override
  String get designBold => 'Tebal';

  @override
  String get designPrimary => 'Logo utama';

  @override
  String get designSecondary => 'Logo kedua';

  @override
  String get designAssets => 'Aset merek';

  @override
  String get designLimit =>
      'Gunakan gambar maksimal 1024 × 1024 dan 512 KB dalam format PNG.';

  @override
  String get designApply => 'Terapkan gaya';

  @override
  String get designInvalid => 'Periksa nama, warna, dan batas gambar.';

  @override
  String get designFailure => 'Tindakan gagal. Coba lagi.';

  @override
  String get designRemove =>
      'Hapus merek ini? Desain tersimpan tetap memakai gaya sebelumnya.';

  @override
  String get designMax =>
      'Batas tercapai: 100 lapisan, 12 gambar, dan total 9 MB gambar tersemat.';

  @override
  String get designEmpty => 'Belum ada lapisan';

  @override
  String get designLeave => 'Keluar tanpa menyimpan perubahan?';

  @override
  String get designCaption => 'Teks';

  @override
  String get designRectangle => 'Persegi panjang';

  @override
  String get designPhoto => 'Foto';

  @override
  String get designAsset => 'Gambar';

  @override
  String get designPaletteHint =>
      'Warna pertama untuk latar, kedua untuk teks, terakhir untuk bentuk.';

  @override
  String get designEditBrand => 'Edit merek';

  @override
  String get designAddAsset => 'Tambah aset merek';

  @override
  String get designWidth => 'Lebar';

  @override
  String get designHeight => 'Tinggi';

  @override
  String get designTemplates => 'Templat';

  @override
  String get designElements => 'Elemen';

  @override
  String get designStyle => 'Gaya';

  @override
  String get designTypography => 'Tipografi';

  @override
  String get designArrange => 'Susun';

  @override
  String get designCanvasSize => 'Ukuran kanvas';

  @override
  String get designQuality => 'Kualitas';

  @override
  String get designJpegMatte =>
      'JPEG tidak mendukung transparansi. Latar putih ditambahkan.';

  @override
  String designOutput(int width, int height, int memory) {
    return '$width × $height px · memori sekitar $memory MB';
  }

  @override
  String get designExportImage => 'Ekspor gambar';

  @override
  String get designLandscape => 'Lanskap';

  @override
  String get designMarketplace => 'Persegi marketplace';

  @override
  String get designPoster => 'Poster';

  @override
  String get designCustomSize => 'Ukuran khusus';

  @override
  String designSizeRule(int min, int max) {
    return '$min–$max px per sisi, maksimal 12 megapiksel.';
  }

  @override
  String get designRounded => 'Tumpul';

  @override
  String get designEllipse => 'Elips';

  @override
  String get designTriangle => 'Segitiga';

  @override
  String get designLine => 'Garis';

  @override
  String get designArrow => 'Panah';

  @override
  String get designBadge => 'Lencana';

  @override
  String get designDivider => 'Pembatas';

  @override
  String get designFontSize => 'Ukuran huruf';

  @override
  String get designItalic => 'Miring';

  @override
  String get designUnderline => 'Garis bawah';

  @override
  String get designAlignLeft => 'Kiri';

  @override
  String get designAlignCenter => 'Tengah';

  @override
  String get designAlignRight => 'Kanan';

  @override
  String get designAlignTop => 'Atas';

  @override
  String get designAlignMiddle => 'Tengah vertikal';

  @override
  String get designAlignBottom => 'Bawah';

  @override
  String get designSpacing => 'Jarak huruf';

  @override
  String get designLineHeight => 'Tinggi baris';

  @override
  String get designBoxWidth => 'Lebar kotak teks';

  @override
  String get designShadow => 'Bayangan';

  @override
  String get designOutline => 'Garis tepi huruf';

  @override
  String get designOutlineColor => 'Warna tepi huruf';

  @override
  String get designFill => 'Warna';

  @override
  String get designFilled => 'Terisi';

  @override
  String get designStrokeWidth => 'Tebal bingkai';

  @override
  String get designStrokeColor => 'Warna bingkai';

  @override
  String get designCorner => 'Radius sudut';

  @override
  String get designReplace => 'Ganti gambar';

  @override
  String get designFitCover => 'Penuhi bingkai';

  @override
  String get designFitContain => 'Muat utuh';

  @override
  String get designFitStretch => 'Regangkan';

  @override
  String get designCrop => 'Pangkas dari tiap sisi';

  @override
  String get designLockAspect => 'Kunci rasio';

  @override
  String get designCenter => 'Pusatkan di kanvas';

  @override
  String get designReset => 'Atur ulang';

  @override
  String get designTransparent => 'Latar transparan';

  @override
  String get designGradient => 'Gradasi';

  @override
  String get designGradientColor => 'Warna kedua';

  @override
  String get designDirection => 'Arah';

  @override
  String get designBackgroundImage => 'Gambar latar';

  @override
  String get designScale => 'Skala';

  @override
  String get designRemoveImage => 'Hapus gambar latar';

  @override
  String get designToFront => 'Ke paling depan';

  @override
  String get designToBack => 'Ke paling belakang';

  @override
  String get designDistributeH => 'Ratakan jarak mendatar';

  @override
  String get designDistributeV => 'Ratakan jarak tegak';

  @override
  String get designGroup => 'Kelompokkan';

  @override
  String get designUngroup => 'Pisahkan';

  @override
  String get designGrouped => 'Dalam grup';

  @override
  String get designFlipH => 'Balik mendatar';

  @override
  String get designFlipV => 'Balik tegak';

  @override
  String get designOpacity => 'Opasitas';

  @override
  String get designApplyOpacity => 'Terapkan opasitas';

  @override
  String get designRename => 'Ganti nama lapisan';

  @override
  String get designSelectMore => 'Tambahkan ke pilihan';

  @override
  String get designHide => 'Sembunyikan lapisan';

  @override
  String get designShow => 'Tampilkan lapisan';

  @override
  String get designLock => 'Kunci lapisan';

  @override
  String get designUnlock => 'Buka kunci lapisan';

  @override
  String get designSnapOn => 'Aktifkan perata';

  @override
  String get designSnapOff => 'Matikan perata';

  @override
  String get designPreview => 'Pratinjau penuh';

  @override
  String get designSearchTemplates => 'Cari templat';

  @override
  String get designSearchBrands => 'Cari merek';

  @override
  String get designAll => 'Semua';

  @override
  String get designFavorites => 'Favorit';

  @override
  String get designRecent => 'Terbaru';

  @override
  String get designNoTemplates => 'Tidak ada templat yang cocok.';

  @override
  String get designUseTemplate => 'Gunakan templat ini';

  @override
  String get designTemplateBrand => 'Mendukung warna dan logo Brand Kit.';

  @override
  String get designCatBusiness => 'Bisnis';

  @override
  String get designCatFood => 'Kuliner';

  @override
  String get designCatCreator => 'Kreator';

  @override
  String get designCatLifestyle => 'Gaya hidup';

  @override
  String get designCatBranding => 'Branding';

  @override
  String get designBlank => 'Kanvas kosong';

  @override
  String get designFromTemplate => 'Mulai dari templat';

  @override
  String get designUseInSocial => 'Pakai di desain Social';

  @override
  String get designDescription => 'Deskripsi';

  @override
  String get designRoles => 'Peran warna';

  @override
  String get designRolePrimary => 'Warna utama';

  @override
  String get designRoleSecondary => 'Warna sekunder';

  @override
  String get designRoleAccent => 'Warna aksen';

  @override
  String get designRoleNeutral => 'Warna netral';

  @override
  String get designFromPalette => 'Mengikuti urutan palet';

  @override
  String get designMark => 'Ikon atau tanda merek';

  @override
  String get designFromTemplateBody =>
      'Tata letak yang bisa diubah: teks, foto, dan warna sendiri.';

  @override
  String get designBlankBody => 'Tambahkan teks, bentuk, dan gambar sendiri.';

  @override
  String designImageStored(int width, int height) {
    return 'Desain menyimpan gambar ini pada $width × $height px.';
  }

  @override
  String designUpscaled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count gambar diperbesar melebihi piksel yang tersimpan pada ukuran ini dan bisa tampak kurang tajam.',
    );
    return '$_temp0';
  }

  @override
  String get designUpgradeLater =>
      'Desain dibuka seperti sebelumnya. Lumora akan mencoba lagi memindahkan gambarnya ke file terpisah lain kali. Pastikan penyimpanan perangkat masih cukup.';

  @override
  String get storageDesignImages => 'Gambar desain dan video';

  @override
  String get storageDesignImagesNote =>
      'Gambar asli di desain Sosial dan video di Video Studio. Hanya dihapus bersama proyeknya.';

  @override
  String get storageDesignPreviews => 'Pratinjau desain dan cuplikan video';

  @override
  String get storageDesignPreviewsNote =>
      'Salinan kecil untuk mengedit. Dibuat ulang saat proyek dibuka.';

  @override
  String get clearPreviewsAction => 'Hapus pratinjau';

  @override
  String get previewsCleared => 'Pratinjau dihapus. Gambar asli tidak berubah.';

  @override
  String get designImagesMissing =>
      'Ada gambar di desain ini yang hilang atau rusak, ditampilkan sebagai kotak abu-abu. Ganti atau hapus gambar itu untuk menyimpan perubahan dan mengekspor.';

  @override
  String get designReduceTitle => 'Simpan salinan lebih kecil?';

  @override
  String designReduceBody(
    int width,
    int height,
    int keptWidth,
    int keptHeight,
  ) {
    return 'Gambar ini $width × $height px, melebihi batas desain Social. Lumora dapat menyimpan salinan $keptWidth × $keptHeight px. File hasil ekspor tidak berubah.';
  }

  @override
  String get designReduceAction => 'Simpan lebih kecil';

  @override
  String get cmpStorageUnavailable =>
      'Penyimpanan belum siap. Coba lagi sebentar lagi.';

  @override
  String get cmpOpenAction => 'Buka kampanye';

  @override
  String get cmpStudioIntro =>
      'Ubah satu produk atau seluruh katalog menjadi post, story, dan banner dalam beberapa ukuran. Semua dibuat di perangkat ini dari tata letak, bukan AI generatif.';

  @override
  String get cmpNewTitle => 'Kampanye baru';

  @override
  String get cmpNewAction => 'Kampanye baru';

  @override
  String get cmpNameLabel => 'Nama kampanye';

  @override
  String get cmpCreateAction => 'Buat';

  @override
  String get cmpSaveFailed =>
      'Gagal menyimpan. Periksa ruang penyimpanan lalu coba lagi.';

  @override
  String get cmpRenameAction => 'Ganti nama';

  @override
  String get cmpDuplicateAction => 'Duplikat';

  @override
  String get cmpDuplicateNote =>
      'Menyalin brief, produk, dan pilihan, tanpa desain yang sudah dibuat';

  @override
  String get cmpDeleteAction => 'Hapus';

  @override
  String get cmpSaveAction => 'Simpan';

  @override
  String cmpCopyName(String name) {
    return 'Salinan $name';
  }

  @override
  String cmpDeleteTitle(String name) {
    return 'Hapus “$name”?';
  }

  @override
  String get cmpDeleteBody =>
      'Brief, katalog, dan foto kampanye akan dihapus. Desain yang sudah dibuat tetap ada di Proyek.';

  @override
  String get cmpLoadFailedTitle => 'Kampanye tidak dapat dibaca';

  @override
  String get cmpLoadFailedBody => 'File Anda tidak berubah. Coba lagi.';

  @override
  String get cmpRetryAction => 'Coba lagi';

  @override
  String get cmpEmptyTitle => 'Belum ada kampanye';

  @override
  String get cmpEmptyBody =>
      'Buat kampanye, tambahkan produk, pilih tata letak dan ukuran, lalu Lumora membuat setiap desain untuk Anda tinjau.';

  @override
  String get cmpSearchHint => 'Cari kampanye';

  @override
  String get cmpSortRecent => 'Terbaru';

  @override
  String get cmpSortName => 'Nama';

  @override
  String get cmpNoMatch => 'Tidak ada yang cocok dengan filter ini.';

  @override
  String get cmpTooNewTitle => 'Dibuat dengan versi lebih baru';

  @override
  String get cmpTooNewBody =>
      'Perbarui Lumora untuk membuka kampanye ini. Kampanye tidak diubah.';

  @override
  String get cmpDamagedTitle => 'Satu kampanye tidak dapat dibaca';

  @override
  String get cmpDamagedBody =>
      'File-nya dibiarkan apa adanya. Kampanye lain tidak terpengaruh.';

  @override
  String get cmpStatusInterrupted =>
      'Pembuatan berhenti saat aplikasi ditutup. Lanjutkan saat siap.';

  @override
  String get cmpStatusPaused => 'Dijeda';

  @override
  String cmpStatusFailed(int count) {
    return '$count desain gagal';
  }

  @override
  String cmpLibraryCounts(int products, int designs) {
    return '$products produk, $designs desain';
  }

  @override
  String cmpUpdated(String date) {
    return 'Diperbarui $date';
  }

  @override
  String cmpExportsCount(int count) {
    return 'Diekspor $count kali';
  }

  @override
  String get cmpMoreActions => 'Tindakan lain';

  @override
  String get cmpCancelAction => 'Batal';

  @override
  String get cmpSetupTab => 'Pengaturan';

  @override
  String cmpResultsTab(int count) {
    return 'Hasil ($count)';
  }

  @override
  String get cmpBriefStep => 'Brief kampanye';

  @override
  String get cmpBriefEmpty => 'Nama usaha, ajakan bertindak, dan tanggal';

  @override
  String get cmpProductsStep => 'Produk';

  @override
  String get cmpProductsEmpty => 'Tambahkan produk manual atau dari CSV';

  @override
  String cmpProductsSummary(int count, int photos) {
    return '$count produk, $photos dengan foto';
  }

  @override
  String get cmpBrandStep => 'Brand';

  @override
  String get cmpBrandNone => 'Warna pack, tanpa brand';

  @override
  String get cmpPacksStep => 'Paket tata letak';

  @override
  String get cmpPacksEmpty => 'Pilih satu atau lebih';

  @override
  String get cmpFormatsStep => 'Ukuran';

  @override
  String get cmpFormatsEmpty => 'Persegi, story, banner, dan lainnya';

  @override
  String cmpInterruptedNotice(int done, int total) {
    return 'Pembuatan berhenti dengan $done dari $total desain selesai. Desain yang selesai tetap disimpan; lanjutkan dari Hasil.';
  }

  @override
  String get cmpSetupIntro =>
      'Ikuti langkah secara berurutan. Anda dapat kembali dan mengubah apa pun sebelum membuat desain.';

  @override
  String get cmpReviewAction => 'Tinjau desain';

  @override
  String get cmpNotReady =>
      'Tambahkan produk berfoto, paket tata letak, dan ukuran terlebih dahulu.';

  @override
  String get cmpObjectiveLaunch => 'Peluncuran produk';

  @override
  String get cmpObjectiveFlashSale => 'Flash sale';

  @override
  String get cmpObjectiveSeasonal => 'Promosi musiman';

  @override
  String get cmpObjectiveNewArrival => 'Produk baru';

  @override
  String get cmpObjectiveAwareness => 'Kenalkan brand';

  @override
  String get cmpObjectiveCatalog => 'Katalog produk';

  @override
  String get cmpObjectiveService => 'Promosi layanan';

  @override
  String get cmpObjectiveEvent => 'Promosi acara';

  @override
  String get cmpNameRequired => 'Masukkan nama.';

  @override
  String get cmpDatesInvalid => 'Tanggal selesai sebelum tanggal mulai.';

  @override
  String get cmpTextTooLong =>
      'Ada isian yang melebihi batas. Persingkat lalu simpan lagi.';

  @override
  String get cmpObjectiveLabel => 'Tujuan';

  @override
  String get cmpBusinessLabel => 'Nama usaha';

  @override
  String get cmpCtaLabel => 'Ajakan bertindak';

  @override
  String get cmpCtaHelp => 'Tampil di tombol, misalnya “Pesan via WhatsApp”';

  @override
  String get cmpContactLabel => 'Kontak';

  @override
  String get cmpPromoLabel => 'Teks promosi';

  @override
  String get cmpPromoHelp =>
      'Tampil apa adanya di lencana, menggantikan diskon yang dihitung dari harga';

  @override
  String get cmpDescriptionLabel => 'Deskripsi';

  @override
  String get cmpCurrencyLabel => 'Mata uang';

  @override
  String get cmpCurrencyLocked =>
      'Produk sudah memiliki harga dalam mata uang ini. Hapus harganya untuk mengganti.';

  @override
  String get cmpPeriodLabel => 'Tanggal kampanye';

  @override
  String get cmpStartDate => 'Tanggal mulai';

  @override
  String get cmpEndDate => 'Tanggal selesai';

  @override
  String get cmpClearDates => 'Hapus tanggal';

  @override
  String get cmpTermsLabel => 'Syarat dan ketentuan';

  @override
  String cmpUsePacks(int count) {
    return 'Gunakan $count paket';
  }

  @override
  String get cmpPacksIntro =>
      'Setiap paket punya tata letak sendiri untuk tiap ukuran. Pratinjau memakai produk pertama Anda; area abu-abu adalah tempat fotonya.';

  @override
  String get cmpSuggested => 'Sesuai tujuan Anda';

  @override
  String get cmpNeedsSalePrice => 'Perlu harga promo atau teks promosi';

  @override
  String get cmpCustomTitle => 'Ukuran khusus';

  @override
  String get cmpWidthLabel => 'Lebar (px)';

  @override
  String get cmpHeightLabel => 'Tinggi (px)';

  @override
  String cmpCustomInvalid(int min, int max) {
    return 'Gunakan piksel bulat dari $min sampai $max per sisi, maksimal 12 megapiksel.';
  }

  @override
  String get cmpAddAction => 'Tambah';

  @override
  String cmpUseFormats(int count) {
    return 'Gunakan $count ukuran';
  }

  @override
  String get cmpFormatsIntro =>
      'Pilih di mana desain akan dipakai. Setiap ukuran mendapat tata letak sendiri, bukan salinan yang ditarik.';

  @override
  String get cmpCustomLabel => 'Ukuran khusus';

  @override
  String get cmpFormatsNote =>
      'Ukuran ini titik awal yang umum, bukan ketentuan platform mana pun.';

  @override
  String get cmpBrandPick => 'Pilih Brand Kit';

  @override
  String get cmpBrandPickNote => 'Warna dan logo disalin ke kampanye ini';

  @override
  String get cmpBrandNoneNote => 'Setiap paket memakai warnanya sendiri';

  @override
  String cmpDeleteProductsTitle(int count) {
    return 'Hapus $count produk?';
  }

  @override
  String get cmpDeleteProductsBody => 'Fotonya dihapus dari kampanye ini.';

  @override
  String get cmpDeleteProductsUsed =>
      'Fotonya dihapus dari kampanye ini dan desainnya dihapus dari Hasil. Desain yang sudah Anda edit tetap ada di Proyek.';

  @override
  String cmpImported(int count) {
    return '$count produk ditambahkan';
  }

  @override
  String cmpSelected(int count) {
    return '$count dipilih';
  }

  @override
  String get cmpImportCsv => 'Impor CSV';

  @override
  String get cmpAddProduct => 'Tambah produk';

  @override
  String get cmpCatalogEmptyTitle => 'Belum ada produk';

  @override
  String get cmpCatalogEmptyBody =>
      'Tambahkan produk dengan foto dan harganya, atau tempel CSV dari spreadsheet.';

  @override
  String get cmpSearchProducts => 'Cari nama atau SKU';

  @override
  String get cmpSortAdded => 'Ditambahkan';

  @override
  String get cmpSortPrice => 'Harga';

  @override
  String get cmpAllCategories => 'Semua kategori';

  @override
  String cmpCatalogFull(int max) {
    return 'Satu kampanye memuat maksimal $max produk.';
  }

  @override
  String get cmpNoPhoto => 'Belum ada foto';

  @override
  String get cmpPriceInvalid =>
      'Masukkan angka saja, misalnya 25000 atau 25.000.';

  @override
  String get cmpSaleAbovePrice => 'Harga promo lebih tinggi dari harga normal.';

  @override
  String get cmpAddProductTitle => 'Tambah produk';

  @override
  String get cmpEditProduct => 'Edit produk';

  @override
  String get cmpProductPhoto => 'Foto produk';

  @override
  String get cmpPhotoNote =>
      'File asli disimpan dengan kualitas penuh. Potongan PNG transparan dari Product Studio paling cocok.';

  @override
  String get cmpChoosePhoto => 'Pilih foto';

  @override
  String get cmpReplacePhoto => 'Ganti foto';

  @override
  String get cmpProductNameLabel => 'Nama produk';

  @override
  String get cmpSkuLabel => 'SKU';

  @override
  String get cmpCategoryLabel => 'Kategori';

  @override
  String cmpPriceLabel(String currency) {
    return 'Harga normal ($currency)';
  }

  @override
  String cmpSalePriceLabel(String currency) {
    return 'Harga promo ($currency)';
  }

  @override
  String get cmpDiscountNone => 'Kosongkan jika tidak ada promo';

  @override
  String cmpDiscountDerived(int percent) {
    return 'Tampil sebagai hemat $percent%, dihitung dari kedua harga';
  }

  @override
  String get cmpProductCtaHelp =>
      'Opsional; menggantikan ajakan bertindak kampanye untuk produk ini';

  @override
  String get cmpAvailabilityLabel => 'Ketersediaan';

  @override
  String get cmpCsvMissingName => 'nama kosong';

  @override
  String get cmpCsvPrice => 'harga bukan angka';

  @override
  String get cmpCsvSalePrice => 'sale_price bukan angka';

  @override
  String cmpCsvCurrency(String code) {
    return 'mata uang bukan $code';
  }

  @override
  String get cmpCsvDuplicate => 'SKU sudah muncul sebelumnya di file';

  @override
  String get cmpCsvTooLarge =>
      'Teks ini lebih dari 512 KB. Bagi menjadi file yang lebih kecil.';

  @override
  String cmpCsvTooManyRows(int max) {
    return 'Impor maksimal $max baris sekaligus.';
  }

  @override
  String cmpCsvQuote(int line) {
    return 'Ada nilai berkutip yang tidak ditutup di sekitar baris $line.';
  }

  @override
  String get cmpCsvNoName => 'Baris pertama perlu kolom name.';

  @override
  String get cmpCsvColumns =>
      'Ada nama kolom yang muncul dua kali di baris pertama.';

  @override
  String get cmpCsvEmpty => 'Tidak ada baris untuk diimpor.';

  @override
  String cmpCsvIntro(String columns) {
    return 'Tempel teks CSV dari spreadsheet. Baris pertama berisi nama kolom: $columns. Hanya name yang wajib.';
  }

  @override
  String get cmpPasteCsv => 'Tempel dari papan klip';

  @override
  String get cmpCopyExample => 'Salin contoh CSV';

  @override
  String get cmpExampleCopied =>
      'Contoh disalin. Tempel ke spreadsheet untuk mulai.';

  @override
  String get cmpCsvTextLabel => 'Teks CSV';

  @override
  String get cmpCsvSafety =>
      'Nilai dibaca sebagai teks biasa. Rumus tidak dihitung dan tautan tidak dibuka.';

  @override
  String cmpCsvSummary(int valid, int invalid) {
    return '$valid siap, $invalid bermasalah';
  }

  @override
  String cmpCsvIgnored(String columns) {
    return 'Kolom diabaikan: $columns';
  }

  @override
  String cmpCsvUpdateExisting(int count) {
    return 'Perbarui $count produk dengan SKU yang sama';
  }

  @override
  String get cmpCsvUpdateNote =>
      'Mati: baris dengan SKU yang sudah ada di katalog dilewati. Foto tetap disimpan.';

  @override
  String cmpCsvRow(int line) {
    return 'Baris $line';
  }

  @override
  String cmpCsvExisting(int line) {
    return 'Baris $line, SKU sudah ada di katalog';
  }

  @override
  String cmpCsvAdd(int count) {
    return 'Tambahkan $count produk';
  }

  @override
  String get cmpCsvPhotosLater =>
      'Tambahkan foto setelahnya dari tiap produk. Tautan gambar di file tidak pernah diunduh.';

  @override
  String get cmpMissingPhoto => 'foto';

  @override
  String get cmpMissingPrice => 'harga';

  @override
  String get cmpMissingDiscount => 'harga promo atau teks promosi';

  @override
  String get cmpPlanTitle => 'Tinjau sebelum membuat';

  @override
  String cmpPlanCounts(int products, int packs, int sizes) {
    return '$products produk berfoto, $packs paket, $sizes ukuran';
  }

  @override
  String cmpPlanNew(int count) {
    return '$count desain akan dibuat';
  }

  @override
  String cmpPlanExisting(int count) {
    return '$count desain sudah ada dan tetap disimpan';
  }

  @override
  String cmpPlanStorage(String size) {
    return 'Sekitar $size ruang penyimpanan';
  }

  @override
  String cmpPlanFree(String size) {
    return '$size tersedia di perangkat ini';
  }

  @override
  String get cmpPlanOneAtATime =>
      'Desain dibuat satu per satu selama layar ini terbuka. Jika aplikasi tertutup, desain yang selesai tetap disimpan dan Anda dapat melanjutkan.';

  @override
  String cmpPlanLarge(int count) {
    return 'Ini lebih dari $count desain, jadi Anda akan diminta konfirmasi.';
  }

  @override
  String cmpPlanOverLimit(int max) {
    return 'Satu kampanye memuat maksimal $max desain. Kurangi produk, paket, atau ukuran.';
  }

  @override
  String get cmpPlanNoSpace =>
      'Ruang penyimpanan tidak cukup. Kosongkan ruang, lalu tinjau lagi.';

  @override
  String cmpPlanBlocked(int count) {
    return '$count kombinasi dilewati';
  }

  @override
  String cmpPlanNeeds(String fields) {
    return 'Perlu $fields';
  }

  @override
  String cmpGenerateAction(int count) {
    return 'Buat $count desain';
  }

  @override
  String cmpLargeTitle(int count) {
    return 'Buat $count desain?';
  }

  @override
  String get cmpLargeBody =>
      'Ini dapat memakan beberapa menit dan memakai ruang untuk tiap desain. Biarkan layar terbuka; Anda dapat menjeda di antara desain.';

  @override
  String get cmpProgressTitle => 'Membuat desain';

  @override
  String cmpProgressCount(int done, int total) {
    return '$done dari $total';
  }

  @override
  String cmpProgressNow(String product, String format, String pack) {
    return 'Sekarang: $product, $format, $pack';
  }

  @override
  String cmpProgressFailed(int count) {
    return '$count desain gagal';
  }

  @override
  String get cmpProgressStayNote =>
      'Biarkan layar ini terbuka. Menjeda atau keluar akan berhenti setelah desain saat ini.';

  @override
  String get cmpProgressPaused => 'Dijeda. Desain yang selesai sudah disimpan.';

  @override
  String get cmpProgressCancelled =>
      'Dihentikan. Desain yang selesai tersimpan; sisanya masih dalam antrean.';

  @override
  String get cmpProgressStorage =>
      'Berhenti karena kampanye tidak dapat disimpan. Kosongkan ruang, lalu lanjutkan.';

  @override
  String cmpProgressDone(int count) {
    return '$count desain siap ditinjau';
  }

  @override
  String get cmpPauseAction => 'Jeda';

  @override
  String get cmpCancelRunAction => 'Hentikan';

  @override
  String get cmpResumeAction => 'Lanjutkan';

  @override
  String cmpRetryFailedAction(int count) {
    return 'Coba lagi $count yang gagal';
  }

  @override
  String get cmpSkipFailedAction => 'Lewati yang gagal';

  @override
  String get cmpSeeResults => 'Lihat hasil';

  @override
  String get cmpStatusDraft => 'Dalam antrean';

  @override
  String get cmpStatusGenerated => 'Dibuat';

  @override
  String get cmpStatusEdited => 'Diedit';

  @override
  String get cmpStatusExported => 'Diekspor';

  @override
  String get cmpStatusFailedItem => 'Gagal';

  @override
  String cmpReplaceEditedTitle(int count) {
    return 'Ganti $count desain yang sudah diedit?';
  }

  @override
  String get cmpReplaceEditedBody =>
      'Perubahan Anda pada desain ini akan hilang. Untuk menyimpannya, buat salinan dulu dari pratinjau desain.';

  @override
  String get cmpReplaceAction => 'Ganti';

  @override
  String cmpRemoveTitle(int count) {
    return 'Hapus $count desain?';
  }

  @override
  String get cmpRemoveBody =>
      'Desain yang belum diedit akan dihapus. Desain yang sudah diedit tetap ada di Proyek.';

  @override
  String get cmpRemoveAction => 'Hapus';

  @override
  String cmpRemoveKept(int count) {
    return '$count desain yang diedit tetap ada di Proyek';
  }

  @override
  String get cmpResultsEmptyTitle => 'Belum ada desain';

  @override
  String get cmpResultsEmptyBody =>
      'Selesaikan langkah pengaturan, lalu tinjau dan buat desain.';

  @override
  String cmpQueuedNotice(int count) {
    return '$count desain menunggu dibuat';
  }

  @override
  String get cmpFilterStatus => 'Status';

  @override
  String get cmpFilterFormat => 'Ukuran';

  @override
  String get cmpFilterPack => 'Paket';

  @override
  String get cmpFilterProduct => 'Produk';

  @override
  String get cmpListView => 'Tampilkan sebagai daftar';

  @override
  String get cmpGridView => 'Tampilkan sebagai grid';

  @override
  String get cmpClearSelection => 'Batal pilih';

  @override
  String get cmpRegenerateAction => 'Buat ulang';

  @override
  String cmpExportSelected(int count) {
    return 'Ekspor $count desain';
  }

  @override
  String cmpExportAll(int count) {
    return 'Ekspor semua $count desain';
  }

  @override
  String get cmpTextFit => 'teks diperkecil';

  @override
  String get cmpTextFitNote =>
      'Ada teks yang panjang untuk ruangnya. Teks diperkecil dan mungkin perlu dicek di editor.';

  @override
  String cmpFailedCode(String code) {
    return 'Percobaan terakhir gagal ($code).';
  }

  @override
  String get cmpEditDesign => 'Edit di Social Studio';

  @override
  String get cmpMakeCopy => 'Buat salinan terpisah';

  @override
  String get cmpCopyMade => 'Salinan disimpan di Proyek';

  @override
  String get cmpEditNote =>
      'Perubahan disimpan ke desain ini. Membuat ulang akan bertanya dulu sebelum mengganti desain yang diedit.';

  @override
  String cmpExportTitle(int count) {
    return 'Ekspor $count desain';
  }

  @override
  String get cmpPngNote => 'PNG mempertahankan transparansi dan detail penuh.';

  @override
  String get cmpJpegNote =>
      'File JPEG lebih kecil. Area transparan diberi latar di bawah ini.';

  @override
  String get cmpJpegBackground => 'Latar untuk area transparan';

  @override
  String get cmpWhite => 'Putih';

  @override
  String get cmpBlack => 'Hitam';

  @override
  String get cmpBrandColor => 'Warna brand';

  @override
  String cmpQuality(int value) {
    return 'Kualitas $value';
  }

  @override
  String get cmpZipToggle => 'Buat ZIP juga';

  @override
  String get cmpZipNote =>
      'Satu file dengan folder per ukuran, untuk dibagikan';

  @override
  String get cmpExportSizeNote =>
      'Setiap desain diekspor pada ukurannya sendiri dari foto asli, satu per satu.';

  @override
  String cmpExportStart(int count) {
    return 'Ekspor $count desain';
  }

  @override
  String get cmpErrorMemory =>
      'Memori tidak cukup untuk desain pada ukuran ini';

  @override
  String get cmpErrorStorage => 'Ruang penyimpanan tidak cukup';

  @override
  String get cmpErrorUnsupported =>
      'Format ini tidak tersedia di perangkat ini';

  @override
  String get cmpErrorMissing => 'Desain atau fotonya tidak ada';

  @override
  String get cmpErrorExport => 'File tidak dapat ditulis';

  @override
  String get cmpShareUnavailable => 'Berbagi tidak tersedia di sini.';

  @override
  String get cmpExportingTitle => 'Mengekspor';

  @override
  String get cmpExportSummary => 'Ringkasan ekspor';

  @override
  String get cmpZipping => 'Membuat ZIP…';

  @override
  String cmpExportDone(int done, int total) {
    return '$done dari $total diekspor';
  }

  @override
  String cmpExportBytes(String size) {
    return 'Total $size';
  }

  @override
  String get cmpExportCancelled =>
      'Dihentikan. File yang selesai sebelumnya tetap disimpan.';

  @override
  String cmpExportFailures(int count) {
    return '$count desain tidak diekspor:';
  }

  @override
  String cmpZipReady(String size) {
    return 'ZIP siap, $size';
  }

  @override
  String get cmpZipFailed =>
      'ZIP tidak dapat dibuat. File terpisah sudah siap.';

  @override
  String cmpSaveGallery(int count) {
    return 'Simpan $count gambar ke galeri';
  }

  @override
  String cmpGallerySaved(int count) {
    return '$count gambar disimpan ke Pictures/Lumora';
  }

  @override
  String cmpGalleryPartial(int saved, int failed) {
    return '$saved tersimpan; $failed gagal disimpan. Coba lagi untuk sisanya.';
  }

  @override
  String get cmpShareZip => 'Bagikan ZIP';

  @override
  String get cmpShareOne => 'Bagikan';

  @override
  String get cmpShareNote =>
      'Lumora membuka lembar berbagi; Lumora tidak memposting apa pun untuk Anda.';

  @override
  String get vidStartAction => 'Edit video';

  @override
  String get vidEarlyAccessBody =>
      'Impor video dari perangkat ini, potong dan susun klip, lalu ekspor MP4. Semuanya berjalan offline. Warna, musik, judul, dan kecepatan belum tersedia.';

  @override
  String get vidImportTitle => 'Pilih video';

  @override
  String vidImportIntro(String size, int minutes) {
    return 'Maksimal $size dan $minutes menit. Lumora menyalin video ke penyimpanan privatnya, jadi berkas asli tidak pernah diubah.';
  }

  @override
  String get vidImportGallery => 'Galeri video';

  @override
  String get vidImportGalleryBody =>
      'Pemilih Android hanya membagikan video yang Anda pilih.';

  @override
  String get vidImportPrivacyBody =>
      'Tidak perlu izin penyimpanan dan tidak ada yang diunggah. Menghapus proyek ikut menghapus salinannya; galeri Anda tetap utuh.';

  @override
  String get vidCopying => 'Menyalin video…';

  @override
  String vidCopyingOf(String copied, String total) {
    return '$copied dari $total tersalin';
  }

  @override
  String vidCopied(String copied) {
    return '$copied tersalin';
  }

  @override
  String get vidInspecting => 'Membaca video…';

  @override
  String get vidChooseAnother => 'Pilih video lain';

  @override
  String get vidReviewTitle => 'Periksa video';

  @override
  String get vidCreateProject => 'Mulai mengedit';

  @override
  String get vidAddThisClip => 'Tambahkan ke timeline';

  @override
  String vidFrameLabel(String name) {
    return 'Cuplikan dari $name';
  }

  @override
  String get vidInfoDuration => 'Durasi';

  @override
  String get vidInfoSize => 'Ukuran gambar';

  @override
  String get vidInfoFps => 'Frame rate';

  @override
  String vidInfoFpsValue(String fps) {
    return '$fps fps';
  }

  @override
  String get vidInfoVideo => 'Format video';

  @override
  String get vidInfoAudio => 'Suara';

  @override
  String vidInfoAudioValue(String codec, String channels, String rate) {
    return '$codec, $channels kanal, $rate kHz';
  }

  @override
  String get vidInfoNoAudio => 'Tanpa suara';

  @override
  String vidInfoAudioUnsupported(String codec) {
    return 'Perangkat ini tidak bisa membaca suaranya ($codec). Klip akan tanpa suara.';
  }

  @override
  String get vidInfoColor => 'Rentang warna';

  @override
  String get vidInfoHdr => 'HDR. Hasil ekspor diubah ke rentang standar.';

  @override
  String get vidInfoSdr => 'Standar';

  @override
  String get vidInfoFileSize => 'Ukuran berkas';

  @override
  String get vidUnknown => 'Tidak diketahui';

  @override
  String get vidErrorUnreadableTitle => 'Berkas ini tidak bisa dibaca';

  @override
  String get vidErrorUnreadableBody =>
      'Berkas mungkin rusak atau tidak lengkap. Coba putar dulu di galeri Anda.';

  @override
  String get vidErrorNoVideoTitle => 'Tidak ada video di berkas ini';

  @override
  String get vidErrorNoVideoBody =>
      'Pilih berkas yang memiliki gambar bergerak.';

  @override
  String get vidErrorProtectedTitle => 'Video ini dilindungi hak salin';

  @override
  String get vidErrorProtectedBody =>
      'Video yang dilindungi tidak bisa diedit.';

  @override
  String get vidErrorCodecTitle => 'Perangkat ini tidak bisa memutar video ini';

  @override
  String get vidErrorCodecBody =>
      'Tidak ada dekoder untuk format atau ukuran ini. MP4 dengan H.264 berjalan di sebagian besar perangkat.';

  @override
  String get vidErrorHdrTitle => 'HDR memerlukan Android 10';

  @override
  String get vidErrorHdrBody =>
      'Versi Android ini tidak bisa mengubah HDR untuk ekspor. Rekam atau simpan video dalam rentang standar.';

  @override
  String get vidErrorShortTitle => 'Video ini terlalu pendek';

  @override
  String get vidErrorShortBody => 'Klip minimal 0,1 detik.';

  @override
  String get vidErrorLongTitle => 'Video ini terlalu panjang';

  @override
  String vidErrorLongBody(int minutes) {
    return 'Batasnya $minutes menit. Potong dulu di aplikasi lain.';
  }

  @override
  String get vidErrorFrameTitle => 'Ukuran gambar video terlalu besar';

  @override
  String get vidErrorFrameBody => 'Video hingga 4K didukung.';

  @override
  String get vidErrorFileTitle => 'Berkas ini terlalu besar';

  @override
  String vidErrorFileBody(String size) {
    return 'Batasnya $size.';
  }

  @override
  String get vidErrorPermissionTitle => 'Android memblokir akses';

  @override
  String get vidErrorPermissionBody =>
      'Pilih lagi videonya agar Lumora mendapat akses.';

  @override
  String get vidErrorInaccessibleTitle => 'Video tidak tersedia';

  @override
  String get vidErrorInaccessibleBody =>
      'Video mungkin dipindahkan, dihapus, atau hanya ada di cloud.';

  @override
  String get vidErrorStorageTitle => 'Ruang kosong tidak cukup';

  @override
  String get vidErrorStorageBody =>
      'Lumora perlu ruang untuk salinan dan menyisakan 256 MB. Kosongkan ruang, lalu coba lagi.';

  @override
  String get vidErrorInterruptedTitle => 'Penyalinan terputus';

  @override
  String get vidErrorInterruptedBody => 'Tidak ada yang tersimpan. Coba lagi.';

  @override
  String get vidErrorPickerTitle => 'Pemilih tidak terbuka';

  @override
  String get vidErrorPickerBody => 'Coba sumber lainnya.';

  @override
  String get vidErrorFailedTitle => 'Video tidak bisa dibuka';

  @override
  String get vidErrorFailedBody => 'Berkas asli tidak berubah. Coba lagi.';

  @override
  String get vidPlay => 'Putar';

  @override
  String get vidPause => 'Jeda';

  @override
  String vidTimeOf(String time, String total) {
    return '$time dari $total';
  }

  @override
  String get vidPlayhead => 'Posisi putar';

  @override
  String get vidZoomIn => 'Perbesar timeline';

  @override
  String get vidZoomOut => 'Perkecil timeline';

  @override
  String vidClipLabel(int number, int count, String name, String length) {
    return 'Klip $number dari $count, $name, $length';
  }

  @override
  String get vidMutedLabel => 'dibisukan';

  @override
  String get vidStartHandle => 'Awal klip';

  @override
  String get vidEndHandle => 'Akhir klip';

  @override
  String get vidToolAdd => 'Tambah klip';

  @override
  String get vidToolSplit => 'Belah';

  @override
  String get vidToolTrim => 'Potong';

  @override
  String get vidToolFrame => 'Krop';

  @override
  String get vidToolVolume => 'Volume';

  @override
  String get vidToolCanvas => 'Format';

  @override
  String get vidToolDuplicate => 'Duplikat';

  @override
  String get vidToolEarlier => 'Majukan';

  @override
  String get vidToolLater => 'Mundurkan';

  @override
  String get vidToolDelete => 'Hapus';

  @override
  String get vidSelectClip => 'Pilih klip di timeline untuk memakai alat ini.';

  @override
  String get vidTrimStart => 'Awal di video asli';

  @override
  String get vidTrimEnd => 'Akhir di video asli';

  @override
  String vidTrimLength(String length) {
    return 'Panjang klip $length';
  }

  @override
  String get vidTrimNote =>
      'Bagian yang dipotong tetap ada di proyek agar bisa dikembalikan. Bagian itu tidak ikut diekspor.';

  @override
  String vidEarlierStep(String label) {
    return '$label: mundur 0,1 detik';
  }

  @override
  String vidLaterStep(String label) {
    return '$label: maju 0,1 detik';
  }

  @override
  String get vidStartHere => 'Mulai di posisi putar';

  @override
  String get vidEndHere => 'Akhiri di posisi putar';

  @override
  String get vidCropShape => 'Bentuk krop';

  @override
  String get vidCropWhole => 'Seluruh gambar';

  @override
  String get vidCropHint => 'Geser sudut pada pratinjau, atau pakai penggeser.';

  @override
  String get vidCropLeft => 'Tepi kiri';

  @override
  String get vidCropTop => 'Tepi atas';

  @override
  String get vidCropRight => 'Tepi kanan';

  @override
  String get vidCropBottom => 'Tepi bawah';

  @override
  String get vidRotate => 'Putar 90°';

  @override
  String get vidReset => 'Atur ulang';

  @override
  String get vidVolumeLabel => 'Volume klip';

  @override
  String get vidMute => 'Bisukan klip';

  @override
  String get vidNoAudioNote => 'Klip ini tidak memiliki suara.';

  @override
  String get vidVolumeNote =>
      '100% adalah level rekaman. Lumora tidak menaikkannya lebih tinggi.';

  @override
  String get vidAspect => 'Bentuk video';

  @override
  String get vidAspectOriginal => 'Asli';

  @override
  String get vidFit => 'Pas';

  @override
  String get vidFill => 'Penuh';

  @override
  String get vidFitNote => 'Pas menampilkan seluruh klip di atas latar hitam.';

  @override
  String get vidFillNote => 'Penuh menutupi bingkai dan memotong bagian tepi.';

  @override
  String get vidPreviewNote =>
      'Pratinjau memutar klip satu per satu, jadi bisa ada jeda singkat di antaranya. Hasil ekspor menyambungnya tanpa jeda.';

  @override
  String get vidPlayerMissing =>
      'Ada berkas video yang hilang dari proyek ini.';

  @override
  String get vidPlayerDecode =>
      'Perangkat ini gagal memutar klip. Tutup aplikasi video lain lalu coba lagi.';

  @override
  String get vidPlayerFailed => 'Pratinjau berhenti. Hasil edit Anda aman.';

  @override
  String get vidPreviewLabel => 'Pratinjau video';

  @override
  String vidLimitClips(int count, int minutes) {
    return 'Timeline memuat maksimal $count klip dan $minutes menit.';
  }

  @override
  String vidLimitProject(int count, String size) {
    return 'Satu proyek menampung maksimal $count berkas dan $size video. Klip yang dihapus tetap dihitung sampai proyek ditutup.';
  }

  @override
  String get vidDuplicating => 'Menyalin proyek…';

  @override
  String vidDuplicateNoSpace(String size) {
    return 'Salinan butuh $size, ditambah 256 MB ruang kosong. Kosongkan ruang, lalu coba lagi.';
  }

  @override
  String get vidDuplicateCancelled =>
      'Penyalinan dihentikan. Proyek asli tidak berubah.';

  @override
  String get vidAddFailed =>
      'Klip gagal ditambahkan. Proyek Anda tidak berubah.';

  @override
  String get vidCreateFailed =>
      'Proyek gagal dibuat. Periksa ruang kosong lalu coba lagi.';

  @override
  String vidClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klip',
    );
    return '$_temp0';
  }

  @override
  String get vidProjectNote =>
      'Lumora menyimpan salinan privat video di dalam aplikasi. Galeri Anda tidak pernah diubah.';

  @override
  String get vidExportTitle => 'Ekspor video';

  @override
  String get vidExportName => 'Nama berkas';

  @override
  String get vidExportUntitled => 'Video Lumora';

  @override
  String get vidExportSize => 'Resolusi';

  @override
  String vidExportSizeValue(int edge, int width, int height) {
    return '${edge}p · $width × $height';
  }

  @override
  String get vidExportEnlarges =>
      'Pada ukuran ini, sebagian klip ditampilkan lebih besar dari rekamannya dan terlihat lebih lembut.';

  @override
  String get vidExportFps => 'Frame rate';

  @override
  String get vidExportFpsNote =>
      'Frame rate di atas rekaman tidak ditawarkan. Klip yang lebih lambat tetap memakai frame rate-nya.';

  @override
  String get vidExportQuality => 'Kualitas';

  @override
  String get vidQualitySmall => 'Berkas kecil';

  @override
  String get vidQualityStandard => 'Standar';

  @override
  String get vidQualityHigh => 'Tinggi';

  @override
  String get vidExportAudio => 'Sertakan suara';

  @override
  String get vidExportNoAudio => 'Tidak ada klip dengan suara untuk diekspor.';

  @override
  String vidExportEstimate(String size, String duration) {
    return 'Sekitar $size · $duration · MP4 (H.264, AAC)';
  }

  @override
  String vidExportEstimateSilent(String size, String duration) {
    return 'Sekitar $size · $duration · MP4 (H.264, tanpa suara)';
  }

  @override
  String get vidExportUnsupported =>
      'Perangkat ini tidak bisa mengodekan pengaturan ini. Pilih resolusi lebih kecil atau frame rate lebih rendah.';

  @override
  String get vidExportStart => 'Ekspor video';

  @override
  String get vidExporting => 'Mengekspor…';

  @override
  String get vidExportStarting => 'Menyiapkan…';

  @override
  String get vidExportChecking => 'Memeriksa berkas jadi…';

  @override
  String get vidExportCancelling => 'Menghentikan…';

  @override
  String get vidExportKeepOpen =>
      'Biarkan Lumora tetap terbuka. Jika Android menutup aplikasi, ekspor berhenti dan harus diulang.';

  @override
  String get vidExportCancelled =>
      'Ekspor dibatalkan. Tidak ada yang disimpan.';

  @override
  String get vidExportFailedTitle => 'Ekspor tidak selesai';

  @override
  String get vidExportFailMissing =>
      'Ada berkas video yang hilang dari proyek ini.';

  @override
  String get vidExportFailStorage =>
      'Ruang kosong tidak cukup. Kosongkan ruang atau pilih ukuran lebih kecil.';

  @override
  String get vidExportFailDecode =>
      'Perangkat ini gagal membaca salah satu klip. Tutup aplikasi video lain lalu coba lagi.';

  @override
  String get vidExportFailEncode =>
      'Pengode video perangkat berhenti. Coba 720p atau frame rate lebih rendah.';

  @override
  String get vidExportFailAudio =>
      'Suara gagal diproses. Coba ekspor tanpa suara.';

  @override
  String get vidExportFailOutput =>
      'Berkas jadi tidak sesuai pengaturan Anda, jadi Lumora menghapusnya. Coba resolusi lain.';

  @override
  String get vidExportFailHidden =>
      'Berkas jadi masih memuat bagian yang sudah dipotong, jadi Lumora menghapusnya. Mohon laporkan hal ini.';

  @override
  String get vidExportFailOther => 'Proyek Anda tidak berubah. Coba lagi.';

  @override
  String get vidExportDoneTitle => 'Video Anda siap';

  @override
  String vidExportDoneBody(String seconds) {
    return 'Diekspor dalam $seconds dtk. Bagian yang dipotong dan lokasi tidak ada di berkas ini.';
  }

  @override
  String get vidGallerySaved => 'Tersimpan di Movies/Lumora di galeri Anda';

  @override
  String get vidShareNote =>
      'Lumora membuka lembar bagikan; tidak ada yang diposting otomatis.';

  @override
  String get vidShareFailed => 'Lembar bagikan tidak terbuka. Coba lagi.';

  @override
  String get vidShareUnavailable => 'Berbagi tidak tersedia di perangkat ini.';
}
