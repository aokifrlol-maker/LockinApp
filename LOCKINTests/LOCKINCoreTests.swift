import XCTest
@testable import LOCKIN

final class LOCKINCoreTests: XCTestCase {

    func testPushupUnlockTierPricing() {
        XCTAssertEqual(PushupUnlockTier.thirtyMinutes.pushupsRequired, 10)
        XCTAssertEqual(PushupUnlockTier.thirtyMinutes.unlockMinutes, 30)

        XCTAssertEqual(PushupUnlockTier.oneHour.pushupsRequired, 20)
        XCTAssertEqual(PushupUnlockTier.oneHour.unlockMinutes, 60)

        XCTAssertEqual(PushupUnlockTier.twoHours.pushupsRequired, 40)
        XCTAssertEqual(PushupUnlockTier.twoHours.unlockMinutes, 120)
    }

    @MainActor
    func testAppGateEnforcesLockAndGrantsEarnedTime() {
        let gate = AppGateEngine.shared
        gate.revokeAllUnlocks()
        gate.useSharedTimeBank = true

        XCTAssertTrue(gate.isAppCurrentlyLocked("Instagram"))

        let now = Date()
        gate.grantUnlock(for: "Instagram", tier: .thirtyMinutes, completedPushups: 10, now: now)
        XCTAssertFalse(gate.isAppCurrentlyLocked("Instagram", now: now.addingTimeInterval(60)))
        XCTAssertTrue(gate.isAppCurrentlyLocked("Instagram", now: now.addingTimeInterval(31 * 60)))

        gate.revokeAllUnlocks()
        XCTAssertTrue(gate.isAppCurrentlyLocked("Instagram"))
    }

    func testFocusCreditsCalculation() {
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 120), 0)
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 1800), 10)
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 3600), 20)
    }

    func testGPACalculationWeightedByCredits() {
        let courses = [
            Course(code: "CS 101", title: "Algorithms", credits: 4.0, currentGradePercent: 95.0),
            Course(code: "MATH 201", title: "Linear Algebra", credits: 3.0, currentGradePercent: 85.0)
        ]
        let gpa = AcademicIntelligenceEngine.calculateGPA(courses: courses)
        XCTAssertEqual(gpa, 3.57, accuracy: 0.01)
    }

    func testSM2SpacedRepetitionProgression() {
        let card = FlashcardItem(courseCode: "BIO 101", front: "ATP", back: "Cellular energy currency")
        let start = Date()

        AcademicIntelligenceEngine.applySM2Review(card: card, quality: 5, now: start)
        XCTAssertEqual(card.repetitions, 1)
        XCTAssertEqual(card.intervalDays, 1)

        AcademicIntelligenceEngine.applySM2Review(card: card, quality: 4, now: start)
        XCTAssertEqual(card.repetitions, 2)
        XCTAssertEqual(card.intervalDays, 6)

        AcademicIntelligenceEngine.applySM2Review(card: card, quality: 1, now: start)
        XCTAssertEqual(card.repetitions, 0)
        XCTAssertEqual(card.intervalDays, 1)
    }

    func testRepClassifierEnforcesDepthAndCadenceAntiCheat() {
        var classifier = RepClassifier()

        // Valid rep #1 at t = 10.0s
        _ = classifier.processAngle(170, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 9.0)
        _ = classifier.processAngle(85, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 9.5)
        XCTAssertTrue(classifier.processAngle(165, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 10.0).didCompleteRep)
        XCTAssertEqual(classifier.validReps, 1)

        // Too-fast jitter rep at t = 10.2s (< 0.65s cadence) must be rejected
        _ = classifier.processAngle(85, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 10.1)
        XCTAssertFalse(classifier.processAngle(165, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 10.2).didCompleteRep)
        XCTAssertEqual(classifier.validReps, 1)

        // Partial dip that aborts back up must not count
        _ = classifier.processAngle(115, downThreshold: 95, upThreshold: 152, partialThreshold: 125, timestamp: 12.0)
        let warning = classifier.registerAbortedPartialIfNeeded(angle: 165, upThreshold: 152)
        XCTAssertNotNil(warning)
        XCTAssertEqual(classifier.incompleteReps, 1)
        XCTAssertEqual(classifier.validReps, 1)
    }

    func testPlannerReoptimizesMissedFlexibleBlocks() {
        let now = Date()
        let pastStart = now.addingTimeInterval(-7200)
        let missedBlock = ScheduleBlock(
            title: "Physics Problem Set",
            category: .assignment,
            startTime: pastStart,
            durationMinutes: 45,
            priority: 1,
            isCompleted: false,
            isFlexible: true
        )
        let moved = PlannerEngine.reoptimizeMissedBlocks([missedBlock], now: now)
        XCTAssertEqual(moved, 1)
        XCTAssertTrue(missedBlock.wasRescheduled)
        XCTAssertGreaterThan(missedBlock.startTime, now)
    }

    @MainActor
    func testEmergencyOverrideAlwaysLiftsStrictShield() {
        let service = ScreenTimeService.shared
        service.applyShield(mode: .strict)
        XCTAssertTrue(service.isShieldActive)
        XCTAssertTrue(service.isSettingsLockedByCooldown)

        service.triggerEmergencyOverride()
        XCTAssertFalse(service.isShieldActive)
        XCTAssertFalse(service.isSettingsLockedByCooldown)
    }
}
