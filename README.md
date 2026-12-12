# DripStop — Offline Subscription & Recurring Bill Tracker

**DripStop** is a 100% offline-first Flutter Android application that tracks personal subscriptions, recurring bills, and free trials with **zero cloud servers**, **zero analytics/tracking**, and **zero user authentication**. All records stay strictly on your device in an indexed local SQLite database (`dripstop.db`).

---

## Key Features

- **Real-Time Burn Rate Hero Card**: Displays animated Monthly Burn Rate, daily average (`~/day`), Projected Annual Cost, and total bills due within the next 7 days.
- **Trial Danger Zone**: Highlights free trials expiring within 5 days with one-tap **Export `.ics`** (to add a calendar reminder) and **Mark Canceled** actions.
- **29 Built-In Quick-Pick Presets**: Instantly auto-fill popular services (Netflix, Spotify, iCloud+, ChatGPT Plus, GitHub Copilot, Adobe CC, Gym, etc.) or create custom recurring bills with a live monthly/annual impact preview.
- **Android 13+ Local Reminders**: Schedules 9:00 AM offline notifications (`1`, `3`, or `7` days before renewal) via `flutter_local_notifications` and automatically cancels/reschedules on edit, pause, cancel, or delete.
- **Monthly Renewal Calendar**: Interactive monthly grid with brand-colored renewal dots, spend-density highlights, and a Day-Detail sheet with one-tap bill creation for any date.
- **Spend Analytics & Portable JSON Backups**: Interactive `fl_chart` donut chart (Monthly vs. Annualized toggle), Paused & Canceled Savings tracker, Annualized Trial Risk, and offline JSON Export/Import via Android's native Share Sheet.
- **Material 3 Light & Dark Themes + Adaptive Icon**: Full Day/Night theme support, Android 8+ adaptive icon, Android 13+ monochrome themed icon, and branded launch splash screen.

---

## How to Use DripStop (User Tutorial)

DripStop also includes a built-in **5-page Interactive Tutorial** on first launch (accessible anytime via the `?` icon on Home or **Replay Interactive Tutorial** in **Analytics → Help & About**).

### 1. Explore the Home Dashboard
- On first launch, DripStop loads sample demo data so you can inspect the dashboard right away.
- Tap **Clear Demo Data** in the banner at the top whenever you are ready to enter your own subscriptions.
- Use the **Search** icon to filter by service name, category, or notes, and the **Theme** icon to cycle between System, Light, and Dark modes.
- Tap status chips (**Active**, **All**, **Trials**, **Paused**, **Canceled**) to focus your view.

### 2. Add a Subscription or Free Trial
1. Tap the **+ Add** button in the bottom-right corner.
2. Pick a template from **Quick-Pick Presets** (searchable) or type your own service name, amount, currency, category, and billing cycle (`Weekly`, `Monthly`, `Quarterly`, `Yearly`, or `Free Trial`).
3. Choose the **Start / Billing Anchor** date and **Reminder Lead Time** (`1`, `3`, or `7` days before).
4. Review the **Burn Impact Preview** at the bottom to see the exact monthly/annual cost and scheduled 9:00 AM alert date, then tap **Add Subscription**.

### 3. Stop Forgotten Free Trials
- Any trial renewing within **5 days** appears inside the **Trial Danger Zone** banner at the top of Home.
- Tap **Export .ics** to save or share an RFC 5545 calendar event (`VALARM` included) to your calendar app.
- Once you cancel a trial with the provider, tap **Mark Canceled**—this immediately removes it from your burn rate and cancels its pending Android notification.

### 4. Manage Renewals Quickly
- **Tap** any subscription card to edit its amount, date, reminder lead time, icon, or notes.
- **Swipe right** on a card to **Pause** or **Resume** it without losing your history.
- **Swipe left** (or use the `⋮` menu) to **Delete** a subscription permanently.

### 5. Use the Renewal Calendar
- Switch to the **Calendar** tab to see all scheduled renewals for the month as colored dots.
- Tap any date to open the **Day-Detail Sheet** showing total bills due that day, tap any bill to edit it, or tap **Add bill on ...** to schedule a new bill anchored on that day.

### 6. Analyze Spend & Back Up Your Data
- Switch to the **Analytics** tab to inspect category shares on the interactive **Donut Chart** (tap slices to inspect exact amounts, and toggle **Monthly** vs. **Annualized**).
- Check **Paused & Canceled Savings** to see how much money you are keeping each month/year.
- Tap **Export JSON Backup** to save a timestamped snapshot locally and share it (e.g., to Google Drive, local Files, or another phone).
- Tap **Import JSON Backup** to restore from a saved local backup or pasted JSON in either **Merge** or **Replace All** mode.

---

## Developer Setup & Verification

```bash
flutter pub get
flutter analyze
flutter test
```

---

## Production Android Deployment Guide

### 1. Prerequisites
- Flutter SDK (`3.29+`) & Android SDK (`compileSdk 35`, NDK `27.0.12077973`)
- Java JDK 11+ (`keytool` available in PATH)

### 2. Generate an Upload Keystore (First Release Only)
Run the following command outside your Git repository (or keep the `.jks` out of version control — `*.jks` and `*.keystore` are already in `.gitignore`):

```bash
keytool -genkey -v -keystore ~/dripstop-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dripstop
```

### 3. Configure Signing (`android/key.properties`)
Copy `android/key.properties.example` to `android/key.properties` and fill in your keystore details (`android/key.properties` is gitignored):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=dripstop
storeFile=C:/Users/YourName/dripstop-upload-key.jks
```

> **Note:** If `android/key.properties` is absent, `android/app/build.gradle.kts` automatically falls back to debug signing so you can test release builds (`flutter build apk --release`) locally before generating a production keystore.

### 4. Build Release Artifacts
- **Google Play Store App Bundle (`.aab`, recommended):**
  ```bash
  flutter build appbundle --release
  ```
  Output: `build/app/outputs/bundle/release/app-release.aab`

- **Direct Install / Sideload APKs (split per ABI for smaller downloads):**
  ```bash
  flutter build apk --release --split-per-abi
  ```
  Output: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (and `armeabi-v7a`, `x86_64`)

- **Universal Release APK:**
  ```bash
  flutter build apk --release
  ```
  Output: `build/app/outputs/flutter-apk/app-release.apk`

R8 code shrinking (`isMinifyEnabled = true`) and resource shrinking (`isShrinkResources = true`) are pre-configured in `android/app/build.gradle.kts` with keep rules in `android/app/proguard-rules.pro` for `flutter_local_notifications` scheduled/boot receivers.

### 5. Google Play Store Submission Checklist
- **App Icon (512×512 PNG)**: Included at `assets/icon/play_store_512.png` (and 1024×1024 master at `assets/icon/app_icon.png`).
- **Application ID**: `com.dripstop.drip_stop` (update `applicationId` in `android/app/build.gradle.kts` before first store upload if publishing under your own domain).
- **Data Safety Form**: Declare **No data collected** and **No data shared with third parties** (100% offline SQLite storage, no `INTERNET` permission).
- **Android 13+ Permissions**: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, and `RECEIVE_BOOT_COMPLETED` are declared in `AndroidManifest.xml` for offline renewal reminders.
