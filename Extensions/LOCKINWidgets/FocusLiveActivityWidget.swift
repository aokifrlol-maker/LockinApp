import ActivityKit
import WidgetKit
import SwiftUI

struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            // Lock Screen / Notification Banner presentation
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(context.attributes.modeName, systemImage: "scope")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 10/255, green: 132/255, blue: 255/255))
                    Spacer()
                    if context.state.isStrictMode {
                        Label("STRICT", systemImage: "lock.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.red)
                    }
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(context.attributes.objective)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    if context.state.isPaused {
                        Text("PAUSED")
                            .font(.title3.bold())
                            .foregroundStyle(.orange)
                    } else {
                        Text(timerInterval: Date()...max(Date(), context.state.endTime), countsDown: true)
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.white)
                    }
                }
                ProgressView(value: context.state.progress)
                    .tint(Color(red: 10/255, green: 132/255, blue: 255/255))
            }
            .padding(16)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.modeName, systemImage: "scope")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 10/255, green: 132/255, blue: 255/255))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: Date()...max(Date(), context.state.endTime), countsDown: true)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.attributes.objective)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        ProgressView(value: context.state.progress)
                            .tint(Color(red: 10/255, green: 132/255, blue: 255/255))
                    }
                }
            } compactLeading: {
                Image(systemName: "scope")
                    .foregroundStyle(Color(red: 10/255, green: 132/255, blue: 255/255))
            } compactTrailing: {
                Text(timerInterval: Date()...max(Date(), context.state.endTime), countsDown: true)
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "scope")
                    .foregroundStyle(Color(red: 10/255, green: 132/255, blue: 255/255))
            }
        }
    }
}
