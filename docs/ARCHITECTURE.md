# Architecture: RUST BRAWL

- **Diperbarui:** v0.7.5, disamakan dengan kode yang ada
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
    C --> D["CarHealth"]
    D -- sinyal --> M["Match dan Tally"]
    D -- sinyal --> V["CombatView: efek dan suara"]
    M --> H["HUD"]
    F["data/"] --> C
    F --> B
    F --> M
    G["Main"] --> C
    G --> M
    G --> N["Menus"]
    G --> H
```

## 3. Susunan folder

```text
rust-brawl/
  project.godot
  data/            cars, weapons, maps, dan berkas angka (abilities, items, props, combat, driving, bots, graphics)
  scenes/          main.tscn. Isi lainnya dibuat lewat skrip
  scripts/
    core/          Main (dunia dan mobil), Menus (semua layar), Graphics, AutoScale, Music, Controls, MouseLock, Rules, Save, FpsTest, WebPage
    match/         Session, Practice, Match, MatchSetup, Tally, Spectator, Drivers
    car/           Car, CarMotion, CarVisual, WheelSet, Turbo, TurboFlame, Recovery, PropKicker
    drivers/       Driver, DriverInput, PlayerDriver, Crosshair, LoopDriver, Pilot, PilotEyes, PilotRoute, DangerGuard
    bots/          lihat 4.5
    combat/        Gun, CarHealth, Ability, AimedAbility, BulletStorm, Stampede, VenomSting, SkyStrike, VenomCloud, DivingEagle, Blast, Poison
    items/         Items, ItemField, WeaponSlot, Missile, Mine
    world/         Arena, ArenaProps, Ground, Scenery, Boats, DeepWater, LooseProps, RouteMap, Showroom, ChaseCamera, FreeFlight, dan semua efek (CombatView, AbilityView, ItemView, Effects)
    ui/            FightHud (Hud dan MatchHud), layar menu, bagian HUD, UiStyle, Shapes, Glyph
    data/ audio/   CarData, WeaponData, Maps, CarAudio, CombatAudio
  shaders/         tampilan cat, garis tepi, tanah, laut, bayangan, api
  assets/          models, textures, audio, fonts, ui
  tools/           blender (satu skrip untuk setiap mobil), maps, audio, ui, web
  tests/           suites (tes menurut topik), sim (simulasi dan pengukuran), art (pengambil gambar), run_all.sh
  docs/            semua dokumen proyek dan gambar acuan
  .github/workflows/
```

## 4. Komponen inti

### 4.1 Layanan global

| Nama | Tugas |
|---|---|
| `Graphics` (autoload) | Tingkat grafis, batas FPS, dan resolusi otomatis |
| `Music` (autoload) | Musik menu |
| `Rules` | Membaca berkas angka di `data/` sekali, lalu menyimpannya |
| `Save` | Nama pemain, pengaturan, dan versi terakhir yang dilihat |

`Main` memuat map, membuat mobil, dan mengatur keadaan (menu, bertarung, pause, hasil). `Menus` memegang semua layar dan perpindahannya. `FightHud` memegang tampilan selama bertarung.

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

1. Senjata memanggil `Car.deal_damage`. Bonus dari belakang ditambahkan di sana, dan meteran penyerang terisi.
2. `CarHealth.take` menerapkan perlindungan respawn, pengurangan Stampede, lalu armor.
3. `CarHealth` mengirim sinyal `damaged` dan `destroyed`. HUD, suara, `Tally`, dan ingatan bot mendengarkannya.

### 4.4 Pertandingan

`Session` memegang siapa saja yang ada di map dan kembalinya mobil yang hancur. `Practice` dipakai di Training, dan `Match` di mode lainnya.

```mermaid
stateDiagram-v2
    [*] --> Hitungan_mundur
    Hitungan_mundur --> Bertarung
    Bertarung --> Selesai: tersisa satu mobil, atau waktu habis
    Selesai --> Hasil
    Hasil --> [*]
```

`Tally` menghitung kill, assist, kerusakan, dan peringkat untuk semua mode. Beda aturan antarmode (jumlah nyawa, kapan selesai, mobil kembar) ada di `data/modes.json`.

### 4.5 Bot

| Lapisan | Tugas | Frekuensi |
|---|---|---|
| `BotSenses` | Mendata mobil dan item yang benar-benar terlihat atau terdengar, dan posisi terakhirnya | 5 kali per detik |
| `BotMemory` | Kerusakan yang diterima, dendam, siapa mengambil item | Saat ada kejadian |
| `BotBrain` | Memilih satu aksi sesuai kepribadian, lalu memegangnya sampai selesai | 4 kali per detik |
| `BotItems` | Nilai setiap alas dari apa yang pernah dilihat | 4 kali per detik |
| `BotTargets` | Siapa yang diincar, menurut sifat dan dendam | 4 kali per detik |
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
| `Pilot` | Mengubah tujuan menjadi `DriverInput`, mengerem, drift, dan mundur saat buntu | Setiap langkah fisika |
| `PilotEyes` | Jarak kosong di sekitar mobil: dinding, mobil lain, tepi air, dan ranjau | 10 sampai 17 kali per detik |
| `PilotRoute` | Jalan memutar lewat `RouteMap`, dan kecepatan untuk tikungan berikutnya | 2 sampai 3 kali per detik |

- Ranjau yang diingat bot (`BotSenses.mines`) diperlakukan `PilotEyes` seperti dinding. `DangerGuard` memeriksa jalur seluruh badan mobil untuk 1,4 detik ke depan dan mengubah kemudi sesedikit mungkin.
- Giliran berpikir setiap bot dibuat bergantian agar beban tidak menumpuk di satu frame.
- `Match` menjalankan hitungan mundur, waktu, dan akhir match. `Tally` menghitung kill, assist, kerusakan, dan peringkat untuk semua mode. Pilihan sebelum match disimpan di `MatchSetup`. `Practice` mengatur mobil sasaran di Training.
- `Showroom` adalah panggung menu, tinggi di atas map. Latarnya satu gambar yang dibuat `tools/blender/lobby_stage.py` untuk kamera yang sama persis, sehingga lobby hanya menggambar satu mobil. Map disembunyikan selama menu terbuka.
- `Save` menyimpan nama dan versi terakhir yang dilihat. Di browser datanya berada di `localStorage` dengan kunci `rust-brawl-save`.
- `Spectator` mengatur kamera saat menonton.
- Kemampuan yang diarahkan memakai `AimedAbility`: titik di `DriverInput.skill_point` diubah menjadi titik di tanah yang terjangkau. `SkillGhost` menggambar hologramnya, hanya untuk mobil pemain.
- Waktu reaksi dan akurasi diterapkan sebelum `DriverInput` dikirim.
- Aksi yang dipilih juga menghasilkan teks niat untuk mode menonton, misalnya "Hunting WARDEN".
- Jalur dicari di petak 1 meter dengan `AStarGrid2D`. Bot yang tidak bergerak selama 0,45 detik mundur dan mencoba arah lain.

### 4.6 Tampilan dan suara

- Setiap layar adalah satu skrip turunan `Screen` di `scripts/ui/`, dengan gaya bersama di `UiStyle`.
- Bentuk di HUD dikumpulkan oleh `Shapes` dan dikirim sekaligus. Jangan memakai `draw_colored_polygon`, `draw_circle`, atau `draw_polyline` untuk HUD, karena setiap panggilan menjadi satu draw call.
- `AutoScale` mengatur resolusi otomatis di Medium. Setiap perubahan membuat browser menyusun ulang penampung gambarnya, jadi perubahannya dibuat sesedikit mungkin. Ukuran terakhir disimpan lewat `Save`.
- `MouseLock` mengunci kursor, dan `Crosshair` menyimpan posisi crosshair. Kunci kursor dan fullscreen diminta lewat halaman web (`tools/web/shell.html`), karena browser dapat menolak sesaat setelah Esc.
- `Hud` menampilkan mobil sendiri dan hanya ada saat bermain. `MatchHud` menampilkan match, dan sama untuk bermain dan menonton.
- `CombatAudio` memutar suara tembakan dan ledakan, dengan variasi, jarak, dan paling banyak 14 suara bersamaan. `CarAudio` memutar mesin, ban, dan benturan satu mobil.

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

1. **Tes otomatis** (`tests/run_all.sh`): data, mobil, senjata, kemampuan, item, bot, menu, dan match.
2. **Simulasi** (`tests/sim/`): match bot tanpa gambar, uji menyetir, dan duel WARDEN melawan RAZE.
3. **Sidik jari** (`tests/sim/fingerprint.tscn`): empat bot bertarung, dan semua posisinya menjadi satu angka. Perapian kode tidak boleh mengubah angka itu.
4. **Build web**: game dibuka di browser tanpa error, disertai screenshot.

GitHub Actions menjalankan semua tes di setiap PR. Setelah merge ke `main`, build web diterbitkan otomatis.

## 8. Keputusan yang dibuktikan di v0.1.0

- Rasa mengemudi dengan suspensi sinar.
- Mesin fisika: Jolt atau bawaan Godot, dipilih dari kestabilan dan kecepatan di web.
- FPS di laptop pemilik proyek.
