import Foundation
import ActivityKit

public struct FocusActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var endTime: Date
        public var remainingSeconds: Int
        public var progress: Double
        public var isPaused: Bool
        public var isStrictMode: Bool

        public init(
            endTime: Date,
            remainingSeconds: Int,
            progress: Double,
            isPaused: Bool,
            isStrictMode: Bool
        ) {
            self.endTime = endTime
            self.remainingSeconds = remainingSeconds
            self.progress = progress
            self.isPaused = isPaused
            self.isStrictMode = isStrictMode
        }
    }

    public var objective: String
    public var modeName: String
    public var totalSeconds: Int

    public init(objective: String, modeName: String, totalSeconds: Int) {
        self.objective = objective
        self.modeName = modeName
        self.totalSeconds = totalSeconds
    }
}
