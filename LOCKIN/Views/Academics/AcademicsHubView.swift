import SwiftUI
import SwiftData

struct AcademicsHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \Course.code) private var courses: [Course]
    @Query(sort: \AssignmentItem.dueDate) private var assignments: [AssignmentItem]
    @Query(sort: \ExamItem.examDate) private var exams: [ExamItem]
    @Query private var profiles: [UserProfile]

    @State private var showAddCourse = false
    @State private var showAddAssignment = false
    @State private var showAddExam = false
    @State private var showAIStudyTools = false

    // Course draft
    @State private var courseCode = ""
    @State private var courseTitle = ""
    @State private var courseCredits = 3.0
    @State private var courseGrade = 92.0

    // Assignment draft
    @State private var assignTitle = ""
    @State private var assignCourse = ""
    @State private var assignDue = Date().addingTimeInterval(86400 * 2)
    @State private var assignMins = 60

    // Exam draft
    @State private var examTitle = ""
    @State private var examCourse = ""
    @State private var examDate = Date().addingTimeInterval(86400 * 7)

    private var currentGPA: Double {
        AcademicIntelligenceEngine.calculateGPA(courses: courses)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // GPA & Study Command Summary
                    HStack(spacing: 12) {
                        LockinCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("CALCULATED GPA")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                Text(courses.isEmpty ? "—" : String(format: "%.2f", currentGPA))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundStyle(LockinTheme.mindBlue)
                                Text("\(courses.count) active course(s)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Button {
                            showAIStudyTools = true
                        } label: {
                            LockinCard(padding: 16) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Image(systemName: "sparkles.rectangle.stack.fill")
                                        .font(.title2)
                                        .foregroundStyle(LockinTheme.calmTeal)
                                    Text("AI Study Lab")
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text("SM-2 Flashcards & Feynman")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    // Exams Countdown
                    VStack(alignment: .leading, spacing: 10) {
                        LockinSectionHeader(title: "Exam Countdowns", trailingTitle: "Add Exam") {
                            showAddExam = true
                        }
                        LockinCard {
                            if exams.isEmpty {
                                LockinEmptyStateView(
                                    icon: "graduationcap",
                                    title: "No exams scheduled",
                                    message: "Add upcoming midterms or finals to activate automatic Exam Mode countdowns."
                                )
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(exams) { exam in
                                        let days = max(0, Calendar.current.dateComponents([.day], from: Date(), to: exam.examDate).day ?? 0)
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(exam.title).font(.subheadline.weight(.semibold))
                                                Text("\(exam.courseCode) • \(exam.examDate.formatted(date: .abbreviated, time: .shortened))")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Text("\(days)d")
                                                .font(.headline.monospacedDigit())
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background((days <= 3 ? LockinTheme.alertRed : LockinTheme.disciplineAmber).opacity(0.18))
                                                .foregroundStyle(days <= 3 ? LockinTheme.alertRed : LockinTheme.disciplineAmber)
                                                .clipShape(Capsule())
                                        }
                                        if exam.id != exams.last?.id { Divider() }
                                    }
                                }
                            }
                        }
                    }

                    // Courses
                    VStack(alignment: .leading, spacing: 10) {
                        LockinSectionHeader(title: "Courses", trailingTitle: "Add Course") {
                            showAddCourse = true
                        }
                        LockinCard {
                            if courses.isEmpty {
                                LockinEmptyStateView(
                                    icon: "books.vertical",
                                    title: "Add your semester courses",
                                    message: "Track credits, grades, GPA, and study hours by subject.",
                                    actionTitle: "Add Course"
                                ) { showAddCourse = true }
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(courses) { course in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("\(course.code) — \(course.title)")
                                                    .font(.subheadline.weight(.semibold))
                                                Text("\(String(format: "%.1f", course.credits)) cr • \(course.scheduleSummary)")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Text("\(Int(course.currentGradePercent))%")
                                                .font(.subheadline.weight(.bold).monospacedDigit())
                                                .foregroundStyle(LockinTheme.bodyGreen)
                                        }
                                        if course.id != courses.last?.id { Divider() }
                                    }
                                }
                            }
                        }
                    }

                    // Assignments
                    VStack(alignment: .leading, spacing: 10) {
                        LockinSectionHeader(title: "Assignments", trailingTitle: "Add Task") {
                            showAddAssignment = true
                        }
                        LockinCard {
                            if assignments.isEmpty {
                                LockinEmptyStateView(
                                    icon: "checklist",
                                    title: "No assignments yet",
                                    message: "Log homework and projects to schedule study blocks before deadlines."
                                )
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(assignments) { item in
                                        HStack(spacing: 12) {
                                            Button {
                                                LockinHaptics.success()
                                                item.isCompleted.toggle()
                                                if item.isCompleted {
                                                    modelContext.insert(CreditTransaction(title: "Completed \(item.title)", amount: 20))
                                                    profiles.first?.creditBalance += 20
                                                }
                                                try? modelContext.save()
                                            } label: {
                                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                                    .foregroundStyle(item.isCompleted ? LockinTheme.bodyGreen : .secondary)
                                            }
                                            .buttonStyle(.plain)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(item.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .strikethrough(item.isCompleted)
                                                Text("\(item.courseCode) • Due \(item.dueDate.formatted(date: .abbreviated, time: .shortened))")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                        }
                                        if item.id != assignments.last?.id { Divider() }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Academics")
            .sheet(isPresented: $showAIStudyTools) { AIStudyToolsView() }
            .sheet(isPresented: $showAddCourse) { addCourseSheet }
            .sheet(isPresented: $showAddAssignment) { addAssignmentSheet }
            .sheet(isPresented: $showAddExam) { addExamSheet }
        }
    }

    private var addCourseSheet: some View {
        NavigationStack {
            Form {
                TextField("Course Code (e.g., CS 201)", text: $courseCode)
                TextField("Course Title (e.g., Data Structures)", text: $courseTitle)
                Stepper("Credits: \(String(format: "%.1f", courseCredits))", value: $courseCredits, in: 1...6, step: 0.5)
                Stepper("Current Grade: \(Int(courseGrade))%", value: $courseGrade, in: 0...100, step: 1)
            }
            .navigationTitle("Add Course")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { showAddCourse = false } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        guard !courseCode.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        modelContext.insert(Course(code: courseCode.uppercased(), title: courseTitle.isEmpty ? courseCode : courseTitle, credits: courseCredits, currentGradePercent: courseGrade))
                        try? modelContext.save()
                        courseCode = ""; courseTitle = ""
                        showAddCourse = false
                    }.fontWeight(.semibold)
                }
            }
        }
    }

    private var addAssignmentSheet: some View {
        NavigationStack {
            Form {
                TextField("Assignment Title", text: $assignTitle)
                TextField("Course Code (e.g., CS 201)", text: $assignCourse)
                DatePicker("Due Date", selection: $assignDue)
                Stepper("Estimated Effort: \(assignMins) min", value: $assignMins, in: 15...480, step: 15)
            }
            .navigationTitle("New Assignment")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { showAddAssignment = false } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        guard !assignTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        let item = AssignmentItem(title: assignTitle, courseCode: assignCourse.isEmpty ? "GENERAL" : assignCourse.uppercased(), dueDate: assignDue, estimatedMinutes: assignMins)
                        modelContext.insert(item)
                        try? modelContext.save()
                        NotificationService.shared.scheduleDeadlineReminder(title: item.title, dueDate: item.dueDate, id: item.id)
                        assignTitle = ""; assignCourse = ""
                        showAddAssignment = false
                    }.fontWeight(.semibold)
                }
            }
        }
    }

    private var addExamSheet: some View {
        NavigationStack {
            Form {
                TextField("Exam Name (e.g., Midterm 1)", text: $examTitle)
                TextField("Course Code", text: $examCourse)
                DatePicker("Exam Date", selection: $examDate)
            }
            .navigationTitle("New Exam")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { showAddExam = false } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        guard !examTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        modelContext.insert(ExamItem(title: examTitle, courseCode: examCourse.isEmpty ? "EXAM" : examCourse.uppercased(), examDate: examDate))
                        try? modelContext.save()
                        examTitle = ""; examCourse = ""
                        showAddExam = false
                    }.fontWeight(.semibold)
                }
            }
        }
    }
}
