# Rencana v0.7.2 sampai v0.8.0

Semua yang bertanda [Disepakati] sudah disetujui pemilik pada 29 dan 30 Desember 2026. Setiap versi dikerjakan di chat baru dan PR sendiri. Hapus bagian versi yang sudah selesai.

## v0.7.2: cara bertarung bot dan keseimbangan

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
- Saat sasarannya hilang di balik dinding, WARDEN tidak mengejar. Ia tetap diam dan membidik tempat terakhir lawan terlihat beberapa detik, lalu pindah ke tempat menembak lain. [Disepakati]
- Jarak tembak yang lebih jauh dan efek slow sudah dicoba dan tidak membantu, lihat tabel percobaan.
- Mobil TALON tidak diubah dulu. Jika pemilik masih merasa kurang setelah mencoba, TALON atau WARDEN boleh di-buff lagi.

**Ranjau** [Disepakati]
- Sekarang setiap ranjau hanya memberi satu kesempatan menghindar (`BotDodge._reacts_to`), sekitar 58% di Normal. Jika gagal, ranjau itu diabaikan. Jika berhasil, bot berbelok 0,45 detik lalu dapat kembali ke jalur yang sama.
- Bot mengingat ranjau yang dilihatnya dan mencari jalan memutar. Ranjau milik sendiri selalu diingat.
- Bot Easy dan RAZE masih kadang menabrak ranjau lawan.
- Terukur di v0.7.1 (40 match): 88 ranjau meledak, 77 sudah terlihat lebih dulu oleh korbannya, dan 33 milik sendiri.

**Keputusan bot** [Disepakati]
- Kejar dan serang menjadi satu keputusan: bertarung dengan satu lawan. Setiap gaya punya cara sendiri saat lawannya hilang dari pandangan. RAZE, SLICK, dan MAGPIE mengejar, sedangkan WARDEN menunggu.
- Bot baru berganti keputusan jika ada alasan jelas, misalnya HP menipis atau itemnya hilang.
- Terukur di v0.7.1: 6 sampai 11 keputusan per menit, dan sekitar seperempatnya bertahan kurang dari 2 detik. Yang paling sering adalah kejar ke serang, serta item ke keliling dan sebaliknya.

**EMBER dan MAGPIE** [Disepakati]
- Machine Gun 1,25 menjadi 1,45 per peluru (10 menjadi 11,6 per detik).
- MAGPIE menahan bidikannya lebih lama pada satu lawan. Ini belum dicoba.

Angka SLICK dan STINGER tidak diubah. [Disepakati]

Percobaan di salinan kode, 20 match per tingkat (selisih di bawah 10% bisa kebetulan):

| Percobaan | Hasil |
|---|---|
| Scattergun baru | RAZE menang 27% ke 54% di Normal, 36% ke 31% di Insane |
| WARDEN berhenti dan menembak, pergi saat lawan 28 m | Kerusakan 196 ke 224 (Normal) dan 274 ke 299 (Insane). Menang tetap 9 sampai 12% |
| Ditambah: sasaran dari persen HP (34 match per tingkat) | WARDEN menang rata-rata 17% |

Percobaan 30 Desember di salinan kode v0.7.1, 40 match per baris (Normal dan Insane):

| Percobaan | WARDEN menang | Kerusakan WARDEN |
|---|---|---|
| Tanpa perubahan | 14% | 226 |
| Railgun 120 m | 20% | 224 |
| Railgun memberi slow 1,2 detik | 7% | 223 |
| Berhenti dan menembak, sasaran dari persen HP | 28% | 270 |
| Sama, ditambah slow | 11% | 241 |
| Berhenti dan menembak, ditambah Scattergun baru | 18% | 265 |

| Percobaan (dengan WARDEN dan Scattergun baru) | MAGPIE menang | Kerusakan MAGPIE | Dari Machine Gun |
|---|---|---|---|
| Machine Gun sekarang | 17% | 237 | 106 |
| 11,5 per detik | 15% | 251 | 112 |
| 13 per detik | 16% | 262 | 135 |

## v0.7.3: special skill bot dan cara mengemudi

**Special skill bot** [Disepakati]

Terukur di v0.7.1 (40 match, Normal dan Insane):

| Skill | Kena sasaran |
|---|---|
| Sky Strike (WARDEN) | 21% |
| Venom Sting (SLICK) | 85% |
| Stampede (RAZE) | 28% |
| Bullet Storm (MAGPIE) | 8 dari 36 peluru, dan pusarannya memberi sekitar 2 dari paling banyak 18 kerusakan |

- **WARDEN:** `BotTricks._strike_spot` sekarang menarik garis lurus dari kecepatan lawan. Perkiraan baru memperhitungkan arah belokan, dinding dan jalan yang terbuka, serta tujuan yang masuk akal, misalnya Repair Kit untuk lawan yang terluka. Ia juga memilih saat lawan mudah ditebak: diam, tersangkut, atau di jalan sempit.
- **SLICK:** semprotannya sudah jarang meleset. Perkiraan dipakai untuk memilih saat yang tepat dan menaruh awan di jalur lawan.
- **RAZE:** Stampede hanya dapat berbelok sedikit, jadi arahnya harus benar sejak awal. RAZE menebak sisi yang akan dipilih lawan dari ruang kosong di kiri dan kanannya, dan menunggu saat lawan sulit menghindar: di lorong, dekat dinding, atau pelan.
- **MAGPIE:** mengaktifkan Bullet Storm saat lawan dekat dan sudah dibidik, menahan bidikan selama 3 detik, dan menempel dalam 6 m supaya pusarannya melukai. Juga dipakai sebagai perisai saat ditembak dari dekat.
- Bot hanya memakai yang dapat dilihat pemain: posisi, arah, dan kecepatan. Easy tidak menebak, dan tingkat lain dapat salah tebak. Semakin tinggi tingkatnya, semakin jarang salah.
- SLICK sudah sering menang, jadi hasil simulasinya diawasi.

**Mengemudi** [Disepakati]
- Bot memakai drift (sekarang 0%), mengerem sebelum tikungan juga di Normal, dan berkelok saat ditembak.

## v0.7.4: perapian kode

Merapikan kode game, tes, dan skrip tanpa mengubah cara bermain. [Disepakati]

## v0.8.0: driver 3D

Driver di lobby dengan pose masing-masing, di kokpit, dan wajahnya di HUD. High memakai model lengkap, Medium diringankan, Low paling ringan. Pemilik bermain di Medium. Acuan: `images/concept-0-7-0-drivers.jpg` dan `images/concept-0-7-0-poses.jpg`. Skrip awal ada di `tools/blender/concepts_drivers/`. [Disepakati]

## Nanti: ranked

Pemilik setuju lama match diatur lewat HP per mode. Angkanya (1,25 atau 1,5 kali) belum dipilih, dan dibahas bersama seluruh sistem ranked.

## Catatan kerja

- Simulasi bot: `godot --headless --path . --fixed-fps 60 res://tests/sim/bot_sim.tscn -- matches=20 seconds=180 level=insane seed=1`. Dengan 20 match hasil kemenangan masih goyang sekitar 10%, jadi pakai minimal dua seed.
- `bot_sim` belum mencatat ranjau yang mengenai korban, lama setiap keputusan, asal kerusakan, dan skill yang kena sasaran. Angka di atas berasal dari salinan kode. Tambahkan pencatatan itu di awal v0.7.2, supaya sebelum dan sesudah dapat dibandingkan.
- Kirim link pratinjau hanya setelah "pages build and deployment" di Actions selesai, sekitar 2 sampai 3 menit setelah tes lulus.
