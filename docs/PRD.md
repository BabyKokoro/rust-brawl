# PRD: RUST BRAWL

- **Judul game:** RUST BRAWL (cek merek dagang belum dilakukan)
- **Versi dokumen:** 1.2 (disetujui, kecuali bagian bertanda Usulan)
- **Tanggal:** 25 Desember 2026

Keterangan status: **[Disepakati]** berasal dari jawaban pemilik proyek. **[Usulan]** masih perlu disetujui.

## 1. Ringkasan

Game pertarungan kendaraan 3D yang dimainkan di browser laptop atau PC dan dapat dipasang sebagai aplikasi (PWA). Pemain bertarung di arena melawan bot yang memiliki kepribadian berbeda. Dunia, karakter, nama, dan mobil dibuat orisinal.

## 2. Tujuan

1. Pertarungan terasa seru dalam 3 sampai 5 menit per pertandingan. [Usulan]
2. Bot terasa hidup: dapat dikenali dari cara bermainnya, bukan hanya dari namanya. [Disepakati]
3. Tampilan 3D konsisten dan bagus, tetapi tetap lancar di browser. [Disepakati]
4. Struktur proyek siap dikembangkan ke ponsel, campaign, turnamen, dan shop. [Disepakati]

## 3. Platform dan teknologi

| Hal | Keputusan | Status |
|---|---|---|
| Engine | Godot 4 | Disepakati |
| Platform awal | PWA di laptop/PC | Disepakati |
| Platform lanjutan | Ponsel | Disepakati |
| Bahasa kode | GDScript (C# belum bisa diekspor ke web di Godot 4) | Usulan |
| Renderer | Compatibility / WebGL 2 (satu-satunya pilihan untuk web) | Batasan teknis |
| Ekspor web | Single-thread, agar hosting sederhana | Usulan |
| Pembuatan aset | Blender, diekspor sebagai glTF (.glb) | Usulan |
| Library web 3D (Three.js) | Tidak dipakai, karena Godot sudah memiliki renderer sendiri | Usulan |
| Hosting uji coba | GitHub Pages | Usulan |
| Gaya visual | Stylized, suasana senja | Disepakati |

## 4. Scope

### 4.1 Versi pertama (MVP)

- 1 map ukuran S: Sunset Docks, 240 x 240 m, maksimal 4 mobil.
- 3 mobil dari 3 class: EMBER (Brawler), IRONHORN (Bulwark), STINGER (Striker). Masing-masing memiliki 1 kemampuan khusus dengan sistem meteran.
- 3 senjata bawaan, satu untuk tiap mobil: Machine Gun, Scattergun, dan Pulse Blaster.
- 3 senjata dari item di map: Homing Missile, Mine, dan Heavy Rocket, dengan 1 slot per mobil.
- 2 item pendukung: Repair Kit dan Turbo Cell.
- Item muncul di titik tetap dengan isi acak.
- 4 karakter bot: RAZE, SLICK, WARDEN, dan MAGPIE.
- 2 mode Casual: Last Car Standing dan Deathmatch.
- 4 tingkat difficulty: Easy, Normal, Hard, Insane.
- Pilihan pengemudi di pra-match: **Player** atau **AI**.
- Bot lawan dipilih acak dan dapat diganti.
- Pemain dapat membuat nama sendiri.
- Pop-up catatan update yang muncul sekali per versi, dan menu riwayat patch.
- Settings untuk grafik, kontrol, suara, dan gameplay.
- Musik dan efek suara lengkap.
- Loading screen berisi map, bar kemajuan, dan tips.
- Posisi awal mobil diacak di setiap match.
- Lobby, pra-match, garage, HUD, pause, layar hasil, dan settings.
- Kontrol keyboard dan mouse.
- Semua teks di dalam game berbahasa Inggris.

Karena ada 4 mobil di map tetapi hanya 3 model, satu model dapat muncul dua kali dengan warna berbeda.

### 4.2 Setelah MVP

Pembagian isi per nomor versi ada di ROADMAP.md.

Pilihan pengemudi Player atau AI berlaku di semua mode, termasuk mode yang ditambahkan nanti. [Disepakati]

Ukuran map: S maksimal 4 mobil, M maksimal 6, L dan XL maksimal 8, dengan XL lebih luas dari L. [Disepakati]

### 4.3 Kandidat mode lain [Usulan]

- **Survival:** bertahan dari gelombang musuh yang makin sulit.
- **King of the Hill:** menguasai zona untuk mengumpulkan poin.
- **Boss Battle:** beberapa mobil melawan satu kendaraan raksasa.
- **Capture the Flag:** dua tim berebut bendera.

### 4.4 Di luar scope saat ini

- Multiplayer online.
- Pembayaran dengan uang sungguhan.
- Akun pemain dan server.
- Karakter, nama, logo, atau aset dari game lain.

## 5. Kebutuhan fungsional MVP

| ID | Kebutuhan | Kriteria selesai |
|---|---|---|
| F-01 | Mobil dapat maju, mundur, belok, rem, drift, dan turbo | Mobil dapat mengelilingi arena dan pulih sendiri jika terbalik |
| F-02 | Kamera mengikuti mobil | Kamera tidak menembus dinding saat uji keliling arena |
| F-03 | 3 senjata bawaan dan 3 senjata item | Setiap senjata punya fungsi berbeda, aturan amunisi, dan efek suara |
| F-04 | 1 kemampuan khusus per mobil | Aktif hanya saat meteran penuh, dengan indikator di HUD dan tanda peringatan |
| F-05 | HP, armor, kerusakan, dan kehancuran | Mobil hancur saat HP habis, lalu tersingkir atau respawn sesuai mode |
| F-06 | Item di arena | Item muncul kembali di titik tetap dengan isi acak, dan selalu ada minimal 1 Repair Kit |
| F-07 | 4 bot berkepribadian dan 4 tingkat difficulty | Lihat bagian 6 |
| F-08 | Last Car Standing dan Deathmatch | Pertandingan selalu berakhir dengan pemenang atau seri sesuai aturan mode |
| F-09 | Pilihan pengemudi Player atau AI sebelum pertandingan | Jika memilih AI, pertandingan selesai tanpa input pemain dan kamera dapat berpindah antarmobil |
| F-10 | Menu, HUD, dan layar hasil | Semua layar dapat dicapai tanpa jalan buntu |
| F-12 | Settings | Setiap pengaturan berfungsi, tersimpan, dan dapat dikembalikan ke bawaan |
| F-13 | Suara | Setiap aksi penting memiliki suara, dan volume tiap kelompok dapat diatur |
| F-14 | Catatan update | Pop-up muncul tepat sekali untuk setiap versi baru |
| F-15 | Loading screen dan posisi awal acak | Bar mencapai 100% tepat saat match siap, dan posisi awal berbeda antarmatch |
| F-11 | PWA | Dapat dipasang dan dibuka dari browser berbasis Chromium |

## 6. Bot yang terasa hidup

| Kepribadian | Gaya bermain |
|---|---|
| RAZE (Agresif) | Mengejar musuh terdekat, suka menabrak, jarang mundur |
| SLICK (Licik) | Mengincar musuh yang lemah, memasang jebakan, menyerang dari belakang |
| WARDEN (Hati-hati) | Menjaga jarak, berlindung, dan mundur lebih awal untuk mencari Repair Kit |
| MAGPIE (Pengumpul) | Mengutamakan item, lalu bertarung saat amunisinya penuh |

Setiap karakter wajib memiliki kelebihan dan kekurangan yang sepadan. [Disepakati]

Perilaku yang dimiliki semua bot:

- Mengingat siapa yang menyerangnya dan dapat menyimpan dendam.
- Memiliki waktu reaksi dan dapat meleset, sehingga terasa manusiawi.
- Mundur atau mencari perbaikan saat HP rendah, sesuai kepribadiannya.
- Menyerang bot lain, tidak hanya pemain.
- Tidak curang: tidak melihat menembus dinding dan tidak mendapat amunisi gratis.

Kriteria uji:

- 100 pertandingan simulasi bot vs bot selesai tanpa error.
- Tidak ada bot yang tersangkut lebih dari 5 detik.
- Tidak ada kepribadian yang menang lebih dari 50% pertandingan.

## 7. Kebutuhan nonfungsional [Usulan]

- Laptop acuan: AMD Ryzen 3 3250U (2 inti, 4 thread), GPU terintegrasi AMD Radeon Graphics, RAM 12 GB (9,9 GB dapat dipakai Windows), SSD.
- Target sementara di laptop acuan dengan 4 kendaraan pada 1280 x 720: kualitas Low dan Medium stabil di 60 FPS. Dasarnya adalah uji v0.1.0, yang mencapai batas 60 FPS sampai 8 mobil. Uji itu belum memuat bot, senjata, dan ledakan, sehingga target ditinjau lagi di v0.2.0 dan v0.3.0.
- Memori tab browser maksimal 800 MB, karena RAM yang tersisa di laptop acuan sekitar 1,8 GB saat diperiksa.
- Angka di atas diuji di v0.1.0, lalu ditetapkan.
- Ukuran unduhan awal maksimal 100 MB.
- Data mobil, senjata, bot, dan arena disimpan terpisah dari kode agar konten baru mudah ditambahkan.
- Setiap aset memiliki catatan sumber dan lisensi.

## 8. Input dan output

### 8.1 Di dalam game

| Input | Proses | Output |
|---|---|---|
| Kontrol pemain | Fisika kendaraan dan senjata | Gerakan, serangan, efek |
| Kondisi arena yang dilihat bot | Keputusan sesuai kepribadian | Kontrol kendaraan bot |
| Data mobil, senjata, dan arena | Pemuatan pertandingan | Arena siap dimainkan |
| Hasil pertandingan | Perhitungan skor | Layar hasil dan data tersimpan |

### 8.2 Setiap sesi pengerjaan

| Input | Output |
|---|---|
| Satu tugas dari TASKS.md | Kode atau aset untuk tugas itu saja |
| Dokumen terkait | Hasil tes |
| Kriteria selesai | Pratinjau (screenshot atau build web) |
| Status dari PROGRESS.md | PROGRESS.md yang diperbarui |

Konsep mobil, map, bot, dan tampilan selalu didiskusikan dulu, dilanjutkan 2 sampai 3 sketsa, sebelum versi akhirnya dibuat. [Disepakati]

Ide baru di tengah sesi dicatat di TASKS.md dan tidak langsung dikerjakan.

## 9. Diagram alir

### 9.1 Alur game

```mermaid
flowchart TD
    A["Menu utama"] --> B["Pilih mode"]
    B --> C["Pilih map, jumlah mobil, dan difficulty"]
    C --> D{"Siapa pengemudinya?"}
    D -->|"Player"| P["Kita mengemudi"]
    D -->|"AI"| Q["Bot mengemudi, kita menonton"]
    P --> E["Pertandingan"]
    Q --> E
    E --> F{"Syarat menang terpenuhi atau waktu habis?"}
    F -->|"Belum"| E
    F -->|"Ya"| G["Layar hasil"]
    G -->|"Main lagi"| E
    G -->|"Kembali"| A
```

### 9.2 Alur keputusan bot

```mermaid
flowchart TD
    A["Amati sekitar"] --> B{"HP rendah?"}
    B -->|"Ya"| C["Mundur atau cari perbaikan"]
    B -->|"Tidak"| D{"Ada target?"}
    D -->|"Tidak"| E["Jelajahi arena dan ambil item"]
    D -->|"Ya"| F["Pilih serangan sesuai kepribadian"]
    C --> G["Kemudikan mobil"]
    E --> G
    F --> G
    G --> A
```

### 9.3 Alur pengerjaan [Disepakati]

```mermaid
flowchart TD
    A["Claude: baca tugas dan kriteria"] --> B["Claude: buat pratinjau"]
    B --> C{"Pemilik setuju?"}
    C -->|"Revisi"| B
    C -->|"Ya"| D["Claude: kerjakan di branch"]
    D --> E{"Tes lulus?"}
    E -->|"Tidak"| D
    E -->|"Ya"| F["Claude: commit, push, buka PR"]
    F --> G{"Pemilik mencoba build"}
    G -->|"Revisi"| D
    G -->|"Setuju"| H["Pemilik: merge ke main"]
    H --> I["Claude: perbarui PROGRESS.md"]
```

## 10. Risiko

| Risiko | Penanganan |
|---|---|
| Grafis di web lebih terbatas daripada versi desktop | Gaya stylized dan pengujian di browser sejak tahap awal |
| 8 mobil terlalu berat untuk browser | Uji FPS dengan 4, 6, 8, dan 10 mobil sebelum v2.0.0 |
| Scope membesar | Fitur baru masuk tahap lanjutan, MVP tidak berubah tanpa persetujuan |
| Mengemudi terasa tidak enak | Kendaraan dibuat dan dicoba lebih dulu, sebelum grafis akhir |

## 11. Keputusan yang masih terbuka

1. Hasil uji FPS di laptop acuan, memakai tombol uji di v0.1.0. Hasil ini juga menentukan apakah match 8 mobil realistis.
2. Cek merek dagang untuk judul RUST BRAWL sebelum rilis luas.
