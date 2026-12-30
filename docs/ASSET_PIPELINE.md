# ASSET PIPELINE: RUST BRAWL

## 1. Alur

1. Bentuk dan material dibuat dengan skrip Python Blender di `tools/blender/`.
2. Material yang rumit (karat, goresan, gradasi, tepi terang) dibakar menjadi tekstur.
3. Model diekspor sebagai `.glb` ke `assets/models/`.
4. Godot mengimpor model, lalu ukuran dan jumlah segitiganya diperiksa terhadap batas di ARCHITECTURE.md.
5. Hasil di dalam game dibandingkan dengan gambar acuan di `docs/images/`.

Isi `tools/blender/`:

| Berkas | Isi |
|---|---|
| `kit.py` | Alat bersama: warna, cat, dan pembuat bentuk |
| `ember.py`, `ironhorn.py`, `stinger.py`, `talon.py` | Satu mobil per berkas |
| `car_parts.py`, `exhausts.py`, `guns.py` | Bagian yang dipakai setiap mobil, knalpot, dan meriam |
| `props.py`, `docks.py`, `harbour.py`, `items.py` | Benda umum, tanah dan bangunan Sunset Docks, isi pelabuhan, dan item |
| `baking.py`, `bake.py` | Membakar tekstur dan menyimpan model: `python3 tools/blender/bake.py ember_gun 512` |
| `bake_all.sh` | Membuat ulang semua model, sekitar satu jam |
| `skyline.py`, `logo.py`, `icons.py` | Kota di latar belakang dan logo |
| `concepts_marksman.py` | Konsep VOLTFIN dan MIRAGE |

Pembakaran boleh memakan waktu lama, karena hanya dilakukan sekali saat pembuatan.

## 2. Aturan model

- 1 satuan sama dengan 1 meter. Bagian depan mobil menghadap -Z di Godot.
- Titik pusat mobil berada di tanah, tepat di tengah.
- Roda adalah model terpisah agar dapat berputar.
- Nama file `snake_case`, misalnya `ember_body.glb`.

## 3. Suara

- Format `.ogg` untuk musik dan suara panjang, `.wav` untuk efek pendek.
- Efek ruang dimasukkan ke berkasnya, karena efek langsung di versi web terbatas.

## 4. Lisensi

Setiap aset dari luar dicatat di `assets/CREDITS.md`: nama, pembuat, tautan, lisensi, dan tanggal diambil.
