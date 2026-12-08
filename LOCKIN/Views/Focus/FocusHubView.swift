import SwiftUI
import SwiftData

struct FocusHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query private var profiles: [UserProfile]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]
    @Query(sort: \BlockingRule.appName) private var blockingRules: [BlockingRule]

    @ObservedObject private var timerEngine = FocusTimerEngine.shared
    @ObservedObject private var ambientEngine = AmbientSoundEngine.shared
    @ObservedObject private var screenTime = ScreenTimeService.shared
    @ObservedObject private var gate = AppGateEngine.shared

    @State private var selectedDuration: Int = 25
    @State private var selectedMode: StudySessionMode = .deepWork
    @State private var objectiveText: String = ""
    @State private var strictModeToggle: Bool = false
    @State private var showBlockingSheet = false
    @State private var showShortcutsSetup = false
    @State private var showEmergencyConfirm = false
    @State private var activeShieldRule: BlockingRule?

    private let durations = [15, 25, 45, 60, 90, 120]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if timerEngine.isActive {
                        activeSessionCard
                    } else {
                        sessionConfiguratorCard
                    }

                    ambientAudioCard

                    // Quick access to App Blocking & Doomscroll Shield
                    appGuardrailsCard

                    // Recent Focus History
                    historySection
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Focus")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showBlockingSheet = true
                    } label: {
                        Label("Shield", systemImage: "lock.shield")
                    }
                }
            }
            .sheet(isPresented: $showBlockingSheet) {
                AppBlockingView()
            }
            .sheet(isPresented: $showShortcutsSetup) {
                ShortcutsSetupView()
            }
            .sheet(item: $activeShieldRule) { rule in
                DoomscrollShieldView(rule: rule)
            }
            .alert("Emergency Override", isPresented: $showEmergencyConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("End Session & Clear Shield", role: .destructive) {
                    timerEngine.completeSession(modelContext: modelContext, profile: profiles.first, emergencyOverride: true)
                    screenTime.triggerEmergencyOverride()
                }
            } message: {
                Text("Emergency Override immediately lifts active focus restrictions so you are never trapped. No Focus Credits are awarded for overridden sessions.")
            }
        }
    }

    private var activeSessionCard: some View {
        LockinCard(padding: 24) {
            VStack(spacing: 20) {
                HStack {
                    Label(timerEngine.mode.rawValue, systemImage: timerEngine.mode.systemImage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LockinTheme.mindBlue)
                    Spacer()
                    if timerEngine.isStrictMode {
                        Label("Strict Mode", systemImage: "lock.fill")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(LockinTheme.alertRed.opacity(0.18))
                            .foregroundStyle(LockinTheme.alertRed)
                            .clipShape(Capsule())
                    }
                }

                // Circular countdown ring
                ZStack {
                    Circle()
                        .stroke(LockinTheme.mindBlue.opacity(0.16), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: CGFloat(timerEngine.progress))
                        .stroke(LockinTheme.mindBlue, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.4), value: timerEngine.progress)

                    VStack(spacing: 6) {
                        Text(timerEngine.formattedRemaining)
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(timerEngine.objective)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 170)
                    }
                }
                .frame(width: 220, height: 220)

                HStack(spacing: 12) {
                    if !timerEngine.isStrictMode {
                        LockinPrimaryButton(
                            title: timerEngine.isPaused ? "Resume" : "Pause",
                            systemImage: timerEngine.isPaused ? "play.fill" : "pause.fill",
                            tint: LockinTheme.elevatedSurface(colorScheme)
                        ) {
                            if timerEngine.isPaused {
                                timerEngine.resumeSession()
                            } else {
                                timerEngine.pauseSession()
                            }
                        }
                    }

                    if timerEngine.remainingSeconds == 0 || !timerEngine.isStrictMode {
                        LockinPrimaryButton(
                            title: timerEngine.remainingSeconds == 0 ? "Finish & Claim Credits" : "End Session",
                            systemImage: "checkmark",
                            tint: timerEngine.remainingSeconds == 0 ? LockinTheme.bodyGreen : LockinTheme.mindBlue
                        ) {
                            timerEngine.completeSession(modelContext: modelContext, profile: profiles.first)
                        }
                    }
                }

                if timerEngine.isStrictMode {
                    Button {
                        showEmergencyConfirm = true
                    } label: {
                        Label("Emergency Override", systemImage: "exclamationmark.shield")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LockinTheme.alertRed)
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private var sessionConfiguratorCard: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Committed Study Session")
                    .font(.headline)

                TextField("What exact task are you completing?", text: $objectiveText)
                    .padding(12)
                    .background(LockinTheme.elevatedSurface(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                // Duration pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(durations, id: \.self) { mins in
                            Button {
                                LockinHaptics.light()
                                selectedDuration = mins
                            } label: {
                                Text("\(mins)m")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(selectedDuration == mins ? LockinTheme.mindBlue : LockinTheme.elevatedSurface(colorScheme))
                                    .foregroundStyle(selectedDuration == mins ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Study Mode Picker
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(StudySessionMode.allCases) { mode in
                            Button {
                                LockinHaptics.light()
                                selectedMode = mode
                                selectedDuration = mode.defaultMinutes
                            } label: {
                                Label(mode.rawValue, systemImage: mode.systemImage)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedMode == mode ? LockinTheme.mindBlue.opacity(0.2) : LockinTheme.elevatedSurface(colorScheme))
                                    .foregroundStyle(selectedMode == mode ? LockinTheme.mindBlue : .primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Toggle(isOn: $strictModeToggle) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Strict Mode")
                            .font(.subheadline.weight(.semibold))
                        Text("Locks pause/cancel during the session. Emergency override always remains available.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(LockinTheme.alertRed)

                LockinPrimaryButton(
                    title: "Lock In for \(selectedDuration) Minutes",
                    systemImage: "lock.fill"
                ) {
                    timerEngine.startSession(
                        objective: objectiveText,
                        mode: selectedMode,
                        durationMinutes: selectedDuration,
                        isStrictMode: strictModeToggle,
                        modelContext: modelContext
                    )
                }
            }
        }
    }

    private var ambientAudioCard: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Ambient Focus Sound")
                        .font(.headline)
                    Spacer()
                    Text(ambientEngine.currentSound.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ambientEngine.currentSound == .off ? .secondary : LockinTheme.calmTeal)
                }
                HStack(spacing: 8) {
                    ForEach(AmbientSoundType.allCases) { sound in
                        Button {
                            LockinHaptics.light()
                            ambientEngine.select(sound)
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: sound.systemImage)
                                    .font(.body)
                                Text(sound.rawValue.replacingOccurrences(of: " Noise", with: ""))
                                    .font(.caption2.weight(.medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(ambientEngine.currentSound == sound ? LockinTheme.calmTeal.opacity(0.2) : LockinTheme.elevatedSurface(colorScheme))
                            .foregroundStyle(ambientEngine.currentSound == sound ? LockinTheme.calmTeal : .primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var appGuardrailsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            LockinSectionHeader(title: "Push-Up App Lock (10=30m • 20=1h • 40=2h)", trailingTitle: "Auto-Lock Setup") {
                showShortcutsSetup = true
            }
            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Label(
                                gate.shortcutsConfigured ? "iOS Auto-Lock Active" : "Set Up Real Auto-Lock",
                                systemImage: gate.shortcutsConfigured ? "lock.shield.fill" : "exclamationmark.shield.fill"
                            )
                            .font(.headline)
                            .foregroundStyle(gate.shortcutsConfigured ? LockinTheme.bodyGreen : LockinTheme.alertRed)
                            Text("10 push-ups = 30m • 20 = 1h • 40 = 2h. Intercepts Instagram, TikTok, Games automatically via Shortcuts.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }

                    HStack(spacing: 10) {
                        Button("Setup Auto-Lock") {
                            showShortcutsSetup = true
                        }
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(LockinTheme.mindBlue)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())

                        Button("Open Push-Up Gate") {
                            gate.pendingBlockedApp = blockingRules.first?.appName ?? "Instagram"
                            gate.isGatePresented = true
                        }
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(LockinTheme.bodyGreen.opacity(0.2))
                        .foregroundStyle(LockinTheme.bodyGreen)
                        .clipShape(Capsule())

                        if gate.remainingSeconds(for: "Instagram") > 0 {
                            Button("Re-Lock Now") {
                                gate.revokeAllUnlocks()
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(LockinTheme.alertRed)
                        }
                    }

                    if !blockingRules.isEmpty {
                        Divider()
                        ForEach(blockingRules) { rule in
                            let rem = gate.remainingSeconds(for: rule.appName)
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rule.appName)
                                        .font(.subheadline.weight(.semibold))
                                    Text(rem > 0 ? "Unlocked: \(rem / 60)m \(rem % 60)s left" : "Locked — 10 / 20 / 40 push-ups required")
                                        .font(.caption)
                                        .foregroundStyle(rem > 0 ? LockinTheme.bodyGreen : LockinTheme.alertRed)
                                }
                                Spacer()
                                Button(rem > 0 ? "Open" : "Unlock") {
                                    _ = gate.interceptAppLaunch(appName: rule.appName)
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background((rem > 0 ? LockinTheme.bodyGreen : LockinTheme.mindBlue).opacity(0.18))
                                .foregroundStyle(rem > 0 ? LockinTheme.bodyGreen : LockinTheme.mindBlue)
                                .clipShape(Capsule())
                            }
                            if rule.id != blockingRules.last?.id { Divider() }
                        }
                    }
                }
            }
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            LockinSectionHeader(title: "Recent Focus Sessions")
            LockinCard {
                if sessions.isEmpty {
                    LockinEmptyStateView(
                        icon: "clock.arrow.circlepath",
                        title: "No sessions recorded yet",
                        message: "Your completed focus sessions and earned Focus Credits will appear here."
                    )
                } else {
                    VStack(spacing: 12) {
                        ForEach(sessions.prefix(5)) { session in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(session.objective).font(.subheadline.weight(.semibold))
                                    Text("\(session.mode.rawValue) • \(session.startedAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(session.completedSeconds / 60) min")
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                    if session.creditsEarned > 0 {
                                        Text("+\(session.creditsEarned) cr")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(LockinTheme.disciplineAmber)
                                    }
                                }
                            }
                            if session.id != sessions.prefix(5).last?.id { Divider() }
                        }
                    }
                }
            }
        }
    }
}
