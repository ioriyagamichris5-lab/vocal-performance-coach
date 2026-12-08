# Vocal Performance Coach

[![iOS Build](https://github.com/ioriyagamichris5-lab/vocal-performance-coach/actions/workflows/ios-build.yml/badge.svg)](https://github.com/ioriyagamichris5-lab/vocal-performance-coach/actions/workflows/ios-build.yml)

A native iOS 17+ SwiftUI application for real-time vocal and recitation coaching. It records uncompressed WAV audio locally, detects pitch instability, high-note strain, verse-end rushing, and short breath pauses, then provides a timestamped post-session review.

## Project tree

```text
VocalCoach/
├── VocalCoach.xcodeproj/
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/VocalCoach.xcscheme
├── VocalCoach/
│   ├── App/
│   │   ├── CoachController.swift
│   │   └── VocalCoachApp.swift
│   ├── Theme/
│   │   └── LiquidGlassTheme.swift
│   ├── Localization/
│   │   ├── LocalizationManager.swift
│   │   └── Strings.swift
│   ├── AudioEngine/
│   │   ├── AudioAnalyzerEngine.swift
│   │   ├── RealtimeDSP.swift
│   │   ├── SessionRecorder.swift
│   │   └── SessionStore.swift
│   ├── Models/
│   │   ├── AnalysisModels.swift
│   │   ├── VocalEvent.swift
│   │   ├── VocalEventPresentation.swift
│   │   └── VocalSession.swift
│   ├── Views/
│   │   ├── Components/
│   │   │   └── GlassComponents.swift
│   │   ├── Formatting.swift
│   │   ├── HistoryView.swift
│   │   ├── LiveCoachingView.swift
│   │   ├── PitchContourView.swift
│   │   ├── RootView.swift
│   │   ├── SessionReviewView.swift
│   │   ├── SettingsView.swift
│   │   └── WaveformScrubber.swift
│   └── Resources/
│       ├── ar.lproj/InfoPlist.strings
│       ├── de.lproj/InfoPlist.strings
│       ├── en.lproj/InfoPlist.strings
│       ├── Assets.xcassets/
│       ├── Info.plist
│       └── PrivacyInfo.xcprivacy
├── .github/workflows/ios-build.yml
├── scripts/check_localization.py
└── README.md
```

## Architecture

- `AudioAnalyzerEngine` owns `AVAudioEngine`, configures `AVAudioSession` as `.playAndRecord` / `.measurement` with speaker and Bluetooth routing, and runs every DSP step on a dedicated serial analysis queue. The input tap is installed without a fixed format so a route change cannot invalidate it; the per-buffer sample-rate check then ends the take cleanly whenever the capture format can no longer be trusted. Benign route notifications (a new device appearing, a category change from another app) are ignored.
- `RealtimeDSP` implements YIN fundamental-frequency detection with parabolic interpolation over the newest analysis window, vDSP RMS, a Hann-windowed vDSP real FFT (even/odd "dc-nyt" packing), spectral tilt/flux, syllable onsets, rolling pace, breath gaps, and rushing comparison. Jitter is measured around the note's own average pitch so a consistently flat or sharp note is not flagged as unstable.
- `SessionRecorder` writes 16-bit PCM mono WAV files, finalises the RIFF header before the take is persisted, and maintains a synchronized, language-independent `VocalEvent` timeline plus a duration-aligned waveform envelope.
- `SessionStore` saves JSON metadata beside each WAV file in `Documents/VocalCoach/Recordings`.
- `LocalizationManager` persists the selected language in `UserDefaults`, defaults to Arabic, and injects locale/layout direction at the `WindowGroup` root for immediate in-app switching.
- `LiquidGlassTheme` uses native iOS 26 `glassEffect` / `GlassEffectContainer` behind compiler and availability guards, with a translucent material fallback for iOS 17–25 and older Xcode toolchains.

### Threading model

| Layer | Executor | Responsibility |
| --- | --- | --- |
| Audio render thread | `AVAudioEngine` tap | Copies the PCM buffer to mono while the buffer is still valid, then queues the work |
| Analysis queue | `DispatchQueue` (serial) | YIN/FFT analysis, event detection, WAV writing, sample clock |
| Main actor | `MainActor` | Observable UI state, live metrics, transport, sheet presentation |

Analysis blocks are queued while the engine's state lock is held, so a block can never land in the queue after `stop()` drained it — the WAV file and the event timeline always end at the same sample. Frames and events are delivered to the main actor, and the controller restores chronological order if a delivery ever arrives late.

## Build

1. Open `VocalCoach.xcodeproj` in Xcode 15 or newer. Xcode 26 enables the native Liquid Glass API; older toolchains compile the material fallback. The project builds in Swift 5 language mode (`SWIFT_VERSION = 5.0`).
2. Select the `VocalCoach` target, then set your Apple Development team under **Signing & Capabilities** for a physical device.
3. Run on an iPhone or iPad. Microphone input and the measurement-mode audio path must be tested on real hardware.
4. For an archive, choose **Any iOS Device (arm64)** and use **Product → Archive**. No Push Notifications, iCloud, App Groups, or other paid entitlements are used.

Command-line simulator build example:

```bash
xcodebuild -project VocalCoach.xcodeproj -scheme VocalCoach \
  -sdk iphonesimulator -configuration Debug build
```

## Installing without an Apple Developer account

CI produces an **unsigned arm64 device IPA** that can be run through
[LiveContainer](https://github.com/LiveContainer/LiveContainer), which re-signs
guest apps on-device with its own certificate. This needs no provisioning
profile and no paid developer membership.

Download: [VocalCoach-unsigned.ipa](https://github.com/ioriyagamichris5-lab/vocal-performance-coach/releases/download/v1.0.0/VocalCoach-unsigned.ipa)

1. Download the IPA on the iPhone and save it to **Files → On My iPhone** (or
   iCloud Drive).
2. Open LiveContainer and tap **+** in the top-right of the Apps tab, then pick
   the IPA from Files.
3. Tap the installed app to launch it.

On iOS 26 and newer, LiveContainer requires JIT-less mode. In LiveContainer go
to **Settings → Import Certificate from AltStore/SideStore**, then run
**JIT-Less Mode Diagnose → Test JIT-Less Mode** until it passes.

Two LiveContainer caveats for this app:

- The microphone permission prompt is shown under **LiveContainer's** name,
  because the guest app shares the host's privacy permissions. LiveContainer's
  own manifest declares `NSMicrophoneUsageDescription`, so recording works.
- Guest app permissions are global across everything installed in LiveContainer,
  and guest containers are not isolated from each other.

The app uses no app extensions, push notifications, App Groups, or iCloud, so
nothing in it depends on entitlements that LiveContainer cannot pass through.

## Continuous integration

`.github/workflows/ios-build.yml` builds the app on every push with two
toolchains so both rendering paths stay working:

| Job | Toolchain | SDK | Code path |
| --- | --- | --- | --- |
| `Build · Xcode 16` | Swift 6.1.2 | iOS 18.5 | `.ultraThinMaterial` fallback |
| `Build · Xcode 26` | Swift 6.2.4 | iOS 26.2 | native `glassEffect` / `GlassEffectContainer` + unsigned arm64 device IPA |

Each build job compiles without code signing, asserts that `ar.lproj`,
`en.lproj` and `de.lproj` plus `PrivacyInfo.xcprivacy` made it into the
bundle, and uploads the result as an artifact. The Xcode 26 job additionally
produces the device IPA: it verifies that the Mach-O is `arm64`, strips the
(empty) `_CodeSignature` folder and repackages the bundle as
`Payload/VocalCoach.app`. A separate job runs `scripts/check_localization.py`,
which fails if any `Strings.Key` is missing from one of the three languages.

The IPA is built inside the Xcode 26 matrix job on purpose. GitHub's hosted
macOS pool is small, and running a third concurrent macOS job made one of
them regularly fail with *"The job was not acquired by Runner of type hosted
even after multiple attempts"*. Two concurrent macOS jobs stay within
capacity.

Run the localization check locally with:

```bash
python scripts/check_localization.py
```

## Required Info.plist entries

`VocalCoach/Resources/Info.plist` contains:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>يستخدم التطبيق الميكروفون محليًا لتحليل النغمة والوتيرة وإجهاد الصوت أثناء التسجيل.</string>
<key>CFBundleLocalizations</key>
<array>
    <string>ar</string>
    <string>en</string>
    <string>de</string>
</array>
<key>CFBundleIconName</key>
<string>$(ASSETCATALOG_COMPILER_APPICON_NAME)</string>
```

Localized microphone prompts and the app display name are supplied in `ar.lproj`, `en.lproj`, and `de.lproj`, and the target bundles the `PrivacyInfo.xcprivacy` manifest.

## Operational notes

- The app launches in Arabic on first install regardless of the device language; the chosen language is remembered for later launches.
- Pitch and waveform canvases remain chronologically left-to-right; numeric readouts are explicitly isolated from RTL layout direction.
- The app requests microphone access only when recording starts.
- Recordings and metadata stay in the app sandbox. `ShareLink` is the only explicit export path.
- The project intentionally has no third-party packages or Swift Package Manager dependencies.
