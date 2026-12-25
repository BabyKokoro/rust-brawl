# Architecture: RUST BRAWL

- **Versi dokumen:** 0.1 (draf)
- **Acuan:** PRD.md v1.0, DESIGN.md v0.9, SCHEMA.md v0.2
- **Engine:** Godot 4.8 stable, GDScript, renderer Compatibility (WebGL 2)

Dokumen ini menjelaskan bagaimana kode disusun. Angka permainan ada di DESIGN.md, dan bentuk data ada di SCHEMA.md.

## 1. Prinsip utama

1. **Satu mobil, banyak pengemudi.** Pemain dan bot menghasilkan data kontrol yang sama (`DriverInput`). Mobil tidak tahu siapa yang mengemudikannya. Pilihan Player atau AI hanya menukar pengemudinya.
2. **Data terpisah dari kode.** Mobil, senjata, bot, map, dan mode baru ditambahkan lewat file data.
3. **Logika terpisah dari tampilan.** Pertandingan dapat berjalan tanpa gambar dan suara, sehingga ratusan match bot dapat diuji otomatis.
4. **Komunikasi lewat sinyal.** HUD dan suara mendengarkan kejadian, dan tidak pernah mengubah aturan permainan.

## 2. Gambaran sistem

```mermaid
flowchart LR
    P["PlayerDriver"] --> I["DriverInput"]
    B["BotDriver"] --> I
    I --> C["Car"]
    C --> D["DamageSystem"]
    D --> E["Events"]
    M["MatchDirector"] --> C
    M --> E
    E --> H["HUD"]
    E --> A["Audio"]
    E --> S["MatchStats"]
    F["Data mobil, senjata, bot, map"] --> C
    F --> B
    F --> M
```

## 3. Susunan folder

```text
rust-brawl/
  project.godot
  data/            cars, abilities, weapons, items, bots, maps, modes, difficulties
  scenes/          car, weapons, items, maps, ui
  scripts/
    core/          Game, Events, SaveStore, SettingsStore, Registry
    car/           Car, Suspension, Health, Turbo, AbilityMeter, WeaponSlots
    drivers/       DriverInput, PlayerDriver, BotDriver, Pilot
    ai/            Perception, Memory, UtilityBrain, actions
    combat/        DamageInfo, DamageSystem, Projectile, Mine
    match/         MatchDirector, rules, Spawner, ItemSpawner, MatchStats
    ui/  audio/
  assets/          models, textures, audio, fonts
  tools/blender/   skrip pembuat model
  tests/           unit, simulation
  docs/            semua dokumen proyek dan gambar acuan
  .github/workflows/
```

## 4. Komponen inti

### 4.1 Layanan global (autoload)

| Nama | Tugas |
|---|---|
| `Game` | Perpindahan layar dan konfigurasi match yang dipilih |
| `Events` | Kumpulan sinyal bersama |
| `Registry` | Memuat dan memeriksa semua file di `data/` |
| `SaveStore` | Menyimpan nama pemain, pilihan terakhir, dan versi catatan update yang sudah dilihat |
| `SettingsStore` | Menyimpan dan menerapkan pengaturan |

### 4.2 Mobil

`Car` memakai `RigidBody3D` dengan empat sinar sebagai suspensi. Cara ini dipilih karena rasa mengemudi arcade lebih mudah diatur daripada `VehicleBody3D`. Keputusan ini dibuktikan di v0.1.0.

| Bagian | Tugas |
|---|---|
| `Suspension` | Pegas, cengkeraman ban, drift |
| `Health` | HP, armor, tahap kerusakan, hancur |
| `Turbo` | Pemakaian dan pengisian |
| `AbilityMeter` | Pengisian, tanda peringatan, aktivasi |
| `WeaponSlots` | Senjata bawaan, panas, dan 2 slot |
| `CarVisual` | Model, roda, asap, api, cahaya |

`DriverInput` berisi: `throttle`, `steer`, `drift`, `turbo`, `fire_basic`, `fire_slot`, `switch_slot`, `swap_item`, `ability`, `aim_point`.

### 4.3 Kerusakan

Semua kerusakan melewati satu jalur supaya aturannya konsisten:

1. Sumber membuat `DamageInfo` (penyerang, senjata, nilai, arah).
2. `DamageSystem` menerapkan bonus (dari belakang), pengurangan (Stampede, perlindungan respawn), lalu armor.
3. `Health` mengurangi HP dan mencatat penyerang.
4. `Events` memberi tahu HUD, suara, statistik, dan ingatan bot.

### 4.4 Pertandingan

`MatchDirector` memegang tahapan match:

```mermaid
stateDiagram-v2
    [*] --> Loading
    Loading --> Countdown
    Countdown --> Playing
    Playing --> Paused
    Paused --> Playing
    Playing --> Finished
    Finished --> [*]
```

Pada tahap `Loading`, map dan mobil dimuat bertahap di latar belakang. Kemajuannya dikirim ke loading screen, lalu `Spawner` mengundi posisi awal memakai `random_seed`.

Setiap mode memiliki aturan sendiri: `LastCarStandingRule`, `DeathmatchRule`, dan nanti `TeamDeathmatchRule`. Aturan hanya menjawab tiga hal: apa yang terjadi saat mobil hancur, kapan match selesai, dan siapa pemenangnya.

### 4.5 Bot

| Lapisan | Tugas | Frekuensi |
|---|---|---|
| `Perception` | Mendata mobil dan item yang benar-benar terlihat atau terdengar | 5 kali per detik |
| `Memory` | Posisi terakhir lawan, dendam, siapa mengambil item | Saat ada kejadian |
| `UtilityBrain` | Memberi nilai setiap aksi sesuai kepribadian, lalu memilih | 4 kali per detik |
| `Pilot` | Mengubah tujuan menjadi `DriverInput`, mencari jalan memutar lewat `RouteMap`, mundur saat buntu | Setiap langkah fisika |

- Giliran berpikir setiap bot dibuat bergantian agar beban tidak menumpuk di satu frame.
- Waktu reaksi dan akurasi diterapkan sebelum `DriverInput` dikirim.
- Aksi yang dipilih juga menghasilkan teks niat untuk mode menonton, misalnya "Hunting WARDEN".
- Jalur dicari dengan peta navigasi bawaan Godot. Bot yang tersangkut lebih dari 2 detik akan mundur dan mencari jalur baru.

### 4.6 Tampilan dan suara

- Setiap layar adalah satu scene di `scenes/ui/`, dengan satu berkas tema Neon bersama.
- HUD hanya membaca keadaan mobil yang sedang diikuti kamera, sehingga sama untuk bermain dan menonton.
- `AudioDirector` mengatur prioritas suara, variasi, dan jumlah suara yang berbunyi bersamaan.

## 5. Batasan web

| Hal | Aturan |
|---|---|
| Renderer | Compatibility. Fitur khusus Forward+ tidak dipakai |
| Thread | Ekspor single-thread, supaya hosting tidak memerlukan pengaturan khusus |
| Efek suara | Gema dan efek sejenis dimasukkan ke berkas suara |
| Audio pertama | Diputar setelah klik atau tombol pertama, sesuai aturan browser |
| Penyimpanan | `localStorage` dengan awalan `rust-brawl-`, karena `user://` di web memakai penyimpanan bersama. Lihat RULES.md bagian 7 |

## 6. Anggaran performa [Usulan, diuji di v0.1.0]

| Hal | Batas awal |
|---|---|
| Segitiga per mobil | 20.000 termasuk 4 roda. Godot membuat versi ringan otomatis untuk jarak jauh |
| Segitiga terlihat sekaligus | 150.000 (Medium), 250.000 (High) |
| Draw call | 200 |
| Lampu dinamis | 2 |
| Memori tab browser | 800 MB |
| Resolusi gambar 3D | 1280 x 720 di Medium, diperbesar ke ukuran layar |
| Waktu AI untuk semua bot | 2 ms per frame |
| Unduhan awal | 100 MB |

Batas ini disesuaikan dengan laptop acuan di PRD.md bagian 7, yang memakai GPU terintegrasi dan berbagi RAM dengan sistem.

Garis tepi gelap dibuat dengan lapisan luar pada model (seperti di pratinjau). Cahaya map yang diam dibakar ke tekstur lebih dulu.

## 7. Tes dan pengiriman

1. **Pemeriksaan gaya kode** dengan gdtoolkit.
2. **Tes unit** untuk kerusakan, armor, meteran, slot, undian item, dan aturan mode.
3. **Tes data**: semua file di `data/` sah menurut SCHEMA.md.
4. **Tes simulasi**: match bot tanpa gambar, dipercepat.
5. **Tes build web**: game terbuka di browser tanpa error, disertai screenshot.

GitHub Actions menjalankan semua tes di setiap PR. Setelah merge ke `main`, build web diterbitkan otomatis.

## 8. Keputusan yang dibuktikan di v0.1.0

- Rasa mengemudi dengan suspensi sinar.
- Mesin fisika: Jolt atau bawaan Godot, dipilih dari kestabilan dan kecepatan di web.
- FPS di laptop pemilik proyek.
