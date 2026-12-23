<div align="center">
  <img src="assets/icon/app_icon.png" alt="NetAnkur" width="96" height="96" />

  # NetAnkur

  Minimalist Android app for [netankur.github.io](https://netankur.github.io) web tools.

  [Download APK](../../releases) · [Website](https://netankur.github.io)
</div>

---

## Screenshots

| | | | |
| :---: | :---: | :---: | :---: |
| ![Screenshot 1](docs/screenshots/screenshot_1.jpg) | ![Screenshot 2](docs/screenshots/screenshot_2.jpg) | ![Screenshot 3](docs/screenshots/screenshot_3.jpg) | ![Screenshot 4](docs/screenshots/screenshot_4.jpg) |

---

## Features

- Minimalist **dark & light** themes
- Animated splash screen
- Live tools loaded from `tools.json`
- Search and category filters
- Downloads (`blob:`, `data:`, `http/https`) saved directly to `Download/`
- Camera, microphone, and location permission support
- No-cache browsing and offline fallback screen
- Floating toast notifications

---

## Build

```bash
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release --target-platform android-arm64 --tree-shake-icons
```

Package ID: `com.ad.netankur`
