import SwiftUI

struct LocalAISetupCard: View {
    @ObservedObject private var llm = LocalLLMService.shared

    var body: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("On-Device Local AI", systemImage: "cpu.fill")
                        .font(.headline)
                        .foregroundStyle(LockinTheme.calmTeal)
                    Spacer()
                    statusPill
                }

                Text("Runs 100% locally on your iPhone's GPU via llama.cpp. Free forever, works offline, zero API keys or accounts.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("Local Model", selection: $llm.selectedModel) {
                    ForEach(LocalAIModelOption.allCases) { opt in
                        Text(opt.displayName).tag(opt)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(isDownloading)

                Text(llm.selectedModel.sizeLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                switch llm.status {
                case .notDownloaded:
                    LockinPrimaryButton(
                        title: "Download \(llm.selectedModel.displayName)",
                        systemImage: "arrow.down.circle.fill",
                        tint: LockinTheme.mindBlue
                    ) {
                        llm.startDownload()
                    }

                case .downloading(let progress, let mbDone, let mbTotal):
                    VStack(alignment: .leading, spacing: 8) {
                        ProgressView(value: progress)
                            .tint(LockinTheme.mindBlue)
                        HStack {
                            Text("Downloading... \(Int(progress * 100))% (\(mbDone) / \(mbTotal) MB)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Cancel", role: .destructive) {
                                llm.cancelDownload()
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }

                case .loading:
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Loading neural weights into Metal GPU...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                case .ready:
                    HStack {
                        Label("Ready Offline", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LockinTheme.bodyGreen)
                        Spacer()
                        Button("Delete Model", role: .destructive) {
                            llm.deleteDownloadedModel()
                        }
                        .font(.caption.weight(.semibold))
                    }

                case .error(let msg):
                    VStack(alignment: .leading, spacing: 8) {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(LockinTheme.alertRed)
                        LockinPrimaryButton(title: "Retry Download", systemImage: "arrow.clockwise") {
                            llm.startDownload()
                        }
                    }
                }
            }
        }
    }

    private var isDownloading: Bool {
        if case .downloading = llm.status { return true }
        return false
    }

    private var statusPill: some View {
        let (text, color): (String, Color) = {
            switch llm.status {
            case .ready: return ("Offline Ready", LockinTheme.bodyGreen)
            case .downloading: return ("Downloading", LockinTheme.mindBlue)
            case .loading: return ("Loading", LockinTheme.disciplineAmber)
            case .error: return ("Error", LockinTheme.alertRed)
            case .notDownloaded: return ("Not Installed", .secondary)
            }
        }()

        return Text(text)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.18))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}
