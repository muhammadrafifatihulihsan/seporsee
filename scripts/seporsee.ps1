<#
.SYNOPSIS
  Skrip terpadu pengelola backend seporsee untuk Windows PowerShell 5.1 dan PowerShell 7+.
.EXAMPLE
  .\scripts\seporsee.ps1 setup
  .\scripts\seporsee.ps1 dev
  .\scripts\seporsee.ps1 test-all
  .\scripts\seporsee.ps1 docker-up -WithDb
#>
[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$Command = 'help',
  [switch]$WithDb,
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$ExtraArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RootDir = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $RootDir

function Write-Step([string]$Message) {
  Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Invoke-Checked([string]$File, [string[]]$Arguments) {
  & $File @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "Perintah gagal ($LASTEXITCODE): $File $($Arguments -join ' ')"
  }
}

function Get-PnpmCommand {
  if (Get-Command pnpm.cmd -ErrorAction SilentlyContinue) { return 'pnpm.cmd' }
  if (Get-Command pnpm -ErrorAction SilentlyContinue) { return 'pnpm' }
  throw 'Perintah "pnpm" tidak ditemukan di PATH.'
}

function Ensure-EnvFile {
  if (-not (Test-Path '.env')) {
    Copy-Item '.env.example' '.env'
    Write-Host 'Berkas .env dibuat dari .env.example. Lengkapi kredensial lalu jalankan ulang bila perlu.' -ForegroundColor Yellow
  }
}

function Show-Help {
  @'
seporsee Backend CLI (Windows PowerShell)
Pemakaian: .\scripts\seporsee.ps1 <perintah> [opsi]

Perintah:
  setup         Pasang dependensi, siapkan .env, jalankan migrasi, seed (termasuk akun demo), dan cek doctor.
  dev           Cek kesiapan layanan lalu jalankan server pengembangan (port 8888, auto-reload).
  start         Build TypeScript, terapkan migrasi, lalu jalankan server produksi (api/dist/index.js).
  worker        Jalankan worker latar belakang (reset sandi, cleanup sesi & foto 10 hari).
  db-setup      Jalankan migrasi + grant minimum role runtime + seed awal secara idempoten.
  doctor        Periksa parity .env, PostgreSQL, seed/RAG, email, S3/R2, Google, dan DeepSeek.
  check         Jalankan seluruh gerbang kualitas cepat (skills, lint, typecheck, build, unit test, audit).
  test-all      Jalankan check ditambah seluruh integrasi PostgreSQL, Mailpit, dan SeaweedFS S3.
  docker-up     Build image Docker produksi, jalankan migrasi, lalu nyalakan API + worker (-WithDb opsional).
  docker-down   Hentikan seluruh kontainer Docker Compose seporsee.
  intake-pdf    Ekstrak atau terbitkan PDF pengetahuan RAG (teruskan argumen setelah perintah ini).
  help          Tampilkan bantuan ini.

Contoh:
  .\scripts\seporsee.ps1 setup
  .\scripts\seporsee.ps1 dev
  .\scripts\seporsee.ps1 test-all
  .\scripts\seporsee.ps1 docker-up -WithDb
'@ | Write-Host
}

function Invoke-QualityCheck([string]$Pnpm) {
  if (Get-Command python -ErrorAction SilentlyContinue) {
    Write-Step 'Memverifikasi integritas skill & plugin'
    Invoke-Checked 'python' @('-B', '.agents/verify-skills.py', '--bootstrap')
  }
  Write-Step 'Menjalankan Biome lint'
  Invoke-Checked $Pnpm @('api:lint')
  Write-Step 'Menjalankan TypeScript typecheck'
  Invoke-Checked $Pnpm @('api:typecheck')
  Write-Step 'Membangun kompilasi produksi (api/dist)'
  Invoke-Checked $Pnpm @('api:build')
  Write-Step 'Menjalankan unit test, kontrak 51 operasi OpenAPI, dan suite keamanan'
  Invoke-Checked $Pnpm @('api:test')
  Write-Step 'Memeriksa kerentanan dependensi produksi'
  Invoke-Checked $Pnpm @('audit', '--prod')
}

switch ($Command.ToLowerInvariant()) {
  { $_ -in @('help', '-h', '--help') } {
    Show-Help
  }
  'setup' {
    $pnpm = Get-PnpmCommand
    Write-Step 'Memasang dependensi dari lockfile'
    Invoke-Checked $pnpm @('install', '--frozen-lockfile')
    Ensure-EnvFile
    Write-Step 'Menerapkan migrasi SQL & grant minimum'
    Invoke-Checked $pnpm @('api:db:setup')
    Write-Step 'Menanam data awal & akun seed demo (non-produksi)'
    Invoke-Checked $pnpm @('api:db:seed')
    Write-Step 'Memeriksa kesiapan konfigurasi & layanan'
    Invoke-Checked $pnpm @('api:doctor')
  }
  'db-setup' {
    $pnpm = Get-PnpmCommand
    Ensure-EnvFile
    Write-Step 'Menerapkan migrasi SQL & grant minimum'
    Invoke-Checked $pnpm @('api:db:setup')
    Write-Step 'Menanam data awal & akun seed demo (non-produksi)'
    Invoke-Checked $pnpm @('api:db:seed')
  }
  'doctor' {
    $pnpm = Get-PnpmCommand
    Invoke-Checked $pnpm @('api:doctor')
  }
  'dev' {
    $pnpm = Get-PnpmCommand
    Ensure-EnvFile
    Write-Step 'Memeriksa kesiapan layanan sebelum dev'
    Invoke-Checked $pnpm @('api:doctor')
    Write-Step 'Menjalankan seporsee API pada port 8888 (mode dev)'
    Invoke-Checked $pnpm @('api:dev')
  }
  'start' {
    $pnpm = Get-PnpmCommand
    Ensure-EnvFile
    Write-Step 'Membangun kompilasi produksi'
    Invoke-Checked $pnpm @('api:build')
    Write-Step 'Menerapkan migrasi SQL & grant minimum'
    Invoke-Checked $pnpm @('api:db:setup')
    Write-Step 'Menjalankan seporsee API produksi (api/dist/index.js)'
    Invoke-Checked $pnpm @('api:start')
  }
  'worker' {
    $pnpm = Get-PnpmCommand
    Ensure-EnvFile
    if (Test-Path 'api/dist/jobs/worker.js') {
      Write-Step 'Menjalankan worker terkompilasi (api/dist/jobs/worker.js)'
      Invoke-Checked $pnpm @('api:worker:start')
    } else {
      Write-Step 'Menjalankan worker sumber (api/src/jobs/worker.ts)'
      Invoke-Checked $pnpm @('api:worker')
    }
  }
  'check' {
    $pnpm = Get-PnpmCommand
    Invoke-QualityCheck $pnpm
  }
  'test-all' {
    $pnpm = Get-PnpmCommand
    Invoke-QualityCheck $pnpm
    Write-Step 'Menjalankan integrasi PostgreSQL (termasuk RAG & SSE)'
    Invoke-Checked $pnpm @('api:test:postgres')
    Write-Step 'Menjalankan integrasi Mailpit (OTP & pemulihan sandi)'
    Invoke-Checked $pnpm @('api:test:mailpit')
    Write-Step 'Menjalankan integrasi SeaweedFS S3 SigV4'
    Invoke-Checked $pnpm @('api:test:s3')
  }
  'docker-up' {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Perintah "docker" tidak ditemukan.' }
    Ensure-EnvFile
    Write-Step 'Membangun image Docker produksi seporsee API'
    Invoke-Checked 'docker' @('compose', 'build')
    if ($WithDb) {
      Write-Step 'Menyalakan PostgreSQL 18 dalam Docker'
      Invoke-Checked 'docker' @('compose', '--profile', 'with-db', 'up', '-d', 'postgres')
      Write-Step 'Menjalankan migrasi SQL & grant minimum'
      Invoke-Checked 'docker' @('compose', 'run', '--rm', 'api', 'node', 'api/dist/postgres/setup.js')
      Write-Step 'Menyalakan API (port 8888) + worker + postgres'
      Invoke-Checked 'docker' @('compose', '--profile', 'with-db', 'up', '-d')
    } else {
      Write-Step 'Menjalankan migrasi SQL & grant minimum'
      Invoke-Checked 'docker' @('compose', 'run', '--rm', 'api', 'node', 'api/dist/postgres/setup.js')
      Write-Step 'Menyalakan API (port 8888) + worker'
      Invoke-Checked 'docker' @('compose', 'up', '-d')
    }
  }
  'docker-down' {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Perintah "docker" tidak ditemukan.' }
    Write-Step 'Menghentikan seluruh kontainer Docker Compose seporsee'
    Invoke-Checked 'docker' @('compose', '--profile', 'with-db', 'down')
  }
  'intake-pdf' {
    $pnpm = Get-PnpmCommand
    Invoke-Checked $pnpm (@('api:intake:pdf', '--') + $ExtraArgs)
  }
  default {
    Write-Error "Perintah tidak dikenal: $Command"
    Show-Help
    exit 1
  }
}
