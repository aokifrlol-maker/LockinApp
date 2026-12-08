import SwiftUI
import SwiftData
import Charts

struct AnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]
    @Query(sort: \WorkoutLog.date, order: .reverse) private var workouts: [WorkoutLog]
    @Query(sort: \LifestyleEntry.date, order: .reverse) private var lifestyleEntries: [LifestyleEntry]
    @Query(sort: \InterventionLog.date, order: .reverse) private var interventions: [InterventionLog]

    private var sevenDayData: [DailyStudyPoint] {
        AnalyticsEngine.lastSevenDays(sessions: sessions, workouts: workouts)
    }

    private var totalStudyMinutes: Int {
        sessions.reduce(0) { $0 + $1.completedSeconds } / 60
    }

    private var totalReclaimedMinutes: Int {
        interventions.reduce(0) { $0 + $1.estimatedMinutesReclaimed }
    }

    private var completionRate: Int {
        Int(round(AnalyticsEngine.completionRate(sessions: sessions) * 100))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Summary metrics with explicit data provenance
                HStack(spacing: 12) {
                    LockinCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            DataProvenanceBadge(kind: .measured)
                            Text("\(totalStudyMinutes)m")
                                .font(.title2.bold().monospacedDigit())
                            Text("Total Focus Logged")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    LockinCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            DataProvenanceBadge(kind: .estimated)
                            Text("\(totalReclaimedMinutes)m")
                                .font(.title2.bold().monospacedDigit())
                            Text("Time Reclaimed")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // 7-Day Study & Movement Bar Chart (Swift Charts)
                LockinCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("7-Day Focus Trend")
                                .font(.headline)
                            Spacer()
                            DataProvenanceBadge(kind: .measured)
                        }

                        if sessions.isEmpty {
                            LockinEmptyStateView(
                                icon: "chart.bar",
                                title: "No focus data yet",
                                message: "Complete your first focus session to see verified 7-day trends."
                            )
                        } else {
                            Chart(sevenDayData) { point in
                                BarMark(
                                    x: .value("Day", point.dayLabel),
                                    y: .value("Minutes", point.studyMinutes)
                                )
                                .foregroundStyle(LockinTheme.mindBlue.gradient)
                                .cornerRadius(6)
                            }
                            .frame(height: 190)
                            .chartYAxisLabel("Minutes")
                        }
                    }
                }

                // Session Completion Rate
                LockinCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Session Completion Rate")
                                .font(.headline)
                            Text("\(sessions.count) total session(s) recorded")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(sessions.isEmpty ? "—" : "\(completionRate)%")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(LockinTheme.bodyGreen)
                    }
                }

                // Sleep & Concentration Correlation (honest AI interpretation)
                LockinCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Sleep & Focus Pattern")
                                .font(.headline)
                            Spacer()
                            DataProvenanceBadge(kind: .aiInterpretation)
                        }
                        if let insight = AnalyticsEngine.sleepFocusCorrelation(entries: lifestyleEntries, sessions: sessions) {
                            Text(insight)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Log at least 3 days of sleep in Health alongside your focus sessions to reveal personal concentration patterns. No data is invented.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(LockinTheme.background(colorScheme).ignoresSafeArea())
        .navigationTitle("Analytics")
    }
}
