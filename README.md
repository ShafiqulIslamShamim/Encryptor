# 🛡️ Encryptor

<div align="center">

  <img src="assets/app icon/Foreground.png" alt="Encryptor Logo" width="120" height="120" />
  <br/>
  <br/>
  
**A powerful tool for encoding, decoding, hashing, and numeric conversion**
  
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=flat-square&logo=android)](https://www.android.com/)
[![Platform](https://img.shields.io/badge/Platform-iOS-000000?style=flat-square&logo=apple)](https://www.apple.com/ios/)
[![Platform](https://img.shields.io/badge/Platform-Web-4285F4?style=flat-square&logo=google-chrome&logoColor=white)](https://www.google.com/)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-red?style=flat-square)](LICENSE)

</div>

**Encryptor** is a powerful cross-platform (Android, iOS & Web) app for secure communication and advanced text conversion, built for privacy-focused users and tech-savvy developers alike.

> ✅ Communicate securely  
> ⚡ Convert & encode text with powerful tools  
> 🎯 Built for speed *and* security  

---

## 🚀 Features

### 🛡️ Encryption & Security
- **Secure Encryption Mode** *(High Security)*: AES-256-GCM (PointyCastle) with PBKDF2-HMAC-SHA256 key derivation (1,000 iterations), a fresh 16-byte random salt and a 12-byte IV per 16 KB chunk — randomized, non-deterministic output per key to prevent statistical pattern analysis. Ideal for confidential messaging.
- **Fast Encryption Mode** *(High Performance)*: AES-128-ECB/PKCS7 with a SHA-1-derived key — deterministic output for maximum performance in trusted environments.
- **Private Key Protection**: Encrypt and decrypt data using a user-defined secret key. Decryption is impossible without the correct key.
- **Password Protection**: Guard private-key access with a custom password (minimum 8 characters, with at least one letter and one number), including a show/hide password toggle, private-key copy-to-clipboard, and password + private-key reset.

---

### 🔧 Complete Text Conversion & Developer Suite

**Encryptor** features 33 conversion entries (entry values 0–32) across 7 specialized categories:

#### 🧬 1. Encoding / Decoding
- **Base64**: Convert plain text and raw data to/from Base64.
- **Unicode**: Encode strings to Unicode escape sequences (`\uXXXX`) and decode back.
- **URL Encoding**: Percent-encode and decode text for web, API, and URI safety.

#### 🛡️ 2. Cryptographic Hashing
- **MD5**, **SHA-1**, **SHA-224**, **SHA-256**, **SHA-384**, **SHA-512** hashes for data integrity verification.

#### 🧾 3. Character Encodings & Byte Arrays
- **UTF-8**, **UTF-16**, **UTF-16LE**, **UTF-16BE**
- **US-ASCII**, **ISO-8859-1**, **CP1251** byte representation conversions.
- **HEX Format Toggle**: Switch byte-array output between grouped hexadecimal and `0x...` line formats (HEX: ON/OFF); the choice is remembered across sessions.

#### 🔢 4. Number Systems Conversion
- **Decimal (Base-10)** ⇄ Binary, Octal, Hexadecimal
- **Binary (Base-2)** ⇄ Decimal, Octal, Hexadecimal
- **Octal (Base-8)** ⇄ Decimal, Binary, Hexadecimal
- **Hexadecimal (`0x0` & `0x00000000`)** ⇄ Decimal, Binary, Octal

#### 🧮 5. IEEE 754 Floating-Point Conversions
- **Decimal Float** ⇄ Float Binary, Float Octal, Float Hexadecimal, Float Hex (`0x0`), Float Hex (`0x00000000`).

#### 🎨 6. Color Code Conversions
- **Color Hex (`#AARRGGBB`)** ⇄ Decimal & RGB
- **Color Decimal** ⇄ Hex & RGB
- **Color ARGB** ⇄ Hex & Decimal
- **Visual Color Picker**: HSV/alpha picker with old/new preview and a two-way-synced hex field, plus a live color preview in color conversion modes.

#### ⚡ 7. Binary Calculator & Bitstream
- **Binary Calculator**: Perform binary addition and subtraction directly.
- **Binary Bitstream**: Convert plain text into binary bitstreams and back.

---

### 🔍 Instant Search & Quick Actions
- **Live Search Bar**: Instantly filter all conversion tools and algorithms from the home screen (matches title, subtitle, and category name).
- **Collapsible Categories**: Expand/collapse category cards on the dashboard; the last opened conversion is remembered and highlighted.
- **Quick Action Toolbar**: One-tap Copy to Clipboard, Paste from Clipboard, Share to other apps, Swap/Exchange Input and Output, and Reset/Clear.
- **Tap-to-Copy Number Results**: Tap any individual value in number-system results to copy it instantly.
- **Full-Screen Text Editor**: Expand input or output text into a full-screen editor (`TextEditorScreen`) with font-size zoom, Select All, case toggle (Aa/aA), Copy/Paste/Clear, and save-back to the conversion field — convenient for large payloads.
- **File Import & Export**: Import text directly from `.txt` files into input fields, and export conversion results as timestamped `.txt` files (`Encryptor_Export_YYYYMMDD_HHMMSS.txt`) to storage.

---

### 🎨 Design & Personalization
- **Material 3 Dynamic Color**: Adapts to device wallpaper colors on Android 12+ (via the `dynamic_color` package).
- **Primary Color Accent Picker**: Choose from five accent palettes — Emerald, Blossom, Ocean, Amber, and Coral — or the Dynamic/system palette (with a crimson-red fallback theme when dynamic color is unavailable).
- **Theme Support**: Dark Mode 🌙, Light Mode ☀️, and System Default.
- **AMOLED Black Mode**: Optional pitch-black background in dark theme to save battery on OLED/AMOLED displays.
- **App Shortcuts & Quick Actions**: Android launcher shortcuts (Home / Settings) and iOS Home Screen quick actions (Home / Settings), wired into Flutter through a native MethodChannel (Kotlin `MainActivity` / Swift `AppDelegate`).

---

### 🪵 Diagnostics & Performance
- **Firebase Analytics & Crashlytics**: Android/iOS/Web project configuration is included (FlutterFire) for anonymous crash reporting and performance diagnostics.
- **In-App Update Check**: Manually check for updates from Settings → *Check for updates* — Google Play Store on Android, or the Apple App Store via the iTunes Lookup API on iOS, with store release notes when available.

---

### ⚙️ Settings & Support
- **News & Updates**: Follow the developer's Facebook and GitHub channels from Settings.
- **Privacy Policy**: In-app link to the Privacy Policy (`PrivacyPolicy.txt` in this repository).
- **Rate, More Apps & Feedback**: Rate the app on Google Play, browse more apps from the developer, reach the developer (Telegram / feedback e-mail), and view the installed app version — all from Settings.

---

## 📸 Screenshots

| ![ss-1] | ![ss-2] | ![ss-3] |
| ------- | ------- | ------- |
| ![ss-4] | ![ss-5] | ![ss-6] |
| ![ss-7] | ![ss-8] | ![ss-9] |

[ss-1]: screenshots/1.jpg
[ss-2]: screenshots/2.jpg
[ss-3]: screenshots/3.jpg
[ss-4]: screenshots/4.jpg
[ss-5]: screenshots/5.jpg
[ss-6]: screenshots/6.jpg
[ss-7]: screenshots/7.jpg
[ss-8]: screenshots/8.jpg
[ss-9]: screenshots/9.jpg

---

## 🔧 Tech Stack

- **Framework:** Flutter (stable channel in CI) — a single Dart codebase for Android, iOS, and Web
- **Language:** Dart, Kotlin for the Android `MainActivity` (launcher-shortcut `MethodChannel`), Swift for the iOS `AppDelegate` (Home Screen quick actions), and Gradle Kotlin DSL build scripts
- **UI:** Material 3 via `material_ui`, Dynamic Color via `dynamic_color`, custom painters via `path_drawing`
- **State management:** Built-in Flutter state (`StatefulWidget`, `ValueNotifier` / `ListenableBuilder`) — no external state-management package
- **Storage:** `shared_preferences` for theme settings (mode, palette, AMOLED), converter preferences (last selected conversion, HEX format), password, and private key
- **Cryptography:** `pointycastle` — AES-256-GCM + PBKDF2-HMAC-SHA256 (1,000 iterations, 16-byte salt, 12-byte IV per 16 KB chunk, 128-bit tag) for Secure mode; AES-128-ECB/PKCS7 with a SHA-1-derived key for Fast mode; MD5 / SHA-1 / SHA-224 / SHA-256 / SHA-384 / SHA-512 digests

---

## 📫 Feedback & Support

- Encountered an issue? Report it on [GitHub Issues](https://github.com/ShafiqulIslamShamim/Encryptor/issues) or via the in-app Feedback option (Settings → Support → Feedback).
- Suggestions or feature requests? [Open an issue](https://github.com/ShafiqulIslamShamim/Encryptor/issues) or contact the developer.

---

## 🛡️ License

Copyright © 2026 Shafiqul Islam Shamim. All Rights Reserved.

This repository and all of its contents, including source code, documentation, configuration files, and other assets, are protected by copyright.

No permission is granted to use, copy, modify, merge, publish, distribute, sublicense, sell, create derivative works from, or otherwise exploit any part of this repository without the prior written permission of the copyright holder.

The repository is publicly accessible on GitHub for viewing and collaboration only. Public availability does not grant any license or permission to use or redistribute the source code.

For licensing inquiries or permission requests, please contact the copyright holder.

---

## 🙌 Contributions

Pull requests are welcome!  
Fork the repo, make your changes, and submit a PR.  
Let’s make **Encryptor** even more powerful together.

---

## Get it from

<div align="center">

<a href="https://play.google.com/store/apps/details?id=com.shamim.encryptor"><img src="assets/logo/play.png" height="50"></a>

</div>

---
