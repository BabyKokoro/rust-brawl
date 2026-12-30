# Gambar driver

Skrip yang membuat gambar keempat driver. Game hanya memakai hasil gambarnya.

- `cast.py raze 740 64`: wajah untuk garage. `stand.py raze 640 64`: badan utuh untuk lobby dan layar hasil.
- `tools/ui/prepare_people.py` memotong hasilnya untuk `assets/ui/`.
- Tubuh dan wajah berasal dari data MakeHuman (`base.obj`, `targets`, dan `rigs`), berlisensi CC0. Sumber: https://github.com/makehumancommunity/makehuman
- Rambut, baju, dan perlengkapan dibuat oleh skrip di folder ini.
- Data MakeHuman dicari di `/tmp/mh`, dan hasilnya disimpan di `/tmp/drv`.
- `scene.py` dan `lobby.py` adalah konsep driver 3D dari v0.7.0 dan tidak dipakai.
