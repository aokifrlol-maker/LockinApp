import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var profiles: [UserProfile]

    @ObservedObject private var gate = AppGateEngine.shared

    @State private var selectedTab: Int = 0
    @State private var showPlannerSheet = false
    @State private var showProcrastinationSheet = false

    private var activeProfile: UserProfile? { profiles.first }
    private var needsOnboarding: Bool { !(activeProfile?.onboardingCompleted ?? false) }

    var body: some View {
        Group {
            if needsOnboarding {
                OnboardingFlowView {
                    selectedTab = 0
                }
            } else {
                TabView(selection: $selectedTab) {
                    TodayDashboardView(
                        onOpenFocusTab: { selectedTab = 1 },
                        onOpenPlanner: { showPlannerSheet = true },
                        onOpenProcrastinationRescue: { showProcrastinationSheet = true }
                    )
                    .tabItem {
                        Label("Today", systemImage: "sun.max.fill")
                    }
                    .tag(0)

                    FocusHubView()
                        .tabItem {
                            Label("Focus", systemImage: "scope")
                        }
                        .tag(1)

                    AcademicsHubView()
                        .tabItem {
                            Label("Academics", systemImage: "books.vertical.fill")
                        }
                        .tag(2)

                    HealthHubView()
                        .tabItem {
                            Label("Health", systemImage: "figure.run")
                        }
                        .tag(3)

                    YouHubView()
                        .tabItem {
                            Label("You", systemImage: "person.crop.circle.fill")
                        }
                        .tag(4)
                }
                .tint(LockinTheme.mindBlue)
                .sheet(isPresented: $showPlannerSheet) {
                    DailyPlannerView()
                }
                .sheet(isPresented: $showProcrastinationSheet) {
                    ProcrastinationRescueSheet {
                        selectedTab = 1
                    }
                }
            }
        }
        .preferredColorScheme((activeProfile?.prefersDarkMode ?? true) ? .dark : .light)
        .onOpenURL { url in
            gate.handleIncomingURL(url)
        }
        .fullScreenCover(isPresented: $gate.isGatePresented) {
            PushupGateView(blockedAppName: gate.pendingBlockedApp ?? "Distracting App")
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                gate.resetDailyCountersIfNeeded()
                FocusTimerEngine.shared.handleAppBecameActive(
                    modelContext: modelContext,
                    profile: activeProfile
                )
            }
        }
    }
}
