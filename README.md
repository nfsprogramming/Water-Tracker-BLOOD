# Water Tracker (Blood)

[![BloodPkg](https://bloodpkg.org/badge/nfsprogramming/water-tracker-blood.svg)](https://bloodpkg.org/pkg/nfsprogramming/water-tracker-blood/)

A minimal desktop and Android water-intake tracker built with the [**Blood**](https://github.com/anomalyco/blood) programming language (`v0.0.23`), its native GPU `ui` library, and a zero-Java Android `NativeActivity` + Vulkan host (`pkg/ui/android`).

> Built to test Blood (`anomalyco/blood`) end-to-end on **Windows x64** and **Android `arm64-v8a`**, and benchmark its release APK footprint and build speed directly against **Flutter** and typical ranges for other stacks.

## Features

Implemented in both desktop and Android targets:

- Daily goal set to **2,000 ml** (`GOAL = 2000`)
- Quick-add buttons: **`+150 ml`**, **`+250 ml`**, **`+500 ml`**
- **`Reset`** button to return intake to `0 ml`
- Capsule progress bar with spring-size animation (`v.spring_size()`), capped at the goal width
- Status text switching between `"Keep drinking"` and `"Goal reached"`
- Dark theme (`ui.Theme.dark()`)

Android-specific ([`android-app/main.blood`](android-app/main.blood)):

- Zero-Java `android.app.NativeActivity` shell backed by Vulkan 1.1
- 8-byte little-endian `ml` state snapshot via `blood_android_open` / `blood_android_snapshot` for Activity recreation
- Responsive progress bar width updated on `EV_RESIZE`
- `reduce_motion` preference forwarded to `Scene.prefer`

## Benchmark Comparison

All **measured** numbers below were built on the same Windows machine for the same Water Tracker UI. Ranges for other stacks are typical published estimates for a minimal single-ABI (`arm64-v8a`) release counter/UI app, not locally compiled here.

### Measured Locally (Same App, Same PC)

| Stack | Target | Release artifact | Core payload breakdown | Build time |
|---|---|---:|---|---:|
| **Blood `0.0.23`** ([`anomalyco/blood`](https://github.com/anomalyco/blood)) | Android `arm64-v8a` APK | **1.06 MiB** (`1,110,427` B) | `libwater.so`: 1.03 MiB (`1,085,256` B, uncompressed, 16 KiB aligned); `classes.dex`: **none** | **5.43 s** warm (`48 s` first `pkg lock` + build) |
| **Flutter `3.50.1`** / Dart `3.14.0` | Android `arm64-v8a` APK | **14.16 MiB** (`14,848,803` B) | `libflutter.so`: 10.82 MiB; `libapp.so`: 2.94 MiB; `classes.dex`: 235 KiB compressed (512 KiB raw); `NOTICES.Z`: 98 KiB | **54.34 s** clean |
| **Blood `0.0.23`** | Windows `x64` `.exe` | **1.15 MiB** (`1,210,368` B) | Single native executable (no bundled VM) | **6.9 s** release (`73.7 MB` idle working-set RAM) |

- The Flutter `arm64-v8a` APK is **13.4× larger** than the Blood APK for the same UI, primarily due to Flutter's Dart AOT + Impeller engine baseline (`libflutter.so`).
- Blood compiles zero Java/Kotlin code on Android and renders via Vulkan + Android's system typeface over JNI.

### Typical Published Ranges (`arm64-v8a` Release, Minimal Counter/UI App)

| Stack | Typical APK size | Typical cold start | Typical idle RAM | Runtime / renderer |
|---|---:|---:|---:|---|
| **C / C++ NDK** (`NativeActivity`) | ~0.2 – 1 MB | ~200–350 ms | ~15–30 MB | Raw Vulkan / GLES, no runtime |
| **Blood `0.0.23`** *(measured above)* | **1.06 MiB** | *Not measured on device* | *Not measured on device* | Native code + Vulkan, zero `classes.dex` |
| **Rust** (`egui` / `Slint` / `Makepad`) | ~4 – 12 MB *(~0.5–1.5 MB raw NDK)* | ~250–500 ms | ~20–50 MB | Custom GPU (wgpu/Vulkan/GLES), no VM |
| **Kotlin (Android Views)** | ~1.5 – 3.5 MB | ~300–450 ms | ~30–45 MB | OS views + ART (on device) |
| **Kotlin (Jetpack Compose)** | ~3 – 5 MB | ~300–500 ms | ~35–50 MB | Compose runtime + ART |
| **React Native** (New Arch + Hermes) | ~4 – 10 MB | ~1.1–1.5 s | ~70–110 MB | Hermes JS VM + native OEM views |
| **Flutter** (Impeller, ABI-split) | ~7 – 18 MB *(14.16 MiB measured)* | ~0.8–1.1 s | ~50–80 MB | Dart AOT + Impeller |

### Practical Takeaway

- **Smallest APK & fastest warm rebuilds:** Blood (`1.06 MiB`, `5.43 s`) is close to hand-written C/NDK and significantly smaller than Flutter, React Native, Compose, and typical Rust GUI stacks.
- **When Blood is useful:** Ultra-small native/Wasm binaries, embeddable `cdylib`/`staticlib` modules, fast incremental compilation, built-in typed effects (`needs`/`fails` + `provide`) for testing without mock frameworks, CLI/TUI tools, and custom GPU experiments.
- **Best to ship a real consumer app today:** **Flutter** (cross-platform) or **Kotlin + Jetpack Compose** (Android-only). Blood is early pre-alpha with breaking changes before 1.0, unaudited crypto/TLS, and a minimal mobile plugin ecosystem; Flutter's ~11 MiB engine overhead is a fixed baseline that matters less as an app grows.

## Downloads

Prebuilt release binaries (`water-release.apk` for Android `arm64-v8a` and `water-windows-x64.exe` for Windows x64) and SHA-256 checksums are attached to the [**v0.1.0 GitHub Release**](https://github.com/nfsprogramming/Water-Tracker-BLOOD-/releases/tag/v0.1.0).

> Note: `water-release.apk` is signed with a local self-signed release key (not a Play Store upload key). It requires an `arm64-v8a` Android 9 (API 28+) device or emulator with Vulkan 1.1 support.

## Capabilities

Both manifests declare `caps: []`: the app asks for no Blood host capabilities such as file or network access. It does use native code (FFI) through `ui`, and `ui.android` on Android.

## Tech Stack

- **Language:** [Blood](https://github.com/anomalyco/blood) `0.0.23` (`#5451f8f8`)
- **UI Framework:** Blood `ui` (desktop) and `ui.android` (Android) packages, pinned at commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` (`refs/tags/v0.0.23`)
- **Android Native Host:** C23 `ANativeActivity` + Vulkan 1.1 host sources vendored from `anomalyco/blood` under [`android-app/android/host/`](android-app/android/host/)
- **Packaging:** `aapt2`, `zipalign -P 16`, `apksigner`, Python 3 (`zipfile.ZIP_STORED` for uncompressed 16 KiB-aligned `.so` packing)

## Prerequisites

### Desktop (Windows x64)

- [Blood](https://github.com/anomalyco/blood) `0.0.23` on `PATH` (e.g. `C:\blood\bin`)
- LLVM / Clang 16+ on `PATH` (tested with LLVM `23.1.7` at `C:\Program Files\LLVM\bin`)
- Visual Studio Build Tools 2022 (MSVC + Windows SDK; tested with MSVC `14.44.35207` and Windows SDK `10.0.26100.0`)

### Android (`arm64-v8a` APK)

- Android SDK with `platforms/android-35` and `build-tools/35.0.0`
- Android NDK (`ANDROID_NDK_HOME` or `ANDROID_HOME`; tested with NDK `27.0.12077973`)
- JDK 17 (`keytool` and `apksigner`)
- Python 3 on `PATH`

## Build & Run

### Desktop (Windows x64)

```powershell
blood pkg lock
blood build -o water
.\water.exe
```

Release build:

```powershell
blood build --release -o water
```

### Android (`arm64-v8a` Release APK)

```powershell
cd android-app
blood pkg lock
$env:WATER_KEYSTORE_PASS = "your-keystore-password"
.\build-apk.ps1
```

Outputs `water-release.apk` at the repository root (signed, `zipalign -P 16` verified, `lib/arm64-v8a/libwater.so` stored uncompressed).

Install on a connected `arm64-v8a` Android 9+ device with Vulkan 1.1:

```powershell
adb install -r water-release.apk
```

## Project Structure

```text
.
├── main.blood                  # Desktop Water Tracker app (ui.run)
├── package.blood               # Desktop package manifest
├── package.lock                # Pinned Blood dependencies (desktop)
├── android-app/
│   ├── main.blood              # Android app exporting blood_android_* ABI via std.hot handles
│   ├── package.blood           # Android package manifest + C23 FFI build config
│   ├── package.lock            # Pinned Blood dependencies (Android)
│   ├── AndroidManifest.xml     # Zero-Java NativeActivity manifest (API 28–35, Vulkan 1.1)
│   ├── build-apk.ps1           # Release cdylib + aapt2 + zipalign (-P 16) + apksigner script
│   ├── ui_*.h                  # Vendored headers from anomalyco/blood pkg/ui
│   ├── mac/ui_types.h          # Vendored type header required by ui_host_abi.h
│   └── android/                # Vendored AndroidApp.h and C23 Vulkan/JNI host from anomalyco/blood
├── LICENSE                     # MIT License
└── README.md
```

## Testing

No automated test suite is included in this repository yet. Validation covers:

- `blood check` on desktop and Android packages
- Desktop release build (`water.exe`) and launch verification on Windows x64
- Android release `cdylib` build (`libwater.so`) with ELF/symbol/16 KiB `PT_LOAD` checks
- APK packaging, 16 KiB `zipalign` verification, and `apksigner` v3 signature verification

## Limitations

- **Pre-alpha toolchain:** Blood (`v0.0.23`) is early pre-alpha with no backward-compatibility guarantee before 1.0.
- **No desktop persistence:** Desktop `water.exe` resets to `0 ml` on restart (Android persists `ml` across Activity recreation via `blood_android_snapshot`).
- **On-device testing:** `water-release.apk` was verified with `llvm-nm`, `llvm-readelf`, `aapt2`, `zipalign`, and `apksigner`, but has not been launched on a physical Android device or emulator in this environment.
- **Architecture & GPU:** The APK targets `arm64-v8a` only and requires Vulkan 1.1 (`0x401000`).
- **Fixed desktop width:** Desktop `main.blood` sizes the progress bar for the initial `400.0` px window width.

## Contributing

Issues and pull requests are welcome. Keep changes minimal, run `blood check` on both the root package and `android-app/`, and never commit build outputs or keystores.

## Attribution & License

- Project code is licensed under the [MIT License](LICENSE) (`Copyright (c) 2026 nfsprogramming`).
- Blood compiler, standard library, `ui`/`ui.android` packages, and vendored headers/C23 host files under `android-app/` come from [**anomalyco/blood**](https://github.com/anomalyco/blood) (`v0.0.23`, commit `f3fc22cb0beab5bef698feaf274a7d472deb61af`), which is also MIT-licensed.
