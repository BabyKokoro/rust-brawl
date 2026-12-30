# TEST PLAN: RUST BRAWL

## 1. Jenis tes

| Tes | Yang diperiksa | Siapa | Kapan |
|---|---|---|---|
| Unit | Rumus dan aturan (kecepatan, turbo, kerusakan, undian item) | Otomatis | Setiap perubahan |
| Data | Semua file `data/` sah menurut SCHEMA.md | Otomatis | Setiap perubahan |
| Simulasi | Mobil dan bot berjalan tanpa gambar | Otomatis | Setiap perubahan |
| Build web | Game terbuka di browser tanpa error, disertai screenshot | Otomatis | Setiap PR |
| Performa | FPS di laptop acuan | Pemilik | Setiap versi |
| Rasa bermain | Apakah enak dan seru | Pemilik | Setiap versi |

Tes otomatis tidak dapat menilai apakah game terasa enak. Karena itu dua baris terakhir selalu membutuhkan pemilik.

Semua tes dijalankan dengan `tests/run_all.sh`. Isinya dibagi menurut topik di `tests/suites/`. Tes juga dianggap gagal jika sebuah skrip rusak di tengah jalan.

## 2. Uji per versi

| Versi | Uji utama |
|---|---|
| v0.1.0 | Mobil melaju, berbelok, drift, turbo, melompat dari ramp, dan pulih saat terbalik. Alat uji FPS berjalan |
| v0.2.0 | Kerusakan, armor, dan panas senjata sesuai rumus |
| v0.3.0 | Meteran dan ketiga kemampuan sesuai data |
| v0.4.0 | Undian item, minimal 1 Repair Kit, 1 sampai 2 Heavy Rocket |
| v0.4.2 | Setiap mobil, senjata, kemampuan, dan item memiliki gambar. Peluru keluar dari ujung laras. Kapal di luar jangkauan |
| v0.4.3 | Klik cepat membuat ketiga meriam panas berlebih, dan mobil di lobby menapak tanah |
| v0.4.4 | Semua tes lama tetap lulus, dan gambar sama dengan v0.4.3 |
| v0.5.0 | Kerusakan Railgun dari dekat dan jauh. Sky Strike: titik, jeda 1,2 detik, kerusakan, dan angin |
| v0.5.1 | 100 match bot tanpa error, tidak ada bot tersangkut lebih dari 5 detik, tidak ada yang menang lebih dari 50%. Alatnya `tests/sim/bot_sim.tscn` |
| v0.5.2 | Sama seperti v0.5.1, ditambah perbandingan keempat difficulty (`level=mixed`) dan uji menyetir `tests/sim/driving_course.tscn` |
| v0.6.0 | Match selalu berakhir dengan pemenang atau seri. Tesnya di `tests/run_match_tests.tscn` |
| v0.6.1 | Bot memilih HP paling tipis, rencana di lorong, F ditahan, dilepas, dan dibatalkan, serta titik di langit, dinding, dan air |
| v0.7.0 | Semua layar dapat dicapai dan tidak ada jalan buntu. Nama, catatan update, dan mobil tidak kembar diuji otomatis |
| v0.7.1 | Crosshair di keempat batas, dua slot, F yang membatalkan, dan setiap bot melompat untuk item yang melayang. Di Chrome dengan mouse dan keyboard sungguhan: satu kali Esc, RESUME, dan fullscreen |
| v0.7.2 | Bot dibandingkan dengan v0.7.1 lewat 80 match: kemenangan, kerusakan, ranjau, dan jumlah keputusan |
| v0.7.3 | Sama seperti v0.7.2, ditambah skill yang kena, lama bot mencari lawan, `level=mixed`, dan `driving_course` |
| v0.7.4 | Bot dibandingkan dengan v0.7.3, ditambah duel WARDEN melawan RAZE `tests/sim/sniper_duel.tscn` |
| v0.7.5 | Sidik jari `tests/sim/fingerprint.tscn` sama dengan v0.7.4, dan bentuk semua model sama |
| v0.8.0 | Setiap driver punya tiga gambar dan cerita yang muat, panel ucapan tidak membocorkan lawan yang dekat, dan nama serta nomor mobil terbaca di dalam game |
| v0.8.1 | Setiap pengaturan berfungsi dan tersimpan |
| v0.9.0 | Target FPS di PRD.md tercapai |

## 3. Laporan uji dari pemilik

Cukup kirim:

1. Screenshot hasil uji FPS.
2. Satu kalimat tentang rasa mengemudi, misalnya "beloknya terlalu licin".
3. Hal yang terlihat aneh, dengan screenshot jika bisa.
