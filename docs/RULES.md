# RULES: RUST BRAWL

## 1. Kode

- GDScript dengan tipe yang ditulis jelas (`var speed: float`).
- Nama file dan variabel `snake_case`, nama kelas `PascalCase`, konstanta `UPPER_CASE`.
- Satu skrip untuk satu tanggung jawab. Skrip di atas 300 baris perlu dipecah.
- Fungsi pendek dan bernama jelas. Komentar menjelaskan alasan, bukan mengulang kode.
- Tidak ada angka permainan di dalam kode. Semuanya berasal dari `data/`.
- Komunikasi antarsistem memakai sinyal. HUD dan suara tidak mengubah keadaan permainan.
- Tidak ada `print` yang tertinggal di versi rilis.

## 2. Scope

- Satu PR untuk satu tujuan.
- Fitur di luar versi aktif di ROADMAP.md tidak dikerjakan tanpa persetujuan pemilik.
- Perubahan pada keputusan yang bertanda [Disepakati] harus ditanyakan dulu.

## 3. Performa

- Batas di ARCHITECTURE.md bagian 6 wajib dipatuhi.
- Perubahan yang berpotensi berat diuji FPS sebelum dan sesudah.
- Klaim FPS selalu menyebut perangkat tempat pengujiannya.

## 4. Aset

- Tingkat detail minimal mengikuti ART_BIBLE.md.
- Hanya aset buatan sendiri atau berlisensi bebas. Sumber dan lisensi dicatat di `assets/CREDITS.md`.
- Tidak memakai nama, logo, karakter, atau suara dari game dan merek lain.

## 5. Keamanan

- Tidak ada password, token, atau data pribadi di dalam repo. Repo dan isinya dapat dilihat orang lain jika bersifat publik.
- Plugin tambahan hanya dipakai jika benar-benar perlu, dan alasannya dicatat di DECISIONS.md.

## 6. Kejujuran laporan

- Gambar konsep dan screenshot game selalu dibedakan.
- Tes yang gagal atau belum dijalankan ditulis apa adanya.

## 7. Web dan PWA

Semua aplikasi pemilik di GitHub Pages berbagi satu alamat, sehingga penyimpanannya juga bersama.

- Nama cache dan kunci `localStorage` diawali `rust-brawl-`. Game hanya menghapus cache miliknya sendiri.
- Tidak memakai `localStorage.clear()` dan tidak menyarankan "hapus data situs".
- `scope` di manifest adalah `./`. `id` tidak ditulis, sehingga identitasnya `/rust-brawl/play/index.html`. Jangan menambah atau mengubah `id` tanpa bertanya, karena aplikasi yang sudah terpasang akan dianggap aplikasi baru.
- `user://` milik Godot di web memakai penyimpanan bersama. Pengaturan dan data simpanan nanti disimpan di `localStorage` dengan awalan `rust-brawl-`.
