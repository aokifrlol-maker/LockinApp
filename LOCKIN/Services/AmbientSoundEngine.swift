import Foundation
import AVFoundation

@MainActor
final class AmbientSoundEngine: ObservableObject {
    static let shared = AmbientSoundEngine()

    @Published var currentSound: AmbientSoundType = .off
    @Published var volume: Float = 0.35 {
        didSet { engine.mainMixerNode.outputVolume = volume }
    }

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var lastBrownSample: Float = 0
    private var rainFilter: Float = 0

    func select(_ sound: AmbientSoundType) {
        if sound == currentSound {
            stop()
            return
        }
        stop()
        guard sound != .off else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let format = engine.outputNode.inputFormat(forBus: 0)
            let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44100.0
            let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

            let selectedType = sound
            var brownState: Float = 0
            var rainState: Float = 0

            let node = AVAudioSourceNode { _, _, frameCount, audioBufferList -> OSStatus in
                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                for frame in 0..<Int(frameCount) {
                    let white = Float.random(in: -1...1)
                    let sample: Float
                    switch selectedType {
                    case .whiteNoise:
                        sample = white * 0.22
                    case .brownNoise:
                        brownState = (brownState + (0.02 * white)) / 1.02
                        sample = max(-0.9, min(0.9, brownState * 2.8))
                    case .rain:
                        // Filtered pink-ish rain bed with subtle droplet impulses
                        rainState = 0.85 * rainState + 0.15 * white
                        let drop: Float = Float.random(in: 0...1) > 0.9992 ? Float.random(in: -0.35...0.35) : 0
                        sample = max(-0.85, min(0.85, rainState * 0.55 + drop))
                    case .off:
                        sample = 0
                    }

                    for buffer in ablPointer {
                        let ptr = buffer.mData?.assumingMemoryBound(to: Float.self)
                        ptr?[frame] = sample
                    }
                }
                return noErr
            }

            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
            engine.mainMixerNode.outputVolume = volume
            try engine.start()

            self.sourceNode = node
            self.currentSound = sound
        } catch {
            self.currentSound = .off
        }
    }

    func stop() {
        if let node = sourceNode {
            engine.stop()
            engine.detach(node)
            sourceNode = nil
        }
        currentSound = .off
    }
}
