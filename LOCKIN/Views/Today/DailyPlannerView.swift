import SwiftUI
import SwiftData

struct DailyPlannerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \ScheduleBlock.startTime) private var blocks: [ScheduleBlock]
    @Query private var profiles: [UserProfile]

    @State private var showAddBlock = false
    @State private var newTitle = ""
    @State private var newCategory: ScheduleBlockCategory = .study
    @State private var newStartTime = Date()
    @State private var newDuration = 45
    @State private var newFlexible = true
    @State private var reoptimizeBanner: String?

    private var todayBlocks: [ScheduleBlock] {
        blocks.filter { Calendar.current.isDateInToday($0.startTime) }
    }

    private var workload: WorkloadAssessment {
        PlannerEngine.assessWorkload(
            blocks: todayBlocks,
            wakeHour: profiles.first?.wakeHour ?? 7,
            bedtimeHour: profiles.first?.bedtimeHour ?? 23
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Realistic Workload Guard
                    LockinCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("Workload Balance", systemImage: workload.isOverscheduled ? "exclamationmark.triangle.fill" : "scale.3d")
                                    .font(.headline)
                                    .foregroundStyle(workload.isOverscheduled ? LockinTheme.disciplineAmber : LockinTheme.bodyGreen)
                                Spacer()
                                Text("\(Int(workload.utilizationRatio * 100))% planned")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            Text(workload.guidance)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let banner = reoptimizeBanner {
                        LockinCard(padding: 12) {
                            HStack {
                                Image(systemName: "wand.and.stars")
                                    .foregroundStyle(LockinTheme.mindBlue)
                                Text(banner)
                                    .font(.caption.weight(.medium))
                                Spacer()
                            }
                        }
                    }

                    // Auto-reorganize missed blocks button
                    Button {
                        let moved = PlannerEngine.reoptimizeMissedBlocks(todayBlocks)
                        try? modelContext.save()
                        LockinHaptics.medium()
                        reoptimizeBanner = moved > 0
                            ? "Reorganized \(moved) missed block(s) into your remaining day."
                            : "No missed flexible blocks right now — you're on track."
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Reorganize Missed Tasks Automatically")
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(LockinTheme.mindBlue.opacity(0.16))
                        .foregroundStyle(LockinTheme.mindBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                    // Timeline
                    if todayBlocks.isEmpty {
                        LockinEmptyStateView(
                            icon: "calendar.badge.plus",
                            title: "Your day is open",
                            message: "Add classes, study blocks, workouts, and breaks. LOCKIN guards against overscheduling.",
                            actionTitle: "Add First Block"
                        ) {
                            showAddBlock = true
                        }
                    } else {
                        VStack(spacing: 12) {
                            ForEach(todayBlocks) { block in
                                LockinCard(padding: 14) {
                                    HStack(spacing: 12) {
                                        Button {
                                            LockinHaptics.success()
                                            block.isCompleted.toggle()
                                            try? modelContext.save()
                                        } label: {
                                            Image(systemName: block.isCompleted ? "checkmark.circle.fill" : "circle")
                                                .font(.title3)
                                                .foregroundStyle(block.isCompleted ? LockinTheme.bodyGreen : .secondary)
                                        }
                                        .buttonStyle(.plain)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(block.title)
                                                .font(.subheadline.weight(.semibold))
                                                .strikethrough(block.isCompleted)
                                            HStack(spacing: 6) {
                                                Label(block.category.rawValue, systemImage: block.category.systemImage)
                                                Text("• \(block.startTime.formatted(date: .omitted, time: .shortened)) (\(block.durationMinutes)m)")
                                                if block.wasRescheduled {
                                                    Text("• Adapted")
                                                        .foregroundStyle(LockinTheme.mindBlue)
                                                }
                                            }
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Daily Planner")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddBlock = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddBlock) {
                NavigationStack {
                    Form {
                        Section("Block Details") {
                            TextField("Title (e.g., Organic Chem Review)", text: $newTitle)
                            Picker("Category", selection: $newCategory) {
                                ForEach(ScheduleBlockCategory.allCases) { cat in
                                    Text(cat.rawValue).tag(cat)
                                }
                            }
                            DatePicker("Start Time", selection: $newStartTime, displayedComponents: .hourAndMinute)
                            Stepper("Duration: \(newDuration) min", value: $newDuration, in: 15...240, step: 15)
                            Toggle("Flexible (can auto-reschedule if missed)", isOn: $newFlexible)
                        }
                    }
                    .navigationTitle("New Schedule Block")
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancel") { showAddBlock = false }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Add") {
                                let clean = newTitle.trimmingCharacters(in: .whitespaces)
                                guard !clean.isEmpty else { return }
                                modelContext.insert(
                                    ScheduleBlock(
                                        title: clean,
                                        category: newCategory,
                                        startTime: newStartTime,
                                        durationMinutes: newDuration,
                                        isFlexible: newFlexible
                                    )
                                )
                                try? modelContext.save()
                                newTitle = ""
                                showAddBlock = false
                            }
                            .fontWeight(.semibold)
                        }
                    }
                }
            }
        }
    }
}
