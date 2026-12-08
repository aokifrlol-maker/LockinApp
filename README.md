# LOCKIN — Your Personal Discipline Operating System (iOS)

**Take back control.**

LOCKIN is a native **SwiftUI iOS 17+** discipline operating system designed for college students—combining forced focus timers, Apple Vision Exercise-to-Unlock pose tracking, Screen Time app shielding, an Academic Command Center (GPA, courses, exams, SM-2 flashcards, Feynman coach), Intelligent Daily Planner, Apple Fitness-inspired Mind/Body/Discipline rings, Live Activities, and an AI Discipline Coach.

---

## How to Build & Get `LOCKIN-Sideload.ipa` (from Windows!)

Because Apple's iOS SDK and `xcodebuild` require macOS, this repository includes a ready-to-run **GitHub Actions macOS-15 workflow** (`.github/workflows/build-ipa.yml`) that compiles the SwiftUI app, runs the XCTest suite, and outputs `LOCKIN-Sideload.ipa` automatically.

### 1. Push to GitHub to Build the `.ipa`
```powershell
git init
git add .
git commit -m "Initial LOCKIN iOS app"
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/LOCKIN.git
git push -u origin main
```

### 2. Download `LOCKIN-Sideload.ipa`
1. Open your repository on GitHub → click the **Actions** tab.
2. Click the latest **Build LOCKIN iOS IPA** workflow run.
3. Under **Artifacts**, download **`LOCKIN-Sideload-IPA`** and unzip `LOCKIN-Sideload.ipa`.

### 3. Install on Your iPhone
- **Sideloadly (Windows/macOS)**: Connect your iPhone via USB, drag `LOCKIN-Sideload.ipa` into Sideloadly, enter your Apple ID, and click **Start**. Trust the developer profile in *Settings → General → VPN & Device Management*.
- **AltStore**: AirDrop or copy `LOCKIN-Sideload.ipa` to your iPhone and open it in AltStore.
- **TrollStore**: Open `LOCKIN-Sideload.ipa` directly in TrollStore (permanent signing).

---

## Building with Full OS-Wide Screen Time (`FamilyControls`)
Apple restricts the `com.apple.developer.family-controls` entitlement to paid Apple Developer accounts. If you have a Mac + Xcode 16 + a paid Apple Developer account:
1. Run `brew install xcodegen && xcodegen generate`.
2. Open `LOCKIN.xcodeproj` in Xcode.
3. Select your **Development Team** under Signing & Capabilities for `LOCKIN` and the extension targets (`LOCKINWidgets`, `LOCKINDeviceActivityMonitor`, `LOCKINShieldConfiguration`, `LOCKINShieldAction`).
4. Build and run with the **Release** or **Debug** configuration on your iPhone.
