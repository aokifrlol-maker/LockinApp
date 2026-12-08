import Foundation
import AVFoundation
import Vision
import SwiftUI
import AudioToolbox

struct SkeletonJoint: Identifiable {
    let id: String
    let point: CGPoint // Normalized 0...1 in view coordinates (top-left origin)
}

struct SkeletonBone: Identifiable {
    let id: String
    let start: CGPoint
    let end: CGPoint
}

/// Pure geometric rep & form classifier — also unit-testable without a camera.
struct RepClassifier {
    enum Phase { case neutral, eccentric }

    private(set) var phase: Phase = .neutral
    private(set) var validReps: Int = 0
    private(set) var incompleteReps: Int = 0
    private(set) var formScores: [Double] = []
    private var reachedPartialDepth: Bool = false

    var averageFormScore: Double {
        guard !formScores.isEmpty else { return 1.0 }
        return formScores.reduce(0, +) / Double(formScores.count)
    }

    static func angleDegrees(a: CGPoint, b: CGPoint, c: CGPoint) -> Double {
        let ba = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let bc = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let dot = ba.dx * bc.dx + ba.dy * bc.dy
        let magBA = hypot(ba.dx, ba.dy)
        let magBC = hypot(bc.dx, bc.dy)
        guard magBA > 0.0001, magBC > 0.0001 else { return 180 }
        let cosine = max(-1.0, min(1.0, Double(dot / (magBA * magBC))))
        return acos(cosine) * 180.0 / .pi
    }

    mutating func processAngle(_ angle: Double, downThreshold: Double, upThreshold: Double, partialThreshold: Double) -> (didCompleteRep: Bool, feedback: String) {
        switch phase {
        case .neutral:
            if angle <= downThreshold {
                phase = .eccentric
                reachedPartialDepth = false
                return (false, "Good depth — drive back up")
            } else if angle < partialThreshold {
                reachedPartialDepth = true
                return (false, "Go slightly deeper for a full rep")
            }
            return (false, "Ready — controlled range of motion")

        case .eccentric:
            if angle >= upThreshold {
                phase = .neutral
                validReps += 1
                let quality = min(1.0, max(0.75, (upThreshold - downThreshold) / 65.0))
                formScores.append(quality)
                return (true, "Clean rep #\(validReps)")
            }
            return (false, "Extend smoothly to finish rep")
        }
    }

    mutating func registerAbortedPartialIfNeeded(angle: Double, upThreshold: Double) -> String? {
        if phase == .neutral && reachedPartialDepth && angle >= upThreshold {
            reachedPartialDepth = false
            incompleteReps += 1
            return "Incomplete rep — aim for full depth"
        }
        return nil
    }
}

final class PoseEstimationEngine: NSObject, ObservableObject {
    @Published var cameraPermissionStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published var joints: [SkeletonJoint] = []
    @Published var bones: [SkeletonBone] = []
    @Published var repCount: Int = 0
    @Published var incompleteCount: Int = 0
    @Published var formFeedback: String = "Position yourself in frame"
    @Published var isUserInFrame: Bool = false
    @Published var averageFormScore: Double = 1.0
    @Published var isSessionRunning: Bool = false

    let captureSession = AVCaptureSession()
    private let videoQueue = DispatchQueue(label: "app.lockin.vision.pose", qos: .userInteractive)
    private var exerciseType: ExerciseType = .pushups
    private var classifier = RepClassifier()
    private var lastHoldTick: Date?
    private var holdAccumulator: TimeInterval = 0

    private let bonePairs: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
        (.leftShoulder, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip),
        (.leftHip, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle)
    ]

    func configure(exercise: ExerciseType) {
        self.exerciseType = exercise
        self.classifier = RepClassifier()
        self.holdAccumulator = 0
        self.lastHoldTick = nil
        DispatchQueue.main.async {
            self.repCount = 0
            self.incompleteCount = 0
            self.formFeedback = "Step into frame — processed 100% locally"
        }
    }

    func requestPermissionAndStart() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        DispatchQueue.main.async { self.cameraPermissionStatus = status }

        switch status {
        case .authorized:
            startCameraSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.cameraPermissionStatus = granted ? .authorized : .denied
                }
                if granted {
                    self?.startCameraSession()
                }
            }
        default:
            break
        }
    }

    private func startCameraSession() {
        videoQueue.async { [weak self] in
            guard let self else { return }
            if !self.captureSession.inputs.isEmpty {
                if !self.captureSession.isRunning {
                    self.captureSession.startRunning()
                    DispatchQueue.main.async { self.isSessionRunning = true }
                }
                return
            }

            self.captureSession.beginConfiguration()
            self.captureSession.sessionPreset = .medium

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
                    ?? AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.captureSession.canAddInput(input) else {
                self.captureSession.commitConfiguration()
                return
            }
            self.captureSession.addInput(input)

            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: self.videoQueue)
            if self.captureSession.canAddOutput(output) {
                self.captureSession.addOutput(output)
            }
            self.captureSession.commitConfiguration()
            self.captureSession.startRunning()
            DispatchQueue.main.async { self.isSessionRunning = true }
        }
    }

    func stop() {
        videoQueue.async { [weak self] in
            guard let self else { return }
            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
            DispatchQueue.main.async { self.isSessionRunning = false }
        }
    }

    private func processObservation(_ observation: VNHumanBodyPoseObservation) {
        guard let recognized = try? observation.recognizedPoints(.all) else { return }

        var newJoints: [SkeletonJoint] = []
        var pointMap: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]

        for (name, point) in recognized where point.confidence > 0.3 {
            // Vision normalized coordinates have bottom-left origin; mirror X for front camera
            let uiPoint = CGPoint(x: 1.0 - point.location.x, y: 1.0 - point.location.y)
            pointMap[name] = uiPoint
            newJoints.append(SkeletonJoint(id: name.rawValue.rawValue, point: uiPoint))
        }

        let newBones: [SkeletonBone] = bonePairs.compactMap { pair in
            guard let a = pointMap[pair.0], let b = pointMap[pair.1] else { return nil }
            return SkeletonBone(id: "\(pair.0.rawValue.rawValue)-\(pair.1.rawValue.rawValue)", start: a, end: b)
        }

        let inFrame = pointMap.count >= 5
        var feedback = inFrame ? "Tracking body posture" : "Step back so your full upper/lower body is visible"
        var didScoreRep = false

        if inFrame {
            switch exerciseType {
            case .pushups:
                if let s = pointMap[.leftShoulder] ?? pointMap[.rightShoulder],
                   let e = pointMap[.leftElbow] ?? pointMap[.rightElbow],
                   let w = pointMap[.leftWrist] ?? pointMap[.rightWrist] {
                    let angle = RepClassifier.angleDegrees(a: s, b: e, c: w)
                    let res = classifier.processAngle(angle, downThreshold: 98, upThreshold: 152, partialThreshold: 125)
                    didScoreRep = res.didCompleteRep
                    feedback = classifier.registerAbortedPartialIfNeeded(angle: angle, upThreshold: 152) ?? res.feedback
                }
            case .squats, .lunges:
                if let h = pointMap[.leftHip] ?? pointMap[.rightHip],
                   let k = pointMap[.leftKnee] ?? pointMap[.rightKnee],
                   let a = pointMap[.leftAnkle] ?? pointMap[.rightAnkle] {
                    let angle = RepClassifier.angleDegrees(a: h, b: k, c: a)
                    let res = classifier.processAngle(angle, downThreshold: 102, upThreshold: 156, partialThreshold: 128)
                    didScoreRep = res.didCompleteRep
                    feedback = classifier.registerAbortedPartialIfNeeded(angle: angle, upThreshold: 156) ?? res.feedback
                }
            case .jumpingJacks, .seatedArmRaises:
                if let s = pointMap[.leftShoulder] ?? pointMap[.rightShoulder],
                   let w = pointMap[.leftWrist] ?? pointMap[.rightWrist],
                   let h = pointMap[.leftHip] ?? pointMap[.rightHip] {
                    let angle = RepClassifier.angleDegrees(a: w, b: s, c: h)
                    let res = classifier.processAngle(180 - angle, downThreshold: 45, upThreshold: 135, partialThreshold: 80)
                    didScoreRep = res.didCompleteRep
                    feedback = res.feedback
                }
            case .situps, .highKnees:
                if let s = pointMap[.leftShoulder] ?? pointMap[.rightShoulder],
                   let h = pointMap[.leftHip] ?? pointMap[.rightHip],
                   let k = pointMap[.leftKnee] ?? pointMap[.rightKnee] {
                    let angle = RepClassifier.angleDegrees(a: s, b: h, c: k)
                    let res = classifier.processAngle(angle, downThreshold: 85, upThreshold: 135, partialThreshold: 110)
                    didScoreRep = res.didCompleteRep
                    feedback = res.feedback
                }
            case .plank, .wallSit:
                let now = Date()
                if let last = lastHoldTick {
                    holdAccumulator += now.timeIntervalSince(last)
                    if holdAccumulator >= 1.0 {
                        let whole = Int(holdAccumulator)
                        holdAccumulator -= Double(whole)
                        for _ in 0..<whole {
                            _ = classifier.processAngle(80, downThreshold: 90, upThreshold: 150, partialThreshold: 120)
                            _ = classifier.processAngle(160, downThreshold: 90, upThreshold: 150, partialThreshold: 120)
                        }
                        didScoreRep = true
                    }
                }
                lastHoldTick = now
                feedback = "Hold steady — core engaged"
            }
        } else {
            lastHoldTick = nil
        }

        DispatchQueue.main.async {
            self.joints = newJoints
            self.bones = newBones
            self.isUserInFrame = inFrame
            self.repCount = self.classifier.validReps
            self.incompleteCount = self.classifier.incompleteReps
            self.averageFormScore = self.classifier.averageFormScore
            self.formFeedback = feedback
            if didScoreRep {
                LockinHaptics.light()
                AudioServicesPlaySystemSound(1104)
            }
        }
    }
}

extension PoseEstimationEngine: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .leftMirrored, options: [:])
        try? handler.perform([request])
        if let observation = request.results?.first {
            processObservation(observation)
        } else {
            DispatchQueue.main.async {
                self.isUserInFrame = false
                self.joints = []
                self.bones = []
                self.formFeedback = "No person detected — step into camera view"
            }
        }
    }
}
