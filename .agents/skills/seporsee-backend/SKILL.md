---
name: seporsee-backend
description: Plan, implement, review, or verify the seporsee Android backend in this repository, including Fastify routes, PostgreSQL, native Google sign-in, email OTP, media retention, DeepSeek orchestration, or deployment. Routes work to the project contracts and focused security, testing, and operations skills.
---

# Backend seporsee

Baca [AGENTS.md](../../../AGENTS.md), [indeks backend](../../../docs/engineering/backend/README.md), dan spesifikasi OpenSpec untuk irisan yang sedang dikerjakan. Cek status implementasi di repo sebelum menyatakan rute, command, atau integrasi tersedia.

## Pilih acuan sesuai tugas

| Jika mengerjakan | Baca panduan proyek dan skill yang relevan |
| --- | --- |
| Rute, OpenAPI, dan batas modul | [Arsitektur](../../../docs/engineering/backend/architecture.md) dan [API and Interface Design](../../plugins/packages/agent-skills/skills/api-and-interface-design/SKILL.md). |
| Google Android, OTP, dan sesi | [Autentikasi](../../../docs/engineering/backend/auth.md), [Security and Hardening](../../plugins/packages/agent-skills/skills/security-and-hardening/SKILL.md), serta [Flutter Authentication](../../plugins/packages/flutter-skills/skills/flutter-authentication/SKILL.md) untuk pekerjaan klien. |
| Query, migrasi, indeks, pool, atau batas akses DB | [Arsitektur](../../../docs/engineering/backend/architecture.md#postgresql) dan [skill PostgreSQL resmi Supabase](https://github.com/supabase/agent-skills/tree/main/skills/supabase-postgres-best-practices) untuk bagian yang diperlukan. Gunakan panduan tersebut juga pada PostgreSQL lokal. |
| Unggah, retensi, atau impor PDF | [Media dan dokumen](../../../docs/engineering/backend/storage.md) dan [Security and Hardening](../../plugins/packages/agent-skills/skills/security-and-hardening/SKILL.md). Untuk perubahan yang perlu review keamanan, gunakan analisis defensif dan tes regresi sesuai batas sesi. |
| Logika, tes, dan clean code | [Verifikasi backend](../../../docs/engineering/backend/quality.md), [Test-Driven Development](../../plugins/packages/agent-skills/skills/test-driven-development/SKILL.md), dan [Code Review and Quality](../../plugins/packages/agent-skills/skills/code-review-and-quality/SKILL.md) bila mereview. |
| Pipeline, deployment, dan operasional | [Runbook](../../../docs/engineering/backend/deployment.md), [CI/CD and Automation](../../plugins/packages/agent-skills/skills/ci-cd-and-automation/SKILL.md), dan [Shipping and Launch](../../plugins/packages/agent-skills/skills/shipping-and-launch/SKILL.md) untuk kesiapan rilis. |

## Cara mengambil irisan

1. Cocokkan entry point, kontrak OpenAPI, migrasi, dan pemanggil Flutter yang akan berubah. Terapkan aturan domain di Fastify/PostgreSQL. Validasi provider pada batasnya. Baca acuan pustaka dan kuota resmi bila keputusan bergantung pada versi atau paket.
2. Jaga urutan scan. ML Kit di perangkat memberi sinyal kelayakan foto hidangan, DeepSeek memprediksi kandidat, dan koreksi pengguna mendahului kalkulasi terkonfirmasi dari sumber. Simpan entri hanya pada tindakan eksplisit. Verifikasi tenggat media server 10 hari, metadata yang tetap tersimpan, serta pilihan foto lokal.
3. Untuk setiap operasi, hubungkan schema Fastify ke OpenAPI/Swagger UI, tes otomatis, tes keamanan yang sesuai, dan bukti uji manual. Catat `operationId` sesuai [kontrak pengujian API](../../../docs/engineering/backend/api-testing.md). Gunakan `fastify.inject()` untuk HTTP, PostgreSQL/SeaweedFS/Mailpit untuk integrasi lokal, dan staging berizin untuk smoke test R2, Resend, atau Google. Pisahkan laporan fixture, integrasi lokal, dan pengujian provider nyata. Jangan pindah ke commit berikutnya sebelum memeriksa staged diff dan hasil cek irisan.
