import Foundation
import SwiftUI

#if canImport(FamilyControls) && !LOCKIN_SIDELOAD
import FamilyControls
import ManagedSettings
import DeviceActivity
#endif

@MainActor
final class ScreenTimeService: ObservableObject {
    static let shared = ScreenTimeService()

    enum CapabilityState: String {
        case authorizedNative = "Native Screen Time Active"
        case needsAuthorization = "Screen Time Permission Needed"
        case sideloadLimited = "Sideload Build (In-App Shielding)"

        var detail: String {
            switch self {
            case .authorizedNative:
                return "iOS FamilyControls & ManagedSettings are authorized to shield apps system-wide."
            case .needsAuthorization:
                return "Authorize Apple Screen Time to enable system-wide app shielding."
            case .sideloadLimited:
                return "Sideloaded builds cannot carry Apple's restricted FamilyControls entitlement. Exercise-to-Unlock, Strict Mode timers, and Doomscroll Guardrails work in-app; build with a paid Apple Developer profile to enable OS-wide blocking."
            }
        }
    }

    /// Essential safety & accessibility apps that LOCKIN will never block under any mode.
    nonisolated static let permanentlyExcludedSafetyApps: [String] = [
        "Phone & Emergency (911/112)",
        "Messages (ICE Contacts)",
        "Apple Health & Medical ID",
        "VoiceOver & Accessibility Tools",
        "Find My & Safety Check",
        "Settings (Emergency Access)"
    ]

    @Published var capabilityState: CapabilityState = .sideloadLimited
    @Published var activeMode: BlockingMode = .focus
    @Published var isShieldActive: Bool = false
    @Published var antiBypassCooldownMinutes: Int = 5
    @Published var settingsUnlockAt: Date?

    #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
    @Published var activitySelection = FamilyActivitySelection()
    private let managedStore = ManagedSettingsStore()
    #endif

    init() {
        refreshCapabilityState()
    }

    var isSettingsLockedByCooldown: Bool {
        guard let unlock = settingsUnlockAt else { return false }
        return unlock > Date()
    }

    func refreshCapabilityState() {
        #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
        if AuthorizationCenter.shared.authorizationStatus == .approved {
            capabilityState = .authorizedNative
        } else {
            capabilityState = .needsAuthorization
        }
        #else
        capabilityState = .sideloadLimited
        #endif
    }

    func requestAuthorization() async {
        #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refreshCapabilityState()
        } catch {
            refreshCapabilityState()
        }
        #else
        capabilityState = .sideloadLimited
        #endif
    }

    func applyShield(mode: BlockingMode) {
        activeMode = mode
        isShieldActive = true
        if mode == .strict || mode == .monk {
            settingsUnlockAt = Date().addingTimeInterval(TimeInterval(antiBypassCooldownMinutes * 60))
        }

        #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
        if AuthorizationCenter.shared.authorizationStatus == .approved {
            managedStore.shield.applications = activitySelection.applicationTokens.isEmpty ? nil : activitySelection.applicationTokens
            managedStore.shield.applicationCategories = activitySelection.categoryTokens.isEmpty
                ? nil
                : ShieldSettings.ActivityCategoryPolicy.specific(activitySelection.categoryTokens)
            managedStore.shield.webDomains = activitySelection.webDomainTokens.isEmpty ? nil : activitySelection.webDomainTokens
        }
        #endif
    }

    func clearFocusShieldIfAllowed() {
        if activeMode == .strict && isSettingsLockedByCooldown {
            return
        }
        isShieldActive = false
        #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
        managedStore.clearAllSettings()
        #endif
    }

    /// Always accessible, even in Strict or Monk Mode, so the user is never trapped in an unsafe state.
    func triggerEmergencyOverride() {
        isShieldActive = false
        settingsUnlockAt = nil
        #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
        managedStore.clearAllSettings()
        #endif
        LockinHaptics.warning()
    }

    func startAntiBypassCooldown() {
        settingsUnlockAt = Date().addingTimeInterval(TimeInterval(antiBypassCooldownMinutes * 60))
    }
}
