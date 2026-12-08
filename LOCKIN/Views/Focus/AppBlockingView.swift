import SwiftUI
import SwiftData
#if canImport(FamilyControls) && !LOCKIN_SIDELOAD
import FamilyControls
#endif

struct AppBlockingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \BlockingRule.appName) private var rules: [BlockingRule]
    @ObservedObject private var screenTime = ScreenTimeService.shared

    @State private var newAppName = ""
    @State private var showFamilyPicker = false
    @State private var showEmergencyAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Honest Platform Capability Status
                    LockinCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: screenTime.capabilityState == .authorizedNative ? "checkmark.shield.fill" : "info.circle.fill")
                                    .foregroundStyle(screenTime.capabilityState == .authorizedNative ? LockinTheme.bodyGreen : LockinTheme.disciplineAmber)
                                Text(screenTime.capabilityState.rawValue)
                                    .font(.headline)
                            }
                            Text(screenTime.capabilityState.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
                            if screenTime.capabilityState == .needsAuthorization {
                                LockinPrimaryButton(title: "Authorize Apple Screen Time", systemImage: "lock.shield") {
                                    Task { await screenTime.requestAuthorization() }
                                }
                            } else if screenTime.capabilityState == .authorizedNative {
                                LockinPrimaryButton(title: "Choose iOS Apps to Shield", systemImage: "apps.iphone") {
                                    showFamilyPicker = true
                                }
                            }
                            #endif
                        }
                    }

                    // 8 Blocking Modes
                    VStack(alignment: .leading, spacing: 10) {
                        LockinSectionHeader(title: "Blocking Modes")
                        LockinCard {
                            VStack(spacing: 12) {
                                ForEach(BlockingMode.allCases) { mode in
                                    Button {
                                        guard !screenTime.isSettingsLockedByCooldown else {
                                            LockinHaptics.warning()
                                            return
                                        }
                                        LockinHaptics.light()
                                        screenTime.applyShield(mode: mode)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: mode.systemImage)
                                                .foregroundStyle(screenTime.activeMode == mode ? LockinTheme.mindBlue : .secondary)
                                                .frame(width: 24)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(mode.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                                Text(mode.subtitle).font(.caption).foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            if screenTime.activeMode == mode && screenTime.isShieldActive {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(LockinTheme.mindBlue)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    if mode != BlockingMode.allCases.last { Divider() }
                                }
                            }
                        }
                    }

                    // Anti-Bypass Cooldown
                    LockinCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Anti-Bypass Protection")
                                .font(.headline)
                            Stepper(
                                "Settings Cooldown: \(screenTime.antiBypassCooldownMinutes) min",
                                value: $screenTime.antiBypassCooldownMinutes,
                                in: 1...30
                            )
                            if screenTime.isSettingsLockedByCooldown, let unlock = screenTime.settingsUnlockAt {
                                Text("Settings locked until \(unlock.formatted(date: .omitted, time: .shortened)) to prevent impulsive changes.")
                                    .font(.caption)
                                    .foregroundStyle(LockinTheme.disciplineAmber)
                            }
                        }
                    }

                    // Custom App Guardrails
                    LockinCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Add Custom Guarded App or Website")
                                .font(.headline)
                            HStack {
                                TextField("e.g., Reddit, Twitch, Chess.com", text: $newAppName)
                                    .padding(10)
                                    .background(LockinTheme.elevatedSurface(colorScheme))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                Button("Add") {
                                    let trimmed = newAppName.trimmingCharacters(in: .whitespaces)
                                    guard !trimmed.isEmpty else { return }
                                    modelContext.insert(BlockingRule(appName: trimmed))
                                    try? modelContext.save()
                                    newAppName = ""
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LockinTheme.mindBlue)
                            }
                        }
                    }

                    // Permanently Safe Apps + Emergency Override
                    LockinCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Never Blocked (Safety Guarantee)", systemImage: "cross.case.fill")
                                .font(.headline)
                                .foregroundStyle(LockinTheme.bodyGreen)
                            ForEach(ScreenTimeService.permanentlyExcludedSafetyApps, id: \.self) { safeApp in
                                Text("• \(safeApp)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Divider()
                            Button(role: .destructive) {
                                showEmergencyAlert = true
                            } label: {
                                Label("Emergency Override — Lift All Shields Now", systemImage: "exclamationmark.triangle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("App Shield")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            #if canImport(FamilyControls) && !LOCKIN_SIDELOAD
            .familyActivityPicker(isPresented: $showFamilyPicker, selection: $screenTime.activitySelection)
            #endif
            .alert("Lift All Shields?", isPresented: $showEmergencyAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Override Now", role: .destructive) {
                    screenTime.triggerEmergencyOverride()
                }
            } message: {
                Text("This immediately clears all active restrictions and cooldowns.")
            }
        }
    }
}
