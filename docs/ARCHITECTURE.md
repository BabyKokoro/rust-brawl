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
  data/            cars, weapons, maps, dan berkas angka (abilities, items, props, combat, driving, graphics)
  scenes/          main.tscn. Isi lainnya dibuat lewat skrip
  scripts/
    core/          Main, Graphics, Music, Controls, Rules, FpsTest, WebPage, MouseLock
    match/         Session, Practice, Match, MatchSetup, Tally, Spectator
    car/           Car, CarMotion, CarVisual, WheelSet, Turbo, TurboFlame, Recovery, PropKicker
    drivers/       Driver, DriverInput, PlayerDriver, Crosshair, LoopDriver, Pilot, DangerGuard
    bots/          Bots, BotDriver, BotSenses, BotMemory, BotBrain, BotMoves, BotFight, BotSpots, BotRoam, BotSearch, BotJump, BotLane, BotPerch, BotWayOut, BotBreakout, BotMarks, BotAim, BotTricks, BotSkills, BotGuess, BotDodge
    combat/        Gun, CarHealth, Ability dan ketiga kemampuan, Blast, Poison
    items/         Items, ItemField, WeaponSlot, Missile, Mine
    world/         Arena, ArenaProps, Ground, Scenery, Boats, DeepWater, LooseProps, Effects, CombatView, ItemView
    ui/            Hud (mobil sendiri), MatchHud (match), layar (LobbyScreen, ModeScreen, GarageScreen, SettingsScreen, NewsScreen, NameScreen, SetupScreen, PauseScreen, ResultScreen), UiStyle
    data/ audio/   CarData, WeaponData, Maps, dan pemutar suara
  shaders/         tampilan cat, garis tepi, tanah, laut, bayangan, api
  assets/          models, textures, audio, fonts, ui
  tools/           blender (model), maps, audio, ui, web
  tests/           suites (tes menurut topik), run_all.sh, art (pengambil gambar)
  docs/            semua dokumen proyek dan gambar acuan
  .github/workflows/
```

Belum ada dan menyusul: `SaveStore` dan `SettingsStore` di v0.8.0.

## 4. Komponen inti

### 4.1 Layanan global (autoload)

Yang sudah ada: `Graphics` (tingkat grafis) dan `Music`. Tabel ini berisi rencana untuk versi berikutnya.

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
| `CarMotion` | Pegas, mesin, rem, cengkeraman ban, drift, kemudi |
| `CarHealth` | HP, armor, tahap kerusakan, hancur |
| `Turbo` | Pemakaian dan pengisian |
| `Ability` | Pengisian, tanda peringatan, aktivasi |
| `WeaponSlot` | Dua slot untuk item serang, dan item yang aktif |
| `CarVisual` | Model, asap, api, bayangan |
| `WheelSet` | Keempat roda, digambar sekaligus |

`DriverInput` berisi: `throttle`, `steer`, `drift`, `brake`, `turbo`, `unstick`, `fire`, `ability`, `fire_slot`, `next_item`, `aim_point`, dan `aiming`.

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
| `BotSenses` | Mendata mobil dan item yang benar-benar terlihat atau terdengar, dan posisi terakhirnya | 5 kali per detik |
| `BotMemory` | Kerusakan yang diterima, dendam, siapa mengambil item | Saat ada kejadian |
| `BotBrain` | Memilih satu aksi sesuai kepribadian, lalu memegangnya sampai selesai | 4 kali per detik |
| `BotMoves` | Mengubah aksi menjadi tujuan | Setiap langkah fisika |
| `BotFight` | Satu pertarungan. Setiap gaya bertarung punya cara sendiri | Setiap langkah fisika |
| `BotSpots` | Tempat sementara: memutari lawan atau berlindung | Saat dibutuhkan |
| `BotLane` | Rencana di lorong sempit: mendesak, menabrak, kabur ke ujung, atau mundur | 5 kali per detik |
| `BotRoam` | Tujuan saat tidak ada lawan: lewat alas, atau tempat terbuka jika kedua slot terisi | Saat dibutuhkan |
| `BotSearch` | Mengingat bagian map yang baru saja kosong di peta mini | 5 kali per detik |
| `BotJump` | Mengambil item yang melayang: ancang-ancang, ramp, lompat. Ramp yang cocok dicari `RouteMap.jumps_to` | Setiap langkah fisika |
| `BotPerch` | Tempat menembak dan jalan kabur WARDEN | Saat dibutuhkan |
| `BotWayOut` | Membandingkan lima tempat terbaik lewat jalan yang sebenarnya, sedikit demi sedikit supaya tidak ada sendatan | Setiap langkah fisika, selama sekitar 0,25 detik |
| `BotBreakout` | Meloloskan WARDEN saat lawan menempel | 4 kali per detik saat terdesak |
| `BotMarks` | Memilih mobil yang ditembak: terlihat di depan meriam, ancaman dekat dulu, lalu persen HP paling kecil | Setiap langkah fisika |
| `BotAim`, `BotTricks`, `BotDodge` | Membidik dengan jeda dan kesalahan, memakai item, serta menghindar | Setiap langkah fisika |
| `BotSkills` | Memilih saat dan arah special skill | Sekitar 7 kali per detik saat siap |
| `BotGuess` | Membayangkan beberapa jalan yang mungkin diambil mobil lain | Saat `BotSkills` membutuhkannya |
| `Pilot` | Mengubah tujuan menjadi `DriverInput`, mencari jalan memutar lewat `RouteMap`, mundur saat buntu | Setiap langkah fisika |

- Ranjau yang diingat bot (`BotSenses.mines`) diperlakukan `Pilot` seperti dinding. `DangerGuard` memeriksa jalur seluruh badan mobil untuk 1,4 detik ke depan dan mengubah kemudi sesedikit mungkin.
- Giliran berpikir setiap bot dibuat bergantian agar beban tidak menumpuk di satu frame.
- `Match` menjalankan hitungan mundur, waktu, dan akhir match. `Tally` menghitung kill, assist, kerusakan, dan peringkat untuk semua mode. Pilihan sebelum match disimpan di `MatchSetup`. `Practice` mengatur mobil sasaran di Training.
- `Showroom` adalah panggung menu, tinggi di atas map. Latarnya satu gambar yang dibuat `tools/blender/lobby_stage.py` untuk kamera yang sama persis, sehingga lobby hanya menggambar satu mobil. Map disembunyikan selama menu terbuka.
- `Save` menyimpan nama dan versi terakhir yang dilihat. Di browser datanya berada di `localStorage` dengan kunci `rust-brawl-save`.
- `Spectator` mengatur kamera saat menonton.
- Kemampuan yang diarahkan memakai `AimedAbility`: titik di `DriverInput.skill_point` diubah menjadi titik di tanah yang terjangkau. `SkillGhost` menggambar hologramnya, hanya untuk mobil pemain.
- Waktu reaksi dan akurasi diterapkan sebelum `DriverInput` dikirim.
- Aksi yang dipilih juga menghasilkan teks niat untuk mode menonton, misalnya "Hunting WARDEN".
- Jalur dicari dengan peta navigasi bawaan Godot. Bot yang tersangkut lebih dari 2 detik akan mundur dan mencari jalur baru.

### 4.6 Tampilan dan suara

- Setiap layar adalah satu scene di `scenes/ui/`, dengan satu berkas tema Neon bersama.
- Bentuk di HUD dikumpulkan oleh `Shapes` dan dikirim sekaligus. Jangan memakai `draw_colored_polygon`, `draw_circle`, atau `draw_polyline` untuk HUD, karena setiap panggilan menjadi satu draw call.
- `AutoScale` mengatur resolusi otomatis di Medium. Setiap perubahan membuat browser menyusun ulang penampung gambarnya, jadi perubahannya dibuat sesedikit mungkin. Ukuran terakhir disimpan lewat `Save`.
- `MouseLock` mengunci kursor, dan `Crosshair` menyimpan posisi crosshair. Kunci kursor dan fullscreen diminta lewat halaman web (`tools/web/shell.html`), karena browser dapat menolak sesaat setelah Esc.
- `Hud` menampilkan mobil sendiri dan hanya ada saat bermain. `MatchHud` menampilkan match, dan sama untuk bermain dan menonton.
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

Cara menjaga draw call tetap rendah:

- Benda yang sama digambar bersama lewat `MultiMesh`: keempat roda mobil, dan setiap jenis benda di map.
- Sebuah jenis benda dibagi empat menurut wilayah map hanya jika seluruhnya lebih dari 15.000 segitiga.
- `tools/web/patch_web_build.py` menghapus satu pertanyaan ke kartu grafis di akhir setiap frame. Pertanyaan itu membuat game menunggu sampai semua perintah gambar terbaca.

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
