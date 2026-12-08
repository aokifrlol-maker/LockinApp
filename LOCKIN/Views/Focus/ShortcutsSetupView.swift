import SwiftUI

struct ShortcutsSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var gate = AppGateEngine.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("REAL APP INTERCEPTION")
                            .font(.caption.weight(.bold))
                            .tracking(1.5)
                            .foregroundStyle(LockinTheme.alertRed)
                        Text("Force Push-Ups Before Opening Any App")
                            .font(.title.bold())
                        Text("Takes 45 seconds once. Every time you tap Instagram, TikTok, Snapchat, YouTube, or a Game with 0:00 earned time, iOS immediately yanks you into LOCKIN's Push-Up Camera.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    // Pricing Tiers Preview
                    LockinCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Push-Up Unlock Rates")
                                .font(.headline)
                            ForEach(PushupUnlockTier.allCases) { tier in
                                HStack {
                                    Image(systemName: "figure.strengthtraining.traditional")
                                        .foregroundStyle(LockinTheme.bodyGreen)
                                    Text("\(tier.pushupsRequired) push-ups")
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(tier.durationLabel)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(LockinTheme.mindBlue)
                                }
                            }
                        }
                    }

                    // 4 Clear Steps
                    LockinCard {
                        VStack(alignment: .leading, spacing: 16) {
                            stepRow(number: "1", title: "Open Apple Shortcuts → Automation", detail: "Tap the Automation tab at the bottom, then tap '+' (New Automation).")
                            Divider()
                            stepRow(number: "2", title: "Choose 'App' → Select Your Distracting Apps", detail: "Pick Instagram, TikTok, Snapchat, YouTube, Games, etc. Select 'Is Opened' and switch to 'Run Immediately' (turn OFF 'Notify When Run').")
                            Divider()
                            stepRow(number: "3", title: "Add Action: 'Enforce Push-Up App Lock'", detail: "Tap Next → New Blank Automation → Search 'LOCKIN' → pick 'Enforce Push-Up App Lock'.")
                            Divider()
                            stepRow(number: "4", title: "Test It Right Now", detail: "Try opening Instagram or TikTok. iOS will yank you straight into LOCKIN's Push-Up Gate until you finish 10, 20, or 40 real reps.")
                        }
                    }

                    // Shared Bank vs Per-App toggle
                    LockinCard {
                        Toggle(isOn: $gate.useSharedTimeBank) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Shared Screen-Time Bank")
                                    .font(.subheadline.weight(.semibold))
                                Text(gate.useSharedTimeBank
                                     ? "10 push-ups unlocks ALL guarded apps for 30 min."
                                     : "Push-ups unlock ONLY the specific app you opened.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(LockinTheme.mindBlue)
                    }

                    LockinPrimaryButton(
                        title: "Open Apple Shortcuts App",
                        systemImage: "arrow.up.forward.app.fill",
                        tint: LockinTheme.mindBlue
                    ) {
                        gate.openAppleShortcutsApp()
                    }

                    LockinPrimaryButton(
                        title: gate.shortcutsConfigured ? "Automation Active ✓" : "I Set Up My Automation",
                        systemImage: "checkmark.shield.fill",
                        tint: LockinTheme.bodyGreen
                    ) {
                        gate.shortcutsConfigured = true
                        LockinHaptics.success()
                        dismiss()
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Auto-Lock Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func stepRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.subheadline.bold())
                .frame(width: 28, height: 28)
                .background(LockinTheme.mindBlue.opacity(0.2))
                .foregroundStyle(LockinTheme.mindBlue)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
