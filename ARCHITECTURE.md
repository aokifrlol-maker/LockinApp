# LOCKIN — Native iOS Architecture

## Overview
LOCKIN is a pure **Swift / SwiftUI (iOS 17+)** native application with zero third-party dependencies, structured around Apple's first-party frameworks:

- **UI & Motion**: SwiftUI, Apple HIG OLED `#000000` dark mode primary + Light Mode parity, SF Symbols, UIKit haptics, Swift Charts.
- **Persistence**: SwiftData (`UserProfile`, `FocusSession`, `BlockingRule`, `Course`, `AssignmentItem`, `ExamItem`, `FlashcardItem`, `ScheduleBlock`, `WorkoutLog`, `LifestyleEntry`, `CreditTransaction`, `InterventionLog`, `CoachMessage`) + disk-backed timer state in `UserDefaults` for crash/lock/reboot recovery.
- **On-Device Computer Vision**: `AVFoundation` + `Vision` (`VNDetectHumanBodyPoseRequest`) for local-only real-time skeletal tracking and rep counting (zero video saved or uploaded).
- **Audio**: `AVAudioEngine` + `AVAudioSourceNode` real-time synthesis for Brown Noise, White Noise, and Soft Rain with background audio support.
- **Screen Time & Extensions**: `FamilyControls`, `ManagedSettings`, `DeviceActivity`, `ManagedSettingsUI` (`ShieldConfigurationExtension`, `ShieldActionExtension`, `DeviceActivityMonitorExtension`).
- **System Integration**: `WidgetKit`, `ActivityKit` (Lock Screen Live Activities & Dynamic Island), `AppIntents` (Siri & Shortcuts), `HealthKit`, `UserNotifications`.

## Build Configurations (Sideload vs. Paid Apple Developer)
| Configuration | Entitlements | Target Use |
| --- | --- | --- |
| `Sideload` (`LOCKIN_SIDELOAD`) | `LOCKIN-Sideload.entitlements` (clean, no restricted entitlements) | Builds `LOCKIN-Sideload.ipa` for **AltStore / Sideloadly / TrollStore**. All features work on-device except OS-wide `FamilyControls` app shielding (which Apple restricts to paid Developer profiles). |
| `Debug` / `Release` | `LOCKIN.entitlements` (`FamilyControls`, `HealthKit`, App Groups) | Full Xcode / TestFlight / App Store build with system-wide iOS Screen Time shielding and HealthKit sync. |

## Safety & Privacy Invariants
1. **Unblockable Safety Apps**: Emergency (911/112), Phone, ICE Messages, Medical ID, and Accessibility tools are never blocked.
2. **Always-Available Emergency Override**: Even in Strict or Monk Mode, users can trigger Emergency Override in two taps.
3. **Local-Only Vision Processing**: Camera frames are analyzed in memory by Apple Vision and immediately discarded.
4. **Honest Data Provenance**: Analytics clearly separate **Measured**, **Estimated**, and **AI Insight** metrics; no data is invented.

