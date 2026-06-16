# Flutter FCM Full-Screen Notification Demo

Two Flutter apps communicating via Firebase Cloud Messaging (FCM).

- **App A** — Sender: type a message and send it as a notification to App B
- **App B** — Receiver: displays incoming messages as full-screen notifications (even when closed)

---

## 📁 Project Structure

```
fcm_flutter_project/
├── app_a/          ← Sender app
│   ├── lib/
│   │   ├── main.dart
│   │   └── firebase_options.dart   ← YOU GENERATE THIS
│   ├── android/
│   │   └── app/
│   │       ├── build.gradle
│   │       ├── google-services.json  ← YOU DOWNLOAD THIS
│   │       └── src/main/AndroidManifest.xml
│   └── pubspec.yaml
│
└── app_b/          ← Receiver app (full-screen intent)
    ├── lib/
    │   ├── main.dart
    │   └── firebase_options.dart   ← YOU GENERATE THIS
    ├── android/
    │   └── app/
    │       ├── build.gradle
    │       ├── google-services.json  ← YOU DOWNLOAD THIS
    │       └── src/main/AndroidManifest.xml
    └── pubspec.yaml
```

---

## ✅ Prerequisites

- Flutter SDK ≥ 3.0 installed
- Android Studio or VS Code with Flutter extension
- Two Android devices or emulators (to test both apps simultaneously)
- A Google account (for Firebase)

---

## 🔥 Step 1 — Create Firebase Project

1. Go to [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **"Add project"**
3. Name it: `fcm-flutter-demo` (or any name)
4. Disable Google Analytics (optional, simplifies setup)
5. Click **"Create project"**

---

## 📱 Step 2 — Register Both Apps in Firebase

You need to register **two Android apps** in the same Firebase project.

### Register App A:
1. In Firebase Console → click **"Add app"** → choose **Android**
2. Android package name: `com.example.app_a`
3. App nickname: `App A`
4. Click **Register app**
5. Download `google-services.json`
6. Place it at: `app_a/android/app/google-services.json`
7. Click **Next** through the rest (we handle SDK setup in build.gradle)

### Register App B:
1. In Firebase Console → click **"Add app"** → choose **Android**
2. Android package name: `com.example.app_b`
3. App nickname: `App B`
4. Click **Register app**
5. Download `google-services.json`
6. Place it at: `app_b/android/app/google-services.json`

---

## ⚙️ Step 3 — Install FlutterFire CLI & Configure Apps

```bash
# Install FlutterFire CLI (once)
dart pub global activate flutterfire_cli

# Configure App A
cd app_a
flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
# Select Android only, package: com.example.app_a
# This auto-generates: lib/firebase_options.dart

# Configure App B
cd ../app_b
flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
# Select Android only, package: com.example.app_b
# This auto-generates: lib/firebase_options.dart
```

> **Your Firebase Project ID** is found in Firebase Console → Project Settings → General → Project ID

---

## 🔑 Step 4 — Get FCM Server Key (for App A to send)

1. Firebase Console → **Project Settings** (gear icon)
2. Click **"Cloud Messaging"** tab
3. Under **"Cloud Messaging API (Legacy)"** → click the three-dot menu → **"Manage API in Google Cloud Console"**
4. Enable the API if prompted, then go back
5. Copy the **Server Key** (starts with `AAAA...`)
6. Open `app_a/lib/main.dart`
7. Find this line and replace:
   ```dart
   const serverKey = 'YOUR_FCM_SERVER_KEY_HERE';
   ```

---

## 📦 Step 5 — Install Flutter Dependencies

```bash
# App A
cd app_a
flutter pub get

# App B
cd ../app_b
flutter pub get
```

---

## ▶️ Step 6 — Run Both Apps

Open **two terminals**:

```bash
# Terminal 1 — Run App A on Device 1
cd app_a
flutter run

# Terminal 2 — Run App B on Device 2 (or emulator)
cd app_b
flutter run
```

---

## 🔁 Step 7 — Test the Flow

1. **Open App B** on Device 2
2. **Copy the FCM token** displayed on App B's home screen
3. **Open App A** on Device 1
4. **Paste App B's token** into the "App B Device Token" field
5. **Type a message** in the message field
6. Press **"Send Notification to App B"**

### Expected behavior:
- ✅ If App B is **open (foreground)** → Full-screen page appears immediately inside App B
- ✅ If App B is **in background** → Notification pops up; tapping it opens full-screen page
- ✅ If App B is **closed (terminated)** → Full-screen notification appears on lock screen / over other apps, opening App B directly to the full-screen message page

---

## 🚨 Troubleshooting

### "Notification not showing when app is closed"
- Make sure `USE_FULL_SCREEN_INTENT` permission is in AndroidManifest ✓
- On Android 12+: Go to **Settings → Apps → App B → Notifications** and enable "Allow notifications"
- On Android 14+: Grant **"Allow full-screen notifications"** in App B's notification settings

### "Server key not working"
- Make sure you're using the **Legacy Server Key** (not the Web API key)
- Ensure Cloud Messaging Legacy API is **enabled** in Google Cloud Console

### "Token is null"
- Make sure `google-services.json` is placed correctly
- Make sure `flutterfire configure` was run and `firebase_options.dart` was generated

### App crashes on launch
- Verify `firebase_options.dart` has been generated (not the placeholder version)
- Run `flutter clean && flutter pub get` then try again

---

## 🏗️ Architecture Overview

```
App A (Sender)                    Firebase FCM                    App B (Receiver)
─────────────                     ───────────                     ────────────────
[Text Box]                                                        
[Token Box]  ──── HTTP POST ────► FCM Server ──── Push ────────► Background Handler
[Send Btn]    (Legacy API)                                              │
                                                                        ▼
                                                              FlutterLocalNotifications
                                                              (fullScreenIntent: true)
                                                                        │
                                                                        ▼
                                                              FullScreenMessagePage
                                                              (shows message text)
```

---

## 📚 Key Libraries Used

| Library | Purpose |
|---|---|
| `firebase_messaging` | Receive FCM push notifications |
| `flutter_local_notifications` | Show local notifications with `fullScreenIntent: true` |
| `http` | Send FCM via Legacy HTTP API (App A) |
| `firebase_core` | Firebase initialization |

---

## 🔒 Security Note

The FCM Server Key in `app_a/lib/main.dart` should **NOT** be committed to public repositories. In production, move the sending logic to a secure backend server (Node.js, Cloud Functions, etc.) and never expose the server key in client-side code.
