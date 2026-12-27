# SelfEx — Cloud-First Personal Memory Vault

> *"Capture once. Live in the cloud. Remember forever."*

[![License: Proprietary](https://img.shields.io/badge/License-All%20Rights%20Reserved%20(Non--Commercial)-red.svg)](./LICENSE)
[![Built With: Flutter](https://img.shields.io/badge/Built%20with-Flutter%203.19%2B-02569B.svg)](https://flutter.dev)
[![Backend: Supabase](https://img.shields.io/badge/Backend-Supabase%20RLS-3ECF8E.svg)](https://supabase.com)

> **PROPRIETARY NOTICE:** Copyright © 2026–2027 **Madhusudan Singh & Akshit Jain (Team SelfEx)**. All Rights Reserved.  
> This repository is made publicly visible strictly for educational review and competition/investor evaluation (e.g., CATALYST — E-Summit '27, MNIT Jaipur). **No commercial use, redistribution, modification, cloning, or deployment is permitted without express written permission.** See [`LICENSE`](./LICENSE).

---

## Overview

**SelfEx** reimagines mobile capture around a simple principle: **the smartphone is only the lens; the cloud is the film.**

Conventional camera apps record entire gigabyte-scale videos locally and sync only *after* capture completes—leaving users exposed to mid-moment *"Storage Full"* errors, corrupted MP4 headers (`moov atom`) if the phone dies mid-recording, and battery-heavy background sync queues.

SelfEx instead segments video into autonomous 30-second MP4 chunks during recording, queues them in a persistent local Hive NoSQL store, streams up to 4 chunks concurrently to cloud storage via an Android Foreground Service, and purges local copies once verified.

---

## Architecture

```text
┌──────────────────────────────────────────────────────────┐
│                 📱 Mobile Client (Flutter)               │
│                                                          │
│  CameraX Sensor (1080p)                                  │
│    └─► Custom SafeCameraPreview (anti-stretch texture)   │
│    └─► 30s Autonomous Segmenter + Photo/Burst Capture    │
│          └─► Local Hive Queue (kChunkQueueBox: Pending)  │
│                └─► Android Foreground Service (dataSync) │
│                      ├─► connectivity_plus auto-resume   │
│                      └─► Up to 4 concurrent uploads      │
└──────────────────────────┬───────────────────────────────┘
                           │ HTTPS / TLS
                           ▼
┌──────────────────────────────────────────────────────────┐
│                  ☁️ Supabase Backend                     │
│                                                          │
│  • Storage (`vault` bucket): users/{uid}/chunks/...      │
│  • PostgreSQL (`memories`, `albums`) + Row Level Security│
│  • Realtime WebSocket Stream (with silent REST fallback) │
│  • Auth: Email/Password & Google Sign-In                 │
└──────────────────────────────────────────────────────────┘
```

---

## Key Features (MVP v1.0.0)

- **Camera-First Home Experience:** Launches directly into a full-screen viewfinder with swipe-up Timeline access and horizontal swipe mode switching (`PHOTO` / `VIDEO` / `BURST`).
- **Anti-Stretch Custom Preview Engine (`SafeCameraPreview`):** Bypasses Flutter `CameraPreview` orientation distortion during landscape video recording in portrait-locked apps.
- **Pro Viewfinder Gestures:**
  - Two-finger pinch-to-zoom with haptic stops and interactive zoom preset pill (`1.0x` / `2.0x`)
  - Tap-to-focus reticle paired with a vertical drag exposure compensation (`EV`) sun slider
  - Long-press `AE/AF LOCK` with tap-to-unlock
  - Physical device orientation tracking for rotating UI controls without unlocking OS screen rotation
- **Real-Time Segmented Upload & Crash Resilience:**
  - Cuts video every 30 seconds (`kVideoSegmentDurationSeconds`) into valid independent chunks
  - Animated upload progress donut ring around the shutter button and chunk-particle flow to the cloud indicator
  - Offline-first persistent `Hive` queue with exponential backoff retries (`3x`) and automatic FIFO recovery on reconnect
- **Private Timeline, Albums & Search:**
  - Reverse-chronological memory feed grouped by date, custom album selector, video/photo playback, and time-limited sharing
  - Fault-tolerant Realtime subscription with automatic REST fallback when mobile networks drop WebSockets
- **In-App Legal & Attribution Transparency:**
  - Built-in Privacy Policy, Terms of Service, and Open-Source License viewer (`Settings` → `About & Legal`)

---

## Tech Stack

| Layer | Technology | Purpose |
| :--- | :--- | :--- |
| **Framework** | Flutter 3.19+ / Dart 3.3+ | Cross-platform compiled UI & hardware-accelerated rendering |
| **State Management** | `flutter_riverpod` | Reactive, compile-time safe state across camera, upload, and timeline |
| **Navigation** | `go_router` | Declarative routing and auth-state redirects |
| **Camera Hardware** | `camera` (`camera_android_camerax`) | Native CameraX preview, image capture, and segmented video recording |
| **Local Persistence** | `hive` / `hive_flutter` | Crash-resilient local chunk queue |
| **Background Sync** | Android `ForegroundService` (`dataSync`) | Prevents OS Doze / battery savers from killing active uploads |
| **Cloud Backend** | `supabase_flutter` | Authentication, PostgreSQL + RLS, Object Storage, Realtime |
| **Connectivity & Media** | `connectivity_plus`, `video_player`, `chewie`, `video_thumbnail` | Offline detection, playback, thumbnail extraction |

---

## Project Structure

```text
lib/
├── core/
│   ├── config/app_config.dart          # Compile-time env config (--dart-define-from-file)
│   ├── constants/app_constants.dart    # Chunk durations, retry limits, quality tiers
│   ├── router/app_router.dart          # GoRouter configuration & auth guards
│   └── theme/app_theme.dart            # Dark/light palettes and typography
├── features/
│   ├── auth/                           # Email & Google Sign-In repository + AuthScreen
│   ├── camera/                         # CameraScreen, SafeCameraPreview, gestures, overlays
│   ├── search/                         # Search filters & query UI
│   ├── settings/                       # Quality tiers, storage meter, theme, legal notices
│   ├── timeline/                       # Chronological feed, albums, playback, resilient stream
│   └── upload/                         # ChunkModel, UploadServiceNotifier, Hive queue
└── main.dart                           # App entry point, Hive & Supabase initialization
```

---

## Local Setup & Configuration

Secrets and environment identifiers are never committed to source control. Configuration is passed at compile time via `--dart-define-from-file=env.json`.

### 1. Prerequisites
- Flutter 3.19+ (`flutter --version`)
- Dart 3.3+
- Android Studio / Android SDK (minSdk 24, compileSdk 35)
- A configured [Supabase](https://supabase.com) project

### 2. Supabase Database & Security Setup
Apply the SQL migrations in [`supabase/migrations/`](./supabase/migrations/) in chronological order—especially [`20261227000000_harden_vault_owner_rls.sql`](./supabase/migrations/20261227000000_harden_vault_owner_rls.sql)—so that `memories`, `albums`, and `storage.objects` enforce strict per-user Row-Level Security (`auth.uid() = uid`).

### 3. Configure Environment Variables
Copy [`env.example.json`](./env.example.json) to `env.json` (already listed in `.gitignore`):

```bash
cp env.example.json env.json
```

Fill in your project values inside `env.json`:
```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "your-supabase-publishable-or-anon-key",
  "GOOGLE_WEB_CLIENT_ID": "your-google-oauth-web-client-id.apps.googleusercontent.com"
}
```

### 4. Run & Build
```bash
# Install dependencies
flutter pub get

# Run static analysis
dart analyze lib/

# Run on connected device
flutter run --dart-define-from-file=env.json

# Build release APK (Android)
flutter build apk --release --dart-define-from-file=env.json
```

---

## Legal, Privacy & Security Documentation

- [`LICENSE`](./LICENSE) — Proprietary Software License (All Rights Reserved; Non-Commercial Evaluation Only)
- [`NOTICE`](./NOTICE) — Third-Party Open-Source Software Attributions
- [`PRIVACY_POLICY.md`](./PRIVACY_POLICY.md) — Data collection, permissions, RLS isolation, and user deletion rights
- [`TERMS_OF_SERVICE.md`](./TERMS_OF_SERVICE.md) — Acceptable use, content ownership, and liability disclaimers
- [`SECURITY.md`](./SECURITY.md) — Security architecture, vulnerability reporting, and production release checklist
- [`PRD.md`](./PRD.md) & [`REQUIREMENTS.md`](./REQUIREMENTS.md) — Product requirements and system design specs

---

## Team

- **Madhusudan Singh** — Co-Founder (Mobile Architecture, CameraX Pipeline & Cloud Systems)
- **Akshit Jain** — Co-Founder (Backend Systems, Product Strategy & Growth Execution)

© 2026–2027 Madhusudan Singh & Akshit Jain (Team SelfEx). All Rights Reserved.
