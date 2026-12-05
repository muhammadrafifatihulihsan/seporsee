# seporsee

seporsee dirancang untuk membantu pengguna mengenali makanan dari foto, memahami estimasi kandungan gizinya, dan bertanya kepada Asisten AI yang mengacu pada pedoman serta sumber gizi terkurasi. Pengguna dapat mengoreksi identifikasi makanan dan porsi agar estimasi mencerminkan informasi yang mereka ketahui.

## Status proyek

Repositori ini telah memiliki PRD v1.1, OpenSpec, perangkat kerja agen, fondasi awal aplikasi klien Flutter ([`app/`](app/README.md)) untuk target Android dan Web, serta penanda dasar backend TypeScript ([`api/`](api/README.md)). Implementasi fitur produk lengkap akan dikerjakan pada tahap berikutnya. PRD memprioritaskan pengalaman mobile dan mendeskripsikan web sebagai kanal pendukung.

## Mulai dari sini

| Tujuan | Dokumen |
| --- | --- |
| Menemukan aturan, spesifikasi, dan perintah verifikasi | [Indeks dokumentasi](docs/README.md) |
| Menjalankan dan memverifikasi aplikasi Flutter (`app/`) | [Panduan aplikasi Flutter](app/README.md) |
| Menjalankan dan memverifikasi penanda backend (`api/`) | [Panduan backend API](api/README.md) |
| Mulai kerja di branch `rafi`, `melia`, atau `hasan` | [Panduan kolaborasi](docs/engineering/team-git.md) |
| Memahami produk dan batasan estimasi gizi | [PRD SEPORSEE v1.1](docs/product/seporsee-prd-v1.1.md) |
| Menyiapkan kontribusi dan memverifikasi perubahan | [Panduan kontribusi](.github/CONTRIBUTING.md) dan [alur pengembangan](docs/engineering/development-workflow.md) |
| Memberi instruksi kepada agen dan membuka skill | [AGENTS.md](AGENTS.md) dan [panduan alat agen](docs/engineering/development-workflow.md#alat-agen) |
| Melihat status alat, skill, plugin, dan MCP | [Audit bootstrap](docs/engineering/bootstrap-audit.md) |
| Mengusulkan perubahan spesifikasi | [Konfigurasi OpenSpec](openspec/config.yaml) |

Dari root repositori, periksa branch aktif dan cek apakah OpenSpec membaca workspace.

```bash
git status --short --branch
python -B .agents/verify-skills.py --bootstrap
openspec --version
openspec list --json
```

Di Windows, gunakan `openspec.cmd` jika PowerShell memblokir launcher `.ps1`. Daftar perubahan kosong adalah hasil yang valid. Untuk pekerjaan browser, jalankan `pnpm dlx @playwright/cli --help` dari root sebelum memakai CLI.

## Komunitas

- Baca [kode etik](.github/CODE_OF_CONDUCT.md) sebelum berpartisipasi.
- Gunakan [panduan dukungan](.github/SUPPORT.md) untuk menentukan tempat bertanya atau melaporkan masalah.
- Laporkan temuan keamanan melalui jalur privat sesuai [kebijakan keamanan](.github/SECURITY.md).
