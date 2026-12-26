# ART BIBLE: RUST BRAWL

- **Versi dokumen:** 0.2
- **Acuan gambar:** [`detail-match.jpg`](images/detail-match.jpg) (suasana match), [`detail-obstacle.jpg`](images/detail-obstacle.jpg) (komponen arena), [`detail-mobil.jpg`](images/detail-mobil.jpg) (mobil), dan [`map-sunset-docks.jpg`](images/map-sunset-docks.jpg) (map)
- **Acuan aturan:** DESIGN.md bagian 12, ARCHITECTURE.md bagian 6

## 0. Standar minimal [Disepakati]

Semua konten baru (mobil, map, rintangan, item, dan tampilan) wajib memiliki tingkat detail minimal setara gambar acuan. Konten yang belum setara tidak digabung ke `main`.

Ketajaman v0.4.2 disetujui pemilik sebagai patokan untuk pembaruan berikutnya: meriam dengan bentuk yang berbeda dan bagian yang dapat dikenali ([`game-v0-4-2-guns.jpg`](images/game-v0-4-2-guns.jpg)), laut ([`game-v0-4-2-sea.jpg`](images/game-v0-4-2-sea.jpg)), serta gambar dan HUD ([`game-v0-4-2-hud.jpg`](images/game-v0-4-2-hud.jpg)).

Pemeriksaan sebelum disetujui:

1. Memiliki ketiga lapis detail di bagian 1.
2. Memenuhi daftar detail wajib di bagian 3.
3. Dibandingkan berdampingan dengan gambar acuan.
4. Tetap memenuhi anggaran performa di ARCHITECTURE.md.

## 1. Arah umum

Stylized dengan detail padat. Bentuk besar tetap sederhana dan mudah dikenali dari jauh, sedangkan permukaannya kaya saat dilihat dari dekat: karat, goresan, baut, tulisan, dan debu.

Tiga lapis detail yang wajib dimiliki setiap objek:

| Lapis | Terlihat dari | Contoh |
|---|---|---|
| Bentuk utama | Lebih dari 40 m | Siluet kontainer, derek, ramp |
| Bentuk kedua | 10 sampai 40 m | Rangka, pintu, tuas, garis peringatan |
| Permukaan | Kurang dari 10 m | Karat, goresan, baut, nomor, noda |

## 2. Permukaan

Setiap material cat memakai urutan yang sama:

1. Warna dasar dengan gradasi, lebih gelap di bawah.
2. Bercak warna seperti sapuan kuas.
3. Aliran karat vertikal.
4. Goresan tipis dan cat terkelupas.
5. Tepi yang lebih terang karena sering terbentur.
6. Garis luar gelap tipis.

## 3. Daftar detail wajib per objek

| Objek | Detail wajib |
|---|---|
| Kontainer | Dinding bergelombang, rangka, siku pengunci, pintu dengan batang dan tuas, engsel, nama perusahaan fiktif, nomor, tanda bahaya |
| Pembatas beton | Papan merah-putih, reflektor, lubang angkat, retak |
| Drum | Cincin logam, tutup, label bahaya, penyok |
| Ramp | Pelat bergerigi, rangka penyangga, baut, garis kuning-hitam |
| Peti dan palet | Papan kayu terpisah, penguat silang, paku, tulisan |
| Ban | Alur tapak, bibir ban, tumpukan tidak rata |
| Derek | Rangka silang, tangga, kabin kaca, kabel, roda, lampu merah |
| Titik item | Alas logam, cincin cahaya, model item 3D yang berputar, sorot cahaya. Tanpa bingkai sudut |
| Lantai | Sambungan pelat beton, retak, genangan, noda oli, bekas ban, garis cat pudar, penutup saluran |
| Gedung latar | Jendela menyala acak, atap, antena, lampu merah |
| Mobil | Sambungan panel, baut, nomor, pelat nama, lampu, knalpot, goresan |

## 4. Efek

| Efek | Bentuk |
|---|---|
| Ledakan | Inti kuning, tepi merah gelap, percikan, serpihan, asap bergumpal |
| Tembakan | Peluru bercahaya dengan ekor, kilatan di laras, percikan saat mengenai logam |
| Turbo | Inti putih dengan luar biru |
| Kerusakan mobil | Asap tipis, lalu api kecil, lalu panel terlepas |

## 5. Pencahayaan Sunset Docks

- Matahari rendah dari belakang arena, menghasilkan bayangan panjang dan tepi mobil yang menyala.
- Cahaya isi hangat dari arah kamera agar mobil tidak terlalu gelap.
- Lampu dermaga menyala kuning.
- Merah muda dari kiri dan biru dari kanan sebagai ciri RUST BRAWL.

## 6. Keterbacaan saat bertarung

Detail tidak boleh mengalahkan informasi penting:

1. Mobil lebih terang dan lebih jenuh daripada lantai dan rintangan.
2. Item selalu bercahaya dan memiliki warna sendiri.
3. Mine berkedip, dan tidak pernah berwarna sama dengan noda lantai.
4. Serpihan kecil tidak memiliki tabrakan dan tidak menyerupai item.

## 7. Cara membawa detail ini ke dalam game

Gambar acuan dirender di Blender, sedangkan game harus lancar di browser. Detailnya dipindahkan dengan cara berikut:

| Detail | Cara di game |
|---|---|
| Baut, gelombang, batang pintu, retak | Dibakar menjadi tekstur kedalaman (normal map) |
| Karat, goresan, noda, tepi terkelupas | Dibakar menjadi satu tekstur warna |
| Bentuk besar dan siluet | Tetap model 3D |
| Bayangan objek diam | Dibakar ke tekstur cahaya |
| Tulisan dan tanda | Satu lembar tekstur bersama untuk seluruh map |
| Kontainer yang sama | Digambar berulang sekaligus (instancing) |
| Genangan | Pantulan sederhana dari satu gambar langit |
| Objek jauh | Versi ringan otomatis |

Pembakaran tekstur dan cahaya dilakukan sekali di tahap pembuatan, dengan kualitas tertinggi walaupun prosesnya lama. Pemain tidak ikut menunggu proses ini.

Ukuran tekstur awal: mobil 2048, rintangan besar 1024, rintangan kecil 512. Ukuran ini untuk High. Medium dan Low memakai setengahnya, supaya hemat memori di laptop dengan GPU terintegrasi.

Target kemiripan: pada kualitas High, tampilan game harus jelas mewakili gambar acuan, walaupun pantulan dan cahaya lunaknya lebih sederhana. Kemiripan ini diperiksa dengan membandingkan screenshot game dan gambar acuan di setiap versi.
