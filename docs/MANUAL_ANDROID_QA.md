# Lumora Studio · Panduan uji manual Android Phase 05–10B

**PENDING_MANUAL_QA** · Penguji mengoperasikan HP sendiri. Semua kotak awalnya belum diuji. Centang hanya jika hasil sesuai. Catat GAGAL, TERBLOKIR atau BELUM DIUJI beserta nomor kasus lain yang terdampak.

## Persiapan

1. Catat model HP, versi Android, RAM, ruang kosong, bahasa, tema dan tanggal. Gunakan [APK ARM64](../build/manual-07Q/Lumora-07Q-arm64.apk) untuk perangkat ARM64. Paket `com.example.lumora` ini memakai mode release dan tanda tangan debug. Jangan distribusikan.
2. Jika Android menolak pembaruan atau meminta menghapus versi lama, berhenti dan laporkan pesan. Jangan hapus aplikasi atau data karena proyek lokal bisa hilang.
3. Ekstrak [empat gambar sintetis](../build/manual-07Q/fixtures.zip) ke album khusus Lumora QA. Simpan salinan asli untuk pembanding. Pilih hanya gambar uji. Jangan rekam galeri, kontak atau panel berbagi. Gunakan nama proyek berawalan QA.
4. Buka Lumora sebagai tamu. Bila aman dan sudah offline, ulangi impor lokal, pengeditan, penyimpanan dan ekspor. Jika kondisi offline tidak tersedia, tandai belum diuji. Jangan ubah pengaturan sistem untuk menjalankan checklist ini.

## Phase 05 · Photo Studio

- [ ] **05.1** Impor landscape.jpg melalui pemilih foto lalu orientation_6.jpg melalui File. Gambar pertama tampil mendatar, gambar kedua tegak sesuai orientasi EXIF. Membatalkan pemilih harus kembali ke aplikasi tanpa mengubah proyek.
- [ ] **05.2** Pangkas, putar, urungkan dan ulangi. Batas dan orientasi kembali ke langkah yang sesuai. Bandingkan dengan asli lalu kembali ke hasil edit.
- [ ] **05.3** Terapkan preset. Geser intensitas dari 0 ke tengah lalu penuh. Perubahan bertahap dan pratinjau akhir sesuai posisi terakhir.
- [ ] **05.4** Ubah eksposur, kontras, warna, kurva, HSL dan efek satu per satu. Coba Auto Enhance. Perubahan terlihat dan bisa diurungkan. Catat kontrol yang hilang.
- [ ] **05.5** Simpan preset QA, tutup dan buka kembali aplikasi lalu terapkan ke landscape.png. Preset tetap tersedia dan tidak membawa foto sumber.

## Phase 06 · Proyek dan ekspor

- [ ] **06.1** Edit foto, tunggu status tersimpan, kembali ke Proyek. Buka ulang. Thumbnail, orientasi dan pengaturan sesuai hasil terakhir.
- [ ] **06.2** Ganti nama, duplikasi, ubah salinan, hapus hanya salinan QA. Proyek awal, gambar asli dan ekspor publik tetap ada.
- [ ] **06.3** Setelah status tersimpan, tutup proses aplikasi uji secara manual bila aman, lalu buka ulang. Verifikasi pemulihan edit terakhir. Jika hanya berpindah aplikasi, catat sebagai uji latar belakang saja.
- [ ] **06.4** Ekspor PNG ukuran asli tanpa crop dan JPEG dari orientation_6.jpg. Buka hasil. Periksa resolusi terhadap sumber, orientasi, warna dan keterbacaan. Periksa detail lokasi jika tersedia. Pemeriksaan visual saja belum membuktikan ketiadaan metadata atau akurasi piksel.
- [ ] **06.5** Uji ukuran kustom dan Story 1080 × 1920, lalu periksa riwayat dan ukuran berkas. Uji isi dan beri ruang bila tersedia. Tidak ada potongan di luar pilihan.
- [ ] **06.6** Batalkan ekspor saat progres terlihat. Tidak ada hasil setengah jadi atau riwayat sukses palsu. Bila terlalu cepat, tandai belum diuji. Pembersihan direktori privat perlu verifikasi teknis terpisah.
- [ ] **06.7** Bila diinginkan, simpan satu gambar sintetis ke galeri pada Android 10+. Verifikasi Pictures/Lumora. Buka Bagikan lalu batalkan tanpa memilih penerima. Lembar berbagi yang terbuka hanya membuktikan panel tampil.

## Phase 07 · Product Studio

- [ ] **07.1** Buka landscape.jpg lalu product_alpha.png sebagai proyek terpisah. JPEG awal utuh. PNG memiliki pusat opak, cincin setengah transparan dan sudut transparan. Penghapusan otomatis tetap nonaktif.
- [ ] **07.2** Hapus garis melintasi pusat, ubah ukuran dan kelembutan, lalu pulihkan. Periksa jejak kuas, perbesar, geser, pas-kan, bandingkan, urungkan, ulangi dan reset. Pemulihan tidak membuat sudut transparan menjadi opak.
- [ ] **07.3** Coba latar polos, gradien dan landscape.png. Geser, putar dan ubah skala produk. Ubah Bayangan produk dan Area gelap. Pengaturan warna produk tidak mengubah latar.
- [ ] **07.4** Terapkan 12 templat satu per satu. Catat nama yang gagal. Kanvas dan posisi mengikuti pratinjau, mask tetap sama. Simpan lalu buka kembali.
- [ ] **07.5** Duplikasi proyek, hapus sebagian objek di salinan lalu buka proyek awal. Mask keduanya independen. Ulangi 06.3 untuk proyek produk.
- [ ] **07.6** Pilih latar transparan tanpa bayangan lalu ekspor PNG. Periksa hasil di atas latar berbeda. Ekspor JPEG dengan latar putih dan hitam. Sudut mengikuti latar, tepi tidak berhalo dan dimensi sesuai pilihan.
- [ ] **07.7** Bandingkan keempat sumber dengan salinan awal setelah pengeditan dan penghapusan proyek QA. Isi sumber tidak berubah. Catat jika hanya memeriksa secara visual.

## Lintas fase

- [ ] **QA.1** Coba tombol kembali, potret dan lanskap. Periksa tema terang/gelap dan bahasa Indonesia/Inggris. Bila tersedia, coba layar pendek, tablet, teks 200% dan TalkBack yang sudah aktif. Kontrol dapat dijangkau, label terbaca dan zoom tidak menutup objek.
- [ ] **QA.2** Catat waktu perkiraan dari buka aplikasi, impor hingga gambar siap, ganti preset, terapkan templat, buka kembali proyek dan ekspor. Catat resolusi gambar. Uji kuas setelah 1, 20, 100 dan 101 sapuan termasuk undo/redo. Pada konsolidasi, tunggu indikator selesai. Laporkan jika macet atau hasil lama muncul.
- [ ] **QA.3** Ulangi buka/tutup, ganti latar, templat, undo/redo, ekspor, pembatalan dan kembali dari latar belakang selama tiga putaran. Catat perlambatan, aplikasi dimuat ulang, panas atau crash. Hentikan jika HP terlalu panas. Bila RAM dan waktu frame tidak terukur, tulis tidak diukur.
- [ ] **QA.4** Jika tersedia, pastikan alur offline dari persiapan berhasil tanpa akun atau jaringan.

## Kirim laporan di chat

Salin satu blok per masalah. Sertakan hanya tangkapan layar Lumora dengan gambar sintetis. Samarkan data pribadi. Jika terjadi kehilangan data, hentikan pengujian dan pertahankan berkas yang tersisa.

```text
ID kasus dan status:
Model HP / Android / RAM:
APK / bahasa / tema / orientasi:
Gambar dan dimensi / jumlah sapuan:
Langkah reproduksi:
Hasil yang diharapkan:
Hasil aktual dan pesan galat:
Frekuensi (mis. 2 dari 3) / durasi:
Lampiran aman (opsional):
```

Prioritas P0 untuk kehilangan data atau keamanan kritis, P1 untuk alur utama yang gagal, P2 untuk performa atau kesulitan penggunaan dan P3 untuk masalah kecil. Laporkan juga kasus lulus dan belum diuji. Status Android tetap tertunda sampai bukti ditinjau.

## Tambahan Phase 08 · Social Media Studio

Gunakan [APK ARM64 Phase 08](../build/manual-08/Lumora-08-arm64.apk) untuk mencoba editor baru. Paket ini juga memuat Photo dan Product Studio. Kedua APK memakai ID aplikasi yang sama. Bila ingin membandingkan, uji 07Q terlebih dahulu. Jangan menurunkan versi setelah membuat desain sosial karena versi 07Q tidak mengenali proyek skema 3. Jangan hapus instalasi jika pembaruan ditolak.

1. **08.1** Pilih Sosial dari Beranda, impor landscape.jpg, lalu buka ruang kerja. Pilih ukuran Instagram Post dan tambahkan teks. Geser teks, perbesar dengan dua jari dan putar. Coba urungkan dan ulangi. Perubahan harus memengaruhi lapisan terpilih saja.
2. **08.2** Geser baris alat secara horizontal untuk melihat semua pilihan. Tambahkan bidang warna, atur urutan dan pilih lapisan dari daftar. Mode geser dan perbesar mengubah tampilan saja. Kembali ke mode pindah lapisan untuk mengedit.
3. **08.3** Buka Kit Merek. Buat dua profil. Gunakan product_alpha.png untuk logo dan landscape.png untuk aset. Pilih warna dan ketebalan huruf, terapkan gaya lalu sisipkan logo. Ganti nama, duplikasi dan hapus hanya profil QA. Desain tersimpan harus mempertahankan gaya dan logo.
4. **08.4** Tekan Simpan sebelum keluar. Buka ulang dari Proyek, duplikasi, lalu ekspor PNG. Ulangi untuk Story, Portrait dan Thumbnail. Periksa ukuran 1080 × 1080, 1080 × 1920, 1080 × 1350 dan 1280 × 720. Tidak ada garis seleksi atau zoom editor di hasil ekspor.
5. **08.5** Uji saat offline jika tersedia. Catat kasus dengan format laporan di atas. Pemeriksaan Android Phase 08 juga berstatus PENDING_MANUAL_QA.

## Tambahan Phase 08 lanjutan · 2026-12-19

Gunakan [APK ARM64 08b](../build/manual-08b/Lumora-08b-arm64.apk). Desain yang memakai fitur baru tidak bisa dibuka oleh APK 08 lama, jadi jangan turunkan versi. Semua kasus di bawah berstatus PENDING_MANUAL_QA.

| ID | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 08b.1 | Sosial → Mulai dari templat, cari "quote", tandai favorit, pakai | Templat terbuka sebagai lapisan yang bisa diedit; favorit dan "Terbaru" tersimpan |
| 08b.2 | Kanvas kosong → Elemen: tambah beberapa bentuk; geser ke tengah dan tepi | Garis pandu muncul, posisi menempel tanpa bergetar; "Matikan perata" menonaktifkannya |
| 08b.3 | Lapisan: kunci, sembunyikan, ganti nama; centang dua, kelompokkan, geser | Lapisan terkunci tidak berubah; grup bergerak bersama |
| 08b.4 | Teks panjang beberapa baris → Tipografi: ukuran, miring, rata, bayangan, garis tepi | Pratinjau dan hasil ekspor sama |
| 08b.5 | Tambah foto besar dari galeri, ganti gambar, pangkas, bentuk elips | Foto berhasil masuk; transparansi PNG terjaga |
| 08b.6 | Latar: gradasi, gambar, transparan; ekspor PNG lalu JPEG 720 px | PNG transparan; JPEG berlatar putih; dimensi sesuai |
| 08b.7 | Ekspor dari Foto dan dari Produk → "Pakai di desain Social" | Desain baru berisi salinan gambar; menghapus proyek asal tidak merusaknya |
| 08b.8 | Edit, tunggu 2 detik, tutup paksa aplikasi, buka lagi | Proyek tersedia untuk dipulihkan dengan perubahan terakhir |
| 08b.9 | Simpan ke galeri dan bagikan (manual) | Berkas tampil di galeri; lembar berbagi terbuka |
| 08b.10 | TalkBack pada toolbar, daftar lapisan, dan kolom posisi | Semua kontrol bernama dan bisa dipakai tanpa gestur |
| 08b.11 | Desain 30+ lapisan dan 6 foto; geser dan ekspor | Catat tersendat, panas, atau crash |
| 08b.12 | Tambah foto resolusi tinggi sebagai lapisan, lalu ekspor di ukuran besar | Muncul info ukuran gambar tersimpan; lembar ekspor memperingatkan jika gambar akan diperbesar |
| 08b.13 | Cubit untuk memperbesar lapisan, angkat satu jari, lalu geser | Lapisan tidak melompat |
| 08b.14 | Tekan Kembali dua kali cepat saat desain belum tersimpan | Hanya editor yang tertutup |
| 08b.15 | Buat 20+ desain berisi foto, tutup paksa, buka lagi | Catat lama buka daftar proyek dan crash bila ada |

### Phase 08C · Penyimpanan dan memori

Pakai APK 08C (`build/manual-08c/Lumora-08c-arm64.apk`). Untuk 08c.1, pasang 08C di atas APK 08b tanpa uninstall agar desain lama ikut. Semua kasus PENDING_MANUAL_QA.

| ID | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 08c.1 | Buka desain yang dibuat dengan APK 08b | Desain tampil sama; setelah ditutup dan dibuka lagi tetap sama; ukuran "Data editan" di Penyimpanan turun |
| 08c.2 | Tambah foto kamera resolusi penuh (mis. 12 MP) sebagai lapisan, ekspor 2048 px | Tidak ada pesan pengecilan; hasil ekspor tajam; lembar ekspor tidak memperingatkan pembesaran |
| 08c.3 | Tambah foto potret dari kamera (orientasi EXIF) | Foto tampil tegak di editor dan hasil ekspor |
| 08c.4 | Tambah PNG transparan, ekspor PNG | Transparansi terjaga |
| 08c.5 | Duplikat desain berfoto, hapus yang asli, buka duplikat | Duplikat utuh |
| 08c.6 | Ekspor dari Foto → "Pakai di desain Social", hapus proyek Foto | Desain Social tetap utuh |
| 08c.7 | Penyimpanan → "Hapus pratinjau", lalu buka desain | Pratinjau dibuat ulang; gambar desain tidak berkurang |
| 08c.8 | Isi penyimpanan HP hampir penuh, buka desain lama 08b | Muncul pesan bahwa desain dibuka seperti sebelumnya; desain tetap bisa diedit |
| 08c.9 | Buat 30+ desain berfoto, tutup paksa, buka aplikasi | Daftar proyek cepat terbuka; catat waktu, panas, dan crash |
| 08c.10 | Desain dengan 12 foto besar: geser, ekspor 2048 px lima kali | Catat tersendat, panas, crash, atau pesan memori |
| 08c.11 | Tutup paksa tepat setelah menambah foto, buka lagi | Proyek bisa dipulihkan atau foto tidak ada; tidak ada kotak abu-abu tanpa penjelasan |

### Phase 09 · Studio Kampanye

Pakai APK 09 r2 (`build/manual-09/Lumora-09-arm64-r2.apk`, SHA-256 `0bc3a08d472a5a2ced1b2ef7e8aa5f7c8bd4cb35ec2afe122e89a3087b6ab8d9`, sudah berisi perbaikan pemulihan, ditandatangani debug, hanya untuk uji). Pasang di atas APK 08C tanpa uninstall agar proyek lama ikut. Kasus 05–08C di atas tetap berlaku. Semua kasus PENDING_MANUAL_QA. Simpan ke galeri dan lembar berbagi diuji manual oleh pemilik, bukan otomatis.

| ID | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 09.1 | Studio → Studio Kampanye → Buka kampanye → Kampanye baru | Kampanye terbuka di tab Pengaturan; tombol Tinjau desain nonaktif dengan penjelasan |
| 09.2 | Isi brief (nama usaha, ajakan bertindak, tanggal), simpan, keluar dan masuk lagi | Isian tetap tersimpan |
| 09.3 | Tambah 3 produk dengan foto kamera resolusi penuh, harga dan harga promo | Daftar produk menampilkan foto dan harga utuh |
| 09.4 | Impor CSV: salin contoh, tempel, lalu tambahkan baris dengan `=1+1` dan harga salah | Baris bermasalah tampil dengan alasan; `=1+1` tersimpan sebagai teks |
| 09.5 | Pilih paket Peluncuran produk dan Flash sale, ukuran Post, Story, Banner | Pratinjau paket memakai produk pertama |
| 09.6 | Tinjau desain → Buat | Hitungan naik satu per satu; selesai dengan 18 desain; catat waktu total dan panas |
| 09.7 | Saat membuat, tekan Jeda, lalu Lanjutkan | Berhenti setelah desain yang sedang dibuat; lanjut tanpa duplikat |
| 09.8 | Saat membuat, tutup paksa aplikasi, buka lagi kampanye | Desain selesai tetap ada; muncul pemberitahuan terhenti; Lanjutkan menyelesaikan sisanya tanpa duplikat |
| 09.9 | Buka satu hasil → Edit di Social Studio, ubah teks, kembali | Status menjadi Diedit; Buat ulang meminta konfirmasi |
| 09.10 | Hapus kampanye, buka Proyek | Semua desain hasil kampanye tetap ada dan bisa dibuka |
| 09.11 | Ekspor semua sebagai PNG dengan ZIP | Ringkasan menunjukkan jumlah dan ukuran nyata; ZIP siap |
| 09.12 | Simpan ke galeri (manual) | Semua gambar ada di Pictures/Lumora dengan nama yang terbaca |
| 09.13 | Bagikan ZIP (manual, ke penerima uji, bukan akun pribadi) | Lembar berbagi terbuka dengan satu berkas ZIP; tidak ada yang terkirim otomatis |
| 09.14 | Ekspor JPEG dengan latar warna brand | Berkas JPEG dengan latar yang dipilih |
| 09.15 | Kampanye 20 produk × 3 ukuran dengan PNG transparan besar | Catat waktu, panas, pesan memori, atau crash |
| 09.16 | Penyimpanan hampir penuh, Tinjau desain | Rencana menyatakan ruang tidak cukup dan tombol Buat nonaktif |
| 09.17 | TalkBack pada langkah Pengaturan, kartu hasil, dan progres | Semua kontrol bernama; progres dibacakan |
| 09.18 | Teks 200% dan layar landscape | Tidak ada teks terpotong yang menyembunyikan arti; semua dapat digulir |

### Phase 10B · Studio Video

Pakai `build/manual-10b/Lumora-10b-arm64-r3.apk` (SHA-256 `8a0d9cd4aaf89cd7db9e0d39b06fe502f63492936dfdbcfe130f3405add19d3f`, ditandatangani debug, hanya untuk uji). Jangan pakai `Lumora-10b-arm64.apk` (belum memuat perbaikan audit) atau `-r2` (belum memuat Beranda baru). Semua kasus PENDING_MANUAL_QA dan dijalankan pemilik secara manual.

**Pemasangan yang aman**

1. Pasang **di atas** Lumora yang ada, lewat pengelola file di HP. Jangan uninstall dan jangan hapus data: proyek, kampanye, brand dan preset hanya tersimpan di dalam aplikasi dan ikut hilang.
2. Jika Android menolak pemasangan atau meminta menghapus versi lama, **berhenti** dan laporkan pesannya.
3. Setelah terpasang, buka dulu satu proyek Foto, Produk dan Social lama untuk memastikan semuanya masih ada.
4. Salin video uji dari `build/manual-10b/fixtures` ke HP: `trim_colors.mp4` (merah, hijau, biru, masing-masing 2 detik dengan nada berbeda) dan `portrait_silent.mp4` (potret tanpa suara). Pakai video uji, bukan video pribadi.

Urutan yang disarankan: 10.1 sampai 10.9 dulu. Jika 10.6 atau 10.7 gagal, hentikan dan laporkan.

| ID | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 10.1 | Studio → Video → Edit video → Galeri video, pilih `trim_colors.mp4` | Pemilih hanya menampilkan video; tampil durasi 0:06, 640 × 360, 30 fps, H.264, AAC; file asli tidak berubah |
| 10.2 | Impor `portrait_silent.mp4` lewat File | Ukuran 360 × 640, gambar tegak (sudut hitam di kanan atas), tanpa suara |
| 10.3 | Putar, jeda, geser linimasa pelan lalu cepat | Gambar dan suara mengikuti; garis putih bergerak; tidak macet |
| 10.4 | Pindah aplikasi saat memutar, lalu kembali; ulangi dengan mengunci layar | Berhenti, lalu tampil lagi di posisi yang sama; tidak layar hitam |
| 10.5 | Pilih klip, seret kedua pegangan, lalu pakai tombol 0,1 detik | Batas berubah sesuai; satu seretan = satu Urungkan |
| 10.6 | Potong `trim_colors` menjadi 2,0–4,0 detik (hijau), ekspor | Hasil 2 detik, hanya hijau dan nada tengah; tidak ada merah atau biru, juga di bingkai pertama dan terakhir |
| 10.7 | Salin hasil 10.6 ke komputer, jalankan `dart run tool/check_video_export.dart <file>` | "hidden footage", "location" dan "other data" semuanya no |
| 10.8 | Keluar, tutup paksa, buka lagi dari Proyek | Proyek ada dengan gambar kecil dan durasi; potongan tetap sama |
| 10.9 | Simpan ke galeri, lalu Bagikan (ke penerima uji) | Ada di Movies/Lumora dan bisa diputar; lembar berbagi terbuka; tidak ada yang terkirim sendiri |
| 10.10 | Belah di tengah, pindahkan urutan (tombol dan tekan-tahan), duplikat, hapus | Urutan benar di pratinjau dan hasil ekspor |
| 10.11 | Tambah klip potret ke proyek lanskap, ekspor | Kedua klip tampil; bidang kosong hitam; suara klip pertama tetap sinkron |
| 10.12 | Krop dengan sudut dan penggeser, putar 90°, coba 9:16 Pas dan Penuh, ekspor | Hasil ekspor sama dengan pratinjau, arah putar sama |
| 10.13 | Volume 50% di satu klip, bisukan klip lain, ekspor | Keras dan senyap sesuai di pratinjau dan hasil |
| 10.14 | Ekspor 720p dan 1080p, 24 dan 30 fps, tiap kualitas | Ukuran dan fps sesuai pilihan; perkiraan ukuran masuk akal; catat waktu dan model HP |
| 10.15 | Batalkan ekspor di tengah | Berhenti; tidak ada file tersisa; editor normal kembali |
| 10.16 | Tutup paksa saat ekspor, buka lagi | Proyek utuh; tidak ada hasil setengah jadi |
| 10.17 | Pindah aplikasi dan terima telepon saat ekspor | Catat: selesai, atau gagal dengan pesan jelas |
| 10.18 | Impor file rusak, HEVC, 4K 60 fps, HDR, dan suara 5.1 bila ada | Diterima atau ditolak dengan alasan jelas; tidak crash |
| 10.19 | Batalkan salinan video besar; impor saat ruang hampir penuh | Berhenti; salinan dihapus; pesan ruang kurang |
| 10.20 | Ekspor 10 menit 1080p di HP RAM kecil | Catat waktu, panas, baterai, pesan memori, crash |
| 10.21 | Hapus proyek video | Video asli di galeri dan hasil ekspor tetap ada |
| 10.22 | Semua langkah utama dalam mode pesawat | Berfungsi sama |
| 10.23 | TalkBack: posisi putar, klip, pegangan, alat, progres | Semua bernama dan bisa diatur tanpa menyeret |
| 10.24 | Teks 200%, landscape, mode gelap, bahasa Indonesia dan Inggris | Pratinjau selalu terlihat; semua kontrol terjangkau |
| 10.25 | Putar sampai habis, lalu geser linimasa ke belakang; ulangi dengan memotong klip | Tetap jeda sampai Putar ditekan |
| 10.26 | Duplikat proyek dengan video besar; ulangi dan tekan Batal di tengah | Progres tampil; setelah Batal tidak ada proyek baru dan ruang kosong kembali seperti semula |
| 10.27 | Ketuk Ekspor dua kali dengan cepat, lalu Kembali; sama untuk Tambah klip | Hanya satu layar terbuka; pratinjau tampil lagi |
| 10.28 | Dengan proyek video terbuka, buka kamera dan rekam sebentar, lalu kembali ke Lumora | Kamera berfungsi; pratinjau kembali di posisi yang sama dan bisa diputar |
| 10.29 | Buka Beranda: ketuk Video baru, Foto, Produk, Sosial, Kampanye, Preset dan ikon hati, kembali setiap kali; gulir proyek terbaru dan buka menu tiga titiknya | Setiap tombol membuka layar yang sesuai; proyek terbaru tampil di atas koleksi preset; gulir lancar |

### Phase 10 · Pemeriksaan codec (opsional)

**Peringatan:** perintah ini dapat meng-uninstall Lumora dan menghapus semua proyek, kampanye, dan preset di HP itu, juga bila memakai `--no-uninstall`. Jalankan hanya di HP tanpa Lumora, jangan di HP yang dipakai untuk uji di atas. Baca [device QA](DEVICE_QA.md) dulu.

| ID | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 10.0 | `.fvm/flutter_sdk/bin/flutter test --no-uninstall integration_test/multimedia_probe_test.dart -d <serial>` | Lulus; catat codec dan ukuran H.264 yang didukung, model HP dan versi Android |

Fitur audio belum ada. Kasus impor MP3, M4A dan WAV ditambahkan bersama Phase 10C.
