# PROGRESS: RUST BRAWL

**Terakhir diperbarui:** 25 Desember 2026

## Status

v0.2.0 siap dicoba pemilik. EMBER dapat menembak, terluka, menabrak, dan meledak. Tiga mobil sasaran tersedia untuk latihan. Arena ini tetap tempat uji. Map asli Sunset Docks dikerjakan di v0.4.0.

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

## Hasil tes v0.2.0

- 58 tes otomatis lulus, termasuk kerusakan per detik, panas, batas 30 derajat, armor, tabrakan, respawn, kunci tombol R, dan objek yang terpental.
- Dimainkan di Chrome dengan mouse dan tombol J. FPS TEST berjalan sampai selesai tanpa error.
- FPS v0.2.0 **belum diuji** di laptop acuan.
- Suara tembakan dan ledakan belum dinilai lewat pendengaran manusia.

## Diketahui belum sempurna

- Bendera antena EMBER terlihat hitam dari beberapa arah.
- Suara turbo, serta sebagian besar suara tembakan dan ledakan, masih buatan komputer.
- Mobil sasaran tidak menembak balik. Bot dikerjakan di versi berikutnya.
- Dokumen `tools/blender/` masih berupa skrip padat yang perlu dirapikan sebelum v1.0.0.

## Menunggu pemilik

- Pendapat tentang rasa menembak, kerusakan, ledakan, dan suara v0.2.0.
- Hasil FPS TEST v0.2.0 di laptop acuan.
