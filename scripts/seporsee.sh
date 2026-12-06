#!/usr/bin/env bash
# Skrip terpadu pengelola backend seporsee untuk Linux, macOS, WSL, dan Git Bash.
# Jalankan dari mana saja: ./scripts/seporsee.sh <perintah>
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

step() {
  printf '\n==> %s\n' "$1"
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Galat: perintah "%s" tidak ditemukan di PATH.\n' "$1" >&2
    exit 1
  fi
}

ensure_env() {
  if [ ! -f ".env" ]; then
    cp .env.example .env
    printf 'Berkas .env dibuat dari .env.example. Lengkapi kredensial lalu jalankan ulang bila perlu.\n'
  fi
}

show_help() {
  cat <<'EOF'
seporsee Backend CLI (Linux / macOS / WSL / Git Bash)
Pemakaian: ./scripts/seporsee.sh <perintah> [opsi]

Perintah:
  setup         Pasang dependensi, siapkan .env, jalankan migrasi, seed (termasuk akun demo), dan cek doctor.
  dev           Cek kesiapan layanan lalu jalankan server pengembangan (port 8888, auto-reload).
  start         Build TypeScript, terapkan migrasi, lalu jalankan server produksi (api/dist/index.js).
  worker        Jalankan worker latar belakang (reset sandi, cleanup sesi & foto 10 hari).
  db-setup      Jalankan migrasi + grant minimum role runtime + seed awal secara idempoten.
  doctor        Periksa parity .env, PostgreSQL, seed/RAG, email, S3/R2, Google, dan DeepSeek.
  check         Jalankan seluruh gerbang kualitas cepat (skills, lint, typecheck, build, unit test, audit).
  test-all      Jalankan check ditambah seluruh integrasi PostgreSQL, Mailpit, dan SeaweedFS S3.
  docker-up     Build image Docker produksi, jalankan migrasi, lalu nyalakan API + worker (--with-db opsional).
  docker-down   Hentikan seluruh kontainer Docker Compose seporsee.
  intake-pdf    Ekstrak atau terbitkan PDF pengetahuan RAG (teruskan argumen setelah perintah ini).
  help          Tampilkan bantuan ini.

Contoh:
  ./scripts/seporsee.sh setup
  ./scripts/seporsee.sh dev
  ./scripts/seporsee.sh test-all
  ./scripts/seporsee.sh docker-up --with-db
EOF
}

run_check() {
  require_cmd pnpm
  if command -v python3 >/dev/null 2>&1; then
    step "Memverifikasi integritas skill & plugin"
    python3 -B .agents/verify-skills.py --bootstrap
  elif command -v python >/dev/null 2>&1; then
    step "Memverifikasi integritas skill & plugin"
    python -B .agents/verify-skills.py --bootstrap
  fi
  step "Menjalankan Biome lint"
  pnpm api:lint
  step "Menjalankan TypeScript typecheck"
  pnpm api:typecheck
  step "Membangun kompilasi produksi (api/dist)"
  pnpm api:build
  step "Menjalankan unit test, kontrak 51 operasi OpenAPI, dan suite keamanan"
  pnpm api:test
  step "Memeriksa kerentanan dependensi produksi"
  pnpm audit --prod
}

COMMAND="${1:-help}"
shift || true

case "$COMMAND" in
  help|-h|--help)
    show_help
    ;;
  setup)
    require_cmd pnpm
    step "Memasang dependensi dari lockfile"
    pnpm install --frozen-lockfile
    ensure_env
    step "Menerapkan migrasi SQL & grant minimum"
    pnpm api:db:setup
    step "Menanam data awal & akun seed demo (non-produksi)"
    pnpm api:db:seed
    step "Memeriksa kesiapan konfigurasi & layanan"
    pnpm api:doctor
    ;;
  db-setup)
    require_cmd pnpm
    ensure_env
    step "Menerapkan migrasi SQL & grant minimum"
    pnpm api:db:setup
    step "Menanam data awal & akun seed demo (non-produksi)"
    pnpm api:db:seed
    ;;
  doctor)
    require_cmd pnpm
    pnpm api:doctor
    ;;
  dev)
    require_cmd pnpm
    ensure_env
    step "Memeriksa kesiapan layanan sebelum dev"
    pnpm api:doctor
    step "Menjalankan seporsee API pada port 8888 (mode dev)"
    pnpm api:dev
    ;;
  start)
    require_cmd pnpm
    ensure_env
    step "Membangun kompilasi produksi"
    pnpm api:build
    step "Menerapkan migrasi SQL & grant minimum"
    pnpm api:db:setup
    step "Menjalankan seporsee API produksi (api/dist/index.js)"
    pnpm api:start
    ;;
  worker)
    require_cmd pnpm
    ensure_env
    if [ -f "api/dist/jobs/worker.js" ]; then
      step "Menjalankan worker terkompilasi (api/dist/jobs/worker.js)"
      pnpm api:worker:start
    else
      step "Menjalankan worker sumber (api/src/jobs/worker.ts)"
      pnpm api:worker
    fi
    ;;
  check)
    run_check
    ;;
  test-all)
    run_check
    step "Menjalankan integrasi PostgreSQL (termasuk RAG & SSE)"
    pnpm api:test:postgres
    step "Menjalankan integrasi Mailpit (OTP & pemulihan sandi)"
    pnpm api:test:mailpit
    step "Menjalankan integrasi SeaweedFS S3 SigV4"
    pnpm api:test:s3
    ;;
  docker-up)
    require_cmd docker
    ensure_env
    step "Membangun image Docker produksi seporsee API"
    docker compose build
    if [ "${1:-}" = "--with-db" ]; then
      step "Menyalakan PostgreSQL 18 dalam Docker lalu menunggu siap"
      docker compose --profile with-db up -d postgres
      step "Menjalankan migrasi SQL & grant minimum"
      docker compose run --rm api node api/dist/postgres/setup.js
      step "Menyalakan API (port 8888) + worker + postgres"
      docker compose --profile with-db up -d
    else
      step "Menjalankan migrasi SQL & grant minimum"
      docker compose run --rm api node api/dist/postgres/setup.js
      step "Menyalakan API (port 8888) + worker"
      docker compose up -d
    fi
    ;;
  docker-down)
    require_cmd docker
    step "Menghentikan seluruh kontainer Docker Compose seporsee"
    docker compose --profile with-db down
    ;;
  intake-pdf)
    require_cmd pnpm
    pnpm api:intake:pdf -- "$@"
    ;;
  *)
    printf 'Perintah tidak dikenal: %s\n\n' "$COMMAND" >&2
    show_help
    exit 1
    ;;
esac
