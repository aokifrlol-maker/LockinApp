import Foundation
import SwiftData

// MARK: - Enumerations

enum BlockingMode: String, Codable, CaseIterable, Identifiable {
    case soft = "Soft Mode"
    case focus = "Focus Mode"
    case strict = "Strict Mode"
    case monk = "Monk Mode"
    case exam = "Exam Mode"
    case sleep = "Sleep Mode"
    case morning = "Morning Mode"
    case scheduled = "Scheduled Mode"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .soft: return "Reflective goal check before opening distracting apps."
        case .focus: return "Shields selected apps during active study sessions."
        case .strict: return "Prevents ordinary early cancellation with a deliberate cooldown."
        case .monk: return "Restricts all nonessential apps for a committed deep block."
        case .exam: return "Automatically tightens restrictions as exam dates approach."
        case .sleep: return "Blocks distracting apps before your target bedtime."
        case .morning: return "Keeps social media locked until your morning routine is done."
        case .scheduled: return "Activates automatically from your class & study schedule."
        }
    }

    var systemImage: String {
        switch self {
        case .soft: return "bell.badge"
        case .focus: return "scope"
        case .strict: return "lock.shield.fill"
        case .monk: return "moon.stars.fill"
        case .exam: return "graduationcap.fill"
        case .sleep: return "bed.double.fill"
        case .morning: return "sunrise.fill"
        case .scheduled: return "calendar.badge.clock"
        }
    }
}

enum StudySessionMode: String, Codable, CaseIterable, Identifiable {
    case pomodoro = "Pomodoro"
    case deepWork = "Deep Work"
    case flowState = "Flow State"
    case examPrep = "Exam Prep"
    case assignment = "Assignment"
    case reading = "Reading"
    case activeRecall = "Active Recall"
    case spacedRepetition = "Spaced Repetition"

    var id: String { rawValue }

    var defaultMinutes: Int {
        switch self {
        case .pomodoro: return 25
        case .deepWork: return 60
        case .flowState: return 90
        case .examPrep: return 60
        case .assignment: return 45
        case .reading: return 30
        case .activeRecall: return 25
        case .spacedRepetition: return 15
        }
    }

    var systemImage: String {
        switch self {
        case .pomodoro: return "timer"
        case .deepWork: return "brain.head.profile"
        case .flowState: return "waveform.path.ecg"
        case .examPrep: return "doc.text.magnifyingglass"
        case .assignment: return "checklist"
        case .reading: return "book.fill"
        case .activeRecall: return "bolt.fill"
        case .spacedRepetition: return "arrow.triangle.2.circlepath"
        }
    }
}

enum CoachPersonality: String, Codable, CaseIterable, Identifiable {
    case supportive = "Supportive"
    case professional = "Professional"
    case direct = "Direct"
    case strict = "Strict"
    case minimalist = "Minimalist"
    case drillInstructor = "Drill Instructor"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .supportive: return "Warm, steady encouragement focused on momentum."
        case .professional: return "Structured academic advisor and executive clarity."
        case .direct: return "Clear, honest observations without fluff."
        case .strict: return "Firm standards and consistent follow-through."
        case .minimalist: return "Brief, high-signal prompts only."
        case .drillInstructor: return "High-energy accountability without disrespect."
        }
    }
}

enum ExerciseType: String, Codable, CaseIterable, Identifiable {
    case pushups = "Push-ups"
    case squats = "Squats"
    case jumpingJacks = "Jumping Jacks"
    case plank = "Plank (Seconds)"
    case lunges = "Lunges"
    case situps = "Sit-ups"
    case wallSit = "Wall Sit (Seconds)"
    case highKnees = "High Knees"
    case seatedArmRaises = "Seated Arm Raises"

    var id: String { rawValue }

    var isTimedHold: Bool {
        self == .plank || self == .wallSit
    }

    var isAccessibleSeated: Bool {
        self == .seatedArmRaises
    }

    var defaultTarget: Int {
        switch self {
        case .pushups: return 15
        case .squats: return 20
        case .jumpingJacks: return 25
        case .plank: return 45
        case .lunges: return 16
        case .situps: return 20
        case .wallSit: return 45
        case .highKnees: return 30
        case .seatedArmRaises: return 20
        }
    }

    var systemImage: String {
        switch self {
        case .pushups: return "figure.strengthtraining.traditional"
        case .squats: return "figure.squat"
        case .jumpingJacks: return "figure.jumprope"
        case .plank: return "figure.core.training"
        case .lunges: return "figure.lunges"
        case .situps: return "figure.pilates"
        case .wallSit: return "figure.mind.and.body"
        case .highKnees: return "figure.run"
        case .seatedArmRaises: return "figure.roll"
        }
    }
}

enum ScheduleBlockCategory: String, Codable, CaseIterable, Identifiable {
    case classSession = "Class"
    case study = "Study"
    case assignment = "Assignment"
    case workout = "Workout"
    case meal = "Meal"
    case breakTime = "Break"
    case sleep = "Sleep"
    case personal = "Personal"
    case freeTime = "Free Time"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .classSession: return "building.columns.fill"
        case .study: return "book.closed.fill"
        case .assignment: return "doc.badge.clock"
        case .workout: return "figure.run"
        case .meal: return "fork.knife"
        case .breakTime: return "cup.and.saucer.fill"
        case .sleep: return "bed.double.fill"
        case .personal: return "person.fill"
        case .freeTime: return "sparkles"
        }
    }
}

enum AmbientSoundType: String, Codable, CaseIterable, Identifiable {
    case off = "Off"
    case brownNoise = "Brown Noise"
    case whiteNoise = "White Noise"
    case rain = "Soft Rain"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .off: return "speaker.slash.fill"
        case .brownNoise: return "waveform"
        case .whiteNoise: return "wind"
        case .rain: return "cloud.rain.fill"
        }
    }
}

// MARK: - SwiftData Models

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var ageRange: String
    var major: String
    var academicGoal: String
    var dailyStudyGoalMinutes: Int
    var dailyExerciseGoalMinutes: Int
    var dailyDisciplineGoalCount: Int
    var averageScreenTimeHours: Double
    var distractingAppsCSV: String
    var bedtimeHour: Int
    var wakeHour: Int
    var fitnessLevel: String
    var physicalLimitations: String
    var preferredWorkout: String
    var biggestStruggle: String
    var accountabilityLevel: String
    var shortTermGoal: String
    var longTermGoal: String
    var coachPersonalityRaw: String
    var onboardingCompleted: Bool
    var prefersDarkMode: Bool
    var lowEnergyModeEnabled: Bool
    var recoveryModeEnabled: Bool
    var quietHoursStart: Int
    var quietHoursEnd: Int
    var creditBalance: Int
    var createdAt: Date

    var coachPersonality: CoachPersonality {
        get { CoachPersonality(rawValue: coachPersonalityRaw) ?? .direct }
        set { coachPersonalityRaw = newValue.rawValue }
    }

    var distractingApps: [String] {
        get { distractingAppsCSV.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
        set { distractingAppsCSV = newValue.joined(separator: ",") }
    }

    init(
        name: String = "",
        ageRange: String = "18-22",
        major: String = "Computer Science",
        academicGoal: String = "3.8+ GPA & consistent exam prep",
        dailyStudyGoalMinutes: Int = 120,
        dailyExerciseGoalMinutes: Int = 30,
        dailyDisciplineGoalCount: Int = 5,
        averageScreenTimeHours: Double = 5.5,
        distractingApps: [String] = ["TikTok", "Instagram", "YouTube", "Snapchat", "Reddit"],
        bedtimeHour: Int = 23,
        wakeHour: Int = 7,
        fitnessLevel: String = "Intermediate",
        physicalLimitations: String = "None",
        preferredWorkout: String = "Bodyweight & Strength",
        biggestStruggle: String = "Doomscrolling before starting assignments",
        accountabilityLevel: String = "High",
        shortTermGoal: String = "Finish assignments 24 hours before deadlines",
        longTermGoal: String = "Build sustainable academic & physical discipline",
        coachPersonality: CoachPersonality = .direct,
        onboardingCompleted: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.ageRange = ageRange
        self.major = major
        self.academicGoal = academicGoal
        self.dailyStudyGoalMinutes = dailyStudyGoalMinutes
        self.dailyExerciseGoalMinutes = dailyExerciseGoalMinutes
        self.dailyDisciplineGoalCount = dailyDisciplineGoalCount
        self.averageScreenTimeHours = averageScreenTimeHours
        self.distractingAppsCSV = distractingApps.joined(separator: ",")
        self.bedtimeHour = bedtimeHour
        self.wakeHour = wakeHour
        self.fitnessLevel = fitnessLevel
        self.physicalLimitations = physicalLimitations
        self.preferredWorkout = preferredWorkout
        self.biggestStruggle = biggestStruggle
        self.accountabilityLevel = accountabilityLevel
        self.shortTermGoal = shortTermGoal
        self.longTermGoal = longTermGoal
        self.coachPersonalityRaw = coachPersonality.rawValue
        self.onboardingCompleted = onboardingCompleted
        self.prefersDarkMode = true
        self.lowEnergyModeEnabled = false
        self.recoveryModeEnabled = false
        self.quietHoursStart = 23
        self.quietHoursEnd = 7
        self.creditBalance = 0
        self.createdAt = Date()
    }
}

@Model
final class FocusSession {
    var id: UUID
    var objective: String
    var courseName: String
    var modeRaw: String
    var startedAt: Date
    var endedAt: Date?
    var plannedSeconds: Int
    var completedSeconds: Int
    var isStrictMode: Bool
    var interruptions: Int
    var status: String // "active", "completed", "interrupted", "emergency_override"
    var creditsEarned: Int

    var mode: StudySessionMode {
        get { StudySessionMode(rawValue: modeRaw) ?? .deepWork }
        set { modeRaw = newValue.rawValue }
    }

    init(
        objective: String,
        courseName: String = "",
        mode: StudySessionMode = .deepWork,
        plannedSeconds: Int,
        isStrictMode: Bool = false
    ) {
        self.id = UUID()
        self.objective = objective
        self.courseName = courseName
        self.modeRaw = mode.rawValue
        self.startedAt = Date()
        self.endedAt = nil
        self.plannedSeconds = plannedSeconds
        self.completedSeconds = 0
        self.isStrictMode = isStrictMode
        self.interruptions = 0
        self.status = "active"
        self.creditsEarned = 0
    }
}

@Model
final class BlockingRule {
    var id: UUID
    var appName: String
    var category: String
    var isBlocked: Bool
    var requireExerciseToUnlock: Bool
    var exerciseTypeRaw: String
    var targetReps: Int
    var unlockMinutes: Int
    var dailyLimitMinutes: Int
    var usedTodayMinutes: Int
    var unlockedUntil: Date?
    var blockedAttemptsToday: Int

    var exerciseType: ExerciseType {
        get { ExerciseType(rawValue: exerciseTypeRaw) ?? .pushups }
        set { exerciseTypeRaw = newValue.rawValue }
    }

    var isCurrentlyTemporarilyUnlocked: Bool {
        guard let until = unlockedUntil else { return false }
        return until > Date()
    }

    init(
        appName: String,
        category: String = "Social",
        isBlocked: Bool = true,
        requireExerciseToUnlock: Bool = true,
        exerciseType: ExerciseType = .pushups,
        targetReps: Int = 15,
        unlockMinutes: Int = 10,
        dailyLimitMinutes: Int = 30
    ) {
        self.id = UUID()
        self.appName = appName
        self.category = category
        self.isBlocked = isBlocked
        self.requireExerciseToUnlock = requireExerciseToUnlock
        self.exerciseTypeRaw = exerciseType.rawValue
        self.targetReps = targetReps
        self.unlockMinutes = unlockMinutes
        self.dailyLimitMinutes = dailyLimitMinutes
        self.usedTodayMinutes = 0
        self.unlockedUntil = nil
        self.blockedAttemptsToday = 0
    }
}

@Model
final class Course {
    var id: UUID
    var code: String
    var title: String
    var professor: String
    var credits: Double
    var currentGradePercent: Double
    var scheduleSummary: String
    var officeHours: String
    var targetStudyHoursPerWeek: Double
    var loggedStudyMinutes: Int
    var colorHex: String

    init(
        code: String,
        title: String,
        professor: String = "",
        credits: Double = 3.0,
        currentGradePercent: Double = 90.0,
        scheduleSummary: String = "Mon / Wed 10:00 AM",
        officeHours: String = "Thu 2:00 PM",
        targetStudyHoursPerWeek: Double = 6.0,
        colorHex: String = "#0A84FF"
    ) {
        self.id = UUID()
        self.code = code
        self.title = title
        self.professor = professor
        self.credits = credits
        self.currentGradePercent = currentGradePercent
        self.scheduleSummary = scheduleSummary
        self.officeHours = officeHours
        self.targetStudyHoursPerWeek = targetStudyHoursPerWeek
        self.loggedStudyMinutes = 0
        self.colorHex = colorHex
    }
}

@Model
final class AssignmentItem {
    var id: UUID
    var title: String
    var courseCode: String
    var dueDate: Date
    var estimatedMinutes: Int
    var priority: Int // 1 = High, 2 = Medium, 3 = Low
    var isCompleted: Bool
    var notes: String

    init(
        title: String,
        courseCode: String,
        dueDate: Date,
        estimatedMinutes: Int = 60,
        priority: Int = 1,
        isCompleted: Bool = false,
        notes: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.courseCode = courseCode
        self.dueDate = dueDate
        self.estimatedMinutes = estimatedMinutes
        self.priority = priority
        self.isCompleted = isCompleted
        self.notes = notes
    }
}

@Model
final class ExamItem {
    var id: UUID
    var title: String
    var courseCode: String
    var examDate: Date
    var location: String
    var readinessPercent: Int
    var enableAutoExamMode: Bool

    init(
        title: String,
        courseCode: String,
        examDate: Date,
        location: String = "",
        readinessPercent: Int = 40,
        enableAutoExamMode: Bool = true
    ) {
        self.id = UUID()
        self.title = title
        self.courseCode = courseCode
        self.examDate = examDate
        self.location = location
        self.readinessPercent = readinessPercent
        self.enableAutoExamMode = enableAutoExamMode
    }
}

@Model
final class FlashcardItem {
    var id: UUID
    var courseCode: String
    var front: String
    var back: String
    var easeFactor: Double
    var intervalDays: Int
    var repetitions: Int
    var nextReviewAt: Date

    init(courseCode: String, front: String, back: String) {
        self.id = UUID()
        self.courseCode = courseCode
        self.front = front
        self.back = back
        self.easeFactor = 2.5
        self.intervalDays = 0
        self.repetitions = 0
        self.nextReviewAt = Date()
    }
}

@Model
final class ScheduleBlock {
    var id: UUID
    var title: String
    var categoryRaw: String
    var startTime: Date
    var durationMinutes: Int
    var priority: Int
    var isCompleted: Bool
    var isFlexible: Bool
    var wasRescheduled: Bool

    var category: ScheduleBlockCategory {
        get { ScheduleBlockCategory(rawValue: categoryRaw) ?? .study }
        set { categoryRaw = newValue.rawValue }
    }

    var endTime: Date {
        startTime.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }

    init(
        title: String,
        category: ScheduleBlockCategory,
        startTime: Date,
        durationMinutes: Int,
        priority: Int = 2,
        isCompleted: Bool = false,
        isFlexible: Bool = true
    ) {
        self.id = UUID()
        self.title = title
        self.categoryRaw = category.rawValue
        self.startTime = startTime
        self.durationMinutes = durationMinutes
        self.priority = priority
        self.isCompleted = isCompleted
        self.isFlexible = isFlexible
        self.wasRescheduled = false
    }
}

@Model
final class WorkoutLog {
    var id: UUID
    var title: String
    var category: String
    var durationMinutes: Int
    var totalReps: Int
    var formScore: Double
    var date: Date
    var source: String // "workout", "exercise_unlock"

    init(
        title: String,
        category: String = "Bodyweight",
        durationMinutes: Int,
        totalReps: Int = 0,
        formScore: Double = 1.0,
        source: String = "workout"
    ) {
        self.id = UUID()
        self.title = title
        self.category = category
        self.durationMinutes = durationMinutes
        self.totalReps = totalReps
        self.formScore = formScore
        self.date = Date()
        self.source = source
    }
}

@Model
final class LifestyleEntry {
    var id: UUID
    var date: Date
    var sleepHours: Double
    var hydrationLiters: Double
    var energyLevel: Int // 1-5
    var moodLevel: Int // 1-5
    var stressLevel: Int // 1-5
    var morningRoutineDone: Bool
    var eveningRoutineDone: Bool
    var notes: String

    init(
        date: Date = Date(),
        sleepHours: Double = 7.5,
        hydrationLiters: Double = 1.5,
        energyLevel: Int = 3,
        moodLevel: Int = 4,
        stressLevel: Int = 2,
        morningRoutineDone: Bool = false,
        eveningRoutineDone: Bool = false,
        notes: String = ""
    ) {
        self.id = UUID()
        self.date = date
        self.sleepHours = sleepHours
        self.hydrationLiters = hydrationLiters
        self.energyLevel = energyLevel
        self.moodLevel = moodLevel
        self.stressLevel = stressLevel
        self.morningRoutineDone = morningRoutineDone
        self.eveningRoutineDone = eveningRoutineDone
        self.notes = notes
    }
}

@Model
final class CreditTransaction {
    var id: UUID
    var title: String
    var amount: Int // positive = earned, negative = redeemed
    var date: Date

    init(title: String, amount: Int) {
        self.id = UUID()
        self.title = title
        self.amount = amount
        self.date = Date()
    }
}

@Model
final class InterventionLog {
    var id: UUID
    var appName: String
    var triggerReason: String
    var outcome: String // "resisted", "exercise_unlocked", "credit_unlocked", "emergency_override"
    var estimatedMinutesReclaimed: Int
    var date: Date

    init(appName: String, triggerReason: String, outcome: String, estimatedMinutesReclaimed: Int) {
        self.id = UUID()
        self.appName = appName
        self.triggerReason = triggerReason
        self.outcome = outcome
        self.estimatedMinutesReclaimed = estimatedMinutesReclaimed
        self.date = Date()
    }
}

@Model
final class CoachMessage {
    var id: UUID
    var isUser: Bool
    var text: String
    var timestamp: Date

    init(isUser: Bool, text: String) {
        self.id = UUID()
        self.isUser = isUser
        self.text = text
        self.timestamp = Date()
    }
}
