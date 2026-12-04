# Panduan kontribusi

Mulai dari [README](../README.md) dan [PRD SEPORSEE v1.1](../docs/product/seporsee-prd-v1.1.md). Repositori sedang menyiapkan fondasi pengembangan. Proposal, koreksi dokumentasi, dan perbaikan tooling dapat dibahas melalui issue.

## Branch dan pull request

Rafi bekerja di `rafi`, Melia di `melia`, dan Hasan di `hasan`. Push ke branch sendiri, lalu pilih `development` sebagai base PR. Rafi meninjau dan menggabungkan PR kontribusi ke `development`, lalu mempromosikan `development` ke `main` lewat PR. Buat commit lokal setelah tiap perubahan yang sudah diverifikasi. Ikuti [panduan kolaborasi](../docs/engineering/team-git.md) untuk sinkronisasi, review, dan atribusi.

## Mengusulkan perubahan

1. Cari issue atau perubahan OpenSpec yang sudah membahas hal serupa. Tautkan konteks yang relevan.
2. Jelaskan masalah, siapa yang terdampak, dan hasil yang diharapkan. Gunakan OpenSpec untuk perubahan fitur, perilaku, atau arsitektur yang signifikan.
3. Buat perubahan yang fokus. Gunakan pnpm dari root untuk pekerjaan Node.js dan TypeScript, serta Pub untuk Flutter dan Dart. Ikuti [alur pengembangan](../docs/engineering/development-workflow.md) dan [pemeriksaan kualitas](../docs/engineering/quality-gates.md).
4. Jalankan pemeriksaan yang relevan. Catat perintah, hasil, dan cakupan yang masih perlu diuji. Perbarui dokumentasi yang terdampak dalam perubahan yang sama.
5. Ajukan pull request dengan konteks, ringkasan perubahan, dan bukti verifikasi. Untuk perubahan tooling agen, perbarui [audit bootstrap](../docs/engineering/bootstrap-audit.md).

Gunakan data sintetis atau contoh anonim saat melaporkan masalah. Jaga token, kredensial, foto pengguna, dan data kesehatan pribadi di luar issue, pull request, dan riwayat Git. Ikuti [kode etik](CODE_OF_CONDUCT.md) dan gunakan jalur privat untuk [temuan keamanan](SECURITY.md).
