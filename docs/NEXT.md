# Rencana v0.7.1 sampai v0.8.0

Semua yang bertanda [Disepakati] sudah disetujui pemilik pada 29 Desember 2026. Setiap versi dikerjakan di chat baru dan PR sendiri. Hapus bagian versi yang sudah selesai.

## v0.7.1: kontrol, dua item, dan info menonton

**Kursor** [Disepakati]
- Masalah: crosshair berhenti di batasnya, tetapi kursor asli terus berjalan dan dapat keluar dari jendela. Saat digeser balik, terasa tersangkut.
- Kursor dikunci di dalam game selama bertanding. Crosshair punya posisi sendiri yang berhenti tepat di batas, di keempat sisi.
- Ada tombol fullscreen.
- Perlu dicoba di Chrome: Esc melepas kunci kursor dan keluar dari fullscreen. Satu kali Esc harus langsung membuka menu pause, dan RESUME mengunci kursor lagi.

**Tombol** [Disepakati]
- Tahan klik kanan untuk mengarahkan special skill, lepas untuk menembak. Klik singkat tetap langsung menembak ke arah crosshair.
- F memakai item. Jika klik kanan sedang ditahan, F hanya membatalkan skill: meteran dan item tetap utuh, dan F harus dilepas dulu sebelum dapat memakai item.
- Roda mouse mengganti item yang aktif.
- Teks tombol ikut berubah di HUD, SETTINGS, garage ("SPECIAL MOVE (F)"), dan DESIGN bagian 9.

**Dua slot item** [Disepakati]
- Paling banyak dua item. Jika keduanya terisi, senjata di alas tidak terambil. Repair Kit dan Turbo Cell tetap langsung dipakai.
- Homing Missile (2 roket) dihitung satu slot.
- Bot juga membawa dua item dan memilih sesuai keadaan, misalnya Mine saat dikejar dan Heavy Rocket saat lawan dekat atau lambat.

**Bot dan item** [Disepakati]
- Bot yang slotnya penuh tidak lagi menuju senjata. Pilihan itemnya sudah benar, tetapi saat berkeliling tujuannya selalu alas item (`BotMoves._next_stop`). Terukur 11 sampai 26% dari waktu slotnya penuh.
- Bot mengambil item yang melayang dengan melompat. Sekarang kodenya melewati semua alas dengan `height` di atas 0. Di Sunset Docks ada satu, di (69, 66).

**Menonton** [Disepakati]
- Kartu setiap mobil menampilkan item yang dibawa dan meteran special skill.

**FPS**
- Pemilik mendapat 35 sampai 60 FPS di Medium. Angka 35 muncul saat baru masuk match. Cari penyebabnya dengan mengukur dulu.

**Teks**
- Adik Aibek Nurlan perempuan, jadi "brother" di `data/drivers.json` diubah menjadi "sister". Penyabotase Dex Calloway juga perempuan. [Disepakati]

## v0.7.2: bot dan keseimbangan

**IRONHORN** [Disepakati]
- Scattergun: sebaran 4,5 menjadi 3 derajat, dan 1,6 menjadi 1,8 per butir. Mobil lain tidak di-nerf. DESIGN bagian 6.1 menyebut kerusakan penuh sampai 20 m, padahal banyak butir meleset.

Kerusakan per detik terhadap mobil berukuran sedang yang dibidik tepat di tengah:

| Jarak | 12 m | 20 m | 25 m | 30 m | 35 m |
|---|---|---|---|---|---|
| Scattergun sekarang | 11,5 | 7,9 | 4,1 | 2,1 | 1,0 |
| Scattergun baru | 13,0 | 13,0 | 9,5 | 5,3 | 2,6 |
| Machine Gun | 10 | 10 | 10 | 10 | 10 |
| Pulse Blaster | 11,4 | 11,4 | 11,4 | 11,4 | 11,4 |
| Railgun | 6,4 | 12,8 | 12,8 | 12,8 | 12,8 |

**Sasaran semua bot, sekarang dan nanti** [Disepakati]
- Bot memilih sasaran dari **persen** HP, bukan jumlah HP. Sekarang `BotMarks.hp_of` memakai jumlah, sehingga TALON (80 HP) selalu diserang duluan walau penuh.

**RAZE** [Disepakati]
- Memotong jalur lawan, bukan mengejar dari belakang. `BotMoves._ram` sekarang mengejar titik paling jauh 0,8 detik di depan sasaran.
- Jika RAZE menjadi terlalu kuat, akurasi botnya yang diturunkan, bukan mobilnya.

**WARDEN** [Disepakati]
- Cara main pemilik: berhenti di jarak yang pas, menembak terus, dan pindah hanya jika lawan benar-benar mendekat. Sekarang ia kabur 40% waktu dan diam hanya 3%.
- Mobil TALON tidak diubah dulu. Jika pemilik masih merasa kurang setelah mencoba, TALON atau WARDEN boleh di-buff lagi.

**Mengemudi** [Disepakati]
- Bot memakai drift (sekarang 0%), mengerem sebelum tikungan juga di Normal, dan berkelok saat ditembak.

SLICK, MAGPIE, STINGER, dan EMBER tidak diubah. [Disepakati]

Percobaan di salinan kode, 20 match per tingkat (selisih di bawah 10% bisa kebetulan):

| Percobaan | Hasil |
|---|---|
| Scattergun baru | RAZE menang 27% ke 54% di Normal, 36% ke 31% di Insane |
| WARDEN berhenti dan menembak, pergi saat lawan 28 m | Kerusakan 196 ke 224 (Normal) dan 274 ke 299 (Insane). Menang tetap 9 sampai 12% |
| Ditambah: sasaran dari persen HP (34 match per tingkat) | WARDEN menang rata-rata 17% |

## v0.7.3: perapian kode

Merapikan kode game, tes, dan skrip tanpa mengubah cara bermain. [Disepakati]

## v0.8.0: driver 3D

Driver di lobby dengan pose masing-masing, di kokpit, dan wajahnya di HUD. High memakai model lengkap, Medium diringankan, Low paling ringan. Pemilik bermain di Medium. Acuan: `images/concept-0-7-0-drivers.jpg` dan `images/concept-0-7-0-poses.jpg`. Skrip awal ada di `tools/blender/concepts_drivers/`. [Disepakati]

## Nanti: ranked

Pemilik setuju lama match diatur lewat HP per mode. Angkanya (1,25 atau 1,5 kali) belum dipilih, dan dibahas bersama seluruh sistem ranked.

## Catatan kerja

- Simulasi bot: `godot --headless --path . --fixed-fps 60 res://tests/sim/bot_sim.tscn -- matches=20 seconds=180 level=insane seed=1`. Dengan 20 match hasil kemenangan masih goyang sekitar 10%, jadi pakai minimal dua seed.
- Kirim link pratinjau hanya setelah "pages build and deployment" di Actions selesai, sekitar 2 sampai 3 menit setelah tes lulus.
