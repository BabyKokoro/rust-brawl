# Rencana v0.8.1

Semua yang bertanda [Disepakati] sudah disetujui pemilik pada 29 dan 30 Desember 2026. Setiap versi dikerjakan di chat baru dan PR sendiri. Hapus bagian versi yang sudah selesai.

## v0.8.1: settings, musik, dan suara

- Settings lengkap, termasuk volume musik dan suara. Rinciannya belum dibahas.
- Suara driver (voice over) untuk panel ucapan: pemilik menginginkannya, waktunya belum ditentukan. Ada 75 ucapan di `data/bots.json`. Sinyal `Match.spoke` sudah membawa mobil, teks, dan jenis ucapan, jadi suara tinggal ditambahkan di sana.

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
- Tampilan game bisa dilihat tanpa browser: `DISPLAY=:7 godot --path . --rendering-driver opengl3 --audio-driver Dummy <scene>` di atas Xvfb, lalu simpan gambar viewport. Lebih cepat daripada build web, tetapi build web tetap diperiksa sebelum PR.
- Kirim link pratinjau hanya setelah "pages build and deployment" di Actions selesai, sekitar 2 sampai 3 menit setelah tes lulus.
