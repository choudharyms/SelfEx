# Privacy Policy — SelfEx

**Effective Date:** December 27, 2026  
**Product:** SelfEx ("the App")  
**Owners / Data Fiduciaries:** Madhusudan Singh & Akshit Jain (Team SelfEx)

This Privacy Policy explains how SelfEx collects, processes, stores, and protects information when you use our mobile application and cloud services.

---

## 1. Information We Collect

### A. Account Information
When you register or sign in (via Email/Password or Google Sign-In), we collect:
- Email address
- Display name and profile avatar URL (if provided by Google OAuth)
- Unique Authentication User ID (`uid`) assigned by Supabase Auth

### B. User-Captured Media & Metadata
When you actively capture photos or record videos using SelfEx:
- Photo files (`.jpg`) and segmented video chunks (`.mp4`)
- Generated video thumbnails
- Capture timestamps, album labels, file sizes, and optional user-entered tags

### C. Device Permissions & Optional Signals
- **Camera & Microphone (`CAMERA`, `RECORD_AUDIO`):** Used strictly to capture photos and video/audio while you are actively using the viewfinder. SelfEx never records in the background without your explicit shutter action.
- **Location (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` — Optional):** Used only if granted by you to attach a location label to captured memories.
- **Network & Foreground Sync (`INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE_DATA_SYNC`):** Used to detect offline/online transitions and reliably upload queued media chunks to your cloud vault.
- **Storage (`READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, etc.):** Used solely for local temporary chunk buffering and optional media saving/sharing.

---

## 2. How We Use Your Data
We process your data strictly to provide the SelfEx service:
1. Authenticate your account and isolate your private memory vault.
2. Buffer video segments locally in an offline queue (Hive) when disconnected and upload them to cloud object storage (Supabase Storage) when online.
3. Automatically purge temporary local chunk files from your device once cloud upload succeeds.
4. Display your chronological timeline, search results, and cloud storage usage.

**We do NOT:**
- Sell or rent your personal data, photos, or videos to third parties.
- Serve third-party behavioral advertising inside SelfEx.
- Expose public social feeds, follower graphs, or share your private media publicly without your explicit action.
- Train external generative AI models on your private memories.

---

## 3. Data Storage, Security & Retention
- **Authentication & Database Isolation:** Memory metadata is stored in Supabase PostgreSQL protected by Row-Level Security (RLS) policies scoped to `auth.uid() = uid`.
- **Encryption in Transit & at Rest:** All client-to-cloud API and media transfers occur over HTTPS/TLS, and cloud infrastructure encrypts stored data at rest.
- **Retention & Deletion:** Your memories remain in your vault until you delete them in the app or request account deletion. Soft-deleted memories trigger orphan cleanup of associated storage chunks.

---

## 4. Third-Party Infrastructure Processors
SelfEx relies on trusted infrastructure providers to operate:
- **Supabase** (Authentication, PostgreSQL database, Realtime updates, Object Storage)
- **Google Sign-In / Google Cloud OAuth** (Optional federated sign-in)

These providers process data solely as infrastructure sub-processors under their respective security and privacy commitments.

---

## 5. Your Rights (GDPR & India DPDPA 2023)
Depending on your jurisdiction, you have the right to:
- Access and review the personal data and memories stored in your account.
- Correct account details or withdraw optional permissions (such as Location) via device settings.
- Delete individual memories or request complete account & media erasure.
- File a grievance or data deletion request by contacting Team SelfEx via the repository's issue/contact channel (`github.com/choudharyms/SelfEx`).

---

## 6. Children's Privacy
SelfEx is not directed to children under the age of 13 (or the minimum digital consent age in your jurisdiction). We do not knowingly collect personal data from children without verifiable parental consent.

---

## 7. Changes to This Policy
We may update this Privacy Policy as SelfEx evolves from MVP to production release. Updates will be posted in the repository with a revised Effective Date.
