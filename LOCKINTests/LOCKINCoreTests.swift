import XCTest
@testable import LOCKIN

final class LOCKINCoreTests: XCTestCase {

    func testFocusCreditsCalculation() {
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 120), 0)
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 1800), 10)
        XCTAssertEqual(FocusTimerEngine.calculateCreditsEarned(completedSeconds: 3600), 20)
    }

    func testGPACalculationWeightedByCredits() {
        let courses = [
            Course(code: "CS 101", title: "Algorithms", credits: 4.0, currentGradePercent: 95.0), // 4.0 * 4 = 16.0
            Course(code: "MATH 201", title: "Linear Algebra", credits: 3.0, currentGradePercent: 85.0) // 3.0 * 3 = 9.0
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

        // Failed recall resets repetitions cleanly
        AcademicIntelligenceEngine.applySM2Review(card: card, quality: 1, now: start)
        XCTAssertEqual(card.repetitions, 0)
        XCTAssertEqual(card.intervalDays, 1)
    }

    func testRepClassifierCountsValidAndIncompleteReps() {
        var classifier = RepClassifier()

        // Complete rep: 170 -> 85 -> 165
        XCTAssertFalse(classifier.processAngle(170, downThreshold: 98, upThreshold: 152, partialThreshold: 125).didCompleteRep)
        XCTAssertFalse(classifier.processAngle(85, downThreshold: 98, upThreshold: 152, partialThreshold: 125).didCompleteRep)
        XCTAssertTrue(classifier.processAngle(165, downThreshold: 98, upThreshold: 152, partialThreshold: 125).didCompleteRep)
        XCTAssertEqual(classifier.validReps, 1)

        // Partial dip that aborts back up: 115 -> 165
        _ = classifier.processAngle(115, downThreshold: 98, upThreshold: 152, partialThreshold: 125)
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
