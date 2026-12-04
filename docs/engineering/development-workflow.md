# Development workflow

Start with the [team Git workflow](team-git.md) for branch ownership, local commits, PR routing, and review.

1. Confirm the requirement against the PRD and clarify decisions that affect correctness.
2. Use OpenSpec to propose significant behavior or architecture changes. Review the proposal, specifications, design, and tasks before implementation.
3. Split work into ordered, independently verifiable tasks. Deliver small changes and use test-driven development for behavior changes.
4. Run the applicable unit, integration, and end-to-end tests. Check security, accessibility, and performance where the change affects them.
5. Review the change against its specification, update the affected documentation and architecture decision records in the same change, and prepare verification and rollback evidence for review.
6. Sync and archive completed OpenSpec changes after verification.

Use `pnpm dlx @playwright/cli` for terminal browser checks when the Playwright skill is relevant. The command runs from pnpm's temporary tool cache.

## Alat agen

1. Buka [AGENTS.md](../../AGENTS.md) dari root repo. Jika klien melewatkannya saat mulai, minta agen membacanya secara eksplisit. Pada Claude Code, pembacaan otomatis mulai tersedia di v2.1.277 dan bergantung pada versi serta pengaturan sesi. [Panduan Claude Code](https://code.claude.com/docs/en/memory#agents-md)
2. Cari skill standalone di `.agents/skills/<skill>/SKILL.md` dan skill paket di `.agents/plugins/packages/<paket>/skills/<skill>/SKILL.md`. Pakai [inventaris skill](bootstrap-audit.md#standalone-skill-inventory) untuk memilih berdasarkan kebutuhan. Baca referensi yang diminta skill sebelum menjalankan langkahnya. [Panduan skill Codex](https://learn.chatgpt.com/docs/build-skills)
3. Jika skill yang dibutuhkan belum tersedia, agen memasangnya otomatis saat izin lingkungan memungkinkan. Gunakan sumber resmi atau sumber yang sudah disetujui di audit bootstrap. Periksa revisi, lisensi, serta berkas yang dipasang. Pasang skill yang dibutuhkan saja di `.agents/`, lalu verifikasi bahwa `SKILL.md` dan referensinya dapat dibaca. Gunakan installer sesuai petunjuk resminya dan pertahankan pemeriksaan bawaannya. Jika sumber baru perlu ditinjau atau akses instalasi tidak tersedia, laporkan kendalanya dan lanjutkan bagian kerja yang bisa dilakukan.
4. Jika skill membutuhkan fitur native, aktifkan paket repo lewat fasilitas klien yang tersedia, misalnya marketplace **SEPORSEE Project** di Codex. Dukungan hook dan MCP bergantung pada klien dan izinnya. Konfigurasi lokal seperti `.codex/config.toml` atau penghubung `CLAUDE.md` berisi satu baris `@AGENTS.md` sudah diabaikan Git. Untuk klien lain, masukkan jalur konfigurasi lokal ke `.gitignore` sebelum membuatnya bila belum tercakup. [Panduan marketplace Codex](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo)

Setelah setup, minta agen menyebut aturan branch kerja dan lokasi skill yang dipilih. Catat perubahan tooling dan hasil pemeriksaannya di [audit bootstrap](bootstrap-audit.md).
