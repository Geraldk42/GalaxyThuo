# 🚀 Mautamu POS: Release & Deployment Guide

This guide explains how application versioning works in Flutter, how our automated cloud CI/CD releases APKs via GitHub Actions, and how in-app Over-The-Air (OTA) updates are triggered.

---

## 📌 1. Anatomy of Flutter Versioning (`pubspec.yaml`)

In Mautamu POS, **`pubspec.yaml` is the SINGLE SOURCE OF TRUTH for all version numbers**. You never need to manually edit Dart code, Kotlin code, or database tables to bump the version.

```yaml
version: 1.0.5+6
```

```
       1 . 0 . 5   +   6
       └───┬───┘       └┬┘
   versionName      versionCode
  (For Humans)     (For Android OS)
```

### Why both parts are mandatory:

| Part | What it is | Used By | What happens if you don't increment it |
| :--- | :--- | :--- | :--- |
| **`1.0.5`** (`versionName`) | Semantic Version (Major.Minor.Patch) | You, Cashiers, Settings Screen | Staff won't know which release they are running. |
| **`+6`** (`versionCode`) | Integer that **must always count UP** (1, 2, 3...) | **Android OS & Update Checker** | **Android blocks the update!** Android throws `INSTALL_FAILED_VERSION_DOWNGRADE` if the new APK's `versionCode` is $\le$ the installed APK. |

> [!WARNING]
> **Android Golden Rule**: Whenever you produce a new APK that updates an existing installed app, the integer **after the `+`** (`versionCode`) MUST be strictly higher than before.

---

## ⚙️ 2. How Versioning Works Under the Hood

You might wonder how changing `pubspec.yaml` updates the Settings screen, the APK build, and the cloud update notifications:

```mermaid
flowchart TD
    A["Edit pubspec.yaml<br/>(version: 1.0.5+6)"] --> B["Git Push Tag (v1.0.5)"]
    
    subgraph Device ["On Android Device"]
        D["Flutter Build (Gradle)"] --> E["Android PackageInfo<br/>versionName='1.0.5', versionCode=6"]
        E --> F["MainActivity.kt (Native Channel)"]
        F --> G["AppPackageInfo (Dart)"]
        G --> H["Settings Screen UI<br/>(Displays v1.0.5+6)"]
    end

    subgraph Cloud ["On GitHub Actions (CI/CD)"]
        B --> I["Workflow: build-and-release.yml"]
        I --> J["Extracts version from pubspec.yaml<br/>(1.0.5 and 6)"]
        J --> K["Builds signed release APK"]
        K --> L["Publishes GitHub Release<br/>(mautamu-pos.apk)"]
        L --> M["Automatically calls Supabase API"]
        M --> N["Upserts 'app_versions' Table in Supabase"]
    end

    N -.->|"On app launch, checks for updates"| O["In-App Update Dialog Shown on Register!"]
```

1. **On Android Device (`MainActivity.kt`)**:
   - Gradle injects the version from `pubspec.yaml` directly into Android's native `PackageInfo`.
   - `MainActivity.kt` exposes this via a native `MethodChannel` (`com.mautamu.app/package_info`).
   - `AppPackageInfo.fromPlatform()` in Dart reads it dynamically from the operating system. The Settings screen displays `v1.0.5+6` dynamically with zero hardcoding.

2. **In GitHub Actions CI/CD (`build-and-release.yml`)**:
   - The workflow script automatically parses `pubspec.yaml` to extract `VERSION_NAME` and `VERSION_CODE`.
   - It builds the release APK, attaches it to the GitHub Release, and **automatically calls the Supabase REST API** to update the `app_versions` table with the new download link.

3. **In-App Over-the-Air (OTA) Updates (`AppUpdateService`)**:
   - Whenever Mautamu POS launches, it checks the Supabase `app_versions` table.
   - If the remote `version_code` is higher than the installed `version_code`, the app automatically presents the update dialog with release notes and 1-tap download.

---

## ☁️ 3. Method A: The Standard Release Procedure (GitHub Actions)

This is the recommended production workflow. You push a git tag, and GitHub's cloud servers handle everything automatically.

### The 3 Simple Steps:

#### Step 1: Bump version in `pubspec.yaml`
Only edit line 19 of `pubspec.yaml`:
```yaml
version: 1.0.5+6
```

#### Step 2: Commit and push changes
```bash
git add pubspec.yaml
git commit -m "chore: release v1.0.6"
git push origin main
```
*(Pushing to `main` triggers our fast ~40-second CI check to verify tests and code quality without building APKs).*

#### Step 3: Create & push the Git Tag
```bash
git tag v1.0.6
git push origin v1.0.6
```

### What happens automatically on Git Tag:
1. GitHub Actions starts the `Build & Release Mautamu POS APK` workflow (~3-4 min).
2. Runs `flutter analyze` and `flutter test`.
3. Compiles the APK with your Supabase keys and Sentry DSN.
4. Publishes the release to `https://github.com/Geraldk42/Mautamu/releases`.
5. Updates the Supabase `app_versions` table so installed devices detect the update.

---

## 💻 4. Method B: Build Locally & Copy to Root Folder

If you don't have internet access, want to test immediately, or need the APK file directly on your laptop right away:

```bash
flutter build apk --release --dart-define-from-file=.env.json && cp build/app/outputs/flutter-apk/app-release.apk ./mautamu-pos.apk
```

### How to Install on Your Phone Locally via ADB:
```bash
adb install -r mautamu-pos.apk
```
*(The `-r` flag tells Android to replace/update the existing app while preserving all local SQLite database data and staff accounts!)*

---

## 🛠️ Handy Cheat-Sheet

```bash
# Delete a mistakenly pushed tag (local & remote)
git tag -d v1.0.5
git push origin --delete v1.0.5

# Clean build if Gradle ever gets confused
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

---

## 🛡️ 5. Crash Monitoring & Error Tracking

Mautamu POS includes dual crash monitoring:
1. **Supabase `app_crashes` Table**:
   - Every unhandled error, UI rendering fault, or platform crash is stored directly in your Supabase project under `public.app_crashes`.
   - Includes `error_message`, `stack_trace`, `app_version`, `device_info` (platform, web/native, fatal flag, reason), and `created_at`.
   - You can query it in the Supabase Table Editor or SQL Editor:
     ```sql
     SELECT * FROM public.app_crashes ORDER BY created_at DESC;



     -- 🚨 Only show real code defects I need to fix:
SELECT created_at, error_message, stack_trace, app_version 
FROM public.app_crashes 
WHERE severity IN ('fatal', 'error') AND category = 'code'
ORDER BY created_at DESC;

-- 📱 Only show device/permission issues (e.g. users denying camera permission):
SELECT created_at, error_message, context 
FROM public.app_crashes 
WHERE category IN ('device', 'permission')
ORDER BY created_at DESC;

     ```
2. **Sentry Error Tracking**:
   - Integrated via `sentry_flutter` with project `flutter` (org `gk42`).
   - For local builds, the DSN is loaded from `.env.json` (`SENTRY_DSN`) via `--dart-define-from-file=.env.json`.
   - For GitHub Actions automated releases, add `SENTRY_DSN` to your GitHub Repository Secrets:
     1. Go to your GitHub repository: `https://github.com/Geraldk42/Mautamu`
     2. Click **Settings** > **Secrets and variables** > **Actions** > **New repository secret**
     3. Name: `SENTRY_DSN`
     4. Value: the DSN on sentry
     5. Click **Add secret**.
   - GitHub Actions automatically injects `--dart-define=SENTRY_DSN="${{ secrets.SENTRY_DSN }}"` during the APK build so the released APK automatically logs to Sentry!
   - Built to be 100% offline-resilient: if a crash happens while offline, POS operation continues safely without crashing the register.