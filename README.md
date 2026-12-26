# RUST BRAWL

Game pertarungan kendaraan 3D untuk browser, dibuat dengan Godot 4.8. Setiap lawan dikemudikan bot dengan kepribadian sendiri.

![Gambar konsep suasana match](docs/images/detail-match.jpg)

> Gambar di atas adalah gambar konsep, bukan tangkapan layar game.

![Tangkapan layar v0.3.0](docs/images/game-v0-3-0-cars.jpg)

> Gambar kedua adalah tangkapan layar game v0.3.0: pilihan mobil dan ketiga kemampuan khusus.

## Status

Versi saat ini: **v0.3.1**, tiga mobil dengan kemampuan khusus. Kemajuan terakhir ada di [docs/PROGRESS.md](docs/PROGRESS.md).

## Mainkan

Versi terbaru: https://babykokoro.github.io/rust-brawl/play/

## Menjalankan dari kode

1. Buka folder ini dengan Godot 4.8 (edisi standar), lalu tekan F5.
2. Menjalankan tes: `godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn`, lalu `res://tests/run_docks_tests.tscn`

## Dokumen

| Dokumen | Isi |
|---|---|
| [PRD](docs/PRD.md) | Tujuan, fitur, dan batas scope |
| [DESIGN](docs/DESIGN.md) | Aturan main, mobil, senjata, bot, map, dan tampilan |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | Susunan kode |
| [SCHEMA](docs/SCHEMA.md) | Bentuk data |
| [ART_BIBLE](docs/ART_BIBLE.md) | Standar visual minimal |
| [ASSET_PIPELINE](docs/ASSET_PIPELINE.md) | Cara aset dibuat dari Blender ke Godot |
| [ROADMAP](docs/ROADMAP.md) | Isi setiap versi |
| [TASKS](docs/TASKS.md) | Daftar tugas |
| [PROGRESS](docs/PROGRESS.md) | Status terakhir |
| [TEST_PLAN](docs/TEST_PLAN.md) | Cara pengujian |
| [RULES](docs/RULES.md) | Aturan kode dan kerja |
| [DECISIONS](docs/DECISIONS.md) | Keputusan dan alasannya |
| [CONTRIBUTING](CONTRIBUTING.md) | Alur branch, commit, dan PR |
| [CHANGELOG](CHANGELOG.md) | Riwayat versi |
