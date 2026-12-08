import Foundation
import HealthKit

@MainActor
final class HealthKitService: ObservableObject {
    static let shared = HealthKitService()

    @Published var isAvailable: Bool = HKHealthStore.isHealthDataAvailable()
    @Published var isAuthorized: Bool = false
    @Published var todaySteps: Int = 0
    @Published var lastNightSleepHours: Double? = nil

    private let store = HKHealthStore()

    func requestAuthorization() async {
        guard isAvailable else { return }
        #if LOCKIN_SIDELOAD
        // HealthKit entitlement is omitted in unsigned Sideload builds
        isAuthorized = false
        return
        #else
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount),
              let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return }
        let readTypes: Set<HKObjectType> = [stepType, sleepType, HKObjectType.workoutType()]
        let writeTypes: Set<HKSampleType> = [HKObjectType.workoutType()]

        do {
            try await store.requestAuthorization(toShare: writeTypes, read: readTypes)
            isAuthorized = true
            await fetchTodaySteps()
        } catch {
            isAuthorized = false
        }
        #endif
    }

    func fetchTodaySteps() async {
        guard isAvailable, isAuthorized,
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }

        let startOfDay = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date(), options: .strictStartDate)

        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { [weak self] _, result, _ in
                let count = Int(result?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
                Task { @MainActor in
                    self?.todaySteps = count
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }
}
