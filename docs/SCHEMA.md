# Schema: RUST BRAWL

- **Versi dokumen:** 0.3
- **Acuan:** DESIGN.md v0.9

Data permainan disimpan sebagai Resource Godot (`.tres`) yang berbentuk teks, bertipe, dan mudah dibandingkan di GitHub. Data simpanan pemain dan catatan update memakai JSON.

Aturan umum:

- `id` memakai huruf kecil dan garis bawah, unik di jenisnya, dan tidak diubah setelah rilis.
- Kecepatan ditulis dalam km/jam, jarak dalam meter, waktu dalam detik.
- Persentase ditulis sebagai pecahan 0 sampai 1.
- Teks yang tampil di game berbahasa Inggris.

## 1. Hubungan data

```mermaid
erDiagram
    CAR }o--|| CLASS : "termasuk"
    CAR ||--|| WEAPON : "senjata bawaan"
    CAR ||--|| ABILITY : "kemampuan"
    BOT }o--|| CAR : "mobil bawaan"
    ITEM |o--o| WEAPON : "memberi"
    MAP ||--|{ ITEM_SPOT : "memiliki"
    MATCH_CONFIG }o--|| MAP : "memakai"
    MATCH_CONFIG }o--|| MODE : "memakai"
    MATCH_CONFIG }o--|| DIFFICULTY : "memakai"
    MATCH_CONFIG ||--|{ PARTICIPANT : "berisi"
    PARTICIPANT }o--|| CAR : "mengendarai"
    PARTICIPANT }o--o| BOT : "dikemudikan"
```

## 2. Data permainan

### 2.1 ClassData

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id` | String | `bulwark`, `brawler`, `striker`, `marksman` |
| `display_name` | String | Nama tampil |
| `ability_charge_multiplier` | float | Brawler 1.2, lainnya 1.0 |
| `rear_bonus` | float | Striker 0.4, lainnya 0. Tambahan kerusakan dari belakang |
| `perk_text` | String | Penjelasan singkat di Garage |

### 2.2 CarData

| Kolom | Tipe | Batas | EMBER | IRONHORN | STINGER | TALON |
|---|---|---|---|---|---|---|
| `id` | String | unik | `ember` | `ironhorn` | `stinger` | `talon` |
| `class_id` | String | ada di ClassData | `brawler` | `bulwark` | `striker` | `marksman` |
| `max_hp` | int | 1 sampai 500 | 100 | 120 | 85 | 80 |
| `armor` | float | 0 sampai 0.5 | 0 | 0.15 | 0 | 0 |
| `top_speed` | float | lebih dari 0 | 110 | 90 | 130 | 120 |
| `turbo_speed` | float | di atas `top_speed` | 145 | 115 | 170 | 155 |
| `handling` | int | 1 sampai 5 | 3 | 2 | 5 | 3 |
| `ram_multiplier` | float | 0 sampai 3 | 1.0 | 1.4 | 0.7 | 0.8 |
| `basic_weapon_id` | String | ada di WeaponData | `machine_gun` | `scattergun` | `pulse_blaster` | `railgun` |
| `ability_id` | String | ada di AbilityData | `bullet_storm` | `stampede` | `venom_sting` | `sky_strike` |
| `scene` | PackedScene | wajib | | | | |
| `color_variants` | Array | minimal 2 | | | | |

Kolom cara berkendara (nilai EMBER, dapat disetel):

| Kolom | EMBER | Keterangan |
|---|---|---|
| `mass` | 1400 | Kilogram |
| `reverse_speed` | 40 | km/jam |
| `acceleration`, `turbo_acceleration` | 13, 24 | Meter per detik kuadrat saat mulai |
| `brake_deceleration`, `coast_deceleration` | 26, 4 | Rem dan gas dilepas |
| `turn_rate` | 1.9 | Kecepatan berbelok, radian per detik |
| `grip`, `drift_grip` | 7, 1.7 | Cengkeraman ban. Makin kecil makin licin |
| `drift_turn_multiplier` | 1.45 | Belokan lebih tajam saat drift |
| `turbo_duration`, `turbo_recharge`, `turbo_drift_multiplier` | 3, 8, 2 | Detik, detik, kali |

`color_variants` dibutuhkan karena satu model dapat muncul lebih dari sekali dalam satu match.

### 2.3 WeaponData

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id`, `display_name`, `icon` | | Identitas |
| `kind` | enum | `hitscan`, `projectile`, `homing`, `mine` |
| `is_basic` | bool | Senjata bawaan mobil |
| `damage` | float | Per peluru atau butir |
| `pellets` | int | 8 untuk Scattergun, lainnya 1 |
| `fire_rate` | float | Tembakan per detik |
| `max_range` | float | Jarak maksimal |
| `falloff_start`, `falloff_min` | float | Scattergun: 20 dan 0.4 |
| `near_range`, `near_share` | float | Railgun: 20 dan 0.5. Lebih dekat dari `near_range`, kerusakan hanya sebagian. Penuh lagi 8 m lebih jauh |
| `beam` | bool | Tembakan berupa garis cahaya, bukan peluru |
| `heat_limit`, `cooldown` | float | Senjata bawaan: 4 dan 2. Panas per tembakan adalah 1 / (`fire_rate` x `heat_limit`) |
| `ammo_per_pickup`, `max_ammo` | int | Khusus senjata item |
| `splash_radius`, `splash_damage` | float | Heavy Rocket: 5 dan 20 |
| `aim_limit`, `pitch_limit`, `turn_speed` | float | Senjata bawaan, dalam derajat: 30, 20, 260 |
| `spread_degrees` | float | Sebaran peluru |
| `lock_time` | float | Homing Missile: 1 |
| `arm_time`, `lifetime` | float | Mine: 1 dan 25 |

| `id` | `damage` | `fire_rate` | `max_range` | Amunisi (ambil / maksimal) |
|---|---|---|---|---|
| `machine_gun` | 1.25 | 8 | 60 | |
| `scattergun` | 1.6 x 8 | 0.9 | 35 | |
| `pulse_blaster` | 0.95 | 12 | 45 | |
| `railgun` | 16 | 0.8 | 90 | |
| `homing_missile` | 15 | | 70 | 2 |
| `mine` | 22 | | | 1 |
| `heavy_rocket` | 35 | | | 1 |

### 2.4 AbilityData

Berkas: `data/abilities.json`. `title` dan `effect` adalah teks yang tampil di menu.

| Kolom | Bullet Storm (`bullet_storm`) | Stampede (`stampede`) | Venom Sting (`venom_sting`) | Sky Strike (`sky_strike`) |
|---|---|---|---|---|
| `duration` | 3 | 1.5 | 0.45 | 1.6 |
| `damage` | 1 per peluru | 35 | 10 | 30 |
| Jangkauan | jarak senjata | | `range` 25 | `range` 90 |
| Lain | `fire_rate` 12 | `speed_kmh` 150, `front_damage` 0.5 | `disable` 2.5, `splash_radius` 3 | `delay` 1.2, `radius` 6, `light_radius` 3 (hanya tampilan) |
| Efek sekitar | `whirl_radius` 6, `whirl_per_second` 6, `bullet_guard` 0.5 | `wave_radius` 8, `wave_damage` 8, `wave_push` 11, `wave_lift` 5.5 | `cloud_radius` 5, `cloud_time` 4, `poison_per_second` 4, `poison_time` 4 | `wind_radius` 10, `wind_push` 12, `wind_lift` 7.5, `spin` 2.4 |

Tanda peringatan (`warning`) semua kemampuan adalah 0.4 detik.

Pengisian meteran berlaku untuk semua mobil: 0.04 per detik, 0.006 per kerusakan yang diberikan, dan 0.004 per kerusakan yang diterima.

### 2.5 ItemData

| `id` | `weight` | `effect` | `value` |
|---|---|---|---|
| `homing_missile` | 30 | `weapon` | `homing_missile` |
| `mine` | 20 | `weapon` | `mine` |
| `repair_kit` | 20 | `heal` | 30 |
| `turbo_cell` | 15 | `refill_turbo` | 1.0 |
| `heavy_rocket` | 15 | `weapon` | `heavy_rocket` |

Berkas: `data/items.json`. Aturan umum (`respawn_time`, `pickup_radius`, `slots`, `min_on_map`, `max_on_map`) ada di bagian atas, lalu setiap jenis di `kinds`. Jenis yang memiliki `gives` adalah senjata slot. Jenis dengan `heals` atau `refills_turbo` langsung terpakai. Senjata juga memuat angkanya sendiri, misalnya `damage`, `speed_kmh`, `lock_time`, dan `trigger_radius`.

### 2.6 BotData

Berkas: `data/bots.json`. Karakter ada di `bots`, difficulty di `difficulties`, dan aturan bersama (jarak pandang, lama ingatan, jeda berpikir, lama memegang keputusan) di bagian atas. Aturan untuk dua item: `second_item` (nilai item kedua dibanding yang pertama), `switch_time` (jeda setelah mengganti item), `rocket_near` (meter), dan `rocket_slow` (meter per detik). Aturan bertarung: `intercept_time` (sejauh apa RAZE menebak titik temu), `press_time` (lama MAGPIE menahan bidikan), `watch_time` (lama WARDEN menunggu lawan yang hilang), `too_close` (jarak saat WARDEN pergi), `leave_time` (WARDEN pergi jika lawan dapat sampai dalam sekian detik), `stay_time` dan `stay_under_fire` (detik di satu tempat, juga saat ditembak), dan `corner_strike` (jarak lawan saat Sky Strike dipakai sebagai pelindung). Aturan ranjau: `mine_sight` (jarak terlihat) dan `mine_room` (item sedekat ini dengan ranjau diabaikan). Ancaman dekat: `threat_range` setiap bot dan `threat_worth` (nilai tambahnya untuk WARDEN). Mencari lawan: `clue_time` (lama tempat terakhir lawan masih berarti), `search_new`, `search_clue`, dan `search_items` (nilai bagian yang lama tidak dilihat, petunjuk, dan alas). Special skill: `sure_first`, `sure_later`, dan `sure_time` (seberapa yakin bot harus, dari awal sampai setelah sekian detik), `sting_time` (lama SLICK menunggu saat yang pas), `storm_range`, `cling_from`, `shield_range`, dan `shield_danger` untuk Bullet Storm. Peluang menyadari ranjau lawan adalah `mine_memory` dikali `mine_care`.

| Kolom | Tipe | RAZE | SLICK | WARDEN | MAGPIE |
|---|---|---|---|---|---|
| `id` | String | `raze` | `slick` | `warden` | `magpie` |
| `car` | String | `ironhorn` | `stinger` | `talon` | `ember` |
| `reaction_time` | float | 0.25 | 0.35 | 0.45 | 0.40 |
| `accuracy` | float | 0.32 | 0.42 | 0.72 | 0.39 |
| `threat_range` | float | 15 | 20 | 45 | 25 |
| `retreat_hp` | float | 0.15 | 0.35 | 0.50 | 0.40 |
| `range_min`, `range_max` | float | 0, 20 | 10, 35 | 40, 75 | 20, 50 |
| `grudge_time` | float | 30 | 10 | 15 | 5 |
| `item_grudge_time` | float | 30 | 10 | 15 | 20 |
| `style` | enum | `ram` | `backstab` | `snipe` | `circle` |
| `mine_care` | float | 0.6 | 1.0 | 1.0 | 1.0 |
| `color`, `paint_hue` | String, float | Warna nama, dan pergeseran warna cat | | | |
| `target_rule` | enum | `nearest_or_attacker` | `weakest` | `biggest_threat` | `item_thief` |
| `weight_chase` | float | 1.0 | 0.5 | 0.2 | 0.3 |
| `weight_attack` | float | 1.0 | 0.7 | 0.7 | 0.5 |
| `weight_item` | float | 0.3 | 0.5 | 0.5 | 1.0 |
| `weight_repair` | float | 0.3 | 0.6 | 1.0 | 0.7 |
| `weight_flee` | float | 0.1 | 0.7 | 0.8 | 0.6 |
| `weight_trap` | float | 0.2 | 1.0 | 0.4 | 0.5 |
| `lines` | Dictionary | Teks reaksi per kejadian | | | |

Kunci di `lines`: `grudge`, `kill`, `low_hp`, `rival`, `win`, dan `lose`. Kolom `trait` berisi satu kata sifat untuk layar pra-match. Setiap kunci berisi minimal 3 kalimat agar tidak berulang.

### 2.7 DifficultyData

| Kolom | `easy` | `normal` | `hard` | `insane` |
|---|---|---|---|---|
| `reaction_multiplier` | 2.0 | 1.0 | 0.8 | 0.5 |
| `accuracy_bonus` | -0.15 | 0 | 0.10 | 0.25 |
| `dodge_chance` | 0.10 | 0.35 | 0.65 | 0.90 |
| `mine_memory` | 0.55 | 0.9 | 0.95 | 1.0 |
| `guess_right` | 0 | 0.6 | 0.8 | 0.95 |
| `tactics_level` | 0 | 1 | 2 | 3 |
| `driving` | | `plans_corners`, `uses_drift` | Juga `follow_time` | Juga `sense_interval`, `look_time`, `look_max` |
| `wits` | | `weave` 0.35 | `grab_range` 24, `retreat_will` 0.6, `retreat_bonus` 0.08, `weave` 0.5, `uses_cover`, `times_pads` | 30, 0.75, 0.12, 0.6, ditambah `weighs_odds` dan `guesses_plans` |

Tidak ada kolom HP atau kerusakan, supaya difficulty tidak pernah dapat dipakai untuk curang. Akurasi akhir dibatasi antara 0.05 dan 0.95.

### 2.8 MapData

| Kolom | Tipe | Sunset Docks |
|---|---|---|
| `id` | String | `sunset_docks` |
| `size` | enum | `S` |
| `bounds` | Vector2 | 240, 240 |
| `max_cars` | int | 4 |
| `item_spot_count` | int | 14 |
| `spawn_point_count` | int | Minimal 2 kali `max_cars` dan tidak kurang dari 8 |
| `min_spawn_distance` | float | 60 |
| `fall_damage` | int | 15 |
| `scene`, `thumbnail` | | Wajib |

Batas `max_cars` per ukuran: S 4, M 6, L 8, XL 8.

### 2.8b Isi arena

Berkas: `data/maps/<id>.json` untuk letak objek, dan `data/props.json` untuk bentuk tabrakan setiap jenis objek. Satu baris objek berisi jenis, posisi x, y, z, dan arah dalam derajat.

Setiap jenis objek di `data/props.json` memiliki `surface` (bahan). `data/impact_sounds.json` berisi daftar berkas suara untuk setiap bahan. Rekaman baru cukup ditambahkan ke daftar itu.

`lanes` berisi rute di antara kontainer yang dikemudikan tes otomatis untuk membuktikan mobil muat. Aturan tombol R ada di `data/recovery.json`.

Objek yang memiliki `loose` di `data/props.json` dapat terpental: `mass` (kilogram), `round` (tabung atau kotak), dan `bounce`. Objek tinggi seperti lampu jalan juga memiliki `topple_kmh` (kecepatan minimal untuk merobohkannya), `topple_blast` (kekuatan ledakan minimal, 0 sampai 1), dan `speed_kept` (bagian kecepatan mobil yang tersisa).

Cara bot mengemudi diatur di `data/driving.json`: jarak pandang, kapan dianggap tersangkut, seberapa jauh mundur, jarak aman dari dinding, `look_flee` (jarak pandang saat kabur), dan `jump_kmh` (kecepatan di ramp saat mengambil item yang melayang). Untuk ranjau: `danger_room` (jarak dari tengah mobil), `danger_time` (detik ke depan yang diperiksa), dan `danger_gap` (jarak tambahan dari sisi mobil). Untuk drift: `uses_drift`, `drift_turn` dan `drift_end` (sudut mulai dan selesai, dalam radian), `drift_speed` (bagian dari kecepatan tertinggi mobil), `drift_rest` (detik di antara dua drift), `drift_over` (kelebihan kecepatan paling besar), dan `drift_room` (detik ruang kosong di depan).

Kolom khusus map dengan tepi terbuka (Sunset Docks): `grounds` (lantai, dari x dan z sampai x dan z), `passes` (jembatan dan Crane Deck, dipakai bot), `avoid` (sudut buntu yang dihindari bot), `sea_level`, `boats` (model, jarak dari tengah, sudut awal, km/jam; minus berarti arah sebaliknya), `fall` (kedalaman dan kerusakan), `items` (x, z, tinggi lantai, dan tinggi tambahan untuk item di udara), serta `paint`, `words`, dan `skids` untuk gambar di lantai. Map tanpa `grounds` memakai seluruh persegi dan dikelilingi dinding.

Bentuk tabrakan lain di `data/props.json`: `round` (daftar jari-jari dan tinggi, yang terlebar lebih dulu), `marks` (peluru meninggalkan bekas), `floor` (lantai yang dapat dilewati), `flat` (tanpa bayangan kontak), dan `loose.explodes` (drum merah).

Berkas lain: `data/weapons/*.tres` (senjata), `data/combat.json` (tabrakan, respawn, ledakan), `data/practice.json` (mobil sasaran di map Training), `data/combat_sounds.json` (suara dan kerasnya).

Arena uji disusun oleh `tools/maps/make_test_arena.py` dan Sunset Docks oleh `tools/maps/make_sunset_docks.py`. Alat bersamanya ada di `tools/maps/layout.py`. Setelah arena berubah, jalankan juga `tools/maps/bake_shadows.py <id map>` untuk melukis ulang bayangannya. Skrip itu berhenti dengan pesan kesalahan jika lorong lebih sempit dari 7 meter atau ada objek yang bertumpuk. Ubah skrip itu, bukan berkas JSON-nya.

### 2.9 ModeData

Berkas: `data/modes.json`

| Kunci | Keterangan |
|---|---|
| `durations` | Pilihan waktu dalam detik: 180, 300, 600 |
| `countdown` | Hitungan mundur sebelum mulai, 3 detik |
| `assist_time` | Assist dihitung jika melukai dalam waktu ini, 10 detik |
| `end_time`, `watch_after` | Jeda sebelum layar hasil, dan sebelum menonton setelah hancur |
| `hurry_at` | Jam berkedip merah muda mulai sisa waktu ini, 30 detik |
| `modes` | Satu kunci per mode, lihat tabel di bawah |

| Kolom | `last_car_standing` | `deathmatch` | `team_deathmatch` |
|---|---|---|---|
| `ready` | true | true | false |
| `respawns` | false | true | true |
| `teams` | false | false | true |
| `hp_factor` | 1.5 | 1.0 | 1.0 |

`title` dan `rule` adalah teks di layar pra-match. Urutan pemenang mengikuti `respawns`: tanpa respawn memakai persentase HP lalu lama bertahan, dan dengan respawn memakai kill lalu jumlah hancur. Waktu respawn dan perlindungan ada di `data/combat.json`.

### 2.10 TipData

Berkas: `data/tips.json`. Belum dibuat.

| Kolom | Tipe | Keterangan |
|---|---|---|
| `text` | String | Bahasa Inggris, maksimal 90 karakter |
| `car_id`, `bot_id`, `map_id`, `item_id` | String | Opsional. Tips diutamakan jika cocok dengan match |

Tips awal:

1. IRONHORN turns slowly. Step aside when Stampede charges at you.
2. SLICK hates fair fights. Face him head on.
3. Drifting refills your turbo twice as fast.
4. MAGPIE always goes for items. Wait for her there.
5. WARDEN is weak up close. Use walls to get near.
6. RAZE holds grudges. Lure him over your Mines.
7. STINGER deals more damage from behind.
8. Break line of sight to lose a Homing Missile.
9. Every red drum explodes. Keep your distance, or don't.
10. Every shot heats your gun. Slow down before it overheats.
11. You carry one picked-up weapon. Use it to make room for the next.
12. Watch the gaps in the wall. Someone may push you out.

## 3. Data saat match

Di v0.6.0, pilihan match disimpan di `MatchSetup` dan hasilnya di `Tally`. Tabel di bawah adalah bentuk lengkap yang dituju.

### 3.1 MatchConfig

| Kolom | Tipe | Aturan |
|---|---|---|
| `mode_id`, `map_id`, `difficulty_id` | String | Harus terdaftar |
| `duration` | int | 180, 300, atau 600 |
| `participants` | Array | 2 sampai `max_cars` map |
| `random_seed` | int | Menentukan posisi awal dan undian item, sehingga match dapat diulang saat tes |

### 3.2 Participant

| Kolom | Tipe | Aturan |
|---|---|---|
| `display_name` | String | Nama pemain atau nama bot |
| `car_id` | String | Harus terdaftar |
| `color_index` | int | Berbeda jika modelnya sama |
| `is_local_player` | bool | Tepat satu peserta bernilai true |
| `bot_id` | String | Kosong hanya jika dikemudikan Player |

Satu `bot_id` tidak boleh muncul dua kali.

### 3.3 MatchResult

Per peserta: `rank`, `kills`, `deaths`, `damage_dealt`, `survival_time`, `damage_by_attacker`. `rival` adalah penyerang dengan kerusakan terbesar terhadap pemain.

## 4. Simpanan pemain

Berkas: `user://save.json`

```json
{
  "save_version": 1,
  "player_name": "Player",
  "selected_car_id": "ember",
  "last_seen_version": "0.1.0",
  "last_match": {
    "mode_id": "last_car_standing",
    "map_id": "sunset_docks",
    "difficulty_id": "normal",
    "duration": 300,
    "car_count": 4,
    "driver": "player"
  }
}
```

- `player_name`: 1 sampai 16 karakter setelah spasi di ujung dihapus.
- Berkas rusak atau hilang diganti dengan nilai bawaan, dan game tetap terbuka.
- `save_version` naik jika bentuknya berubah, disertai langkah pemindahan data lama.

## 5. Pengaturan

Berkas: `user://settings.json`

| Bagian | Kunci | Bawaan |
|---|---|---|
| `graphics` | `quality`, `resolution_scale`, `shadows`, `effects`, `fps_limit`, `show_fps`, `fullscreen` | `medium`, 0.85, `low`, `medium`, 60, false, false |
| `controls` | Satu kunci per aksi, `mouse_sensitivity` | Lihat DESIGN.md bagian 9, 0.5 |
| `sound` | `master`, `music`, `engine`, `weapons`, `interface`, `mute_in_background` | 0.8, 0.6, 0.8, 0.8, 0.8, true |
| `gameplay` | `camera_distance`, `camera_shake`, `aim_assist`, `hud_scale`, `colorblind_mode` | 1.0, 0.7, true, 1.0, `off` |

Layar penuh tidak menyala sendiri, karena browser hanya mengizinkannya setelah pemain menekan tombol.

## 6. Catatan update

Berkas: `data/updates.json`, terbaru di urutan pertama.

```json
{
  "versions": [
    {
      "version": "0.7.5", "title": "Behind the Scenes", "date": "30 December 2026",
      "new": [],
      "improved": ["The code behind the game is tidier. Nothing changes in how it plays"],
      "fixed": []
    }
  ]
}
```

Pop-up muncul jika `version` terbaru berbeda dari `last_seen_version`.

## 7. Pemeriksaan otomatis

1. Semua rujukan `*_id` menunjuk ke data yang ada.
2. Semua nilai berada di dalam batasnya.
3. Jumlah `weight` item lebih dari 0.
4. Setiap map memiliki titik item dan titik awal sesuai jumlahnya, dengan jarak yang cukup.
5. Jumlah karakter bot tidak kurang dari `max_cars` terbesar pada map yang aktif.

## Driver dan catatan update (v0.7.0)

`data/drivers.json`, satu untuk setiap bot: `real_name`, `age`, `country`, `job`, dan `chapters` (daftar `title` dan `text`, paling panjang 175 huruf). Gambarnya di `assets/ui/`: `driver_<id>.webp` untuk garage, `stand_<id>.webp` untuk lobby dan layar hasil, dan `face_<id>.webp` untuk panel ucapan.

`data/updates.json`: daftar `versions`, yang terbaru di atas. Setiap versi berisi `version`, `title`, `date`, `new`, `improved`, dan `fixed`. Nomor paling atas harus sama dengan versi game.

`data/modes.json`: `same_cars` menentukan apakah satu mobil boleh muncul lebih dari sekali.

`CarData` memiliki `perk_title` dan `perk_text` untuk garage.
