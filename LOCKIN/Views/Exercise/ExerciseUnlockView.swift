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

struct ExerciseUnlockView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var poseEngine = PoseEstimationEngine()

    let exerciseType: ExerciseType
    let targetReps: Int
    let unlockAppName: String
    let unlockMinutes: Int
    let onUnlocked: (Int, Double) -> Void

    @State private var activeExercise: ExerciseType
    @State private var showInjuryAlternative = false
    @State private var didComplete = false

    init(
        exerciseType: ExerciseType,
        targetReps: Int,
        unlockAppName: String,
        unlockMinutes: Int,
        onUnlocked: @escaping (Int, Double) -> Void
    ) {
        self.exerciseType = exerciseType
        self.targetReps = targetReps
        self.unlockAppName = unlockAppName
        self.unlockMinutes = unlockMinutes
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
                        context.stroke(path, with: .color(LockinTheme.bodyGreen.opacity(0.85)), lineWidth: 3)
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

            // Top & Bottom Apple-style Translucent HUD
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
        .sheet(isPresented: $showInjuryAlternative) {
            accessibleAlternativeSheet
        }
    }

    private var topHUD: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("UNLOCK \(unlockAppName.uppercased()) FOR \(unlockMinutes)M")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(LockinTheme.bodyGreen)
                Text(activeExercise.rawValue)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
            }
            Spacer()
            Button {
                poseEngine.stop()
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var bottomHUD: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(poseEngine.repCount)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("/ \(targetReps) \(activeExercise.isTimedHold ? "sec" : "reps")")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Label(poseEngine.isUserInFrame ? "In Frame" : "Out of Frame", systemImage: poseEngine.isUserInFrame ? "person.fill.checkmark" : "person.fill.questionmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(poseEngine.isUserInFrame ? LockinTheme.bodyGreen : LockinTheme.disciplineAmber)
                    Text("On-Device Vision • Not Recorded")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }

            ProgressView(value: Double(min(poseEngine.repCount, targetReps)), total: Double(max(targetReps, 1)))
                .tint(LockinTheme.bodyGreen)

            HStack {
                Text(poseEngine.formFeedback)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                Spacer()
                Button("Injured / Seated?") {
                    showInjuryAlternative = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(LockinTheme.calmTeal)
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
            Text("Camera Access Needed for Pose Tracking")
                .font(.headline)
                .foregroundStyle(.white)
            Text("LOCKIN processes body pose 100% locally on your iPhone using Apple Vision. Video is never saved or uploaded.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            Button("Open Accessible Non-Camera Alternative") {
                showInjuryAlternative = true
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(LockinTheme.calmTeal)
            .padding(.top, 8)
        }
    }

    private var accessibleAlternativeSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Safety First")
                    .font(.title2.bold())
                Text("Never exercise through pain, injury, or exhaustion. Switch to an accessible seated exercise or complete a mindful non-physical check-in.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                LockinPrimaryButton(title: "Switch to Seated Arm Raises", systemImage: "figure.roll", tint: LockinTheme.mindBlue) {
                    activeExercise = .seatedArmRaises
                    poseEngine.configure(exercise: .seatedArmRaises)
                    showInjuryAlternative = false
                }

                LockinPrimaryButton(title: "Complete Non-Physical Mindful Unlock", systemImage: "wind", tint: LockinTheme.bodyGreen) {
                    showInjuryAlternative = false
                    poseEngine.stop()
                    onUnlocked(0, 1.0)
                    dismiss()
                }
                Spacer()
            }
            .padding(24)
            .navigationTitle("Accessible Options")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { showInjuryAlternative = false }
                }
            }
        }
    }
}
