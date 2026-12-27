#!/usr/bin/env pwsh
# setup.ps1 — SelfEx project initializer

Write-Host "SelfEx Setup Script" -ForegroundColor Cyan
Write-Host "===================" -ForegroundColor Cyan

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "Flutter not found in PATH." -ForegroundColor Red
    Write-Host "Download Flutter: https://docs.flutter.dev/get-started/install/windows" -ForegroundColor Yellow
    exit 1
}

Write-Host "Flutter found: $(flutter --version | Select-Object -First 1)" -ForegroundColor Green

if (-not (Test-Path "env.json")) {
    Write-Host "env.json not found. Copying from env.example.json..." -ForegroundColor Yellow
    Copy-Item "env.example.json" "env.json"
    Write-Host "Please edit env.json with your Supabase URL, publishable key, and Google Web Client ID." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Installing dependencies..." -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host ""
Write-Host "Running dart analyze on lib/..." -ForegroundColor Cyan
dart analyze lib/
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host ""
Write-Host "To run SelfEx:" -ForegroundColor White
Write-Host "  flutter run --dart-define-from-file=env.json" -ForegroundColor DarkGray
Write-Host "  flutter build apk --release --dart-define-from-file=env.json" -ForegroundColor DarkGray
