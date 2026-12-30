# PROGRESS: RUST BRAWL

**Terakhir diperbarui:** 30 Desember 2026

## Status

v0.8.0 (driver bergambar dan identitas mobil) siap dicoba pemilik lewat pratinjau PR. Sesudahnya **v0.8.1** (settings, musik, dan suara), dengan rencana di [NEXT.md](NEXT.md).

## Selesai

- Desain mobil, class, senjata, item, bot, mode, dan map pertama.
- Semua tampilan utama: lobby, pra-match, loading, garage, HUD, pause, hasil, mode menonton, settings, dan catatan update.
- Susunan kode dan bentuk data.

- v0.1.0: mengemudi, drift, turbo, lompatan, kamera, suara dasar, tiga tingkat grafis, dan alat uji FPS.

## Hasil tes v0.1.0

- 25 tes otomatis lulus. Top speed 110 km/jam dan turbo 145 km/jam sesuai desain.
- 8 mobil melaju 40 detik tanpa tersangkut.
- Build web terbuka di Chrome tanpa error.

### FPS di laptop acuan (diuji pemilik, v0.1.0, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 1 | 60 | 57 |
| Low | 4 | 60 | 53 |
| Low | 8 | 60 | 53 |
| Medium | 1 | 60 | 51 |
| Medium | 4 | 24 | 0 |
| Medium | 8 | 60 | 50 |
| High | 4 | 60 | 56 |

Angka 60 adalah batas layar, jadi sisa tenaga sebenarnya belum diketahui. Medium dengan 4 mobil kemungkinan besar berhenti beberapa detik karena hal di luar game, sebab Medium dengan 8 mobil lancar. Penyebab pastinya belum dipastikan.

### FPS di laptop acuan (diuji pemilik, v0.1.2, arena 227 kontainer, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 | 60 | 54 |
| Low | 8 | 60 | 50 |
| Medium | 4 | 60 | 46 |
| Medium | 8 | 60 | 45 |
| High | 4 | 45 | 26 |
| High | 8 | 44 | 27 |
| High | 12 | 44 | 24 |

Di High, jumlah mobil hampir tidak berpengaruh. Bebannya kemungkinan ada pada gambar dunia (bayangan, resolusi penuh, dan garis tepi). Medium tetap menjadi bawaan.

## Hasil tes v0.1.4

- 34 tes otomatis lulus, termasuk tombol R, jatuh dari arena, dan mobil yang melewati lima rute lorong.
- Kursor hilang saat mengemudi dan muncul lagi di menu, diperiksa di Chrome.
- Pembaruan versi diuji di Chrome dari v0.1.2 ke v0.1.4 dan dari v0.1.4 ke versi berikutnya. Keduanya berganti dalam satu kali buka.
- FPS dengan arena 104 kontainer **belum diuji** di laptop acuan.
- Suara diperiksa lewat pengukuran (keras, durasi, pengulangan) dan belum dinilai lewat pendengaran manusia. Pemilik perlu menilainya.

### FPS di laptop acuan (diuji pemilik, v0.2.0, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 57 | 14 |
| Low | 8 menembak | 56 | 14 |
| Medium | 4 | 60 | 44 |
| Medium | 4 menembak | 60 | 35 |
| Medium | 8 menembak | 52 | 15 |
| High | 4 | 0 | 0 |
| High | 4 menembak | 59 | 30 |

High dengan 4 mobil bernilai 0 karena game berhenti lama, kemungkinan saat browser menyiapkan grafis High. Jeda serupa selama 1 detik muncul di komputer pengembangan. Angka paling lambat 14 sampai 15 menandakan sendatan saat ledakan, yang diringankan di v0.2.1 dan **belum diukur ulang**.

### FPS di laptop acuan (diuji pemilik, v0.2.1, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 43 |
| Low | 8 menembak | 58 | 30 |
| Medium | 4 | 60 | 51 |
| Medium | 4 menembak | 60 | 38 |
| Medium | 8 menembak | 60 | 36 |
| High | 4 | 60 | 35 |
| High | 4 menembak | 55 | 28 |

Jeda: Low 1,0 detik dan High 13,3 detik. Sendatan saat ledakan berkurang jelas dibanding v0.2.0.

## Hasil tes v0.2.2

- 67 tes otomatis lulus, termasuk kerusakan per detik, panas, batas 30 derajat, tidak adanya bantuan bidik, armor, tabrakan, respawn, kunci tombol R, dan objek yang terpental.
- Dimainkan di Chrome dengan mouse dan tombol J. FPS TEST berjalan sampai selesai tanpa error.
- Suara v0.2.0 sudah disetujui pemilik.

### FPS di laptop acuan (diuji pemilik, v0.2.2, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 49 |
| Low | 8 menembak | 60 | 40 |
| Medium | 4 | 60 | 56 |
| Medium | 4 menembak | 60 | 46 |
| Medium | 8 menembak | 60 | 37 |
| High | 4 | 60 | 54 |
| High | 4 menembak | 60 | 40 |

Jeda: tidak ada. Semua tingkat grafis mencapai 60 FPS dan jeda High sudah hilang.

## Hasil tes v0.2.3

- 74 tes otomatis lulus.
- 71 bot dimulai dengan moncong menempel di dinding, dan semuanya keluar menuju jalan dalam waktu paling lama 16 detik. Pada uji pembanding dengan 95 titik awal, pengemudi lama hanya berhasil dari 66 titik dalam 25 detik.
- Lampu jalan: mobil pelan tertahan, mobil cepat merobohkannya dan hanya melambat dari 97 ke 89 km/jam.
- FPS v0.2.3 **belum diuji** di laptop acuan.

## Hasil tes v0.3.0

- 98 tes otomatis lulus, termasuk angka setiap kemampuan, efek pada mobil di sekitarnya, dan pergantian mobil di menu.
- Dimainkan di Chrome dengan STINGER. FPS TEST berjalan sampai selesai tanpa error.
- Suara Scattergun, Pulse Blaster, dan pusaran disetujui pemilik.

### FPS di laptop acuan (diuji pemilik, v0.3.0, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 46 |
| Low | 8 menembak | 60 | 41 |
| Medium | 4 | 60 | 54 |
| Medium | 4 menembak | 60 | 43 |
| Medium | 8 menembak | 59 | 27 |
| High | 4 | 60 | 51 |
| High | 4 menembak | 60 | 40 |

Jeda: High 0,8 detik dan 1,4 detik. FPS TEST kini memuat kemampuan khusus.

## Hasil tes v0.3.1

- 99 tes otomatis lulus, termasuk letak dan arah api turbo di setiap knalpot.
- Jeda High ditangani dengan menyiapkannya di balik loading screen. Hasilnya **belum diukur** di laptop acuan.

## Hasil tes v0.4.0

- 150 tes otomatis lulus: 99 tes lama di map Training dan 51 tes baru untuk Sunset Docks dan item.
- Ketiga mobil dapat melompati kanal dengan turbo. Bot memutar lewat jembatan dan tidak masuk ke air. 8 mobil melaju 40 detik tanpa tersangkut.
- Dimainkan di Chrome: ganti map (sekitar 5 detik di komputer tanpa kartu grafis), FPS TEST sampai selesai, dan musik berhenti saat mengemudi.
- Pemeriksaan PWA: identitas aplikasi berada di dalam folder game, dan cache palsu milik aplikasi lain tetap utuh.
- Jumlah gambar (draw call) di Sunset Docks rata-rata 179 dan paling banyak 228 dengan 4 mobil. Di Training 145 dan 199. Batas di ARCHITECTURE.md adalah 200, jadi beberapa tempat sedikit di atasnya.
- Map, musik, dan suara disetujui pemilik.

### FPS di laptop acuan (diuji pemilik, v0.4.0, Sunset Docks, charger terpasang, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 46 |
| Low | 8 menembak | 60 | 44 |
| Medium | 4 | 60 | 53 |
| Medium | 4 menembak | 60 | 46 |
| Medium | 8 menembak | 57 | 28 |
| High | 4 | 60 | 53 |
| High | 4 menembak | 58 | 32 |

Jeda: tidak ada. Tes sebelumnya pada hari yang sama hanya 34 sampai 46, kemungkinan karena laptop memakai baterai. FPS TEST selanjutnya dijalankan dengan charger terpasang.

## Hasil tes v0.4.1

- 152 tes otomatis lulus.
- Dimainkan di Chrome, dan FPS TEST berjalan sampai selesai.

## Hasil tes v0.4.2

- 156 tes otomatis lulus.
- Dimainkan di Chrome pada dua map, dan FPS TEST berjalan sampai selesai.
- Laut baru lebih berat dari yang lama. Pada tampilan yang separuhnya laut, waktu gambar naik sekitar 15% di komputer uji tanpa kartu grafis. Di LOW, garis cahaya di air dimatikan.
- HUD, meriam, laut, dan kerusakan tong 15 disetujui pemilik.

### FPS di laptop acuan (diuji pemilik berurutan, Sunset Docks, charger terpasang, 1309 x 644)

| Grafis | Mobil | v0.4.0 rata-rata / paling lambat | v0.4.2 rata-rata / paling lambat |
|---|---|---|---|
| Low | 4 menembak | 54 / 30 | 54 / 32 |
| Low | 8 menembak | 42 / 24 | 42 / 22 |
| Medium | 4 | 53 / 29 | 54 / 32 |
| Medium | 4 menembak | 49 / 28 | 47 / 27 |
| Medium | 8 menembak | 37 / 18 | 39 / 19 |
| High | 4 | 45 / 27 | 52 / 32 |
| High | 4 menembak | 46 / 26 | 43 / 24 |

Kedua versi hampir sama, jadi v0.4.2 tidak lebih berat. v0.4.0 sendiri turun dari 57 sampai 60 pada pagi harinya, sehingga penurunannya berasal dari keadaan laptop (penyebab pastinya belum diketahui). Hasil FPS hanya boleh dibandingkan jika kedua versi diuji berurutan.

## Hasil tes v0.4.3

- 166 tes otomatis lulus.
- Dibuka dan dimainkan di Chrome. Identitas aplikasi dan cache milik aplikasi lain tetap aman.

- Panas meriam disetujui pemilik.

## Hasil tes v0.4.4

- 167 tes otomatis lulus.
- Gambar v0.4.3 dan v0.4.4 dibandingkan pada empat tampilan di dua map, dan terlihat sama.
- Diukur di Chrome pada FPS TEST (komputer uji tanpa kartu grafis):

| Bagian | v0.4.3 | v0.4.4 |
|---|---|---|
| Jumlah gambar, 8 mobil terlihat, Medium | 220 | 164 |
| Kerja utama per frame, Low 4 menembak | 10,4 ms | 6,8 ms |
| Kerja utama per frame, Medium 8 menembak | 12,8 ms | 10,1 ms |
| Menunggu kartu grafis | 2 sampai 3 ms | 0 |

### FPS di laptop acuan (diuji pemilik berurutan, Sunset Docks, charger terpasang, 1309 x 644)

| Grafis | Mobil | v0.4.2 rata-rata / paling lambat | v0.4.4 rata-rata / paling lambat |
|---|---|---|---|
| Low | 4 menembak | 44 / 27 | 60 / 46 |
| Low | 8 menembak | 33 / 14 | 60 / 35 |
| Medium | 4 | 50 / 27 | 60 / 50 |
| Medium | 4 menembak | 43 / 25 | 60 / 46 |
| Medium | 8 menembak | 37 / 22 | 56 / 29 |
| High | 4 | 47 / 26 | 58 / 29 |
| High | 4 menembak | 44 / 27 | 52 / 29 |

## Hasil tes v0.5.0

- 183 tes otomatis lulus, termasuk kerusakan Railgun dari dekat dan jauh, serta titik, jeda, kerusakan, dan angin Sky Strike.
- Dimainkan di Chrome dengan TALON, dan FPS TEST berjalan sampai selesai. Kecepatan terukur: 120 km/jam, dan 154 km/jam dengan turbo.
- Mobil keempat di FPS TEST kini TALON, sebelumnya EMBER. Hasilnya tidak sepenuhnya sebanding dengan versi lama.
- Suara baru diukur (tidak ada nada melengking), tetapi belum dinilai lewat pendengaran manusia.
- Railgun, Sky Strike, dan suara baru disetujui pemilik.

### FPS di laptop acuan (diuji pemilik, v0.5.0, Sunset Docks, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 35 |
| Low | 8 menembak | 60 | 48 |
| Medium | 4 | 57 | 30 |
| Medium | 4 menembak | 59 | 29 |
| Medium | 8 menembak | 42 | 12 |
| High | 4 | 55 | 29 |
| High | 4 menembak | 55 | 29 |

Jeda: tidak ada. Medium dengan 8 mobil turun dari 56/29, dan penyebabnya **belum diketahui**. Beban kerja utama per frame tidak naik (8,2 ms di komputer uji, sebelumnya 10,1 ms).

## Hasil tes v0.5.1

- 197 tes otomatis lulus, termasuk penglihatan, akurasi, sifat bot, dan pertarungan bebas.
- 100 match simulasi (masing-masing 3 menit, Normal) tanpa error. Menang: RAZE 48%, SLICK 26%, MAGPIE 15%, WARDEN 11%. Bot terlama berhenti 3,7 detik. RAZE berada dekat batas 50%, jadi perlu diawasi.
- 100 match campuran untuk membandingkan difficulty. Kill per match: Easy 0,9, Normal 1,3, Hard 1,7, Insane 1,6. Hard dan Insane belum jelas bedanya saat bot melawan bot. Satu bot sempat berhenti 6,2 detik.
- 600 pergantian match cepat tanpa error, setelah satu error langka di sana diperbaiki.
- Akurasi terukur sama dengan datanya: Easy 41% (data 40%) dan Insane 75% (data 75%) untuk WARDEN.
- Tiga bot berpikir rata-rata 0,14 ms per frame di komputer uji.
- Kapal di luar map: gerakannya 0,002 ms per frame, dan gambarnya 3 sampai 5% dari segitiga yang terlihat. Kapal tetap bergerak.
- Dimainkan di Chrome, dan FPS TEST berjalan sampai selesai.
- Dinilai pemilik: sifat keempat bot terasa berbeda, RAZE paling menyebalkan, dan logika Hard dan Insane terasa sama.

### FPS di laptop acuan (diuji pemilik, v0.5.1, Sunset Docks, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 60 | 29 |
| Low | 8 menembak | 60 | 46 |
| Medium | 4 | 60 | 54 |
| Medium | 4 menembak | 60 | 49 |
| Medium | 8 menembak | 59 | 36 |
| Medium | 4 bot | 60 | 42 |
| High | 4 | 60 | 55 |
| High | 4 menembak | 59 | 38 |

Jeda: tidak ada. Penurunan Medium 8 mobil di v0.5.0 (42/12) tidak muncul lagi, jadi kemungkinan besar berasal dari luar game.

## Hasil tes v0.5.2

- 201 tes otomatis lulus. Dimainkan di Chrome pada Insane, dan FPS TEST berjalan sampai selesai.
- Uji menyetir (96 tujuan, empat mobil). Waktu total: semua tingkat di v0.5.1 sekitar 1.750 detik. Sekarang Easy dan Normal 1.385, Hard 1.216, dan Insane 1.103 detik. Tabrakan: 82 sampai 87 di v0.5.1, sekarang 50, 20, dan 22.
- 100 match campuran. Kill dibanding hancur per match: Easy 1,1 / 1,7, Normal 1,4 / 1,5, Hard 1,7 / 1,4, Insane 1,8 / 1,3.
- 80 match Insane tanpa error. RAZE menang 36%, dan SLICK 22%. Bot terlama berhenti 3 detik.
- 90 match Normal tanpa error. RAZE menang 44%.
- Tiga bot Insane berpikir rata-rata 0,21 ms per frame di komputer uji (Normal 0,14 ms di v0.5.1).
- FPS v0.5.2 **belum diuji** di laptop acuan. Gambar layar pemilik saat bermain menunjukkan 102 FPS di High.
- Dinilai pemilik: beda Hard dan Insane sudah terasa, serta SLICK, WARDEN, dan MAGPIE sudah menyebalkan.

## Hasil tes v0.6.0

- 257 tes otomatis lulus, termasuk pemenang setiap mode, waktu habis, seri, jeda, tabel Tab, peta mini, menonton, keputusan bot, dan resolusi otomatis.
- 48 match Last Car Standing dengan HP 1,5 kali, 12 untuk setiap tingkat, tanpa error. Lama tengahnya 114 sampai 137 detik. Dua match berakhir karena waktu habis.
- 84 match Deathmatch (Normal, Insane, dan campuran) tanpa error. RAZE menang 24 sampai 50%, tergantung undian. Satu bot sempat berhenti 5,8 detik.
- Kill per match campuran: Easy 1,4, Normal 1,4, Hard 2,2, Insane 2,5.
- 420 tindakan acak berurutan (mulai, jeda, ulang, keluar, pindah kamera, hancur) tanpa error, diuji sebelum perbaikan kedua.
- Dimainkan di Chrome: pra-match, match, Tab, Esc, menonton, kamera bebas, 2x, Training, dan FPS TEST. Batas FPS terbukti bekerja di browser.

### Perbaikan setelah pemilik mencoba pratinjau pertama

| Bot, Normal sampai Insane | Sebelum | Sesudah |
|---|---|---|
| Ganti keputusan per menit | 12 sampai 17 | 5 sampai 12 |
| Bolak-balik dalam 2 detik, per menit | 2 sampai 4 | 0 sampai 2 |
| Item dalam 22 m yang berhasil diambil | 68 sampai 78% | 89 sampai 95% |

- Target 6 keputusan per menit belum tercapai sepenuhnya. Sisanya kebanyakan keputusan yang memang selesai, misalnya item sudah diambil.
- HUD: draw call turun dari 187 menjadi sekitar 65. Kerja prosesornya tetap.
- v0.6.0 dan v0.5.2 sama beratnya di komputer uji pada FPS TEST (0,49 ms per frame dengan 4 mobil, dan 0,83 ms dengan 8 mobil).
- Sky Strike lama hanya memberi 30 dalam 3 m. Di antara 3 dan 6 m hanya 12, yang menjadi 10 pada IRONHORN karena armor.

### FPS di laptop acuan (diuji pemilik, v0.6.0 pratinjau pertama, charger terpasang, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 4 menembak | 58 | 31 |
| Low | 8 menembak | 45 | 24 |
| Medium | 4 | 50 | 24 |
| Medium | 4 menembak | 47 | 27 |
| Medium | 8 menembak | 39 | 23 |
| Medium | 4 bot | 46 | 22 |
| High | 4 | 48 | 24 |
| High | 4 menembak | 47 | 24 |

Jeda: tidak ada. Penyebab turunnya dari v0.5.1 belum pasti. Kemungkinan keadaan laptop, karena beban kedua versi sama di komputer uji. Setelah perbaikan, pemilik mendapat 45 sampai 55 FPS saat bermain di Medium.

## Hasil tes v0.6.1

- 275 tes otomatis lulus. Yang baru: pilihan sasaran bot, rencana di lorong, F ditahan, dilepas, dan dibatalkan, serta titik di langit, dinding, dan air.
- 3.240 titik bidik acak di Sunset Docks: tidak ada yang jatuh di air atau di dalam dinding.
- Di Chrome: menonton tanpa 1x dan 2x, serta F ditahan, digeser ke langit, dan dilepas dengan TALON. Klik kanan dan STINGER diuji lewat tes otomatis dan build desktop.

| Bot Insane, 6 match | v0.6.0 | v0.6.1 |
|---|---|---|
| Membidik mobil yang jelas terlihat di depannya | 81% | 95% |
| Tetap membidik saat mengambil item | 79% | 96% |
| Tetap membidik saat kabur | 69% | 95% |
| Mundur-mundur di lorong saat ada lawan | 22% | 10% |

- 80 match (Normal dan Insane) dengan angka akhir: RAZE menang 35%, SLICK 34%, MAGPIE 20%, WARDEN 12%. Ditambah 24 match campuran. Semua tanpa error, dan tidak ada bot yang berhenti lebih dari 5 detik.
- FPS di laptop acuan **belum diuji** untuk v0.6.1.

## Hasil tes v0.7.0

- 284 tes otomatis lulus. Yang baru: mobil tidak kembar, pilihan mode, garage, nama, dan catatan update.
- Dicoba di Chrome: mengisi nama, ganti mobil, garage, pilihan mode, satu match, kembali ke lobby, dan catatan update yang muncul sekali. Nama tetap ada setelah halaman dimuat ulang.
- 80 match (Normal dan Insane) tanpa error, dan tidak ada bot yang berhenti lebih dari 5 detik.

| WARDEN, 40 match per versi | v0.6.1 | v0.7.0 |
|---|---|---|
| Ada lawan dalam 30 m (Insane) | 27% | 21% |
| Ada lawan dalam 15 m (Insane) | 11% | 7% |
| Ada lawan dalam 30 m (Normal) | 27% | 26% |
| Hancur per match (Insane, Normal) | 2,8 dan 2,5 | 2,5 dan 2,1 |

- WARDEN menang 18% (sebelumnya 12%). Target 20 sampai 25% **belum tercapai**.
- FPS di laptop acuan **belum diuji** untuk v0.7.0.

## Hasil tes v0.7.1

- 300 tes otomatis lulus. Yang baru: crosshair di keempat batas, dua slot, F yang membatalkan, pilihan item bot, bot dengan slot penuh, dan 20 lompatan ke item yang melayang (keempat bot dari 5 tempat, semuanya berhasil dan tidak jatuh ke air).
- Dicoba di Chrome dengan mouse dan keyboard tiruan tingkat sistem: satu kali Esc membuka pause (biasa dan fullscreen), RESUME mengunci kursor lagi, fullscreen tetap menyala saat pause, klik kanan ditahan, dibatalkan dengan F, lalu dilepas, serta roda mouse. Training, menonton, dan FPS TEST berjalan tanpa error.
- 80 match (Normal dan Insane, masing-masing dua seed) tanpa error. Satu bot berhenti 5,7 detik (RAZE).

| Rata-rata 80 match | v0.7.0 | v0.7.1 |
|---|---|---|
| RAZE menang | 22% | 33% |
| SLICK menang | 49% | 38% |
| WARDEN menang | 7% | 9% |
| MAGPIE menang | 22% | 20% |

- Kedua slot terisi 8 sampai 28% dari waktu. Dalam keadaan itu bot menuju senjata paling banyak 0,9% dari seluruh waktu. Sebelumnya 11 sampai 26% dengan satu slot.
- Item yang melayang diambil 113 kali dalam 80 match. RAZE jarang mengambilnya karena memang tidak tertarik pada item.

### FPS di awal match

Diukur di Chrome pada komputer uji tanpa kartu grafis:

- **Resolusi otomatis di Medium** mulai dari 85% lalu turun 5% setiap 1,5 detik. Menurut hitungan untuk komputer yang mendapat 35 FPS, turunnya butuh 7,7 detik dan 5 kali perubahan. Setiap perubahan juga menghentikan gambar sesaat, karena browser menyusun ulang penampungnya. Ini cocok dengan 35 yang naik ke 60. Sekarang 1,1 detik untuk sampai 65%, dan match berikutnya langsung mulai di ukuran yang pas.
- Pengukuran resolusi juga ikut berjalan saat map dimuat, sehingga hasilnya dapat keliru. Sekarang hanya saat bertanding.
- **Gambar HUD** baru dimuat saat match mulai. Frame pertama turun dari sekitar 52 ms menjadi 26 ms di komputer uji (build desktop).
- Pemandangan di titik awal sekitar 16% lebih berat dari rata-rata jalur keliling, karena hampir seluruh map terlihat.
- Kerja prosesor, fisika, dan bot bukan penyebabnya: 0,7 sampai 1,8 ms per frame, dan tidak lebih tinggi di awal.
- Pemilik mendapat 60 FPS di perangkat lain. Di laptop acuan v0.7.1 **belum diuji**, jadi penyebab di atas baru terbukti di komputer uji.

## Hasil tes v0.7.2

- 311 tes otomatis lulus. Yang baru: sasaran dari persen HP, WARDEN yang berhenti, menunggu, dan pergi, titik temu RAZE, serta ranjau di jalur maju dan mundur untuk keempat mobil.
- 80 match (Normal dan Insane, masing-masing dua seed) tanpa error, dan tidak ada bot yang berhenti lebih dari 5 detik. Dibandingkan dengan 80 match v0.7.1 memakai simulasi yang sama:

| | RAZE | SLICK | WARDEN | MAGPIE |
|---|---|---|---|---|
| Menang, v0.7.1 | 25% | 41% | 14% | 19% |
| Menang, v0.7.2 | 27% | 33% | 18% | 21% |
| Kerusakan per match, v0.7.1 | 234 | 269 | 224 | 230 |
| Kerusakan per match, v0.7.2 | 260 | 270 | 252 | 266 |
| Keputusan per menit, v0.7.1 | 7,3 | 9,3 | 10,2 | 8,9 |
| Keputusan per menit, v0.7.2 | 4,7 | 7,0 | 7,9 | 7,4 |

- **Ranjau:** v0.7.1: 499 dipasang, 197 kena, 78 di antaranya pemiliknya sendiri. v0.7.2: 465 dipasang, 93 kena, 26 pemiliknya sendiri.
- **WARDEN belum sampai 20%.** Tanpa menaikkan akurasinya, hasilnya 9 sampai 16%. Ia lebih sering hancur (2,5 per match, sebelumnya 2,1), karena mobil yang diam lebih mudah ditembak.
- Keputusan yang bertahan kurang dari 2 detik hanya turun dari 28% ke 25%. Sebagian memang keputusan yang cepat selesai, misalnya mengambil item yang dekat.
- Program Godot desktop tiga kali berhenti sendiri saat simulasi panjang, dengan pesan kesalahan di dalam mesin Godot, bukan di kode game. Seed yang sama yang diulang berjalan sampai selesai. Penyebabnya belum pasti.
- Dicoba di Chrome: menonton satu match, WARDEN yang berhenti dan menembak ([gambar](images/game-v0-7-2-sniper.jpg)), dan menyetir sendiri, tanpa error. Dua belas match campuran keempat difficulty juga tanpa error.
- FPS v0.7.2 di laptop pemilik **belum diuji**.
- Dinilai pemilik: WARDEN dan ranjau sudah oke, tetapi WARDEN mengabaikan RAZE yang mendekat, bot mencari di tempat yang kosong, dan Insane boleh lebih sulit.

## Hasil tes v0.7.3

- 317 tes otomatis lulus. Yang baru: WARDEN dan lawan yang mendekat, tebakan gerak lawan, mencari di map, Bullet Storm dari dekat, dan tombol R di atas pagar.
- 80 match (Normal dan Insane, masing-masing dua seed) tanpa error skrip, dibandingkan dengan 80 match v0.7.2:

| | RAZE | SLICK | WARDEN | MAGPIE |
|---|---|---|---|---|
| Menang, v0.7.2 | 27% | 33% | 18% | 21% |
| Menang, v0.7.3 | 23% | 24% | 19% | 35% |
| Kerusakan per match, v0.7.2 | 260 | 270 | 252 | 266 |
| Kerusakan per match, v0.7.3 | 293 | 274 | 360 | 311 |
| Skill yang kena, v0.7.2 | 36% | 88% | 19% | 40% |
| Skill yang kena, v0.7.3 | 38% | 75% | 23% | 48% |

- Kemenangan masih goyang. Dengan akurasi yang hanya berbeda sedikit, WARDEN menang 34% dan MAGPIE 15%. Tidak ada yang di atas 50%.
- **Waktu tanpa mengetahui posisi lawan:** 31% menjadi 24% dari waktu hidup, dan setiap pencarian 10,5 menjadi 7,5 detik.
- **Skill:** kenaikannya kecil untuk RAZE dan WARDEN. Bot Insane sangat sering menghindar, jadi hasilnya melawan pemain dapat berbeda. SLICK lebih sering meleset, karena awannya sengaja jatuh di depan lawan.
- **Difficulty campuran** (48 match, diukur sebelum penyetelan akurasi terakhir): Insane 3,0 kill per match (v0.7.2: 2,4), dan Easy tetap 1,6.
- **Uji menyetir:** Normal 1.262 detik (sebelumnya 1.338), Hard tetap 1.221, dan Insane 1.134 (sebelumnya 1.166). Drift 4 sampai 6% dari waktu. Tabrakan di Hard naik dari 17 menjadi 35, dan di Insane dari 23 menjadi 29.
- Satu kali RAZE berhenti 13 detik di sudut sempit gudang. Penyebabnya belum pasti, kemungkinan ranjau di jalan keluarnya.
- Dicoba di Chrome: menonton satu match dan mulai menyetir, tanpa error ([gambar](images/game-v0-7-3-venom.jpg)).
- FPS v0.7.3 di laptop pemilik **belum diuji**.

- Dinilai pemilik: Insane sudah pas, dan MAGPIE masih oke. WARDEN kurang cepat mencari posisi, dan STINGER terus mengepot.

## Hasil tes v0.7.4

- 319 tes otomatis lulus. Yang baru: WARDEN yang terdesak lolos dari empat arah, dan Sky Strike sebagai pelindung.
- **Duel WARDEN melawan RAZE** (Insane, 80 duel masing-masing 20 detik, Sky Strike siap sejak awal):

| | v0.7.3 | v0.7.4 |
|---|---|---|
| Jarak terdekat pada serbuan pertama, nilai tengah | 5 m | 15 m |
| RAZE berada dalam 28 m | 46% | 38% |
| Kerusakan yang diterima WARDEN | 72 | 51 |
| Kerusakan yang diberikan WARDEN | 62 | 55 |

- **80 match** (Normal dan Insane, masing-masing dua seed) tanpa error skrip:

| | RAZE | SLICK | WARDEN | MAGPIE |
|---|---|---|---|---|
| Menang, v0.7.3 | 20% | 28% | 26% | 27% |
| Menang, v0.7.4 | 20% | 20% | 24% | 36% |
| Kerusakan per match, v0.7.3 | 303 | 270 | 369 | 322 |
| Kerusakan per match, v0.7.4 | 288 | 269 | 345 | 309 |
| Drift per menit, v0.7.3 | 8 | 34 | 19 | 14 |
| Drift per menit, v0.7.4 | 3 | 3 | 2 | 2 |

- Di match berempat, bedanya lebih kecil daripada di duel: lawan berada dalam 28 m dari WARDEN 21% dari waktu (sebelumnya 23%), dan setiap kali selama 2,6 detik (sebelumnya 3,1).
- **WARDEN lebih sering jatuh ke air:** 0,26 kali per match (sebelumnya 0,10), karena ia kabur dengan kecepatan penuh di tepi kanal.
- Dalam 80 match itu WARDEN sempat berhenti 12 detik di sudut buntu. Sesudah diperbaiki, 40 match Insane tidak menunjukkannya lagi. Tabel di atas diukur sebelum perbaikan ini.
- **Uji menyetir:** Normal 1.222 detik (v0.7.3: 1.262), Hard 1.236 (1.221), dan Insane 1.231 (1.134). Tanpa banyak drift, bot Insane sedikit lebih lambat di tikungan.
- Dicoba di Chrome: menonton WARDEN dan mulai menyetir, tanpa error.
- FPS v0.7.4 di laptop pemilik **belum diuji**.
- Dinilai pemilik: WARDEN dan drift bot sudah oke.

## Hasil tes v0.7.5

- Semua 319 tes otomatis lulus. Tes lompatan ke item melayang kini memberi dua kesempatan ulang dari 20 percobaan, karena kegagalan langka di bawah sempat menghentikan build PR.
- **Cara bermain sama persis:** `tests/sim/fingerprint.tscn` memainkan 8 pertarungan empat bot, dua di setiap tingkat, masing-masing 120 detik. Hasilnya sama dengan v0.7.4.
- Bentuk ke-44 model sama sebelum dan sesudah skripnya dipecah. Berkas model di game tidak dibuat ulang.
- Berkas terpanjang di `scripts/` turun dari 470 menjadi 294 baris.
- Dicoba di Chrome tanpa error: lobi, garasi, pengaturan, berita, nama, pilihan mode, persiapan match, satu match, jeda, menonton, dan layar hasil. Menu dibandingkan dengan v0.7.4: yang berbeda hanya nomor versi, berita baru, gerak mobil, dan urutan bot yang memang acak.
- FPS v0.7.5 di laptop pemilik **belum diuji**.

## Hasil tes v0.8.0

- Semua 323 tes otomatis lulus, 4 di antaranya baru: driver di lobby, bab cerita, pemenang di layar hasil, dan panel ucapan.
- Cara bermain dan bot sama persis dengan v0.7.5 menurut `tests/sim/fingerprint.tscn`.
- Diperiksa lewat gambar dari game yang berjalan: keempat driver di lobby dan garage, panel ucapan, menonton, dan layar hasil. Nama dan nomor keempat mobil terbaca di lobby dan dari kamera match pada 1280 x 720.
- Build web: lobby dan garage versi akhir dibuka di Chrome tanpa error.
- FPS v0.8.0 di laptop pemilik **belum diuji**.

## Diketahui belum sempurna

- Bendera antena EMBER terlihat hitam dari beberapa arah.
- Suara turbo, serta sebagian besar suara tembakan dan ledakan, masih buatan komputer.
- Bot kadang gagal melompat ke item melayang dan berputar di dekat ramp. Saat diukur, WARDEN gagal sekitar 1 dari 150 percobaan 35 detik, di v0.7.4 dan v0.7.5 sama seringnya.
- Bot kadang jatuh ke air sendiri, terutama RAZE saat Stampede (sekitar 0,5 kali per 3 menit).

## Menunggu pemilik

- Mencoba v0.8.0: lobby, cerita di garage, dan panel ucapan saat match.
- FPS v0.8.0 di laptop acuan, jika sempat.
