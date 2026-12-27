# Security Policy & Production Hardening Checklist — SelfEx

## 1. Reporting a Vulnerability
If you discover a security or privacy vulnerability in SelfEx, **please do not open a public GitHub Issue** with exploit details. Instead, use GitHub's **Private Vulnerability Reporting** (Security tab -> *Report a vulnerability*) or contact the maintainers directly.

---

## 2. Secrets & Configuration Hygiene
- **Zero Secrets in Git:** Runtime configuration (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`) is injected at compile time via `--dart-define-from-file=env.json` (`lib/core/config/app_config.dart`).
- `env.json`, `google-services.json`, `GoogleService-Info.plist`, keystores (`*.jks`, `*.keystore`), and `key.properties` are strictly excluded via `.gitignore`.
- Never place Supabase `service_role` keys inside any Flutter client binary or repository file.

---

## 3. Database & Storage Access Control (Supabase RLS)
- **PostgreSQL (`memories`, `albums`):** Protected by Row-Level Security (`auth.uid() = uid`).
- **Storage (`vault`):** Migration `20261227000000_harden_vault_owner_rls.sql` restricts `INSERT`, `SELECT`, `UPDATE`, and `DELETE` on `storage.objects` strictly to authenticated owners inside `users/<auth.uid()>/...`.

---

## 4. Pre-Play-Store Production Checklist (Required Before Public Store Release)
Before publishing SelfEx to the Google Play Store or Apple App Store:
1. **Switch Storage Bucket to Private (`public = false`):** Update `upload_service.dart` and timeline playback to generate short-lived `createSignedUrl(...)` links instead of `getPublicUrl(...)`, then apply `UPDATE storage.buckets SET public = false WHERE id = 'vault';`.
2. **Unique Reverse-Domain Package ID:** Change `applicationId` and `namespace` in `android/app/build.gradle.kts` from `com.example.selfex` to your own registered domain (e.g., `com.selfex.app`).
3. **Production Release Keystore:** Replace debug signing in `android/app/build.gradle.kts` with an official upload keystore configured via `android/key.properties` (kept strictly outside Git).
4. **Account Deletion Flow:** Implement a dedicated in-app "Delete Account & All Data" endpoint (Edge Function calling `auth.admin.deleteUser` + wiping `users/<uid>/`) to satisfy Google Play and Apple App Store Data Deletion mandates.
5. **Rotate Exposed Development Keys (If Previously Committed):** Because public anon/publishable keys are client-facing and governed by RLS, ensure the hardened migration (`20261227000000_harden_vault_owner_rls.sql`) is applied on your live Supabase project.
