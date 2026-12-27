# Selfex AI Context Document

This document provides a comprehensive overview of the Selfex codebase, its architecture, tech stack, and core features. It is intended to serve as context for AI models assisting with development.

## 1. Project Overview & Core Philosophy
**Selfex** is a cloud-first, private personal memory vault for mobile. 
Unlike traditional gallery apps that save locally and sync later, Selfex streams media (especially video) directly to the cloud in real-time using a chunk-based upload pipeline. 
*   **Tagline:** "Capture once. Live in the cloud. Remember forever."
*   **Key Philosophy:** The device is just a capture instrument. The cloud is the primary storage. This eliminates "Storage Full" errors during critical moments.
*   **Privacy:** Private by default. No social feeds or followers.

## 2. Tech Stack
*   **Framework:** Flutter (Dart 3.3+, Flutter 3.19+) for iOS and Android.
*   **Backend as a Service:** Supabase (Auth, PostgreSQL Database, Storage).
*   **State Management:** Riverpod (`flutter_riverpod`, `riverpod_annotation`).
*   **Navigation:** GoRouter (`go_router`).
*   **Local Storage & Queue:** Hive (`hive`, `hive_flutter`) for offline chunk queuing.
*   **Camera & Media:** 
    *   Flutter `camera` plugin (uses CameraX on Android, AVFoundation on iOS).
    *   `ffmpeg_kit_flutter` (for chunking video, transcoding).
    *   `video_player`, `chewie` for playback.
*   **Utilities:** `connectivity_plus` (offline detection), `geolocator` (location tagging), `freezed` & `json_serializable` (data modeling), `uuid`.
*   **UI/UX:** `google_fonts`, `flutter_animate`, `shimmer`, `lottie`.

## 3. Core Architecture & Data Flow
Selfex's core differentiator is the **Chunk-Based Upload Pipeline**:

1.  **Capture:** User records a video in the Camera viewfinder.
2.  **Chunking:** `FFmpeg` runs in real-time, cutting the video into small (~5-second) chunks.
3.  **Local Queue:** Each chunk is immediately written to a local `Hive` database with a state of `Pending`.
4.  **Background Upload:** A background isolate/service constantly dequeues `Pending` chunks and uploads them to Supabase Storage (`/user-chunks/`).
5.  **State Management:** As chunks succeed, their local state changes to `Completed`. Failed chunks are retried up to 3 times.
6.  **Offline Recovery:** If the device loses internet, chunks accumulate in Hive. Upon reconnection, the upload service automatically resumes processing the queue.
7.  **Metadata:** Once recording stops, a memory record containing metadata (timestamp, location, tags) is written to the Supabase PostgreSQL database.

## 4. MVP Features
*   **Supabase Authentication:** Google and Email sign-in.
*   **Camera-First Interface:** The app opens directly to the viewfinder. There are no tabs; other screens are accessed via gestures (e.g., swipe up for timeline).
*   **Chunk-based Video Pipeline:** As described in the architecture.
*   **Offline Support & Auto-resume:** Seamless transition between online and offline states.
*   **Chronological Timeline:** A reverse-chronological feed of captured memories grouped by date.
*   **Search System:** Basic text, date, location, and tag search filters.

## 5. Project Structure
The app follows a feature-based folder structure:
```text
lib/
├── main.dart                    # Entry point, Supabase initialization
├── core/                        # Global configs
│   ├── theme/                   # Colors, typography, dark theme
│   ├── router/                  # GoRouter configuration
│   ├── constants/               # App constants
│   └── utils/                   # Helpers, extensions
├── features/                    # Feature modules
│   ├── auth/                    # Sign in/out logic
│   ├── camera/                  # Viewfinder UI, capture modes
│   ├── upload/                  # FFmpeg chunking, Hive queue, isolate uploader
│   ├── timeline/                # Memory list, grouping
│   ├── search/                  # Search bar, filters
│   └── settings/                # User preferences
└── shared/                      # Reusable components
    ├── widgets/                 
    └── models/                  
```

## 6. Important Architectural Notes
*   **Camera is Home:** The UI is designed to be minimal. The camera is always the base layer.
*   **Database Security:** Supabase Row Level Security (RLS) policies are used to ensure users can only access their own memories and chunks.
*   **Storage Tiers:** (Planned/Post-MVP) App will support Quality Tiers (Original, High Quality, Storage Saver) which apply FFmpeg compression profiles before upload.
