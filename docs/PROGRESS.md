# PROGRESS: RUST BRAWL

**Terakhir diperbarui:** 25 Desember 2026

## Status

v0.1.1 siap dicoba pemilik. Arena uji kini bersuasana pelabuhan dengan suara benturan per bahan. Arena ini tetap tempat uji. Map asli Sunset Docks dikerjakan di v0.4.0.

## Selesai

- Desain mobil, class, senjata, item, bot, mode, dan map pertama.
- Semua tampilan utama: lobby, pra-match, loading, garage, HUD, pause, hasil, mode menonton, settings, dan catatan update.
- Susunan kode dan bentuk data.

- v0.1.0: mengemudi, drift, turbo, lompatan, kamera, suara dasar, tiga tingkat grafis, dan alat uji FPS.

## Hasil tes v0.1.0

- 25 tes otomatis lulus. Top speed 110 km/jam dan turbo 145 km/jam sesuai desain.
- 8 mobil melaju 40 detik tanpa tersangkut.
- Build web terbuka di Chrome tanpa error.

### FPS di laptop acuan (diuji pemilik, v0.1.0, Chrome, 1309 x 644)

| Grafis | Mobil | Rata-rata | Paling lambat |
|---|---|---|---|
| Low | 1 | 60 | 57 |
| Low | 4 | 60 | 53 |
| Low | 8 | 60 | 53 |
| Medium | 1 | 60 | 51 |
| Medium | 4 | 24 | 0 |
| Medium | 8 | 60 | 50 |
| High | 4 | 60 | 56 |

Angka 60 adalah batas layar, jadi sisa tenaga sebenarnya belum diketahui. Medium dengan 4 mobil kemungkinan besar berhenti beberapa detik karena hal di luar game, sebab Medium dengan 8 mobil lancar. Penyebab pastinya belum dipastikan.

## Hasil tes v0.1.1

- 29 tes otomatis lulus, termasuk jarak titik muncul, jalur uji, dan suara benturan per bahan.
- Build web terbuka dan dapat dikemudikan di Chrome tanpa error.
- FPS dengan arena yang lebih padat **belum diuji** di laptop acuan.
- Suara benturan dibuat komputer dan belum pernah didengar oleh manusia. Pemilik perlu menilainya.

## Diketahui belum sempurna

- Bendera antena EMBER terlihat hitam dari beberapa arah.
- Suara masih buatan komputer. Rekaman asli menunggu berkas CC0 dari pemilik.
- Dokumen `tools/blender/` masih berupa skrip padat yang perlu dirapikan sebelum v1.0.0.

## Menunggu pemilik

- Hasil uji FPS v0.1.1 di laptop acuan.
- Berkas suara CC0: benturan, mesin, dan decit ban.
- Merge PR #1, lalu PR #2.
