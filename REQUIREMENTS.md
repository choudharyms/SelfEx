# REQUIREMENTS.md — Selfex

> **Cross-reference:** Product rationale, user personas, and UX direction are detailed in [PRD.md](./PRD.md).

---

## 1. Project Overview & Vision

**Selfex** is a cloud-first personal camera app that treats cloud storage as the *primary* storage medium, not a backup. Every photo or video recorded by Selfex is chunked and streamed to the user's cloud storage in real time — the device acts as a capture instrument, not an archive.

| Attribute | Value |
|-----------|-------|
| **Platform** | Flutter (Android + iOS) |
| **Backend** | Supabase (Auth, Database, Storage) |
| **Nature** | Private memory vault — NOT social media |
| **Core Differentiator** | Chunk-based, recording-time cloud upload — no full file needed before upload begins |
| **Future Scalability** | Pluggable storage backend (Supabase → Cloudflare R2 / Backblaze B2 / AWS S3) |

---

## 2. Target Users

### Primary Users
| Persona Type | Description |
|---|---|
| **Heavy video creators / vloggers** | Record long-form content and need reliable cloud safety without managing device storage |
| **Frequent travelers** | Capture large volumes of media across locations; want automatic organization by place and date |
| **Family archivists** | Long-term preservation focus; want a trustworthy private vault for family memories |

### Secondary Users
| Persona Type | Description |
|---|---|
| **Casual photographers** | Occasional capture, appreciate simplicity and automatic backup |
| **Privacy-conscious users** | Actively avoid social-media-style apps; want private-by-default storage |
| **Tech-early-adopters** | Interested in AI features (post-MVP) and cutting-edge mobile camera capabilities |

---

## 3. Functional Requirements

### 3.1 Camera & Recording

| ID | Requirement | Priority |
|----|-------------|----------|
| CAM-01 | App opens directly to full-screen camera viewfinder on launch — camera IS the home screen | P0 |
| CAM-02 | Support three capture modes: **Photo**, **Video**, **Burst** — switched via horizontal swipe gesture on viewfinder | P0 |
| CAM-03 | Photo capture: single tap shutter, stores JPEG/HEIC at selected quality tier | P0 |
| CAM-04 | Video recording: tap-to-start, tap-to-stop; no time limit imposed by the app | P0 |
| CAM-05 | Burst mode: hold shutter for rapid sequential photo capture | P1 |
| CAM-06 | Front / rear camera toggle | P0 |
| CAM-07 | Flash control: Auto / On / Off / Torch | P1 |
| CAM-08 | Pinch-to-zoom on viewfinder | P1 |
| CAM-09 | Tap-to-focus / tap-to-expose on viewfinder | P1 |
| CAM-10 | Android: use **CameraX** API via Flutter camera plugin | P0 |
| CAM-11 | iOS: use **AVFoundation** via Flutter camera plugin | P0 |
| CAM-12 | Display live upload-status indicator on camera screen (non-blocking, peripheral) | P0 |

### 3.2 Upload System

| ID | Requirement | Priority |
|----|-------------|----------|
| UPL-01 | Video recordings are split into **~5-second chunks** immediately upon capture | P0 |
| UPL-02 | Each chunk is written to local queue (Hive/SQLite) before upload attempt | P0 |
| UPL-03 | Chunks are uploaded to Supabase Storage in the background while recording continues | P0 |
| UPL-04 | Each chunk upload tracks state: `Pending → Uploading → Completed / Failed` | P0 |
| UPL-05 | Failed chunks are retried automatically up to **3 attempts** with exponential back-off | P0 |
| UPL-06 | Paused state: user can manually pause all uploads | P1 |
| UPL-07 | Upload queue survives app crash and OS kill — resumes on next launch without re-uploading already-completed chunks | P0 |
| UPL-08 | No internet: chunks queued locally; uploads auto-resume when connectivity is restored | P0 |
| UPL-09 | Photos are uploaded as single files (no chunking required) | P0 |
| UPL-10 | Upload speed / progress visible as a non-blocking peripheral indicator (ring / arc around shutter or corner) | P0 |
| UPL-11 | Chunk size configurable (default 5 s); must be tunable for network/battery trade-offs | P2 |
| UPL-12 | Duplicate-chunk detection: do not re-upload a chunk that already has `Completed` status in local DB | P0 |

### 3.3 Memory Timeline & Organization

| ID | Requirement | Priority |
|----|-------------|----------|
| TML-01 | Timeline screen shows all memories (photos + videos) in **reverse-chronological order** | P0 |
| TML-02 | Memories grouped by date headers: **Today / Yesterday / Last Week / [Month Year]** | P0 |
| TML-03 | Each memory card shows: thumbnail, duration (video), location label, date/time, tags | P0 |
| TML-04 | Timeline accessed via **swipe-up gesture** from camera screen (bottom sheet / modal scroll) — no dedicated nav tab | P0 |
| TML-05 | Tapping a memory opens a detail/playback view | P0 |
| TML-06 | Memory detail view: full-screen photo/video playback, metadata, share button, delete option | P1 |
| TML-07 | Memories organized into **Albums** (manual, user-created) | P1 |
| TML-08 | Upload status shown per memory (e.g., cloud icon: grey=queued, pulsing=uploading, solid=complete) | P0 |
| TML-09 | Lazy loading / pagination for timeline — do not load all Supabase Database rows at once | P1 |

### 3.4 Search

| ID | Requirement | Priority |
|----|-------------|----------|
| SRC-01 | Text-based search bar accessible from timeline | P0 |
| SRC-02 | Filter by **date range** | P0 |
| SRC-03 | Filter by **location** (city / place label) | P0 |
| SRC-04 | Filter by **tags** (user-applied text tags) | P0 |
| SRC-05 | Search results shown as a filtered version of the timeline (same card style) | P0 |
| SRC-06 | Empty-state UI for no search results | P1 |

### 3.5 User Accounts & Auth

| ID | Requirement | Priority |
|----|-------------|----------|
| AUTH-01 | Supabase Auth as the identity provider | P0 |
| AUTH-02 | Sign-in methods: **Google**, **Apple**, **Email/Password**, **Phone (OTP)** | P0 |
| AUTH-03 | Persistent session — user stays logged in across app restarts | P0 |
| AUTH-04 | Sign-out clears local session; queued/pending uploads are preserved and resume on next login | P1 |
| AUTH-05 | Minimal, non-intrusive auth screens consistent with the dark vault aesthetic | P0 |
| AUTH-06 | Account settings screen: display name, profile photo, sign-out, storage usage indicator | P1 |

### 3.6 Privacy & Sharing

| ID | Requirement | Priority |
|----|-------------|----------|
| PRV-01 | All memories are **private by default** — not discoverable by other users | P0 |
| PRV-02 | Visual privacy cues in UI (lock / vault motif, "Private" label on memory cards) | P1 |
| PRV-03 | Share a memory by generating a **time-limited signed URL** to the cloud file | P1 |
| PRV-04 | Share a memory or album via standard OS share sheet (URL link) | P1 |
| PRV-05 | Ability to revoke a share link | P2 |
| PRV-06 | No public feed, no social discovery, no follower/following model | P0 |

### 3.7 Storage Quality Tiers

| Tier | Description | Compression |
|------|-------------|-------------|
| **Original** | No compression; exact bytes uploaded | None |
| **High Quality** | Slight compression; imperceptible quality loss; ~50–70% size | FFmpeg moderate CRF |
| **Storage Saver** | Noticeable compression; significantly smaller; suitable for viewing on mobile | FFmpeg high CRF |

| ID | Requirement | Priority |
|----|-------------|----------|
| STR-01 | User selects quality tier in Settings | P0 |
| STR-02 | Quality setting applied via FFmpeg before chunk is queued for upload | P0 |
| STR-03 | Tier change applies to future recordings only — does not reprocess existing media | P1 |
| STR-04 | Storage usage summary shown in Account settings | P1 |

---

## 4. Non-Functional Requirements

| ID | Category | Requirement |
|----|----------|-------------|
| NFR-01 | **Reliability** | Chunk upload pipeline must survive app crashes, OS process kills, and network drops without data loss or re-upload of completed chunks |
| NFR-02 | **Performance** | Camera viewfinder must maintain ≥ 30 fps; chunking and encoding must not cause viewfinder frame drops |
| NFR-03 | **Latency** | First chunk upload must begin within 2 seconds of recording start (when online) |
| NFR-04 | **Offline-first** | Core capture workflow (record, chunk, queue locally) must function with zero network connectivity |
| NFR-05 | **Battery** | Background upload must use battery-efficient strategies; pause uploads when battery < 15% (configurable) |
| NFR-06 | **Scalability** | Storage backend abstracted behind a repository interface; swappable from Supabase Storage to Cloudflare R2, Backblaze B2, or AWS S3 without changing business logic |
| NFR-07 | **Security** | All cloud communication over TLS; Supabase RLS policies enforce per-user path access (`/user-chunks/uid/...`) |
| NFR-08 | **Privacy** | No analytics, crash-reporting, or telemetry without explicit user consent |
| NFR-09 | **Platform** | Target Android API 24+ and iOS 14+ |
| NFR-10 | **Accessibility** | Minimum tap target 44×44 dp; support OS-level text scaling |

---

## 5. Technical Stack Requirements

| Layer | Technology | Notes |
|-------|-----------|-------|
| **UI / Framework** | Flutter (Dart) | Single codebase for Android + iOS |
| **Camera (Android)** | CameraX (via `camera` Flutter plugin) | Handles lifecycle, session management |
| **Camera (iOS)** | AVFoundation (via `camera` Flutter plugin) | Handles capture sessions |
| **Video Processing** | `ffmpeg_kit_flutter` | Chunking, re-encoding, thumbnail extraction |
| **Local Queue / Cache** | Hive (primary) or SQLite (`sqflite`) | Persists chunk queue, upload state |
| **Auth** | Supabase Auth | Google, Apple, Email, Phone providers |
| **Cloud Database** | Supabase Database (PostgreSQL) | Memory metadata, upload state, tags, location |
| **Cloud Storage** | Supabase Storage | Chunk and photo blob storage |
| **State Management** | Riverpod (preferred) or Bloc | One pattern throughout; no mixing |
| **Connectivity** | `connectivity_plus` | Detect online/offline transitions |
| **Location** | `geolocator` + reverse geocoding | Attach place names to memories |
| **Sharing** | `share_plus` + Supabase Storage signed URLs | Generate and share time-limited links |
| **DI / Service Locator** | Riverpod providers (preferred) or `get_it` | |

---

## 6. MVP Scope

The following 6 items constitute the **V1 / MVP** release. Nothing beyond this list is in scope for the initial build.

| # | Feature | In MVP? |
|---|---------|---------|
| 1 | Supabase Auth (Google + Email minimum) | ✅ Yes |
| 2 | Full-screen camera viewfinder as home screen (Photo + Video modes) | ✅ Yes |
| 3 | Chunk-based video recording + background upload pipeline | ✅ Yes |
| 4 | Offline queue with auto-resume on reconnect | ✅ Yes |
| 5 | Chronological timeline with date grouping | ✅ Yes |
| 6 | Basic text/date/location/tag search | ✅ Yes |
| — | Burst mode | ❌ Post-MVP |
| — | Manual albums | ❌ Post-MVP |
| — | Share links | ❌ Post-MVP |
| — | Storage quality tiers | ❌ Post-MVP |
| — | Apple / Phone sign-in | ❌ Post-MVP |
| — | Battery-aware upload pause | ❌ Post-MVP |
| — | All AI features | ❌ Post-MVP |

---

## 7. Future / Post-MVP Features

> ⚠️ These features are **out of scope for V1**. Code should be structured to accommodate them without major refactoring.

| Feature | Description |
|---------|-------------|
| **AI Auto-tagging** | On-device or cloud ML to tag objects, scenes, faces |
| **AI Albums** | Automatically grouped albums (trips, events, people) |
| **AI Vlog Generation** | Auto-edit highlights into a short shareable video |
| **Memory Capsules** | Time-locked memories that unlock on a future date |
| **Memory Maps** | Geographic visualization of memories on a world map |
| **Life Statistics** | Storage used, photos/videos per month, longest recording, etc. |
| **Family Vaults** | Shared private vault for a family group |
| **Multi-storage backends** | R2 / B2 / S3 as alternatives to Supabase Storage |
| **Scheduled uploads** | Upload only on Wi-Fi, overnight, or plugged in |
| **Desktop / Web viewer** | Read-only web app for browsing the memory vault |

---

## 8. Open-Source References

Study the following projects for architecture patterns and implementation techniques. **Verify licenses before copying code.**

| Project | URL | Relevant For | License |
|---------|-----|-------------|---------|
| **Open Camera** | https://github.com/MartinHN/OpenCamera | Camera controls, CameraX patterns | GPL-3.0 — do not copy code directly |
| **Immich** | https://github.com/immich-app/immich | Self-hosted photo backup, chunked upload design, timeline UI | MIT — study patterns freely |
| **PhotoPrism** | https://github.com/photoprism/photoprism | Media organization, AI tagging pipeline reference | AGPL-3.0 — study only |
| **Ente Photos** | https://github.com/ente-io/ente | Flutter photo app, E2E encryption model, offline queue | AGPL-3.0 — study only |
| **ffmpeg_kit_flutter** | https://github.com/arthenica/ffmpeg-kit | FFmpeg integration for Flutter (chunking, transcoding) | LGPL / GPL variants — check per feature |
| **flutter_camera_example** | Flutter SDK samples | Basic CameraX / AVFoundation integration in Flutter | BSD — freely usable |

> **License note:** When in doubt, study the architecture and re-implement independently. Do not copy GPL/AGPL code into a proprietary codebase.
