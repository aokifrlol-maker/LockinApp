import Foundation

struct WorkloadAssessment {
    let totalPlannedMinutes: Int
    let availableWakeMinutes: Int
    let utilizationRatio: Double
    let isOverscheduled: Bool
    let guidance: String
}

enum PlannerEngine {
    /// Evaluates whether today's schedule is realistic to prevent burnout/overscheduling.
    static func assessWorkload(blocks: [ScheduleBlock], wakeHour: Int, bedtimeHour: Int) -> WorkloadAssessment {
        let activeHours = max(8, (bedtimeHour > wakeHour ? bedtimeHour - wakeHour : (24 - wakeHour + bedtimeHour)))
        let availableMins = activeHours * 60
        let planned = blocks.filter { $0.category != .sleep && $0.category != .freeTime }.reduce(0) { $0 + $1.durationMinutes }
        let ratio = Double(planned) / Double(availableMins)
        let overscheduled = ratio > 0.78
        let guidance: String
        if overscheduled {
            guidance = "Your day is over 78% packed. Consider trimming one flexible block or adding a 15-minute buffer."
        } else if ratio < 0.2 {
            guidance = "Light day ahead — anchor at least one 45-minute deep study block."
        } else {
            guidance = "Balanced workload with healthy transition buffers."
        }
        return WorkloadAssessment(
            totalPlannedMinutes: planned,
            availableWakeMinutes: availableMins,
            utilizationRatio: ratio,
            isOverscheduled: overscheduled,
            guidance: guidance
        )
    }

    /// Intelligently reorganizes missed flexible tasks into the remaining day instead of marking the day a failure.
    @discardableResult
    static func reoptimizeMissedBlocks(_ blocks: [ScheduleBlock], now: Date = Date()) -> Int {
        let missed = blocks
            .filter { !$0.isCompleted && $0.isFlexible && $0.endTime < now }
            .sorted { $0.priority < $1.priority }

        guard !missed.isEmpty else { return 0 }

        var cursor = Calendar.current.date(byAdding: .minute, value: 10, to: now) ?? now
        let fixedFuture = blocks
            .filter { !$0.isFlexible && $0.endTime >= now }
            .sorted { $0.startTime < $1.startTime }

        var rescheduledCount = 0
        for block in missed {
            let durationSec = TimeInterval(block.durationMinutes * 60)
            for fixed in fixedFuture {
                let candidateEnd = cursor.addingTimeInterval(durationSec)
                if candidateEnd > fixed.startTime && cursor < fixed.endTime {
                    cursor = fixed.endTime.addingTimeInterval(10 * 60)
                }
            }
            block.startTime = cursor
            block.wasRescheduled = true
            cursor = cursor.addingTimeInterval(durationSec + 10 * 60)
            rescheduledCount += 1
        }
        return rescheduledCount
    }
}
