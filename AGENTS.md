# Instruksi untuk agen AI

Baca file ini di awal setiap sesi, lalu [docs/PROGRESS.md](docs/PROGRESS.md) dan tugas aktif di [docs/TASKS.md](docs/TASKS.md).

## Tentang proyek

RUST BRAWL adalah game pertarungan kendaraan 3D untuk browser. Engine: Godot 4.8, GDScript, renderer Compatibility. Pemilik proyek (BabyKokoro) memutuskan desain dan melakukan merge.

## Bahasa

- Berbicara dengan pemilik dan menulis dokumen: bahasa Indonesia yang sederhana. Pemilik masih awam dengan Git dan Godot.
- Teks di dalam game, nama file, kode, dan pesan commit: bahasa Inggris.

## Urutan kerja setiap sesi

1. Ambil satu tugas dari `docs/TASKS.md`. Jangan mengerjakan hal di luar tugas itu.
2. Konsep mobil, map, bot, atau tampilan baru: diskusikan dulu, tunjukkan 2 sampai 3 sketsa, tunggu pilihan pemilik.
3. Kerjakan di branch terpisah.
4. Jalankan tes yang sesuai di `docs/TEST_PLAN.md`.
5. Buat pratinjau: screenshot dari game yang benar-benar berjalan. Beri label jelas jika gambar hanya konsep.
6. Perbarui `docs/PROGRESS.md`, `docs/TASKS.md`, dan `CHANGELOG.md` di branch yang sama.
7. Commit, push, lalu siapkan PR. Jangan pernah merge atau push langsung ke `main`.

Ide baru di tengah sesi dicatat di bagian Ide pada `docs/TASKS.md`.

## Aturan yang paling sering dilanggar

- Tingkat detail visual tidak boleh di bawah [docs/ART_BIBLE.md](docs/ART_BIBLE.md).
- Angka permainan tidak ditulis di kode, tetapi di `data/`.
- Bot tidak boleh mendapat informasi atau kekuatan yang tidak dimiliki pemain.
- Jangan menyebut hasil tes, FPS, atau fitur yang belum benar-benar diperiksa.

Aturan lengkap ada di [docs/RULES.md](docs/RULES.md).
