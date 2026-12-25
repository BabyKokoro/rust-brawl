# Alur kerja GitHub

## Pembagian tugas

| Siapa | Tugas |
|---|---|
| Claude | Membuat branch, menulis kode dan aset, menjalankan tes, commit, push, menyiapkan PR |
| BabyKokoro | Mencoba build, meminta revisi, dan melakukan merge ke `main` |

## Branch

| Awalan | Untuk |
|---|---|
| `feat/` | Fitur atau versi baru |
| `fix/` | Perbaikan bug |
| `docs/` | Dokumen |
| `chore/` | Peralatan dan perapian kode |

`main` selalu berisi versi yang berjalan. Tidak ada yang push langsung ke `main`.

## Pesan commit

Format: `type: short summary` dalam bahasa Inggris, misalnya `feat: add turbo recharge while drifting`.

## Pull Request

Setiap PR berisi:

1. Apa yang berubah, dalam bahasa sederhana.
2. Cara mencobanya.
3. Hasil tes.
4. Screenshot jika ada perubahan tampilan.

## Versi

Aturan nomor versi ada di [docs/ROADMAP.md](docs/ROADMAP.md). Setelah PR versi digabung, commit di `main` diberi tag, misalnya `v0.1.0`.
