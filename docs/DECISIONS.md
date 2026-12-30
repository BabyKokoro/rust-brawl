# DECISIONS: RUST BRAWL

| No | Tanggal | Keputusan | Alasan |
|---|---|---|---|
| 1 | 2026-12-25 | Godot 4, bukan Unity, Unreal, atau Three.js | Ringan, file berbasis teks, dan sudah lengkap untuk game |
| 2 | 2026-12-25 | PWA di browser untuk PC, ponsel menyusul | Mudah dibagikan tanpa pemasangan |
| 3 | 2026-12-25 | GDScript | Proyek C# di Godot 4 belum dapat diekspor ke web |
| 4 | 2026-12-25 | Ekspor web satu thread | Dapat dipasang di hosting sederhana seperti GitHub Pages |
| 5 | 2026-12-25 | Visual stylized dengan detail padat | Berkarakter dan lebih realistis dijalankan di browser daripada gaya fotorealistis |
| 6 | 2026-12-25 | Pemain dan bot memakai jalur kontrol yang sama | Pilihan Player atau AI menjadi mudah, dan bot tidak dapat curang |
| 7 | 2026-12-25 | Mobil tidak dapat di-upgrade | Pertarungan ditentukan kemampuan, bukan lama bermain |
| 8 | 2026-12-25 | Judul RUST BRAWL | Pilihan pemilik. Ada game serupa bernama Road Brawl, sehingga judul dan merek dagang perlu ditinjau sebelum rilis luas |
| 9 | 2026-12-25 | Target performa diturunkan | Laptop acuan memakai Ryzen 3 3250U dengan 2 inti |
| 10 | 2026-12-25 | Target performa dinaikkan ke 60 FPS di Low dan Medium dengan 4 mobil | Uji v0.1.0 di laptop acuan mencapai batas 60 FPS sampai 8 mobil. Menggantikan keputusan 9 |
| 11 | 2026-12-25 | Reset mobil hanya melepaskan mobil di dekat posisinya | Kembali ke titik awal dapat dipakai untuk kabur dari pertarungan |
| 12 | 2026-12-25 | Sudut map tidak boleh kembar, lorong minimal 7 meter | Masukan pemilik: mobil harus bisa bermanuver di antara kontainer. Berlaku juga untuk Sunset Docks |
| 13 | 2026-12-25 | Halaman memeriksa `version.json` sendiri lewat `tools/web/patch_web_build.py` | Penyimpanan bawaan Godot untuk PWA terus menampilkan versi lama, bahkan setelah Ctrl+F5 |
| 14 | 2026-12-25 | Meriam mengikuti mouse sampai 30 derajat dari depan mobil | Pilihan pemilik. Bisa membidik, tetapi posisi mobil tetap penting, dan dapat dipakai di ponsel nanti |
| 15 | 2026-12-25 | Logo War Face | Pilihan pemilik |
| 16 | 2026-12-25 | Semua percikan, api, dan asap memakai satu kumpulan berisi 360 titik | Menjaga beban laptop acuan stabil walau banyak ledakan |
| 17 | 2026-12-25 | Tidak ada bantuan bidik | Pilihan pemilik setelah mencoba v0.2.0 |
| 18 | 2026-12-25 | Kerusakan semua senjata bawaan diturunkan menjadi 62,5% | Pemilik merasa mobil terlalu cepat hancur. Perbandingan antarsenjata tetap |
| 19 | 2026-12-25 | Bayangan benda diam dilukis sekali ke lantai, bukan dihitung langsung | Di laptop pemilik, memilih High menghentikan game 13,3 detik karena browser menyusun ulang shader |
| 20 | 2026-12-25 | Bullet Storm diturunkan dari 54 menjadi 36 kerusakan | Disetujui pemilik, mengikuti penurunan senjata bawaan |
| 21 | 2026-12-26 | Setiap kemampuan khusus memiliki efek pada mobil di sekitarnya | Permintaan pemilik, agar kemampuan terasa berbeda dari senjata biasa |
| 22 | 2026-12-26 | Shock Sting menjadi Venom Sting dengan awan racun | Pilihan pemilik |
| 23 | 2026-12-26 | Selongsong Bullet Storm adalah model 3D yang digerakkan kartu grafis | Pemilik ingin tampilan lebih realistis, dan cara ini ringan |
| 24 | 2026-12-26 | Loading screen adalah halaman web di luar Godot | Gambar sudah tampil sebelum game selesai diunduh |
| 25 | 2026-12-26 | Sunset Docks memakai sketsa B, Broken Canal | Pilihan pemilik. Kanal membelah map, dan mobil dapat jatuh atau didorong ke air |
| 26 | 2026-12-26 | Item memakai gaya Glow Pad, tepat di tengah alasnya | Pilihan pemilik |
| 27 | 2026-12-26 | Musik menu memakai contoh nomor 2, Rust | Pilihan pemilik. Lagunya dibuat sendiri oleh `tools/audio/make_music.py` |
| 28 | 2026-12-26 | Mobil keempat (class Marksman) maju ke v0.5.0 | Permintaan pemilik. Konsepnya dibahas dulu |
| 29 | 2026-12-26 | Arena uji menjadi map Training dan tetap ada di game | Permintaan pemilik, tempat mencoba semua mobil |
| 30 | 2026-12-26 | Nama cache web diawali `rust-brawl-`, dan game hanya menghapus cache miliknya | Semua aplikasi pemilik di GitHub Pages berbagi satu alamat. Versi lama dapat menghapus file offline aplikasi Godot lain |
| 31 | 2026-12-26 | Repair Kit terakhir yang diambil langsung diganti di titik lain | Satu-satunya cara agar map selalu memiliki minimal 1 Repair Kit |
| 32 | 2026-12-26 | Satu slot item serang, tanpa tukar dan tanpa item jatuh | Permintaan pemilik, mengikuti Twisted Metal. Menggantikan aturan dua slot |
| 33 | 2026-12-26 | Heavy Rocket 35 + 20 di sekitarnya, Homing 2 x 15, Mine 1 x 22 | Disetujui pemilik. Heavy tidak mengejar, jadi satu tembakannya lebih sakit |
| 34 | 2026-12-26 | Semua tong meledak mulai 15 km/jam dan tidak muncul lagi | Permintaan pemilik |
| 35 | 2026-12-26 | Kerusakan tong turun dari 20 menjadi 15 | Usulan Claude, disetujui pemilik. Tiga tong sekaligus terlalu berat untuk STINGER (75 HP) |
| 36 | 2026-12-26 | Mobil keempat adalah TALON (elang). VOLTFIN dan MIRAGE disimpan | Pilihan pemilik. Konsep VOLTFIN dan MIRAGE ada di `tools/blender/concepts_marksman.py` |
| 37 | 2026-12-26 | HUD memakai sketsa A, Steel Plates | Pilihan pemilik, dikerjakan di v0.4.2 |
| 38 | 2026-12-26 | HP 1000 hanya untuk mobil bos. Mobil bos mungkin dapat dimiliki pemain dengan angka yang disesuaikan | Pilihan pemilik |
| 39 | 2026-12-26 | Perapian kode menjadi patch sendiri, v0.4.4, sebelum v0.5.0 | Permintaan pemilik. Kode lebih mudah dirapikan sebelum bot ditambahkan |
| 40 | 2026-12-26 | Setiap blok HP bernilai 10, atau lebih besar untuk mobil dengan HP di atas 140 | Panjang bilah menunjukkan jumlah HP sebenarnya, dan tetap terbaca untuk bos 1000 HP |
| 41 | 2026-12-26 | Panas dihitung per tembakan, dan meriam baru mendingin setelah siap menembak lagi | Temuan pemilik: klik satu-satu dengan Scattergun memberi kerusakan 35% lebih banyak tanpa pernah panas berlebih |
| 42 | 2026-12-26 | Ketajaman v0.4.2 menjadi patokan visual berikutnya | Permintaan pemilik |
| 43 | 2026-12-26 | Mengubah satu baris mesin web Godot setelah export | Baris itu bertanya ke kartu grafis di setiap frame dan membuat game menunggu. Skrip berhenti dengan pesan jika versi Godot baru mengubah bagian ini |
| 44 | 2026-12-26 | Sky Strike memakai sketsa A, Eagle Dive | Pilihan pemilik. Satu titik yang jelas, dengan waktu 1,2 detik untuk menghindar |
| 45 | 2026-12-26 | WARDEN mengemudikan TALON, bukan EMBER, dengan jarak bertarung 40 sampai 75 m | Disetujui pemilik. Setiap bot memiliki mobil sendiri, dan TALON cocok untuk bot yang menjaga jarak |
| 46 | 2026-12-26 | v0.5.0 berisi TALON, dan v0.5.1 berisi empat bot | Disetujui pemilik. Setiap bagian dapat dicoba sendiri |
| 47 | 2026-12-26 | Di v0.5.1, pemain melawan 3 bot acak di Sunset Docks. Mobil hancur kembali setelah 3 detik, dan kill dihitung tanpa pemenang | Disetujui pemilik. Match lengkap ada di v0.6.0 |
| 48 | 2026-12-26 | Railgun hanya memberi setengah kerusakan di bawah 20 m | Kelemahan class Marksman: lemah dari dekat |
| 49 | 2026-12-26 | Kerusakan Railgun 16, bukan 12 | Permintaan pemilik setelah mencoba v0.5.0 |
| 50 | 2026-12-26 | Kapal tetap bergerak | Pemilik khawatir kapal membuat game berat. Hasil ukur: hampir tidak ada beban |
| 51 | 2026-12-26 | Pembatas jalan di depan titik awal Sunset Docks dibiarkan | Pilihan pemilik |
| 52 | 2026-12-26 | Bot hanya menembak sampai 1,2 kali jarak bertarungnya, dan RAZE baru memakai Stampede dari jarak 15 m | Simulasi pertama menunjukkan RAZE menang lebih dari 50%, dan pengemudi lain perlu waktu untuk menghindar |
| 53 | 2026-12-27 | Hard dan Insane dibedakan lewat taktik, bukan hanya reaksi dan akurasi | Permintaan pemilik setelah mencoba v0.5.1 |
| 54 | 2026-12-27 | Kekuatan RAZE dibiarkan, dan tiga bot lain dibuat lebih menyebalkan | Pemilik menganggap serudukan RAZE sebagai tantangan |
| 55 | 2026-12-27 | Tengah atas memakai sketsa A, Steel Clock, dengan waktu tersisa. Waktu berjalan ada di tabel Tab | Pilihan pemilik |
| 56 | 2026-12-27 | Kiri atas hanya FPS dan peta mini, dan kanan atas hanya kabar mobil yang hancur | Permintaan pemilik |
| 57 | 2026-12-27 | Jeda hanya dengan Esc | Permintaan pemilik. Di layar penuh browser, Esc juga keluar dari layar penuh |
| 58 | 2026-12-27 | Assist hanya tampil di mode tim, dan dihitung jika melukai mobil itu dalam 10 detik terakhir | Permintaan pemilik, dengan angka 10 detik yang disetujui |
| 59 | 2026-12-27 | Setiap mobil baru mendapat satu bot sendiri | Beban hanya berasal dari mobil yang ikut match. Pemilik tidak keberatan setelah penjelasan ini |
| 60 | 2026-12-27 | Peta mini hanya menampilkan mobil dalam 50 m, dan bot memiliki peta mini yang sama | Permintaan pemilik. Bot hanya tahu posisinya, dan tidak menembak menembus dinding |
| 61 | 2026-12-27 | Pengemudi mobil sendiri hanya PLAYER atau AI, tanpa nama bot | Permintaan pemilik. Mobil diganti di kartu mobil |
| 62 | 2026-12-27 | HP semua mobil 1,5 kali di Last Car Standing | Pemilik merasa match terlalu cepat selesai |
| 63 | 2026-12-27 | Sky Strike memberi 30 kerusakan di seluruh lingkaran 6 m | Pemilik mengharapkan 30. Aturan lama memberi 12 di bagian luar, dan tidak terlihat jelas |
| 64 | 2026-12-27 | STINGER: meriam 0,95, Venom Sting 10, dan racun 4 per detik | Pemilik merasa kerusakannya terlalu kecil. Angkanya dipilih lewat simulasi |
| 65 | 2026-12-27 | Batas FPS bawaan 60, dan resolusi otomatis hanya di Medium | Disetujui pemilik |
| 66 | 2026-12-27 | Meriam bot terpisah dari arah mobilnya: menembak siapa pun yang terlihat di depannya, HP paling tipis dulu | Permintaan pemilik. Sebelumnya bot terpaku pada satu lawan |
| 67 | 2026-12-27 | Di lorong sempit bot memakai tiga rencana sederhana | Pemilik melihat bot kebingungan di antara kontainer |
| 68 | 2026-12-27 | STINGER: HP 85 dan bonus belakang 40%. Akurasi SLICK turun ke 36% | Angka mobil disetujui pemilik. Dengan angka itu SLICK menang sampai 55% di Normal, jadi akurasi botnya yang diturunkan, bukan mobilnya |
| 69 | 2026-12-27 | F ditahan untuk mengarahkan Sky Strike dan Venom Sting dengan hologram, klik kanan membatalkan | Permintaan pemilik, sketsa A |
| 70 | 2026-12-27 | Titik kemampuan selalu di tanah. Crosshair ke langit berarti jarak penuh, dan lingkarannya kuning | Disetujui pemilik |
| 71 | 2026-12-27 | Kecepatan 1x dan 2x saat menonton dihapus, termasuk tombol X | Pemilik merasa tidak perlu |
| 72 | 2026-12-27 | Driver berwajah manusia dan lebih realistis (gaya C), dan ada driver wanita | Pilihan pemilik |
| 73 | 2026-12-27 | Di Last Car Standing dan Deathmatch tidak ada dua mobil yang sama. Mode tim dan mode lain boleh | Permintaan pemilik |
| 74 | 2026-12-27 | v0.7.0 berisi WARDEN, lobby, garage, cerita, nama, dan catatan update. v0.7.1 berisi driver 3D | Disetujui pemilik, supaya lebih cepat dicoba |
| 75 | 2026-12-27 | Setiap driver punya gaya sendiri di lobby, misalnya bersandar atau tiduran di mobilnya | Permintaan pemilik |
| 76 | 2026-12-27 | PLAY membuka semua mode, dan lobby hanya berisi GARAGE, PLAY, dan SHOP | Disetujui pemilik. Tombol PLAY di samping tombol mode terasa membingungkan |
| 77 | 2026-12-27 | Cerita driver bersifat umum dengan asal negara masing-masing. Dock 7 hanya arena pertama | Permintaan pemilik |
| 78 | 2026-12-27 | Penyabotase Dex Calloway dan adik Aibek Nurlan akan menjadi driver di liga | Permintaan pemilik |
| 79 | 2026-12-27 | Model driver: High lengkap, Medium diringankan, Low paling ringan | Permintaan pemilik, yang bermain di Medium |
| 80 | 2026-12-27 | Panggung lobby dibuat sebagai satu gambar untuk kamera tetap | Tampilannya setara gambar konsep, dan bebannya hampir tidak ada |
| 81 | 2026-12-29 | Special skill di klik kanan, item di F, roda mouse mengganti item. F membatalkan skill yang sedang diarahkan | Permintaan pemilik |
| 82 | 2026-12-29 | Dua slot item, menggantikan satu slot. Homing Missile dihitung satu slot | Permintaan pemilik |
| 83 | 2026-12-29 | Semua bot, juga yang baru nanti, memilih sasaran dari persen HP | Permintaan pemilik. Dengan jumlah HP, TALON selalu diserang duluan |
| 84 | 2026-12-29 | IRONHORN di-buff lewat Scattergun, dan mobil lain tidak di-nerf | Pemilik merasa senjatanya lemah, dan hitungan membenarkannya |
| 85 | 2026-12-29 | WARDEN berhenti di jarak pas dan menembak. TALON tidak diubah dulu | Cara main pemilik sendiri. Boleh di-buff lagi setelah dicoba |
| 86 | 2026-12-29 | Urutan: v0.7.1 kontrol dan item, v0.7.2 bot, v0.7.3 perapian kode, v0.8.0 driver 3D | Disetujui pemilik |
| 87 | 2026-12-29 | Lama match ranked diatur lewat HP per mode, bukan nerf senjata | Angkanya belum dipilih, dibahas bersama sistem ranked |
| 88 | 2026-12-30 | Di fullscreen, Esc hanya membuka pause, dan ditahan untuk keluar | Supaya pause tidak mengeluarkan pemain dari fullscreen. Berlaku di Chrome dan Edge, menggantikan catatan nomor 57 |
| 89 | 2026-12-30 | Pelat senjata dan special skill di HUD dikecilkan | Permintaan pemilik |
| 90 | 2026-12-30 | Resolusi otomatis langsung menuju ukuran yang pas dan mengingatnya | Turun bertahap membuat awal match paling berat |
| 91 | 2026-12-30 | Kejar dan serang menjadi satu keputusan bot, kecuali WARDEN yang menunggu saat lawannya hilang | Disetujui pemilik, supaya WARDEN tetap bermain seperti penembak jitu |
| 92 | 2026-12-30 | Bot mengingat ranjau. Easy dan RAZE masih kadang menabrak ranjau lawan | Pemilik melihat bot menabrak ranjau yang jelas terlihat |
| 93 | 2026-12-30 | Machine Gun 1,45 per peluru, dan MAGPIE menahan bidikan lebih lama | Disetujui pemilik. Senjata EMBER paling lemah di atas kertas. Menggantikan keputusan bahwa EMBER dan MAGPIE tidak diubah |
| 94 | 2026-12-30 | WARDEN, SLICK, dan RAZE menebak gerak lawan saat memakai special skill | Permintaan pemilik |
| 95 | 2026-12-30 | MAGPIE memakai Bullet Storm dari dekat, menahan bidikan, dan menempel dalam 6 m | Disetujui pemilik. Sekarang hanya 8 dari 36 pelurunya yang kena |
| 96 | 2026-12-30 | v0.7.2 dibagi: v0.7.2 cara bertarung, v0.7.3 special skill dan mengemudi, v0.7.4 perapian kode | Disetujui pemilik, supaya jelas perubahan mana yang memengaruhi keseimbangan. Menggantikan urutan nomor 86 |
| 97 | 2026-12-30 | Akurasi bot WARDEN 70% dan MAGPIE 45% | Menyeimbangkan bot tanpa mengubah mobil, seperti nomor 68. Belum dinilai pemilik |
| 98 | 2026-12-30 | WARDEN mendahulukan lawan yang mendekat daripada sasaran jauh yang lebih mudah | Permintaan pemilik setelah mencoba v0.7.2 |
| 99 | 2026-12-30 | Bot memakai peta mini untuk mencari lawan, dan meninggalkan bagian map yang kosong | Permintaan pemilik |
| 100 | 2026-12-30 | Insane lebih sulit: akurasi +25 poin dan reaksi 50% lebih cepat | Pemilik selalu bermain di Insane dan meminta lebih sulit. Angkanya belum dinilai pemilik |
| 101 | 2026-12-30 | Akurasi bot WARDEN 66%, SLICK 46%, dan MAGPIE 39% | Menyeimbangkan bot tanpa mengubah mobil. Menggantikan nomor 97. Belum dinilai pemilik |
| 102 | 2026-12-30 | WARDEN mendapat logika untuk lolos saat terdesak, dan bot lain tidak dilemahkan | Permintaan pemilik |
| 103 | 2026-12-30 | Drift bot dibatasi, dan perapian kode pindah ke v0.7.5 | STINGER terus mengepot. Perapian tidak boleh mengubah cara bermain, jadi rasanya dibereskan dulu |
| 104 | 2026-12-30 | Akurasi bot WARDEN 72% dan SLICK 42% | Menyeimbangkan bot setelah WARDEN lebih sering bergerak. Menggantikan sebagian nomor 101. Belum dinilai pemilik |
| 105 | 2026-12-30 | Driver di v0.8.0 berupa gambar, bukan model 3D. Gambar dirender dari model yang ada, dan bisa diganti ilustrasi nanti | Pilihan pemilik, dan game tetap ringan. Menggantikan nomor 75, 79, dan bagian driver 3D di nomor 86 |
| 106 | 2026-12-30 | Setiap mobil punya pelat nama di belakang dan nomor di samping dengan gaya angka EMBER | Permintaan pemilik. Coretan kuas dicoba dan ditolak |
| 107 | 2026-12-30 | Lobby memakai sketsa A dengan kaki utuh, dan ucapan match memakai panel A di bawah peta | Pilihan pemilik |
| 108 | 2026-12-30 | Ucapan "rival", "low_hp", dan "steal" hanya tampil jika mobilnya terlihat pemain | Panel terdengar di mana saja, jadi SLICK di belakang tidak boleh terbongkar. Belum dinilai pemilik |
