# Changelog

Catatan perubahan setiap versi. Aturan nomor versi ada di [docs/ROADMAP.md](docs/ROADMAP.md).

## v0.8.0: Faces behind the wheel

- Driver berdiri di samping mobilnya di lobby, dari kepala sampai sepatu. Namanya ada di atas kepalanya.
- Pemenang berdiri di layar hasil.
- Cerita setiap driver di garage kini tiga bab pendek.
- Ucapan bot tampil di panel di bawah peta, lengkap dengan wajahnya. Balon putih di atas mobil dihapus.
- Ucapan yang membocorkan siapa yang dekat, misalnya "BEHIND YOU.", hanya tampil jika mobilnya terlihat. Ucapan setelah kill, saat dendam, dan saat menang terdengar dari mana saja.
- IRONHORN dan STINGER mendapat pelat nama di belakang. Pelat TALON kini tergantung di bawah bumper, karena dulu tertutup knalpot dan bulu ekor. Huruf di pelat lebih besar.
- Nomor semua mobil bergaya sama: putih di atas pelat baja. EMBER 07, IRONHORN 02, STINGER 09, TALON 21.
- Diperbaiki: satu error yang muncul sekejap saat memulai lagi setelah menonton.

## v0.7.5: Behind the scenes

Cara bermain tidak berubah.

- Semua skrip game kini di bawah 300 baris. `Pilot`, `BotBrain`, dan `Main` dipecah menurut tugasnya, dan dua kumpulan tes terpanjang juga.
- Setiap mobil punya skrip model sendiri di `tools/blender/`.
- Kode yang berulang disatukan, dan yang tidak dipakai dihapus.
- Alat baru `tests/sim/fingerprint.tscn` membuktikan bahwa perapian tidak mengubah cara bermain.
- `docs/ARCHITECTURE.md` disamakan dengan kode yang sebenarnya.

## v0.7.4: Out of the corner

WARDEN:

- **Terdesak:** jika lawan masuk 18 m, WARDEN membayangkan sembilan gerakan sederhana untuk 1,8 detik ke depan (maju, mundur, belok, rem) dan memilih yang paling menjauhkan. Tepi air, dinding, dan badan mobil lawan ikut dihitung. Setelah berjarak 30 m, ia kembali memakai jalan kabur biasa.
- **Sky Strike sebagai pelindung:** jika lawan menempel dalam 11 m, elangnya dijatuhkan di antara mereka. Anginnya melempar semua mobil kecuali TALON.
- **Pergi lebih awal** dari lawan yang jelas menuju kepadanya, karena mobil itu masih akan bertambah cepat.
- **Tempat menembak** dipilih dari jalan yang sebenarnya: siapa yang lebih dulu sampai, lewat dekat siapa, dan ada berapa jalan keluar. Tempat di seberang kanal menjadi lebih berharga.
- Ia pindah tempat setelah 14 detik, atau setelah 6 detik jika sedang ditembak. Jika sudah berjarak 54 m, ia langsung berbalik dan menembak.
- Akurasinya 72% (sebelumnya 66%), karena sekarang ia lebih sering bergerak.

Drift bot:

- Hanya di tikungan yang lebih tajam, di atas 45% kecepatan tertinggi mobilnya, dan paling cepat setiap 3 detik.

RAZE dan bot lain tetap menekan seperti sebelumnya. Akurasi SLICK 42% (sebelumnya 46%), karena ia paling sering menang selama penyetelan.

## v0.7.3: Special moves

Special skill bot:

- Bot menebak beberapa jalan yang mungkin diambil lawan: terus seperti sekarang, lurus, belok kiri atau kanan, mengerem, menuju Repair Kit, atau menuju bot itu sendiri. Dinding ikut diperhitungkan. Easy tidak menebak. Normal benar membaca lawan 60%, Hard 80%, dan Insane 95% dari waktu.
- **WARDEN** menjatuhkan elang di tempat yang mencakup paling banyak jalan itu, dan menunggu saat lawan sulit lolos.
- **RAZE** memilih arah Stampede dengan cara yang sama, dan membetulkan arahnya selama aba-aba. Ia tidak menyerbu ke arah laut yang hanya dibatasi pagar rendah.
- **SLICK** menyemprot dari belakang, atau saat lawan menghadap kepadanya. Awannya jatuh sedikit di depan lawan.
- **MAGPIE** mendekat dulu, memakai Bullet Storm dari sekitar 12 m, lalu menempel dalam 6 m dan menahan satu sasaran. Juga dipakai sebagai perisai saat ditembak dari dekat.

Kesadaran:

- **Ancaman dekat lebih dulu.** Semua bot menembak lawan dekat yang datang atau membidiknya sebelum memilih yang HP-nya kecil. WARDEN juga mengubah sasarannya, menjaga jarak, dan menembaki lawan itu.
- **Mencari di seluruh map.** Bot mengingat bagian map yang baru saja kosong di peta mininya, dan pindah ke bagian yang paling lama tidak dilihat atau tempat lawan terakhir terlihat.

Mengemudi:

- Drift di tikungan tajam, mulai Normal. Normal juga mengatur kecepatan sebelum tikungan dan berkelok saat ditembak.

Keseimbangan bot:

- **Insane:** akurasi +25 poin (sebelumnya +20), dan reaksi 50% lebih cepat (sebelumnya 40%).
- Akurasi WARDEN 66% (sebelumnya 70%), SLICK 46% (36%), dan MAGPIE 39% (45%).

Diperbaiki:

- Tombol R (juga dipakai bot) tidak lagi menaruh mobil kembali di atas pagar, tempat rodanya menggantung.

## v0.7.2: Smarter fights

Bot:

- **WARDEN** berhenti di jarak yang pas dan menembak terus. Ia baru pergi jika lawan masuk 28 m atau melaju cepat ke arahnya. Jika lawan hilang di balik dinding, ia membidik tempat itu 1,5 detik lalu pindah. Akurasinya 70% (sebelumnya 60%).
- **RAZE** memotong jalur lawan, bukan mengejar dari belakang.
- **MAGPIE** melambat di depan lawan dan menahan bidikannya sampai sekitar 5 detik. Akurasinya 45% (sebelumnya 50%).
- **Ranjau:** bot mengingat ranjau yang dilihatnya dan mengitarinya, juga saat mundur. Ranjau sendiri selalu diingat. Easy dan RAZE masih kadang tidak melihat ranjau lawan. Item yang ditempeli ranjau tidak diambil.
- **Kejar dan serang** menjadi satu keputusan.
- Semua bot memilih sasaran dari persen HP yang tersisa, sehingga TALON tidak lagi selalu diserang duluan.

Mobil:

- **IRONHORN:** Scattergun 1,8 per butir (sebelumnya 1,6) dan sebaran 3 derajat (sebelumnya 4,5).
- **EMBER:** Machine Gun 1,45 per peluru (sebelumnya 1,25).

## v0.7.1: Two items

Baru:

- **Dua slot item.** Roda mouse mengganti item yang aktif. Jika keduanya terisi, senjata tetap di alasnya. Repair Kit dan Turbo Cell tetap langsung dipakai.
- **Tombol baru:** special skill di klik kanan, dan item di F (K tetap bisa). Saat skill sedang diarahkan, F hanya membatalkan: meteran dan item tetap utuh.
- **Fullscreen** di lobby dan menu pause. Di fullscreen, Esc membuka pause tanpa keluar dari fullscreen. Tahan Esc untuk keluar.
- **Menonton:** kartu setiap mobil menampilkan kedua item dan meteran special skill.

Diubah:

- **Kursor dikunci di dalam game** saat bertanding. Crosshair berhenti tepat di batas kiri, kanan, atas, dan bawah, dan langsung kembali saat mouse digeser balik. Satu kali Esc membuka pause, dan RESUME mengunci kursor lagi.
- **Bot membawa dua item** dan memilih sesuai keadaan: Mine saat dikejar, Heavy Rocket untuk lawan yang dekat atau lambat, dan Homing Missile untuk yang jauh dan cepat.
- Bot yang slotnya penuh tidak lagi berkeliling dari alas ke alas.
- Bot melompat untuk mengambil item yang melayang di Sunset Docks.
- **Resolusi otomatis di Medium** menemukan ukurannya saat hitungan mundur, dan mengingatnya untuk match berikutnya. Sebelumnya turun sedikit demi sedikit selama sekitar 8 detik.
- Gambar untuk HUD dimuat di balik loading screen.
- Pelat senjata dan pelat special skill di HUD sedikit lebih kecil.
- Cerita Aibek Nurlan: adiknya perempuan.

## v0.7.0: Neon lobby

Baru:

- **Lobby neon** dengan panggung. Mobil dapat diputar dengan menyeret mouse, dan diganti dengan panah.
- **PLAY membuka semua mode:** Casual dan Training. Campaign dan Tournament masih terkunci.
- **Garage** bergaya blueprint dengan wajah, asal negara, dan cerita setiap driver: RAZE (Afrika Selatan), SLICK (Amerika Serikat), WARDEN (Kazakhstan), dan MAGPIE (Indonesia).
- **Nama pemain** yang tampil di match, dan tersimpan di perangkat.
- **Catatan update** yang muncul sekali setelah versi baru. Semua catatan ada di tombol NEWS.
- Halaman SETTINGS sendiri, dengan FPS TEST di dalamnya.

Diubah:

- **WARDEN lebih pandai menjaga jarak:** pergi sebelum lawan dekat, ke tempat dengan lebih dari satu jalan keluar, menyimpan turbo untuk kabur, menembak sambil mundur, dan menjatuhkan Sky Strike di jalur pengejarnya.
- Tidak ada mobil yang sama di Last Car Standing dan Deathmatch.
- MAGPIE memakai EMBER dengan warna aslinya.
- Mobil di menu selalu digambar tajam, juga di Low dan Medium.

## v0.6.1: Sharper bots

Baru:

- **Mengarahkan Sky Strike dan Venom Sting:** tahan F, geser mouse, lalu lepaskan. Hologram menunjukkan tempat jatuhnya, dan klik kanan membatalkan. F yang ditekan sebentar langsung menembak ke arah crosshair.
- Titiknya selalu di tanah. Jika crosshair mengarah ke langit atau terlalu jauh, kemampuan jatuh di jarak penuh dan lingkarannya kuning.

Diubah:

- **Bot menembak siapa pun yang terlihat di depannya**, dengan HP paling tipis lebih dulu, juga saat mengejar mobil lain, mengambil item, atau kabur.
- **Bot tegas di lorong sempit:** mendesak, menabrak, kabur ke ujung, atau mundur.
- **STINGER:** HP 85 (sebelumnya 75) dan kerusakan dari belakang +40% (sebelumnya +25%).
- **Venom Sting** mengenai titik yang dibidik. Mobil dalam 3 m dari titik itu kehilangan turbo dan senjata, dan awannya tetap 5 m.
- **SLICK** menyerang begitu racunnya mengenai lawan, dan pergi sebelum senjata lawan pulih.
- Akurasi bot disetel ulang: RAZE 32%, SLICK 36%, WARDEN 60%, MAGPIE 50%.

Dihapus:

- Kecepatan 1x dan 2x saat menonton, termasuk tombol X.

## v0.6.0: Matches

Baru:

- **Match lengkap** dari hitungan mundur sampai pemenang, dengan dua mode:
  - **Last Car Standing**: satu nyawa dengan HP 1,5 kali, dan mobil terakhir menang. Jika waktu habis, persentase HP tertinggi menang.
  - **Deathmatch**: mobil hancur kembali setelah 3 detik, dan kill terbanyak menang.
- **Layar pra-match** untuk memilih mode, lawan, jumlah mobil (2 sampai 4), tingkat kesulitan, waktu (3, 5, atau 10 menit), dan pengemudi mobilmu.
- **Menonton pertandingan bot**: pilih AI sebagai pengemudi. Tombol 1 sampai 4 memindahkan kamera, V membebaskan kamera, dan X mempercepat waktu dua kali. Niat setiap bot tertulis di atas mobilnya. Gaya menyetir AI mengikuti mobilmu.
- Di Last Car Standing, kamu menonton sisa match setelah mobilmu hancur.
- **Jam baja** di tengah atas, **peta mini** di kiri atas yang menampilkan mobil dalam 50 m, dan **tabel pemain** saat Tab ditahan.
- **Batas FPS** 30, 60, atau mati di SETTINGS. Bawaannya 60.
- **Resolusi otomatis** di Medium: gambar sedikit mengecil saat FPS turun, lalu tajam lagi saat lancar.
- Layar jeda dengan HP semua mobil, serta layar hasil dengan peringkat dan rival.

Diubah:

- Kiri atas hanya berisi FPS dengan huruf kecil, dan kanan atas hanya berisi kabar mobil yang hancur.
- Jeda hanya dengan Esc. Tombol P tidak dipakai lagi.
- Menu utama: PLAY untuk match, TRAINING untuk mobil sasaran, dan SETTINGS untuk grafis dan daftar tombol.
- **Bot lebih mantap:** satu keputusan dipegang sampai selesai, mundur hanya sekali, dan item yang dekat langsung diambil. Bot juga punya peta mini 50 m.
- **STINGER lebih kuat:** meriam 11,4 kerusakan per detik (sebelumnya 9), Venom Sting 10 (sebelumnya 4), dan racun 4 per detik (sebelumnya 3).
- **Sky Strike** memberi 30 kerusakan di seluruh lingkaran. Sebelumnya hanya di 3 m bagian tengah.
- HUD digambar dengan sepertiga perintah gambar sebelumnya.
- Perlindungan setelah hidup kembali hilang jika menyerang.
- Map, drum, dan lampu kembali utuh di setiap match baru.

Diperbaiki:

- Pesan error langka dari kamera saat mobil hampir tidak berputar.

## v0.5.2: Smarter bots

Diubah:

- **Hard dan Insane kini punya taktik sendiri:** mengambil item di tengah pertarungan, tahu kapan alas terisi lagi, mundur dan mencari Repair Kit saat HP menipis, berlindung, dan berkelok saat dibidik.
- **Insane** juga pergi saat ditembak dua mobil, mengejar mobil yang hampir hancur, dan menunggu lawan yang terluka di Repair Kit.
- Hard dan Insane melihat lebih jauh dan mengatur kecepatan sebelum tikungan, sehingga lebih jarang menabrak.
- **SLICK** menempel di belakang, lalu menghilang begitu ketahuan. **WARDEN** mengintip, menembak, lalu bersembunyi saat meriamnya mendingin. **MAGPIE** merebut item yang sedang kamu tuju.

Diperbaiki:

- Bot di semua tingkat tidak lagi berputar-putar mengelilingi item yang terlalu dekat.
- Bot tidak lagi masuk ke sudut buntu di dekat crane.

## v0.5.1: Four bots

Baru:

- Pertarungan bebas di Sunset Docks melawan **3 bot acak** dari 4 karakter: RAZE (IRONHORN), SLICK (STINGER), WARDEN (TALON), dan MAGPIE (EMBER biru). Mobil hancur kembali setelah 3 detik, dan kill dihitung.
- Bot melihat, mengingat, menyimpan dendam, berburu item, memasang Mine, menghindar, dan saling menyerang. Mereka tidak melihat menembus dinding.
- Empat tingkat kesulitan di menu: Easy, Normal, Hard, dan Insane. Tingkat ini hanya mengubah reaksi, akurasi, dan kecerdikan, bukan HP atau kerusakan.
- Balon ucapan dan klakson bot, serta daftar kill di kanan atas.
- FPS TEST memuat satu putaran dengan 4 bot, sehingga lamanya menjadi 80 detik.

Diubah:

- Kerusakan Railgun naik dari 12 menjadi 16 per tembakan (8 dari dekat).
- Mobil sasaran kini hanya ada di map Training.
- Jika tombol R dipakai dua kali di tempat yang sama, moncong mobil diputar ke arah yang paling lega.

## v0.5.0: TALON takes flight

Baru:

- Mobil keempat **TALON**, class Marksman: 80 HP, 120 km/jam, turbo 155 km/jam.
- Senjata **Railgun**: 12 kerusakan per tembakan sampai 90 m, dan panas berlebih setelah 4 tembakan. Kerusakannya hanya setengah di bawah 20 m.
- Kemampuan **Sky Strike**: elang cahaya menukik ke titik yang dibidik setelah 1,2 detik. 30 kerusakan di tengah, 12 di sekitarnya, dan angin yang melempar semua mobil dalam 10 m.
- Suara Railgun dan elang, serta gambar baru untuk menu dan HUD.

Diperbaiki:

- Skrip pembuat model dapat dijalankan langsung lagi (rusak sejak v0.4.4, tidak memengaruhi game).

## v0.4.4: Lighter and tidier

Cara bermain dan tampilan tidak berubah.

Lebih ringan:

- Game web tidak lagi menunggu kartu grafis di akhir setiap frame.
- Keempat roda mobil digambar sekaligus, dan benda yang sama di map lebih banyak digambar bersama. Pada tampilan dengan banyak mobil, jumlah gambar per frame turun dari 220 menjadi 164.
- Pemeriksaan item dan bayangan mobil lebih hemat.

Dirapikan:

- Kode mobil, arena, dan tes dipecah menurut tugasnya.
- Skrip pembuat model ditulis ulang menjadi modul yang rapi. Bentuk dan cat ke-55 model terbukti sama.
- Tes otomatis kini juga gagal jika sebuah skrip rusak di tengah jalan.

## v0.4.3: Fair heat

Diubah:

- Panas meriam dihitung dari setiap tembakan, bukan dari lama tombol ditahan. Klik cepat satu-satu kini juga membuat meriam panas berlebih, untuk ketiga mobil.
- Meriam mulai mendingin setelah siap menembak lagi. IRONHORN panas berlebih setelah 4 tembakan beruntun.
- Tulisan "F" di kartu mobil pada menu dihapus.

Diperbaiki:

- Mobil di lobby menapak tanah, tidak lagi melayang. Bayangan di bawah setiap ban juga lebih tegas.
- Jarak antar tembakan kini tepat sesuai data.

## v0.4.2: Steel plates and open sea

Baru:

- HUD **Steel Plates**: foto mobil, HP dalam blok, turbo, dan kecepatan di kiri; kemampuan khusus di tengah; meriam, panas, dan satu slot item di kanan. HP yang baru hilang terlihat putih sebentar.
- Gambar untuk setiap senjata dan kemampuan khusus, di HUD dan di menu pilih mobil.
- Model meriam yang berbeda: Machine Gun dengan dua laras panjang dan sabuk peluru, Scattergun dengan empat laras lebar, Pulse Blaster dengan kumparan menyala.
- Laut baru: ombak, pantulan langit dan matahari, garis cahaya, dan buih di tepi dermaga.
- Dua kapal kontainer dan dua kapal tunda berlayar mengelilingi Sunset Docks.

Diubah:

- Peluru keluar tepat dari ujung laras setiap meriam.
- Gambar loading screen diperbarui.

## v0.4.1: One slot and real bullet marks

Diubah:

- Mobil hanya membawa satu item serang. Item lain baru terambil setelah slot kosong. Repair Kit dan Turbo Cell selalu dapat diambil. Tombol Q dan E dihapus.
- Homing Missile: 2 misil, masing-masing 15 kerusakan. Heavy Rocket: 35, ditambah 20 ke mobil lain dalam 5 m. Mine: 1 per item, 22 kerusakan.
- Heavy Rocket lebih sering muncul (bobot 15%), dan selalu ada 1 atau 2 di map.
- Item hanya muncul di alasnya. Mobil yang hancur tidak lagi menjatuhkan item.
- Semua tong meledak saat ditembak atau ditabrak mulai 15 km/jam, berdiri bertiga atau sendiri, dan tidak muncul lagi. Kerusakan per tong 15.

Baru:

- Bekas peluru di setiap permukaan: lubang di logam, pecahan dan debu di beton, luka bakar dari Pulse Blaster, serpihan cat dari mobil, dan percikan di air.
- Selongsong dan asap keluar dari meriam saat menembak.

Diperbaiki:

- Percikan air saat mobil jatuh ke laut kini naik dari permukaan air, bukan setinggi dermaga.
- Tabrakan peluru dengan tangki dan kaki crane mengikuti bentuk yang terlihat.

## v0.4.0: Sunset Docks

Baru:

- Map **Sunset Docks**, 240 x 240 m: dua dermaga dengan kanal di tengah, Crane Deck, Container Alley, Warehouse, Fuel Depot, dan Jump Yard. Kanal diseberangi lewat dua jembatan, Crane Deck, atau lompatan.
- Mobil dapat jatuh atau didorong ke air: 15 HP hilang, lalu mobil kembali ke dermaga.
- Lima item di atas alas bercahaya: Homing Missile, Mine, Repair Kit, Turbo Cell, dan Heavy Rocket.
- Dua slot senjata. Klik kanan atau **K** untuk menembak, **Q** atau roda mouse untuk pindah slot, **E** untuk menukar.
- Homing Missile mengunci lawan di dekat bidikan. Mobil yang dikejar mendapat peringatan, dan belokan tajam pada waktu yang tepat melepaskannya.
- Drum merah meledak saat ditembak atau ditabrak kencang, dan menyulut drum di dekatnya.
- Musik di menu.
- Pilihan map di menu: SUNSET DOCKS atau TRAINING. Loading screen mengikuti map yang dipilih.

Diperbaiki:

- Bayangan, bekas ledakan, dan awan racun kini berada di lantai yang benar saat mobil berada di tempat tinggi.
- Game hanya menghapus file offline miliknya sendiri di browser. Sebelumnya, file offline game Godot lain di alamat yang sama dapat ikut terhapus.

## v0.3.1: Real exhausts

Baru:

- Setiap mobil memiliki knalpot sendiri: empat pipa besar di EMBER, dua cerobong tinggi dan dua pipa bawah di IRONHORN, serta dua pipa menyapu ke atas di STINGER.

Diperbaiki:

- Api turbo keluar dari ujung knalpot dan mengikuti arah pipanya.
- Grafis High ikut disiapkan di balik loading screen.

## v0.3.0: Three cars

Baru:

- IRONHORN dan STINGER dapat dipilih di menu, lengkap dengan statistik, senjata, dan kemampuannya. Mobil yang dipilih terlihat di tengah menu.
- Kemampuan khusus dengan tombol **F** saat meterannya penuh:
  - **Bullet Storm** (EMBER): 36 kerusakan. Selongsong kuningan berputar di sekeliling mobil, melukai mobil yang dekat, dan menahan setengah kerusakan peluru.
  - **Stampede** (IRONHORN): 35 kerusakan dan gelombang yang melempar mobil di sekitar tabrakan.
  - **Venom Sting** (STINGER): mematikan turbo dan senjata lawan, dan meninggalkan awan racun.
- Scattergun untuk IRONHORN dan Pulse Blaster untuk STINGER. STINGER memberi 25% kerusakan tambahan dari belakang.
- Loading screen dengan gambar satu layar penuh, tips, dan kemajuan yang sebenarnya.
- Mobil sasaran kini terdiri dari tiga mobil yang berbeda.

Diubah:

- FPS TEST memakai ketiga mobil dan kemampuan khususnya.
- Semua efek disiapkan di balik loading screen agar tidak tersendat saat pertama kali muncul.

## v0.2.3: Smarter bots, falling lamps

Diperbaiki:

- Mobil yang dikemudikan komputer tidak lagi terus mendorong rintangan. Bot mencari jalan memutar, melambat sebelum tikungan sempit, lalu mundur dan berbelok bila buntu.

Baru:

- Lampu jalan rubuh jika ditabrak dengan kecepatan di atas 25 km/jam atau terkena ledakan dari dekat. Lampunya berkedip, lalu padam. Di bawah 25 km/jam, tiang tetap menahan mobil.

## v0.2.2: Straight aim, real brakes

Diperbaiki:

- Bidikan tidak lagi tertarik ke mobil atau benda di dekatnya. Bidikan selalu tepat di posisi mouse dan hanya berhenti di batas kiri dan kanan.
- Rem selalu menang atas gas. Space ditambah gas kini menghentikan mobil. S ditambah W menahan mobil di tempat.
- Memilih High tidak lagi menghentikan game untuk menyiapkan bayangan.

Diubah:

- Drift dengan gas mempertahankan sebagian kecepatan, tetapi tidak pernah menambahnya.
- Bayangan kontainer dan derek dilukis langsung di lantai, sehingga kini juga tampil di Medium.

## v0.2.1: Your aim

Diubah:

- Meriam tidak lagi membidik atau mengikuti lawan sendiri. Arah tembakan sepenuhnya mengikuti mouse. Tombol J menembak lurus ke depan.
- Mobil lebih tahan lama: kerusakan Machine Gun turun dari 2 menjadi 1,25 per peluru.
- Titik putih penanda mouse di luar batas bidikan dihapus.
- Peluru kini mengenai seluruh badan mobil, termasuk roda dan atap.

Diperbaiki:

- Tembakan dan ledakan lebih ringan. Percikan dan api digerakkan kartu grafis, dan suara disiapkan sejak awal.
- FPS TEST tidak lagi menghasilkan angka 0 saat game berhenti sejenak. Jeda dicatat di laporan.

## v0.2.0: First shots

Baru:

- Machine Gun EMBER. Meriam mengikuti mouse sampai 30 derajat ke kiri dan kanan. Klik kiri menembak. Tombol J menembak tanpa mouse dan membidik sendiri mobil terdekat di depan.
- Meriam panas berlebih setelah 4 detik menembak terus dan dingin dalam 2 detik.
- HP dan armor. Mobil berasap di bawah 60% HP, terbakar di bawah 30%, lalu meledak. Mobil kembali setelah 3 detik dengan perlindungan 2 detik.
- Menabrak mobil lain memberi kerusakan mulai kecepatan 40 km/jam.
- Tiga mobil sasaran: dua diam dan satu berkeliling.
- Drum, peti, dan ban terpental saat ditabrak, ditembak, atau terkena ledakan.
- Bidikan di dalam game, nama dan HP di atas mobil lain, serta panel HP dan panas senjata.
- Suara tembakan, peluru mengenai benda, dan ledakan.
- Logo War Face sebagai ikon aplikasi dan gambar saat memuat.

Diubah:

- Tombol R terkunci 3 detik setelah terkena serangan.
- FPS TEST kini ikut mengukur mobil yang menembak dan meledak.

## v0.1.4: Always up to date

Diperbaiki:

- Browser kadang tetap menampilkan versi lama walau sudah dimuat ulang. Game kini memeriksa versi terbaru setiap dibuka dan memperbarui diri sendiri.
- Suara menabrak kontainer lebih pelan dan lebih berat, tidak lagi nyaring. Bunyi serpihan logam jauh lebih halus.

Baru:

- Nomor versi tampil di pojok kiri atas saat mengemudi.
- Tulisan CAR IS FREE muncul setelah tombol R berhasil.

## v0.1.3: Room to fight

Diubah:

- Arena disusun ulang. Setiap sudut kini berbeda: gudang berbaris, halaman dengan dinding miring, lapangan drift, dan gang dengan gerbang kontainer.
- Lorong antar kontainer minimal 7 meter. Jumlah kontainer turun dari 227 menjadi 104.
- Tombol R tidak lagi memindahkan mobil ke titik awal. Tahan R selama 1 detik saat mobil hampir berhenti untuk melepaskan mobil di dekat posisinya. Jeda pemakaian 5 detik.
- Mobil yang jatuh dari arena kembali ke titik aman terakhir, bukan ke titik awal.
- Suara drum lebih pelan dan tidak nyaring.
- Kursor disembunyikan saat mengemudi dan muncul lagi di menu.

## v0.1.2: Real sounds

Baru:

- Suara mesin, decit ban, dan semua benturan kini berasal dari rekaman asli.
- Setiap bahan memiliki 4 variasi benturan, ditambah 6 suara serpihan logam untuk tabrakan keras.

## v0.1.1: Harbor

Baru:

- Arena uji menjadi pelabuhan: 227 kontainer, empat lapangan kontainer dengan lorong, derek besar yang dapat dilewati, lampu, palet, dan tiang tambat.
- Suara benturan berbeda untuk logam, beton, kayu, drum, ban, dan mobil. Setiap bahan punya beberapa variasi.

Diperbaiki:

- Huruf di sisi kontainer kini berwarna rata.
- Uji FPS mengulang sendiri jika game sempat berhenti lama, dan kini memakai sampai 12 mobil.

## v0.1.0: First drive

Baru:

- EMBER dapat dikemudikan: gas, rem, mundur, drift, dan turbo.
- Arena uji 120 x 120 m dengan ramp, kontainer, dan latar kota senja.
- Tiga tingkat grafis: Low, Medium, dan High.
- Alat uji FPS otomatis dengan 1, 4, dan 8 mobil.
- Suara dasar mesin, ban, turbo, dan benturan.
- Tes otomatis dan build web di GitHub Actions.
- Dokumen proyek, aturan kerja, dan gambar acuan.
