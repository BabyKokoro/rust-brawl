# Masukan pemilik setelah v0.7.0

Dicatat 2026-12-29. Isi "Usulan" **belum disetujui**. Hapus file ini setelah semua butir pindah ke TASKS dan DECISIONS.

Sudah pasti: lobby, pilihan mode, dan garage cocok. FPS di Medium 35 sampai 60. Adik Aibek Nurlan dan penyabotase Dex Calloway perempuan, jadi teks "brother" di `data/drivers.json` perlu diubah.

Angka di bawah dari 8 match per tingkat dengan kode v0.7.0.

| Masukan | Temuan | Usulan |
|---|---|---|
| WARDEN sangat kurang, RAZE butuh buff, SLICK dan MAGPIE jago | WARDEN menghabiskan 40% waktu untuk kabur, dan diam hanya 3%. Kodenya selalu merayap 9 sampai 18 km/h dan pindah setelah 3 tembakan | WARDEN berhenti di jarak pas dan menembak sampai lawan benar-benar mendekat |
| RAZE | `_ram` mengejar titik paling jauh 0,8 detik di depan sasaran, mudah dihindari pemain | Memotong jalur, bukan mengikuti dari belakang. Angka mobil diubah hanya jika masih kurang |
| Crosshair tersangkut di tepi | Kursor asli tetap berjalan melewati batas crosshair dan dapat keluar dari jendela | Kursor dikunci di dalam game dan crosshair punya posisi sendiri. Tombol fullscreen |
| Dua item lagi | Sekarang satu slot | Dua slot. Bot memilih item sesuai keadaan |
| Bot terabas terus | Drift 0% di semua bot. Gas penuh sekitar 50%, rem 12%. Rencana tikungan hanya ada di Hard dan Insane | Bot memakai drift, mengerem sebelum tikungan, dan berkelok saat ditembak |
| Bot penuh tetap ke item | 11 sampai 26% dari waktu slotnya penuh. Pilihan item sudah benar, tetapi saat berkeliling tujuannya selalu alas item (`_next_stop`) | Saat penuh, berkeliling ke tempat lain |
| Bot tidak mengambil item melayang | Kode melewati semua alas dengan `height` di atas 0. Di Sunset Docks ada satu, di (69, 66) | Bot belajar melompat dengan turbo |
| Skill di klik kanan, item di F | Klik kanan sekarang juga membatalkan bidikan F | Tahan klik kanan untuk mengarahkan, F membatalkan, Q atau roda mouse mengganti item |
| Info saat menonton | Kartu tidak menampilkan item dan meteran | Kartu menampilkan item dan meteran kemampuan |
| Perapian kode | ROADMAP menaruh perapian besar di v1.0.0 | Satu versi khusus sebelum driver 3D |

Usulan urutan: v0.7.1 kontrol dan item, v0.7.2 bot, v0.7.3 perapian kode, v0.8.0 driver 3D.
