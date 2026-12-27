# PRD.md — Selfex Product Requirements Document

> **Cross-reference:** Technical stack, detailed functional requirements, and MVP scope checklist are in [REQUIREMENTS.md](./REQUIREMENTS.md).

---

## 1. Product Summary & Tagline

**Selfex** is a cloud-first, camera-first personal memory vault for mobile.

> **Tagline:** *"Capture once. Live in the cloud. Remember forever."*

Selfex reimagines the mobile camera app: instead of recording to the device and syncing later, Selfex streams every recording directly to the cloud in real time — chunk by chunk, second by second. The device is the lens; the cloud is the film.

---

## 2. Problem Statement & Core Philosophy

### The Problem
Modern smartphones take stunning photos and videos, but device storage is finite, expensive, and fragile. Existing solutions — iCloud, Google Photos, OneDrive — all operate on the same flawed model: **record locally first, sync later.** This means:

- Users run out of storage during critical moments.
- Background sync is unreliable, battery-hungry, and often incomplete.
- Large video files (4K, long recordings) take ages to sync after the fact.
- Loss of the device = potential loss of memories not yet synced.

### The Core Philosophy

| Principle | Description |
|-----------|-------------|
| **Cloud-first, not cloud-backup** | The cloud IS the storage. Local device is only a temporary capture buffer. |
| **Recording-time upload** | Upload starts the moment recording starts — not after. |
| **Private by default** | No social feed. No likes. No followers. A personal vault, not a platform. |
| **Calm technology** | The app should feel like a quiet, trustworthy tool — not an attention-seeking social app. |
| **Zero storage anxiety** | Users should never see "Storage Full" during capture. Selfex owns that concern. |

### The Framing
> *Selfex is an unlimited camera permanently connected to your cloud. Device storage becomes irrelevant.*

---

## 3. Goals & Success Metrics for MVP

### Goals
1. Prove that chunk-based recording-time upload is reliable and user-transparent.
2. Deliver a minimal but premium camera experience that doesn't feel like a prototype.
3. Build the infrastructure foundation that post-MVP AI features can plug into.

### Success Metrics

| Metric | Target |
|--------|--------|
| **Chunk upload success rate** | ≥ 98% of chunks uploaded within 30 s of creation (on good connectivity) |
| **Recording-to-first-upload latency** | First chunk begins uploading within 2 s of recording start |
| **Crash recovery success rate** | 100% of in-progress uploads resume correctly after app restart, no data loss |
| **Offline → online sync success** | 100% of locally queued chunks successfully uploaded once connectivity returns |
| **Camera viewfinder frame rate** | ≥ 30 fps maintained during chunking and background upload |
| **Timeline load time** | First 20 memories render within 1.5 s of timeline open |
| **Auth completion rate** | ≥ 85% of users who start sign-in complete it successfully |
| **Retention (30-day)** | ≥ 40% of users who record at least one video return within 30 days |

---

## 4. User Personas

| | **Vlogger Vikram** | **Traveler Tara** | **Family Archivist Asha** |
|---|---|---|---|
| **Age** | 24 | 31 | 42 |
| **Occupation** | Content creator / student | Product manager | Parent / homemaker |
| **Device** | Android flagship | iPhone | iPhone / mid-range Android |
| **Recording habits** | Long-form daily vlogs (20–60 min), multiple takes | Bursts during trips: 100+ photos, 10–20 short clips/day | School events, birthdays, holidays — irregular but precious |
| **Pain point** | Device fills up mid-shoot; sync takes hours after | Terrified of losing holiday footage; manual backup is tedious | Loses track of what's where; Google Photos is cluttered and social-feeling |
| **What Selfex gives them** | Record as long as they want — cloud absorbs everything instantly | Peace of mind: footage is safe in the cloud the moment it's captured | A private, organized vault that belongs only to the family |
| **Key MVP features** | Chunked video upload, no storage limit, timeline | Offline capture + auto-resume, location tagging | Chronological timeline, date search, private by default |
| **Post-MVP excitement** | AI vlog generation, Memory Capsules | Memory Maps, AI Albums (Trips) | Family Vaults, Life Statistics |

---

## 5. Core User Flows

### 5.1 First-Time Onboarding & Auth

```
App Launch
  → Splash screen (breathing Selfex cloud logo, 1.5s)
  → Auth screen
      ├─ "Continue with Google"
      ├─ "Continue with Apple"       [Post-MVP]
      ├─ "Continue with Email"
      └─ "Continue with Phone"       [Post-MVP]
  → On success → Camera permission request
  → Microphone permission request
  → (Optional) Location permission request
  → Camera screen (home) — first launch shows brief tooltip overlay
      "Swipe up for your timeline"
```

### 5.2 Recording a Video with Chunked Background Upload

```
Camera screen (home)
  → Swipe left/right on viewfinder to select Video mode
  → Tap large circular shutter button → recording begins
      │
      ├─ [Every ~5 seconds] FFmpeg cuts a chunk from the recording buffer
      │       → Chunk written to local Hive/SQLite queue (state: Pending)
      │       → Background isolate picks up chunk → uploads to Supabase Storage
      │       → Upload ring around shutter animates (progress arc fills)
      │       → Chunk particles flow toward breathing cloud icon
      │       → Chunk state → Uploading → Completed
      │
  → Tap shutter again → recording stops
  → Final chunk created and queued
  → Supabase Database memory record created with metadata (timestamp, location, tags=[])
  → Timeline auto-refreshes to show new memory at top
```

### 5.3 Recording Offline → Reconnecting → Auto-Resume

```
Device goes offline (airplane mode / no signal)
  → App detects: connectivity_plus fires offline event
  → Upload queue pauses — small offline indicator appears (subtle, corner of screen)
  → Camera continues to function normally
  → Chunks continue to be created and written to local queue (state: Pending)

User records 3 minutes of video while offline
  → 36 chunks created locally, 0 uploaded

Device reconnects
  → connectivity_plus fires online event
  → Upload service resumes automatically
  → Queued chunks processed in order (FIFO)
  → Upload ring animates as chunks upload
  → All 36 chunks reach Completed state
  → Memory in Supabase updated: uploadStatus = complete
```

### 5.4 Browsing the Memory Timeline

```
Camera screen
  → Swipe up from bottom edge (or tap swipe-up handle)
  → Timeline sheet slides up with spring physics
      → Memories displayed: reverse-chronological, grouped by date
          [Today]
            ▸ [thumbnail] Video · 4:32 · Bengaluru · 3 tags
          [Yesterday]
            ▸ [thumbnail] Photo · MG Road · 1 tag
          [June 2026]
            ▸ [thumbnail] Video · 12:10 · Goa
  → Tap a memory card → full-screen detail / playback view
  → Swipe down / tap back → return to timeline
  → Swipe down again → camera screen returns
```

### 5.5 Searching Memories

```
Timeline screen
  → Tap search icon (top right)
  → Search bar expands with animation
  → Type text (matches location, tags)
      OR tap filter chip: [Date Range] [Location] [Tags]
  → Results update in real time (Supabase query)
  → Tap result → memory detail
  → Clear search → full timeline restores
```

### 5.6 Sharing a Memory

```
Memory detail screen
  → Tap share icon
  → Bottom sheet: "Generate share link"
  → Supabase Storage signed URL generated (time-limited)
  → OS share sheet opens with URL + thumbnail preview
  → Recipient opens link in browser → plays/downloads media
```

---

## 6. UI/UX Direction

### 6.1 Camera-First Design Philosophy

The camera screen is not a *tab* — it IS the app. The user's first experience upon launch is a full-screen viewfinder. Every UI element that is not the camera is peripheral, accessible via gesture, and unobtrusive.

### 6.2 Color Palette & Typography

| Element | Value |
|---------|-------|
| **Background** | `#0D0F12` (deep charcoal-black) |
| **Surface** | `#161B22` (dark navy-grey) |
| **Accent (primary)** | `#4A9EFF` (soft electric blue) — shutter ring, progress arcs |
| **Accent (warm alt)** | `#F5A623` (warm amber) — optional warm mode |
| **Text (primary)** | `#F0F2F5` (off-white) |
| **Text (secondary)** | `#8B95A1` (muted grey) |
| **Upload active** | `#3DDB85` (calm green) — subtle, not alarming |
| **Error / retry** | `#FF6B6B` (muted red) |
| **Font** | `Inter` (Google Fonts) — weights 300 / 400 / 600 |
| **Date headers** | Inter 600, 28–32sp, generous letter-spacing |

### 6.3 Layout & Interaction Patterns

| Pattern | Implementation |
|---------|---------------|
| **Home screen** | Full-screen camera viewfinder, zero chrome except shutter and mode label |
| **Mode switching** | Horizontal swipe on viewfinder: ← Burst · Photo · Video → |
| **Mode indicator** | Small text label above shutter (e.g., "VIDEO") — fades in on swipe, fades out after 2s |
| **Timeline access** | Swipe-up gesture from bottom of camera screen; spring-physics bottom sheet |
| **Search access** | Icon in timeline header — expands inline, no navigation push |
| **Settings** | Accessible from timeline header (profile icon) |

### 6.4 Signature Visual Elements

#### The Breathing Cloud Icon
A custom animated widget positioned in the **upper-left corner** of the camera screen:
- At rest: small, soft cloud outline icon, gently pulsing (scale 1.0 → 1.08, 2s ease-in-out loop)
- During upload: the cloud icon "inhales" chunks — small rectangular particles flow from the shutter button toward the cloud, dissolving into it
- Upload complete: cloud icon briefly flashes solid, then returns to gentle pulse
- Offline: cloud icon has a subtle diagonal line through it (muted, not alarming)

#### The Upload Progress Ring
A thin circular arc drawn around (or just inside) the shutter button:
- Transparent when idle
- Animates from 0° → 360° as aggregate chunk upload progress fills
- Color: `#4A9EFF` with 60% opacity — subtle, not dominant
- Resets to 0 after each recording session completes

#### Chunk-Flow Particle Animation
During recording and upload:
- Small square/rectangular "chunk" particles (3–5 dp, rounded corners, `#4A9EFF` at 40% opacity) appear near the shutter button
- Flow upward/left toward the breathing cloud icon via a curved path
- Ease-in-out, staggered timing — one particle per chunk upload event
- Designed to be noticed but never distracting

### 6.5 Privacy Visual Cues

- A small **lock icon** (line art, `#8B95A1`) appears on each memory card in the timeline
- Tooltip on first visit: *"All memories are private by default"*
- Memory detail view has a subtle soft vignette border and "Private" badge
- No public avatar, no follower counts, no activity feed anywhere in the app

### 6.6 Transitions & Motion

| Transition | Behavior |
|-----------|---------|
| Timeline sheet open | Spring physics, `DraggableScrollableSheet`, `springDescription: stiff` |
| Mode switch | Horizontal page view with slight parallax on viewfinder |
| Camera → Memory detail | Shared element hero transition on thumbnail |
| Auth → Camera | Fade + slight upward slide, 300ms |
| Splash → Auth | Breathing cloud expands and fades, 800ms |

---

## 7. Out of Scope for MVP

The following are explicitly excluded from the initial release. See [REQUIREMENTS.md §6](./REQUIREMENTS.md#6-mvp-scope) for the full checklist.

| Feature | Reason deferred |
|---------|----------------|
| AI auto-tagging | Requires ML pipeline infrastructure |
| AI Albums & AI Vlog | Depend on AI tagging being stable |
| Memory Capsules | Time-lock logic is non-trivial; low MVP value |
| Memory Maps | Requires geographic clustering UI |
| Life Statistics | Needs sufficient data accumulation |
| Family Vaults | Multi-user data model complexity |
| Multi-storage backends (R2/B2/S3) | Supabase sufficient for MVP scale |
| Apple & Phone sign-in | Auth provider setup; Google + Email sufficient |
| Burst mode | Camera complexity; Photo + Video sufficient for MVP |
| Manual albums | Timeline + search sufficient for MVP |
| Share links | URL generation + expiry management adds scope |
| Battery-aware upload pause | Nice-to-have; add in v1.1 |

---

## 8. Open Questions & Risks

| # | Question / Risk | Impact | Notes |
|---|----------------|--------|-------|
| Q1 | **Chunk size trade-off:** 5s chunks balance latency vs. overhead. Should chunk size be adaptive (larger on Wi-Fi, smaller on cellular)? | Medium | Start with fixed 5s; add adaptive mode in v1.1 |
| Q2 | **Supabase Storage cost at scale:** Supabase Storage pricing can become expensive at high video volumes. What is the per-user storage budget? | High | Architect storage layer behind an interface from day one to allow migration to R2/B2 |
| Q3 | **Background upload on iOS:** iOS background execution time is severely limited (typically 30s bursts). How do we ensure upload completion? | High | Use `BGTaskScheduler` + `URLSession` background configuration; test extensively on real devices |
| Q4 | **FFmpeg battery impact:** Running FFmpeg chunking in real time during recording may cause heat and battery drain on low-end devices. | Medium | Profile on target devices; consider native chunking via CameraX `MediaMuxer` as fallback |
| Q5 | **Supabase read costs:** A timeline query per user open could become expensive. Should we paginate aggressively or use local Hive cache as primary? | Medium | Use Supabase pagination + Hive cache for already-seen records |
| Q6 | **Chunk reassembly:** When the user wants to download/export a video, chunks must be reassembled. Is this a cloud function or client-side? | Low (Post-MVP) | Defer; mark as requirement for Memory Export feature |
| Q7 | **GDPR / Data residency:** Where is Supabase data stored? Does this matter for target markets? | Medium | Supabase region must be chosen at project creation; cannot be changed later |
| Q8 | **Offline storage limits:** If the user records 10 hours offline, chunks fill device storage. What is the warning threshold? | Medium | Warn at 500 MB local chunk cache; user must connect before recording more |

---

## 9. Appendix: Technical Architecture Diagrams

### 9.1 Chunk-Based Upload Pipeline

```mermaid
flowchart LR
    subgraph Device["📱 Device"]
        A["🎥 Camera\n(CameraX / AVFoundation)"]
        B["FFmpeg Chunker\n~5s segments"]
        C["Local Queue\n(Hive/SQLite)\nstate: Pending"]
        D["Upload Service\n(Background Isolate)"]
    end

    subgraph Cloud["☁️ Supabase Cloud"]
        E["Supabase Storage\n/user-chunks/"]
        F["Supabase Database\n/memories/{memoryId}"]
        G["(Post-MVP)\nCloud Functions\nChunk Assembly"]
    end

    A -->|"Raw video buffer"| B
    B -->|"chunk_001.mp4\nchunk_002.mp4 ..."| C
    C -->|"Dequeue Pending chunks"| D
    D -->|"PUT /chunk"| E
    D -->|"Update uploadStatus"| F
    E -->|"(Post-MVP) assemble"| G
    G -->|"full_video.mp4"| E

    style Device fill:#161B22,stroke:#4A9EFF,color:#F0F2F5
    style Cloud fill:#0D0F12,stroke:#3DDB85,color:#F0F2F5
```

### 9.2 Upload State Machine

```mermaid
stateDiagram-v2
    [*] --> Pending : Chunk created & queued locally

    Pending --> Uploading : Network available,\nservice dequeues chunk
    Uploading --> Completed : Upload succeeds (HTTP 200)
    Uploading --> Failed : Upload fails (network error,\ntimeout, server error)
    Failed --> Uploading : Retry (max 3 attempts,\nexponential backoff)
    Failed --> PermanentFail : Max retries exceeded
    Uploading --> Paused : User pauses OR\nno connectivity
    Paused --> Uploading : Connectivity restored OR\nuser resumes
    Completed --> [*]
    PermanentFail --> [*] : Alert user,\nchunk retained locally
```

### 9.3 Offline Recovery Flow

```mermaid
sequenceDiagram
    participant User
    participant App
    participant LocalQueue as Local Queue (Hive)
    participant UploadSvc as Upload Service
    participant Supabase as Supabase Storage

    User->>App: Records video (offline)
    App->>LocalQueue: Write chunk_001 (Pending)
    App->>LocalQueue: Write chunk_002 (Pending)
    App->>LocalQueue: Write chunk_N (Pending)
    Note over UploadSvc: Paused — no connectivity

    User->>App: Network reconnects
    App->>UploadSvc: Connectivity restored event
    UploadSvc->>LocalQueue: Query all Pending / Failed chunks
    LocalQueue-->>UploadSvc: [chunk_001, chunk_002, ..., chunk_N]

    loop For each chunk
        UploadSvc->>Supabase: PUT chunk bytes
        Supabase-->>UploadSvc: 200 OK
        UploadSvc->>LocalQueue: Update state → Completed
    end

    UploadSvc->>App: All chunks uploaded → notify UI
    App->>User: Upload ring completes, cloud icon pulses ✓
```

### 9.4 App Architecture (Layer Diagram)

```mermaid
graph TB
    subgraph Presentation["🎨 Presentation Layer"]
        UI_Camera["CameraScreen"]
        UI_Timeline["TimelineScreen"]
        UI_Search["SearchScreen"]
        UI_Auth["AuthScreen"]
        UI_Settings["SettingsScreen"]
    end

    subgraph Domain["🧠 Domain Layer"]
        UC_Record["RecordingUseCase"]
        UC_Upload["UploadUseCase"]
        UC_Timeline["TimelineUseCase"]
        UC_Search["SearchUseCase"]
        UC_Auth["AuthUseCase"]
    end

    subgraph Data["💾 Data Layer"]
        Repo_Upload["UploadRepository"]
        Repo_Memory["MemoryRepository"]
        Repo_Auth["AuthRepository"]
        DS_Hive["HiveLocalDataSource\n(chunk queue)"]
        DS_SupabaseDB["SupabaseDBDataSource\n(metadata)"]
        DS_Storage["StorageDataSource\n(blobs)"]
        DS_SupabaseAuth["SupabaseAuthDataSource"]
    end

    Presentation --> Domain
    Domain --> Data
    Repo_Upload --> DS_Hive
    Repo_Upload --> DS_Storage
    Repo_Memory --> DS_SupabaseDB
    Repo_Auth --> DS_SupabaseAuth

    style Presentation fill:#1a2332,stroke:#4A9EFF,color:#F0F2F5
    style Domain fill:#1a2718,stroke:#3DDB85,color:#F0F2F5
    style Data fill:#2a1a1a,stroke:#F5A623,color:#F0F2F5
```
