# Design: RUST BRAWL

- **Versi dokumen:** 0.9
- **Acuan scope:** PRD.md v1.0
- **Pratinjau:** [`detail-mobil.jpg`](images/detail-mobil.jpg), [`detail-match.jpg`](images/detail-match.jpg), [`detail-obstacle.jpg`](images/detail-obstacle.jpg), dan [`map-sunset-docks.jpg`](images/map-sunset-docks.jpg)

Keterangan: bagian bertanda **[Usulan]** masih perlu didiskusikan. Semua angka adalah nilai awal dan disetel ulang setelah game dapat dimainkan.

Bahasa: semua nama dan teks di dalam game memakai bahasa Inggris. Dokumen kerja memakai bahasa Indonesia.

## 1. Inti permainan

Mobil-mobil bertarung di arena. Pemain terus memilih di antara tiga hal: **menyerang**, **mengambil item**, atau **menyelamatkan diri**.

1. **Mudah dimainkan, sulit dikuasai.** Pemain baru langsung bisa menembak. Pemain mahir memanfaatkan drift, turbo, dan posisi.
2. **Setiap mobil terasa berbeda.** Perbedaannya pada cara bermain, bukan hanya angka.
3. **Serangan selalu bisa dihindari.** Setiap senjata punya tanda peringatan dan cara menghindar.
4. **Bot bermain dengan aturan yang sama.** Tidak ada penglihatan tembus dinding atau amunisi gratis.

## 2. Mode Casual

| | Last Car Standing | Deathmatch | Team Deathmatch |
|---|---|---|---|
| Versi | Pertama | Pertama | Setelah versi pertama |
| Peserta | Semua lawan semua | Semua lawan semua | 2 tim, sampai 4v4 |
| HP | 1,5 kali HP mobil | HP mobil | HP mobil |
| Nyawa | Satu | Respawn | Respawn |
| Menang | Terakhir bertahan | Kill terbanyak | Total kill tim terbanyak |
| Waktu habis | Persentase HP tertinggi menang | Kill terbanyak menang | Kill tim terbanyak menang |
| Jika seri | Hasil seri | Jumlah hancur paling sedikit, lalu seri | Seri |

Aturan umum (nilai awal):

- Durasi: 3, 5, atau 10 menit. Bawaannya 5 menit.
- Respawn setelah 3 detik di titik yang jauh dari lawan, dengan perlindungan 2 detik. Perlindungan hilang jika menembak.
- Kill diberikan kepada penyerang terakhir dalam 5 detik sebelum mobil hancur.
- Team Deathmatch: serangan tidak melukai teman satu tim. [Usulan]
- Jatuh ke laut: HP berkurang 15, lalu kembali ke titik aman terdekat.
- Rem selalu menang atas gas. Space (rem tangan) menghentikan mobil jika lurus dan membuat drift jika sambil berbelok. Gas saat drift hanya memperlambat hilangnya kecepatan.
- Mobil terbalik: pulih otomatis setelah 2 detik di tempatnya.
- Mobil tersangkut: tahan R selama 1 detik. Hanya bisa saat hampir berhenti (di bawah 12 km/jam), dengan jeda 5 detik. Mobil ditegakkan di tempat kosong terdekat, paling jauh 7 meter dan tidak menembus dinding. HP, turbo, dan item tidak berubah. Mobil tidak pernah kembali ke titik awal.
- Tombol R tidak bisa dipakai dalam 3 detik setelah terkena serangan. Dikerjakan bersama HP di v0.2.0. [Disepakati]
- Bot memakai aturan yang sama.

## 3. Pra-match

Isi yang disepakati: mode, map, jumlah mobil, difficulty, mobil, pengemudi, dan durasi. Semuanya berada dalam satu layar. [Disepakati]

- **Player:** kita mengemudi sendiri.
- **AI:** mobil kita dikemudikan bot, lalu kita menonton. Tidak ada pilihan bot di sini: gaya menyetirnya otomatis mengikuti mobil, dan namanya tetap PLAYER. [Disepakati]
- Pilihan jumlah mobil mengikuti batas maksimal ukuran map.
- Panel map hanya menampilkan map, tanpa penanda posisi mobil. [Disepakati]
- Posisi awal setiap mobil diacak saat match dimulai, sehingga tidak dapat diketahui di pra-match. [Disepakati]
- Bot lawan dipilih acak, dan setiap bot dapat diganti sebelum match dimulai. [Disepakati]
- Satu karakter bot tidak muncul dua kali dalam satu match.
- Di Last Car Standing dan Deathmatch tidak ada dua mobil yang sama. Bot yang mobilnya kamu pakai tidak ikut. Mode tim dan mode lain boleh memakai mobil yang sama. [Disepakati]

### 3.1 Posisi awal

- Setiap map memiliki lebih banyak titik awal daripada jumlah mobil. Sunset Docks memiliki 8 titik.
- Titik diundi untuk setiap match. Jarak antarmobil minimal 60 m di map S, dan mobil tidak saling berhadapan langsung.
- Posisi awal tidak boleh berada di dekat celah tepi atau tepat di atas titik item.

### 3.2 Loading screen [Disepakati]

Gambar memenuhi satu layar. Di atasnya ada judul, satu tips singkat, dan bar kemajuan di tepi bawah. Ada dua gambar: keempat mobil yang bertarung saat game dibuka, dan map dari udara beserta namanya saat map disiapkan.

- Bar mengikuti proses yang sebenarnya, bukan animasi palsu.
- Tips berganti setiap 5 detik dan tidak mengulang tips yang baru saja tampil.
- Layar tampil minimal 2 detik agar tips sempat dibaca.
- Tips diutamakan sesuai situasi: mobil yang dipakai, bot yang dilawan, dan map yang dipilih.

## 4. Class dan mobil

| | Bulwark | Brawler | Striker | Marksman |
|---|---|---|---|---|
| Peran | Tank | Fighter | Assassin | Archer |
| Mobil pertama | IRONHORN | EMBER | STINGER | TALON |
| HP | 120 | 100 | 85 | 80 |
| Armor | 15% | 0% | 0% | 0% |
| HP setara | 141 | 100 | 85 | 80 |
| Kecepatan maksimal | 90 km/jam | 110 km/jam | 130 km/jam | 120 km/jam |
| Kecepatan turbo | 115 km/jam | 145 km/jam | 170 km/jam | 155 km/jam |
| Pengali tabrakan | 1,4 | 1,0 | 0,7 | 0,8 |
| Senjata bawaan | Scattergun | Machine Gun | Pulse Blaster | Railgun |
| Keunggulan class | Tahan serangan, tabrakan kuat | Meteran kemampuan terisi 20% lebih cepat | Kerusakan +40% dari belakang | Jarak tembak terjauh |
| Kelemahan | Sulit menikung | Tidak menonjol di satu hal | Cepat hancur | Lemah dari dekat |

Armor memotong kerusakan yang masuk. Contoh: serangan 20 terhadap IRONHORN menjadi 17.

### 4.1 Kemampuan khusus

| Mobil | Kemampuan | Efek | Cara menghindar |
|---|---|---|---|
| EMBER | **Bullet Storm** | Meriam atap menembak 12 kali per detik selama 3 detik, 1 kerusakan per peluru, paling banyak 36. **Efek:** pusaran selongsong melukai mobil lain dalam 6 m (6 kerusakan per detik) dan menahan setengah kerusakan peluru yang datang | Menjauh lebih dari 6 m dan berlindung di balik dinding |
| IRONHORN | **Stampede** | Melaju lurus selama 1,5 detik, 35 kerusakan dan lawan terpental. Kerusakan dari depan berkurang setengah. **Efek:** tabrakannya mengirim gelombang sejauh 8 m yang melempar mobil lain di sekitarnya, 8 kerusakan | Berbelok ke samping dan tidak berkumpul |
| STINGER | **Venom Sting** | Semburan racun ke satu titik sampai 25 m. Mobil yang paling dekat dengan titik itu, paling jauh 3 m, terkena 10 kerusakan, dan turbo serta senjatanya mati selama 2,5 detik. **Efek:** awan racun selebar 5 m selama 4 detik. Setiap mobil di dalamnya keracunan: 4 kerusakan per detik, sampai 4 detik setelah keluar | Menjaga jarak saat ekornya menyala, dan segera keluar dari awan |

| TALON | **Sky Strike** | Menandai satu titik sampai 90 m. 1,2 detik kemudian elang cahaya menukik ke sana: 30 kerusakan untuk setiap mobil yang menyentuh lingkaran 6 m. **Efek:** angin sayapnya melempar setiap mobil dalam 10 m | Keluar dari lingkaran di tanah, atau rebut jarak dekat |

**Mengarahkan Sky Strike dan Venom Sting** [Disepakati]

- Klik kanan sebentar: langsung ke titik di bawah crosshair. Jika di sana ada mobil, Venom Sting mengikuti mobil itu sampai racunnya keluar.
- Klik kanan ditahan: hologram mengikuti mouse, dan kemampuan keluar saat tombol dilepas. F membatalkan: meteran tetap penuh dan item tidak terpakai. F harus dilepas dulu sebelum dapat memakai item. Hanya pemain yang melihat hologram itu.
- Titiknya selalu di tanah: di kaki dinding, di tepi dermaga jika mengarah ke air, dan di jarak penuh jika mengarah ke langit. Lingkaran berwarna pink, dan kuning saat jaraknya penuh.
- Batasnya mengikuti crosshair, yaitu 30 derajat ke kiri dan kanan.

Setiap kemampuan khusus wajib memiliki efek pada mobil di sekitarnya. [Disepakati] Rincian efek Bullet Storm dan angka-angkanya: [Usulan]

Cara kerja meteran kemampuan:

1. Terisi sendiri 4% per detik, sehingga penuh dalam 25 detik.
2. Terisi tambahan 0,6% per kerusakan yang diberikan dan 0,4% per kerusakan yang diterima.
3. Saat penuh, **klik kanan**. Ada tanda peringatan 0,4 detik, lalu kemampuan aktif dan meteran kosong.
4. Saat mobil hancur di mode respawn, isi meteran berkurang setengah. [Usulan]

## 5. HP, turbo, dan kondisi mobil

- HP tidak pulih sendiri. Pemulihan hanya dari Repair Kit.
- HP di bawah 60%: mobil berasap. Di bawah 30%: mobil terbakar dan tepi layar memerah.
- Saat hancur, mobil meledak dan kehilangan isi slotnya. Tidak ada item yang jatuh.
- Turbo: tahan **Shift**, habis dalam 3 detik, terisi penuh dalam 8 detik. Drift mempercepat pengisian dua kali.

## 6. Senjata dan item

### 6.1 Senjata bawaan

Setiap mobil memiliki senjata bawaan sendiri. Semuanya tanpa batas peluru, tetapi setiap tembakan menambah panas. Menembak terus selama sekitar 4 detik membuatnya panas berlebih, lalu perlu 2 detik untuk dingin. Meriam baru mulai mendingin setelah siap menembak lagi, sehingga klik cepat satu-satu tidak lebih untung daripada menahan tombol.

| Mobil | Senjata | Kerusakan | Kerusakan per detik | Jarak |
|---|---|---|---|---|
| EMBER | **Machine Gun** | 1,45 per peluru, 8 peluru per detik | 11,6 | 60 m |
| IRONHORN | **Scattergun** | 8 butir x 1,8 per tembakan, 0,9 tembakan per detik | 13 | Penuh sampai 20 m, turun menjadi 40% pada 35 m. Sebaran 3 derajat |
| STINGER | **Pulse Blaster** | 0,95 per tembakan, 12 tembakan per detik | 11,4 (16 dari belakang) | 45 m |
| TALON | **Railgun** | 16 per tembakan, 0,8 tembakan per detik | 12,8 (setengahnya di bawah 20 m) | 90 m |

Kerusakan Railgun setengah sampai jarak 20 m, lalu naik dan penuh mulai 28 m.

### 6.2 Item di map

Item muncul di titik tetap, tetapi isinya diundi setiap kali muncul.

| Item | Peluang | Efek | Jumlah |
|---|---|---|---|
| **Homing Missile** | 30% | 2 misil, masing-masing 15 kerusakan, mengunci 1 detik, jangkauan 70 m. Lolos dengan belokan tajam atau berlindung | 2 |
| **Mine** | 20% | 22 kerusakan, aktif setelah 1 detik, hilang setelah 25 detik, berkedip | 1 |
| **Repair Kit** | 20% | Menambah 30 HP | Langsung dipakai |
| **Turbo Cell** | 15% | Mengisi penuh turbo | Langsung dipakai |
| **Heavy Rocket** | 15% | 35 kerusakan langsung, sampai 20 untuk mobil lain dalam 5 m, melaju lurus | 1 |

Slot senjata: [Disepakati]

- Setiap mobil memiliki 2 slot, masing-masing untuk satu item serang. Homing Missile (2 misil) dihitung satu slot.
- Roda mouse mengganti item yang aktif. Setelah item habis, item lainnya menjadi aktif.
- Jika kedua slot terisi, item serang tetap di alasnya.
- Repair Kit dan Turbo Cell langsung terpakai, juga saat kedua slot terisi.

Aturan kemunculan:

- Titik item terisi lagi 25 detik setelah diambil.
- Selalu ada minimal 1 Repair Kit di map.
- Selalu ada 1 atau 2 Heavy Rocket di map.
- Item tampil sebagai model 3D yang berputar tepat di tengah alas bercahaya, tanpa bingkai sudut di sekitarnya. Warna cahaya mengikuti jenis item. [Disepakati]
- Item hanya muncul di alasnya.
- Homing Missile mengunci mobil di dekat bidikan (14 derajat) yang terlihat. Tanpa kuncian, misil terbang lurus. Mobil yang dikejar mendapat peringatan di layar dan suara.
- Mine berlaku untuk semua mobil setelah aktif, termasuk pemasangnya.

### 6.3 Tabrakan

`kerusakan = (kecepatan relatif km/jam - 40) x 0,25 x pengali tabrakan penyerang`

Kerusakan diberikan oleh mobil yang melaju ke arah lawan. Jika keduanya melaju, kerusakan dibagi sesuai kecepatan masing-masing. Mobil yang diam tidak melukai penabraknya. [Usulan]

Nilai minimal 0 dan maksimal 30, sebelum dipotong armor. Contoh: IRONHORN menabrak dengan kecepatan relatif 100 km/jam menghasilkan (100 - 40) x 0,25 x 1,4 = 21 kerusakan.

### 6.4 Perkiraan waktu menghancurkan lawan

Sebagai patokan, dihitung dengan Machine Gun EMBER, tanpa jeda panas berlebih, dan sudah termasuk armor.

| Target | Semua peluru kena | 40% peluru kena |
|---|---|---|
| STINGER | 7,3 detik | 18,3 detik |
| EMBER | 8,6 detik | 21,6 detik |
| IRONHORN | 12,2 detik | 30,4 detik |

Dengan jeda panas berlebih, EMBER yang selalu kena hancur dalam sekitar 13 detik. Nilai ini diturunkan setelah pemilik mencoba v0.2.0 dan merasa mobil terlalu cepat hancur.

## 7. Bot

Jumlah karakter bot mengikuti jumlah mobil maksimal, bukan jumlah mobil dikurangi satu, karena mobil pemain juga dapat dikemudikan AI. Target akhirnya 8 karakter, sedangkan versi pertama membutuhkan 4.

Setiap karakter wajib memiliki kelebihan dan kekurangan yang sepadan. Pemain yang mengenali sifat lawan harus bisa memanfaatkan kelemahannya.

### 7.1 Empat karakter versi pertama

| | RAZE | SLICK | WARDEN | MAGPIE |
|---|---|---|---|---|
| Kepribadian | Agresif | Licik | Hati-hati | Pengumpul |
| Mobil bawaan | IRONHORN | STINGER | TALON | EMBER |
| **Kelebihan** | Reaksi tercepat, tekanan dari dekat sulit dilawan | Serangan dari belakang dan jebakan yang tidak terduga | Akurasi tertinggi, jarang hancur di awal | Slotnya hampir selalu terisi, kuat di akhir match |
| **Kekurangan** | Akurasi rendah, mudah dipancing ke Mine | Lemah dalam duel terbuka | Reaksi paling lambat, lemah saat didekati | Lemah di awal match, jalurnya mudah ditebak |
| Cara melawannya | Jaga jarak dan pasang Mine | Ajak duel berhadapan | Dekati lewat jalur tertutup | Serang lebih awal atau tunggu di titik item |
| Memilih target | Terdekat atau yang terakhir menyerangnya | HP paling rendah | Paling mengancam dirinya | Siapa pun yang merebut itemnya |
| Jarak bertarung | 0 sampai 20 m | 10 sampai 35 m, dari belakang | 40 sampai 75 m | 20 sampai 50 m |
| Mulai mundur | HP di bawah 15% | HP di bawah 35% | HP di bawah 50% | HP di bawah 40% |
| Senjata favorit | Tabrakan, Heavy Rocket | Mine, serangan belakang | Homing Missile | Semua item |
| Waktu reaksi | 0,25 detik | 0,35 detik | 0,45 detik | 0,40 detik |
| Akurasi | 32% | 42% | 72% | 39% |
| Lama dendam | 30 detik | 10 detik | 15 detik | 5 detik, 20 detik jika itemnya direbut |

### 7.2 Empat karakter berikutnya [Usulan, belum didiskusikan]

| Nama | Sifat | Kelebihan | Kekurangan |
|---|---|---|---|
| BOUNTY | Pemburu pemegang kill terbanyak | Menekan pemimpin skor tanpa henti | Mengabaikan ancaman lain di sekitarnya |
| JINX | Kacau, gaya berubah-ubah | Sulit ditebak | Sering mengambil keputusan buruk |
| DASH | Tabrak lari | Sulit dikenai | Kehabisan turbo membuatnya rentan |
| ANVIL | Penjaga wilayah | Sangat kuat di zonanya | Jarang keluar, mudah diserang dari jauh |

Setiap mobil baru membawa satu bot baru dengan sifat sendiri, sampai 8 bot. RAZE, SLICK, WARDEN, dan MAGPIE tetap di mobilnya masing-masing. Pemain dapat mengenali sifat lawan dari bentuk mobilnya, dan setiap pengemudi punya cerita sendiri di v0.7.0.

### 7.3 Cara bot memutuskan

Bot memegang satu keputusan sampai selesai. Keputusan hanya berhenti lebih cepat jika tidak masuk akal lagi (itemnya hilang, lawannya hancur), HP menipis, atau ada item yang sangat dekat. [Disepakati]

Setelah selesai, bot memberi nilai pada setiap pilihan: bertarung, ambil item, perbaiki, kabur, atau pasang jebakan. Nilai dipengaruhi oleh HP, jarak, amunisi, dendam, dan kepribadian. Pilihan dengan nilai tertinggi dijalankan.

- **Mundur adalah satu keputusan:** ke Repair Kit yang diketahui, atau bersembunyi 5 detik jika tidak ada. Setelah itu bot bertarung lagi, dan baru mundur lagi jika HP-nya turun banyak.
- **Item:** bot hanya berangkat ke alas yang diketahui berisi. Di dekat alas bot mengerem supaya cukup berbelok sekali. Item yang melayang diambil dengan ancang-ancang lalu melompat lewat ramp. Bot yang kedua slotnya terisi tidak menuju senjata, dan berkeliling di tempat terbuka. [Disepakati]
- **Memilih item:** Mine saat ada yang mengikuti dari dekat, Heavy Rocket untuk lawan yang dekat (26 m) atau lambat, dan Homing Missile untuk lainnya. Mengganti item butuh 0,3 detik.

- **Menyetir dan menembak terpisah:** arah mobil mengikuti keputusan bot. Meriam, item, dan kemampuan khusus dipakai pada siapa pun yang terlihat di depannya, dengan persen HP paling kecil lebih dulu. Lawan dekat yang datang atau membidiknya selalu didahulukan. Satu sasaran dipegang minimal 1 detik. [Disepakati]
- **Di lorong sempit (mulai Normal):** lawan di depan didesak sambil ditembak, atau ditabrak jika menguntungkan. Lawan di belakang ditinggal dengan gas penuh ke ujung lorong. Bot yang HP-nya jauh lebih tipis mundur lewat ujung yang kosong. [Disepakati]

- **Bertarung adalah satu keputusan:** dari lawan terlihat sampai benar-benar hilang. RAZE, SLICK, dan MAGPIE mengejar lawan yang menghilang. WARDEN menunggu sebentar sambil membidik tempat itu, lalu pindah. [Disepakati]
- **Cara bertarung:** RAZE menuju titik temu kedua mobil. WARDEN berhenti di 28 sampai 75 m dan menembak, dan baru pergi jika lawan benar-benar mendekat. MAGPIE melambat dan menahan bidikannya, lalu datang dari sisi lain. SLICK datang dari belakang. [Disepakati]
- **Ranjau:** bot mengingat ranjau yang dilihatnya dalam 45 m dan mengitarinya. Ranjau sendiri selalu diingat. Easy dan RAZE lebih sering tidak menyadari ranjau lawan. Di tempat sempit tanpa jalan lain, bot akhirnya mengambil risiko. [Disepakati]

- **Ancaman dekat (WARDEN):** siapa pun yang datang dalam 45 m menjadi sasarannya, walaupun ada lawan jauh yang lebih mudah. Ia menjaga jarak sambil menembaki lawan itu. [Disepakati]
- **Terdesak (WARDEN, mulai Normal):** saat lawan sudah menempel, WARDEN lolos dulu dengan gerakan yang paling menjauhkan, dan boleh memakai Sky Strike di dekatnya sendiri untuk melempar lawan. Sesudah itu baru mencari tempat menembak yang baru. Bot lain tetap boleh terus menekannya. [Disepakati]
- **Mencari lawan:** bagian map yang kosong di peta mini tidak dicari lagi untuk sementara. Bot pindah ke bagian yang paling lama tidak dilihatnya, atau ke tempat lawan terakhir terlihat. [Disepakati]
- **Special skill:** bot membayangkan beberapa jalan yang mungkin diambil lawan, hanya dari posisi, arah, dan kecepatan yang juga dilihat pemain. Skill dipakai saat cukup banyak jalan itu kena. Semakin lama menunggu, semakin longgar syaratnya. MAGPIE memakai Bullet Storm dari dekat dan menempel, atau sebagai perisai. [Disepakati]

Pilihan saat ini mendapat sedikit nilai tambahan. Kepribadian disimpan sebagai data, sehingga karakter baru tidak memerlukan AI baru dari nol.

### 7.4 Tanda bahwa bot "hidup"

- **Dendam:** setelah diserang beruntun, RAZE meninggalkan target lamanya dan mengejar penyerangnya.
- **Oportunis:** SLICK masuk ketika dua mobil lain sedang bertarung.
- **Salah:** bot dapat meleset, terlambat mengerem, atau terpancing.
- **Ekspresi:** klakson, dan ucapan seperti "You again!" di panel bawah peta saat melihat musuh yang diingatnya. Ucapan yang membocorkan siapa yang dekat hanya tampil jika mobilnya terlihat. [Disepakati untuk panelnya] Lampu berkedip belum dibuat.
- **Menghindar:** semua bot selain RAZE menjauh dari mobil yang melaju ke arahnya. Bot juga menghindari misil, Mine, racun, lingkaran Sky Strike, dan Stampede.

- **Menyebalkan:** SLICK menghilang begitu ketahuan lalu kembali dari belakang. Setelah racunnya mengenai lawan, ia langsung menyerang dari belakang dan pergi sebelum senjata lawan pulih. WARDEN menembak dari jauh tanpa bergerak, dan pergi ke samping sebelum lawan dekat (mulai Normal). MAGPIE merebut item yang sedang dituju mobil lain (mulai Normal).

### 7.5 Difficulty

| | Easy | Normal | Hard | Insane |
|---|---|---|---|---|
| Waktu reaksi | 2 kali lebih lambat | Sesuai karakter | 20% lebih cepat | 50% lebih cepat |
| Akurasi | -15 poin | Sesuai karakter | +10 poin | +25 poin |
| Menebak gerak lawan untuk special skill | Tidak | 60% benar | 80% benar | 95% benar |
| Menghindari rudal | Jarang | Kadang | Sering | Hampir selalu |
| Menyadari ranjau lawan | 55% | 90% | 95% | Selalu |
| Taktik | Dasar | Sesuai sifat | Mengincar item dan memakai map | Merencanakan beberapa langkah |
| Item di tengah pertarungan | Tidak | Tidak | Sampai 24 m | Sampai 30 m |
| Tahu kapan alas terisi lagi | Tidak | Tidak | Ya | Ya |
| Saat HP menipis | Bertahan | Sesuai sifat | Mundur lebih awal, mencari Repair Kit | Lebih awal lagi, dan pergi saat ditembak dua mobil |
| Berkelok saat ditembak | Tidak | Sedikit | Ya | Ya, lebih lincah |
| Berlindung | Tidak | Tidak | Ya | Ya |
| Menyetir | Biasa | Mengatur kecepatan sebelum tikungan, dan drift | Sama, dengan garis yang lebih halus | Juga melihat lebih jauh |
| Menebak rencana lawan | Tidak | Tidak | Tidak | Menunggu lawan yang terluka di Repair Kit, dan memasang Mine di alas yang berisi |

HP dan kerusakan bot tidak pernah ditambah pada difficulty mana pun.

### 7.6 Yang diketahui bot

- Melihat 95 m ke depan dalam sudut 110 derajat, kira-kira seluas layar pemain, dan tidak menembus dinding.
- Mendengar mobil dalam 22 m di segala arah, selama tidak terhalang dinding.
- Mengetahui posisi mobil dalam 50 m lewat peta mini, sama seperti pemain. Mobil di balik dinding tidak dibidik.
- Mengetahui HP mobil lain hanya saat melihatnya.
- Mengetahui letak alas item, tetapi isinya harus dilihat dulu.
- Melupakan mobil yang tidak terlihat selama 9 detik.

## 8. Map

### 8.1 Kategori ukuran

| Ukuran | Mobil maksimal | Luas acuan | Titik item | STINGER menyeberang | IRONHORN menyeberang |
|---|---|---|---|---|---|
| **S** | 4 | 240 x 240 m | 14 | 6,6 detik | 9,6 detik |
| **M** | 6 | 290 x 290 m | 20 | 8,0 detik | 11,6 detik |
| **L** | 8 | 340 x 340 m | 28 | 9,4 detik | 13,6 detik |
| **XL** | 8 | 420 x 420 m | 36 | 11,6 detik | 16,8 detik |

Luas tiap map boleh berbeda dari acuan sesuai kebutuhan. S, M, dan L memiliki kepadatan mobil yang hampir sama. XL sekitar 1,5 kali lebih luas dari L, sehingga cocok untuk pengejaran dan mobil cepat. Batas 6 dan 8 mobil dipastikan setelah uji performa.

### 8.2 Map pertama: Sunset Docks (S)

Dermaga kontainer 240 x 240 m saat matahari terbenam, dikelilingi laut. Layout **Broken Canal**: kanal selebar 21 m membelah map menjadi dermaga utara dan selatan. [Disepakati]

Cara menyeberang:

- Dua jembatan besi di barat dan timur.
- Crane Deck di tengah, lewat ramp dari utara atau selatan.
- Dua lompatan di samping Crane Deck, dengan jalan ancang-ancang sekitar 50 m.

| Zona | Letak | Fungsi | Cocok untuk |
|---|---|---|---|
| Crane Deck | Tengah, di atas kanal | Tempat tinggi 4,5 m dengan 2 titik item, terbuka dari semua arah | Semua, berisiko tinggi |
| Container Alley | Barat laut | Jalur sempit untuk penyergapan dan Mine | STINGER, SLICK |
| Warehouse | Timur laut | Ruang tertutup dengan 4 pintu | IRONHORN, RAZE |
| Fuel Depot | Barat daya | Tangki sebagai pelindung, drum merah meledak (15 kerusakan per drum) | EMBER, WARDEN |
| Jump Yard | Tenggara | Ramp untuk lompatan, satu item di tengah udara | STINGER |

Pagar tepi memiliki celah, ditandai garis merah di lantai. Mobil yang jatuh ke air kehilangan 15 HP, lalu kembali ke tempat aman terakhir. Jika mobil baru saja diserang (5 detik terakhir), penyerang mendapat kreditnya. Semua drum meledak saat ditembak atau ditabrak mulai 15 km/jam, drum di dekatnya ikut meledak, dan drum tidak muncul lagi sampai match berikutnya.

### 8.3 Map Training [Disepakati]

Arena uji tetap ada di game sebagai map Training dan dapat dipilih di menu sejak v0.4.0. Di sini pemain dapat mencoba semua mobil, termasuk mobil yang belum terbuka, melawan mobil sasaran dan nanti bot latihan. Bermain di Training tidak memberi hadiah.

## 9. Kontrol laptop

| Aksi | Tombol |
|---|---|
| Gas, rem/mundur, belok | W, S, A, D atau tombol panah |
| Drift | Spasi |
| Turbo | Shift |
| Membidik | Mouse, sampai 30 derajat dari depan mobil |
| Senjata bawaan | Klik kiri |
| Menembak tanpa mouse | J, lurus ke depan |
| Kemampuan khusus | Klik kanan. Tahan untuk mengarahkan Sky Strike dan Venom Sting, F untuk membatalkan |
| Item yang aktif | F, atau K |
| Ganti item | Roda mouse |
| Lihat ke belakang | C |
| Lepas dari tersangkut | Tahan R |
| Tabel pemain | Tahan Tab |
| Jeda | Esc |
| Menonton: pindah mobil | 1 sampai 4 |
| Menonton: kamera bebas | V. Lalu W, A, S, D untuk terbang, Spasi dan C untuk naik dan turun, dan geser mouse sambil menekan tombolnya untuk melihat |

Kursor dikunci di dalam game saat mengemudi dan hanya muncul di menu. Crosshair punya posisi sendiri yang berhenti di keempat batasnya. [Disepakati] Satu kali Esc membuka pause, dan RESUME mengunci kursor lagi. Jika RESUME dipilih dengan Esc, browser baru mengunci kursor setelah klik pertama, dan sampai saat itu crosshair mengikuti kursor seperti biasa.

Tombol fullscreen ada di lobby dan di menu pause. Di Chrome, Esc di fullscreen hanya membuka pause. Tahan Esc untuk keluar dari fullscreen.

Meriam mengikuti mouse, tetapi hanya sampai 30 derajat ke kiri dan kanan dari depan mobil. [Disepakati] Batas ini diukur pada jarak 25 meter, sehingga letaknya di layar tetap. Untuk benda yang lebih dekat, meriam boleh berputar 6 derajat lebih jauh. Bidikan selalu berada tepat di crosshair. Tidak ada bantuan bidik: meriam tidak pernah memilih atau mengikuti lawan sendiri. [Disepakati] Bot terikat batas yang sama. Tombol Ctrl tidak dipakai karena Ctrl+W dapat menutup tab browser. Jeda hanya memakai Esc. [Disepakati]

## 10. Tampilan yang akan dibahas satu per satu

| Urutan | Tampilan | Status |
|---|---|---|
| 1 | Lobby (menu utama) | Selesai di v0.8.0: [`game-v0-8-0-lobby.jpg`](images/game-v0-8-0-lobby.jpg) |
| 1b | Pilihan mode | Selesai di v0.7.0: [`game-v0-7-0-modes.jpg`](images/game-v0-7-0-modes.jpg) |
| 2 | Casual: pra-match | Selesai di v0.6.0: [`game-v0-6-0-setup.jpg`](images/game-v0-6-0-setup.jpg), acuan [`prematch-3-map.jpg`](images/prematch-3-map.jpg) |
| 2b | Loading screen | Selesai: acuan [`loading.jpg`](images/loading.jpg) |
| 3 | Garage (mobil dan class) | Selesai di v0.8.0: [`game-v0-8-0-garage.jpg`](images/game-v0-8-0-garage.jpg) |
| 4 | HUD | Tata letak Corners dengan gaya Steel Plates: [`game-v0-4-2-hud.jpg`](images/game-v0-4-2-hud.jpg) |
| 4b | Mode menonton | Selesai di v0.6.0: [`game-v0-6-0-watching.jpg`](images/game-v0-6-0-watching.jpg) |
| 5 | Pause dan layar hasil | Selesai di v0.6.0: [`game-v0-6-0-pause.jpg`](images/game-v0-6-0-pause.jpg) dan [`game-v0-8-0-result.jpg`](images/game-v0-8-0-result.jpg) |
| 6 | Settings | Selesai: acuan [`settings-graphics.jpg`](images/settings-graphics.jpg) dan [`settings-controls.jpg`](images/settings-controls.jpg) |
| - | Pop-up update dan riwayat patch | Selesai: acuan [`update-popup.jpg`](images/update-popup.jpg) dan [`update-history.jpg`](images/update-history.jpg) |
| 7 | Tournament, Campaign, Shop | Setelah versi pertama |

### 10.1 Lobby

- Konsep: Showroom gaya Neon. Mobil pilihan tampil besar di panggung putar. Acuan: [`lobby-2-neon.jpg`](images/lobby-2-neon.jpg). [Disepakati]
- Tombol utama: GARAGE, PLAY, dan SHOP. Di atas: nama, NEWS, dan SETTINGS. [Disepakati]
- PLAY membuka pilihan mode. Mode baru mendapat kartu di sana, sehingga lobby tidak berubah. [Disepakati]
- Driver berdiri di samping mobil sebagai gambar, utuh sampai kaki, bukan model 3D. Pemenang juga berdiri di layar hasil. [Disepakati]
- Setiap mobil punya pelat nama di belakang dan nomor di samping bergaya angka EMBER. [Disepakati]
- CAMPAIGN, TOURNAMENT, dan SHOP tampil terkunci dengan tulisan "Coming Soon". [Disepakati]
- Pemain membuat nama sendiri. Nama tampil di kiri atas lobby, dapat diubah, dan tampil saat match. [Disepakati]
- Judul game: RUST BRAWL. [Disepakati, cek merek dagang belum dilakukan]

### 10.2 Garage

- Menampilkan statistik, senjata bawaan, kemampuan, dan class setiap mobil.
- Versi pertama tidak memiliki kustomisasi. Aksesori menyusul bersama Shop. [Disepakati]
- Mobil tidak dapat di-upgrade agar pertarungan tetap adil. [Disepakati]

- Menampilkan driver, asal negara, cerita, dan alasannya ikut liga. [Disepakati]

RUST BRAWL adalah liga bawah tanah keliling dunia, dan Dock 7 hanya arena pertamanya. Driver datang dari negara mana pun. Rancangan driver, belum dibuat: orang yang menyabotase mobil Dex Calloway, dan adik Aibek Nurlan, keduanya juga driver di liga ini. [Disepakati]

Model driver 3D mengikuti pengaturan grafis: High memakai model lengkap, Medium model yang diringankan, dan Low model paling ringan. [Disepakati]

### 10.3 Catatan update

- Pop-up "What's New" muncul saat game dibuka setelah ada versi baru, dan hanya sekali untuk setiap versi. [Disepakati]
- Isinya nomor versi, lalu daftar NEW, IMPROVED, dan FIXED.
- Semua catatan lama dapat dibuka dari ikon secarik kertas di lobby. [Disepakati]
- Pemain yang baru pertama kali membuka game tidak melihat pop-up, tetapi diminta mengisi nama. [Usulan]
- Versi terakhir yang dilihat disimpan di perangkat, karena game tidak memakai akun.

### 10.4 Settings [Isi disepakati]

| Bagian | Pengaturan |
|---|---|
| Graphics | Kualitas (Low, Medium, High), batas FPS 30, 60, atau mati, skala resolusi, bayangan, efek, tampilkan FPS, layar penuh |
| Controls | Ubah tombol untuk setiap aksi, sensitivitas mouse, kembalikan ke bawaan |
| Sound | Volume Master, Music, Engine, Weapons, dan Interface, serta bisukan saat tab tidak aktif |
| Gameplay | Jarak kamera, guncangan kamera, ukuran HUD, mode buta warna |
| Data | Ubah nama, hapus data tersimpan |

Di Medium, resolusi gambar 3D turun otomatis saat FPS di bawah batas, paling rendah 60%, dan kembali tajam saat lancar. Ukuran yang pas dicari saat hitungan mundur dan diingat di perangkat. HUD selalu tajam. [Disepakati]

Semua pengaturan tersimpan di perangkat dan dapat dibuka juga saat jeda. Perubahan tombol yang bentrok diberi peringatan.

### 10.5 HUD, pause, hasil, dan mode menonton [Isi disepakati]

Peta mini hanya menampilkan mobil dalam jarak 50 m, dan bot memiliki peta mini yang sama. Saat menonton, semua mobil terlihat. [Disepakati]

Susunan HUD: kondisi mobil di kiri bawah, kemampuan khusus di tengah bawah, meriam dan item di kanan bawah, FPS dan peta mini di kiri atas, jam baja dan peringatan di tengah atas, kabar mobil yang hancur di kanan atas. [Disepakati]

Acuan jam baja: [`concept-match-hud.jpg`](images/concept-match-hud.jpg) sketsa A. Acuan tabel Tab: [`concept-tab-table.jpg`](images/concept-tab-table.jpg).

- Jam baja menampilkan waktu tersisa. Di Last Car Standing ada satu mobil kecil untuk setiap peserta, yang menjadi abu-abu saat hancur. Di Deathmatch ada kill kita dan kill lawan terbaik. Di mode tim ada total kill kedua tim.
- Tabel Tab berisi kill dan hancur. Assist hanya ada di mode tim.

- Kondisi mobil: HP, turbo, meteran kemampuan, kecepatan.
- Senjata: panas senjata bawaan, item yang aktif, dan item kedua di sampingnya. Acuan: [`game-v0-7-1-hud.jpg`](images/game-v0-7-1-hud.jpg).
- Match: sisa waktu, mobil yang tersisa atau skor kill, peta mini, kabar mobil yang hancur.
- Lawan: nama dan HP di atas mobil, serta teks reaksi bot seperti "You again!".
- Peringatan: dikunci rudal dan HP rendah.
- Pause: Resume, Settings, Restart Match, Quit to Lobby.
- Hasil: peringkat, kill, kerusakan, waktu bertahan, dan Rival (bot yang paling banyak melukai pemain). Tombol: Play Again, Change Setup, Lobby.
- Mode menonton: pindah mobil dengan tombol 1 sampai 4, kamera bebas dengan V, serta teks niat setiap bot. Kartu setiap mobil menampilkan kedua item dan meteran kemampuan: [`game-v0-7-1-watching.jpg`](images/game-v0-7-1-watching.jpg).

## 11. Hadiah dan progres (setelah versi pertama)

| Situasi | Koin | Membuka mobil dan map di Campaign |
|---|---|---|
| Dikemudikan Player | 100% | Ya |
| Dikemudikan AI | 40% | Tidak |

Aksesori di Shop hanya mengubah tampilan dan tidak menambah kekuatan.

## 12. Arah visual

- Menu memakai gaya Neon: latar malam, panel gelap, aksen biru muda dan merah muda. [Disepakati]
- Gaya stylized dengan detail padat: proporsi dilebihkan, garis tepi gelap, dan permukaan kaya karat, goresan, baut, serta tulisan. Rinciannya ada di ART_BIBLE.md, dengan acuan [`detail-match.jpg`](images/detail-match.jpg) dan [`detail-obstacle.jpg`](images/detail-obstacle.jpg).
- Sunset Docks: langit magenta ke jingga, tanah ungu tua, lampu biru muda.
- Setiap mobil memiliki warna dan siluet sendiri: EMBER merah-kuning, IRONHORN biru-jingga, STINGER hijau-ungu.
- Warna di HUD selalu disertai ikon agar terbaca oleh pemain buta warna.

## 13. Suara [Usulan rincian]

Target: suara terasa nyata dan bertenaga, sedangkan visualnya tetap stylized.

| Kelompok | Isi |
|---|---|
| Musik | Lobby, match, 30 detik terakhir yang lebih tegang, menang, kalah |
| Mobil | Mesin berbeda tiap mobil dan mengikuti kecepatan, turbo, drift, rem, tabrakan ringan dan keras, mobil terbakar |
| Senjata | Tembakan setiap senjata, peluru mengenai logam, peringatan rudal, ledakan, panas berlebih |
| Kemampuan | Tanda peringatan dan suara khas Bullet Storm, Stampede, dan Venom Sting |
| Item | Bunyi berbeda untuk setiap jenis item, item muncul, slot penuh |
| Lingkungan | Laut, angin, logam berderit, burung camar |
| Antarmuka | Pilih, kembali, mulai match, pop-up |

Aturan:

- Setiap suara yang sering terdengar memiliki 3 sampai 5 variasi agar tidak monoton.
- Suara penting (peringatan rudal, HP rendah) selalu terdengar di atas suara lain.
- Suara lawan terdengar dari arah dan jarak yang benar.
- Musik memadukan rock/metal dengan synthwave. [Disepakati]
- Hanya memakai suara buatan sendiri atau berlisensi bebas, dan sumbernya dicatat.
- Efek ruang dan gema dimasukkan langsung ke berkas suara, karena efek suara langsung di versi web terbatas.

## 14. Proses desain konten baru

Untuk mobil, map, bot, dan tampilan:

1. Diskusi konsep.
2. Dua sampai tiga sketsa pilihan.
3. Pemilik proyek memilih.
4. Model atau tampilan akhir dibuat dengan tingkat detail minimal setara ART_BIBLE.md. [Disepakati]

## 15. Yang akan diuji lebih dulu

1. Apakah mengemudi saja sudah terasa enak, sebelum ada senjata.
2. Apakah pertandingan 4 mobil di 240 x 240 m terasa ramai, bukan sepi.
3. Apakah setiap kepribadian bot dapat ditebak tanpa melihat namanya.
4. Apakah tidak ada mobil atau bot yang menang lebih dari 50% dalam 100 simulasi.
5. FPS dengan 4, 6, 8, dan 10 mobil.
