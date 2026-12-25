# Changelog

Catatan perubahan setiap versi. Aturan nomor versi ada di [docs/ROADMAP.md](docs/ROADMAP.md).

## v0.1.4: Always up to date

Diperbaiki:

- Browser kadang tetap menampilkan versi lama walau sudah dimuat ulang. Game kini memeriksa versi terbaru setiap dibuka dan memperbarui diri sendiri.
- Suara menabrak kontainer lebih pelan dan lebih berat, tidak lagi nyaring. Bunyi serpihan logam jauh lebih halus.

Baru:

- Nomor versi tampil di pojok kiri atas saat mengemudi.
- Tulisan CAR IS FREE muncul setelah tombol R berhasil.

## v0.1.3: Room to fight

Diubah:

- Arena disusun ulang. Setiap sudut kini berbeda: gudang berbaris, halaman dengan dinding miring, lapangan drift, dan gang dengan gerbang kontainer.
- Lorong antar kontainer minimal 7 meter. Jumlah kontainer turun dari 227 menjadi 104.
- Tombol R tidak lagi memindahkan mobil ke titik awal. Tahan R selama 1 detik saat mobil hampir berhenti untuk melepaskan mobil di dekat posisinya. Jeda pemakaian 5 detik.
- Mobil yang jatuh dari arena kembali ke titik aman terakhir, bukan ke titik awal.
- Suara drum lebih pelan dan tidak nyaring.
- Kursor disembunyikan saat mengemudi dan muncul lagi di menu.

## v0.1.2: Real sounds

Baru:

- Suara mesin, decit ban, dan semua benturan kini berasal dari rekaman asli.
- Setiap bahan memiliki 4 variasi benturan, ditambah 6 suara serpihan logam untuk tabrakan keras.

## v0.1.1: Harbor

Baru:

- Arena uji menjadi pelabuhan: 227 kontainer, empat lapangan kontainer dengan lorong, derek besar yang dapat dilewati, lampu, palet, dan tiang tambat.
- Suara benturan berbeda untuk logam, beton, kayu, drum, ban, dan mobil. Setiap bahan punya beberapa variasi.

Diperbaiki:

- Huruf di sisi kontainer kini berwarna rata.
- Uji FPS mengulang sendiri jika game sempat berhenti lama, dan kini memakai sampai 12 mobil.

## v0.1.0: First drive

Baru:

- EMBER dapat dikemudikan: gas, rem, mundur, drift, dan turbo.
- Arena uji 120 x 120 m dengan ramp, kontainer, dan latar kota senja.
- Tiga tingkat grafis: Low, Medium, dan High.
- Alat uji FPS otomatis dengan 1, 4, dan 8 mobil.
- Suara dasar mesin, ban, turbo, dan benturan.
- Tes otomatis dan build web di GitHub Actions.
- Dokumen proyek, aturan kerja, dan gambar acuan.
