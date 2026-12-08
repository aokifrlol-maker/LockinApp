import WidgetKit
import SwiftUI

@main
struct LOCKINWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LockinSummaryWidget()
        FocusLiveActivityWidget()
    }
}

struct LockinWidgetEntry: TimelineEntry {
    let date: Date
    let headline: String
    let subtitle: String
}

struct LockinWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockinWidgetEntry {
        LockinWidgetEntry(date: Date(), headline: "LOCKIN", subtitle: "Take back control.")
    }

    func getSnapshot(in context: Context, completion: @escaping (LockinWidgetEntry) -> Void) {
        completion(LockinWidgetEntry(date: Date(), headline: "Stay Locked In", subtitle: "Tap to start a 25m focus session"))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LockinWidgetEntry>) -> Void) {
        let entry = LockinWidgetEntry(date: Date(), headline: "LOCKIN", subtitle: "Less scrolling. More living.")
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct LockinSummaryWidget: Widget {
    let kind: String = "LockinSummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockinWidgetProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "scope")
                        .foregroundStyle(Color(red: 10/255, green: 132/255, blue: 255/255))
                    Text("LOCKIN")
                        .font(.caption.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(entry.headline)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(entry.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .containerBackground(Color.black, for: .widget)
        }
        .configurationDisplayName("LOCKIN Focus")
        .description("Quick access to your daily discipline mission.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
