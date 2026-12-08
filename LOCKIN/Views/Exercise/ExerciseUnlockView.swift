import SwiftUI
import AVFoundation

struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

/// Full-screen, zero-loophole Push-Up Gate shown automatically whenever a guarded app is opened with 0:00 time left.
struct PushupGateView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var gate = AppGateEngine.shared
    @ObservedObject private var timerEngine = FocusTimerEngine.shared

    let blockedAppName: String

    @State private var selectedTier: PushupUnlockTier = .thirtyMinutes
    @State private var showCamera = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                Image(systemName: timerEngine.isActive ? "lock.fill" : "figure.strengthtraining.traditional")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(timerEngine.isActive ? LockinTheme.alertRed : LockinTheme.bodyGreen)

                VStack(spacing: 8) {
                    Text(timerEngine.isActive ? "HARD LOCKED" : "EARN YOUR SCREEN TIME")
                        .font(.caption.weight(.bold))
                        .tracking(2.0)
                        .foregroundStyle(timerEngine.isActive ? LockinTheme.alertRed : LockinTheme.bodyGreen)

                    Text("\(blockedAppName) is Locked")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(timerEngine.isActive
                         ? "Focus Session active (\(timerEngine.formattedRemaining) left). Push-up unlocks are disabled until you finish."
                         : "Pick how much time you want, then drop down and complete real push-ups in front of the camera. No skips.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                if !timerEngine.isActive {
                    // Exact Push-Up Pricing Tiers: 10 = 30m, 20 = 1h, 40 = 2h
                    VStack(spacing: 10) {
                        ForEach(PushupUnlockTier.allCases) { tier in
                            let isSelected = selectedTier == tier
                            Button {
                                LockinHaptics.light()
                                selectedTier = tier
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(tier.pushupsRequired) Push-Ups")
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        Text("Verified by Apple Vision camera")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(tier.durationLabel)
                                        .font(.title3.bold())
                                        .foregroundStyle(isSelected ? LockinTheme.bodyGreen : .white)
                                }
                                .padding(16)
                                .background(isSelected ? LockinTheme.bodyGreen.opacity(0.18) : Color(red: 28/255, green: 28/255, blue: 30/255))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(isSelected ? LockinTheme.bodyGreen : Color.white.opacity(0.08), lineWidth: isSelected ? 1.8 : 0.8)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)

                    LockinPrimaryButton(
                        title: "Start \(selectedTier.pushupsRequired) Push-Ups for \(selectedTier.durationLabel)",
                        systemImage: "camera.viewfinder",
                        tint: LockinTheme.bodyGreen
                    ) {
                        showCamera = true
                    }
                    .padding(.horizontal, 20)
                }

                Button("Give Up & Stay Off \(blockedAppName)") {
                    modelContext.insert(
                        InterventionLog(
                            appName: blockedAppName,
                            triggerReason: "Refused push-ups at gate",
                            outcome: "resisted",
                            estimatedMinutesReclaimed: 20
                        )
                    )
                    try? modelContext.save()
                    gate.isGatePresented = false
                    gate.pendingBlockedApp = nil
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 20)

                Spacer()
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            ExerciseUnlockView(
                exerciseType: .pushups,
                targetReps: selectedTier.pushupsRequired,
                unlockAppName: blockedAppName,
                unlockMinutes: selectedTier.unlockMinutes,
                allowSkipEscapeHatch: false
            ) { reps, form in
                modelContext.insert(
                    WorkoutLog(
                        title: "Push-Ups (\(blockedAppName))",
                        category: "Push-Up Gate",
                        durationMinutes: max(1, reps / 10),
                        totalReps: reps,
                        formScore: form,
                        source: "exercise_unlock"
                    )
                )
                modelContext.insert(
                    InterventionLog(
                        appName: blockedAppName,
                        triggerReason: "Completed \(reps) push-ups",
                        outcome: "exercise_unlocked",
                        estimatedMinutesReclaimed: 10
                    )
                )
                try? modelContext.save()
                gate.grantUnlock(for: blockedAppName, tier: selectedTier, completedPushups: reps)
            }
        }
    }
}

struct ExerciseUnlockView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var poseEngine = PoseEstimationEngine()

    let exerciseType: ExerciseType
    let targetReps: Int
    let unlockAppName: String
    let unlockMinutes: Int
    var allowSkipEscapeHatch: Bool = false
    let onUnlocked: (Int, Double) -> Void

    @State private var activeExercise: ExerciseType
    @State private var didComplete = false

    init(
        exerciseType: ExerciseType,
        targetReps: Int,
        unlockAppName: String,
        unlockMinutes: Int,
        allowSkipEscapeHatch: Bool = false,
        onUnlocked: @escaping (Int, Double) -> Void
    ) {
        self.exerciseType = exerciseType
        self.targetReps = targetReps
        self.unlockAppName = unlockAppName
        self.unlockMinutes = unlockMinutes
        self.allowSkipEscapeHatch = allowSkipEscapeHatch
        self.onUnlocked = onUnlocked
        self._activeExercise = State(initialValue: exerciseType)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if poseEngine.cameraPermissionStatus == .authorized {
                CameraPreviewRepresentable(session: poseEngine.captureSession)
                    .ignoresSafeArea()

                // Real-time Skeletal Tracking Overlay
                Canvas { context, size in
                    for bone in poseEngine.bones {
                        var path = Path()
                        path.move(to: CGPoint(x: bone.start.x * size.width, y: bone.start.y * size.height))
                        path.addLine(to: CGPoint(x: bone.end.x * size.width, y: bone.end.y * size.height))
                        context.stroke(path, with: .color(LockinTheme.bodyGreen.opacity(0.9)), lineWidth: 3.5)
                    }
                    for joint in poseEngine.joints {
                        let rect = CGRect(
                            x: joint.point.x * size.width - 5,
                            y: joint.point.y * size.height - 5,
                            width: 10,
                            height: 10
                        )
                        context.fill(Path(ellipseIn: rect), with: .color(.white))
                    }
                }
                .ignoresSafeArea()
            } else {
                cameraUnavailableState
            }

            VStack {
                topHUD
                Spacer()
                bottomHUD
            }
            .padding(20)
        }
        .onAppear {
            poseEngine.configure(exercise: activeExercise)
            poseEngine.requestPermissionAndStart()
        }
        .onDisappear {
            poseEngine.stop()
        }
        .onChange(of: poseEngine.repCount) { _, newValue in
            if newValue >= targetReps && !didComplete {
                didComplete = true
                LockinHaptics.success()
                poseEngine.stop()
                onUnlocked(newValue, poseEngine.averageFormScore)
                dismiss()
            }
        }
    }

    private var topHUD: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(unlockMinutes > 0 ? "UNLOCK \(unlockAppName.uppercased()) • \(unlockMinutes)M" : "VISION WORKOUT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(LockinTheme.bodyGreen)
                Text("\(targetReps) \(activeExercise.rawValue)")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
            }
            Spacer()
            Button {
                poseEngine.stop()
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var bottomHUD: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(poseEngine.repCount)")
                    .font(.system(size: 62, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("/ \(targetReps)")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Label(poseEngine.isUserInFrame ? "BODY LOCKED" : "OUT OF FRAME",
                          systemImage: poseEngine.isUserInFrame ? "person.fill.checkmark" : "exclamationmark.triangle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(poseEngine.isUserInFrame ? LockinTheme.bodyGreen : LockinTheme.alertRed)
                    Text("Depth: \(Int(poseEngine.depthProgress * 100))%")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            // Live depth meter so user sees exactly how low to go
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: poseEngine.depthProgress, total: 1.0)
                    .tint(poseEngine.depthProgress >= 0.95 ? LockinTheme.bodyGreen : LockinTheme.mindBlue)
                Text(poseEngine.formFeedback)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(poseEngine.isUserInFrame ? .white : LockinTheme.disciplineAmber)
            }
        }
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var cameraUnavailableState: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.secondary)
            Text("Camera Required to Verify Push-Ups")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Enable Camera access in iOS Settings → LOCKIN. Video is processed 100% on-device and never recorded.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            Button("Open iOS Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(LockinTheme.mindBlue)
        }
    }
}
