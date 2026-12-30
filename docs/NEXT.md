# Rencana v0.8.0

Semua yang bertanda [Disepakati] sudah disetujui pemilik pada 29 dan 30 Desember 2026. Setiap versi dikerjakan di chat baru dan PR sendiri. Hapus bagian versi yang sudah selesai.

## v0.8.0: driver bergambar dan identitas mobil

- Driver tampil sebagai gambar, bukan model 3D di dalam game. Gambarnya dirender dari model yang sudah ada, dan bisa diganti ilustrasi nanti. [Disepakati]
- Tempatnya: lobby, garage dengan cerita yang lebih panjang, ucapan saat match, dan layar hasil. [Diusulkan]
- Setiap mobil punya pelat nama di belakang, seperti EMBER dan TALON. IRONHORN dan STINGER belum punya. [Disepakati]
- Nomor di samping setiap mobil bergaya angka EMBER: putih di atas pelat baja. EMBER 07, IRONHORN 02, STINGER 09, TALON 21. [Disepakati]
- Nama dan nomor harus terbaca di dalam game. Di layar kecil, pelat EMBER yang sekarang masih kabur.

Sketsa yang menunggu pilihan pemilik: `images/concept-0-8-0-lobby.jpg` (A atau B), `images/concept-0-8-0-match.jpg` (A atau B), dan `images/concept-0-8-0-identity.jpg`. Skrip gambar setengah badan ada di `tools/blender/concepts_drivers/half.py`.

## Nanti: ranked

Pemilik setuju lama match diatur lewat HP per mode. Angkanya (1,25 atau 1,5 kali) belum dipilih, dan dibahas bersama seluruh sistem ranked.

## Catatan kerja

- Setelah merapikan kode, jalankan `tests/sim/fingerprint.tscn -- seconds=120 fights=8` sebelum dan sesudah. Angkanya harus sama persis. Perubahan cara bermain memang mengubahnya.
- `bot_sim` tidak bisa diulang persis walau seed sama, karena suara memakai waktu nyata. Untuk membuktikan "tidak berubah", pakai sidik jari di atas.
- Simulasi bot: `godot --headless --path . --fixed-fps 60 res://tests/sim/bot_sim.tscn -- matches=20 seconds=180 level=insane seed=1`. Dengan 20 match hasil kemenangan masih goyang sekitar 10%, jadi pakai minimal dua seed.
- `bot_sim` juga mencatat ranjau, keputusan, asal kerusakan, dan skill yang kena (`tests/sim/sim_log.gd`). Angka WARDEN goyang paling besar, jadi bandingkan juga kerusakan dan kill, bukan hanya kemenangan.
- `tests/sim/sniper_duel.tscn` mengukur WARDEN melawan RAZE saja. Itu jauh lebih cepat dan lebih jelas daripada match penuh saat menyetel cara WARDEN menjaga jarak.
- WARDEN yang pergi terlalu awal (`leave_time` 3) hampir tidak pernah menang, karena ia terus kabur dan tidak menembak.
- Sudah dicoba untuk WARDEN dan tidak membantu: jarak tembak lebih jauh, slow, tempat dengan pandangan luas, berhenti lebih jauh (50 sampai 80 m), dan bertahan lebih lama saat HP menipis.
- Kirim link pratinjau hanya setelah "pages build and deployment" di Actions selesai, sekitar 2 sampai 3 menit setelah tes lulus.
