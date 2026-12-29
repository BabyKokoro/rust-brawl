# Rencana v0.7.3 sampai v0.8.0

Semua yang bertanda [Disepakati] sudah disetujui pemilik pada 29 dan 30 Desember 2026. Setiap versi dikerjakan di chat baru dan PR sendiri. Hapus bagian versi yang sudah selesai.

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
- `bot_sim` juga mencatat ranjau, keputusan, asal kerusakan, dan skill yang kena (`tests/sim/sim_log.gd`). Angka WARDEN goyang paling besar, jadi bandingkan juga kerusakan dan kill, bukan hanya kemenangan.
- Sudah dicoba untuk WARDEN dan tidak membantu: jarak tembak lebih jauh, slow, tempat dengan pandangan luas, berhenti lebih jauh (50 sampai 80 m), dan bertahan lebih lama saat HP menipis.
- Kirim link pratinjau hanya setelah "pages build and deployment" di Actions selesai, sekitar 2 sampai 3 menit setelah tes lulus.
