import Foundation
import LLM

enum LocalAIModelOption: String, CaseIterable, Identifiable {
    case qwen05B = "qwen2.5-0.5b"
    case llama1B = "llama-3.2-1b"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .qwen05B: return "Qwen 2.5 0.5B (Fast)"
        case .llama1B: return "Llama 3.2 1B (Smarter)"
        }
    }

    var sizeLabel: String {
        switch self {
        case .qwen05B: return "~398 MB • Best for any iPhone"
        case .llama1B: return "~808 MB • Deeper reasoning (iPhone 13+)"
        }
    }

    var filename: String {
        switch self {
        case .qwen05B: return "qwen2.5-0.5b-instruct-q4_k_m.gguf"
        case .llama1B: return "Llama-3.2-1B-Instruct-Q4_K_M.gguf"
        }
    }

    var downloadURL: URL {
        switch self {
        case .qwen05B:
            return URL(string: "https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf")!
        case .llama1B:
            return URL(string: "https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf")!
        }
    }
}

@MainActor
final class LocalLLMService: NSObject, ObservableObject {
    static let shared = LocalLLMService()

    enum ModelStatus: Equatable {
        case notDownloaded
        case downloading(progress: Double, mbDownloaded: Int, mbTotal: Int)
        case loading
        case ready
        case error(String)
    }

    @Published var selectedModel: LocalAIModelOption = .qwen05B {
        didSet {
            UserDefaults.standard.set(selectedModel.rawValue, forKey: "lockin.ai.selectedModel")
            loadedBot = nil
            refreshModelStatus()
        }
    }
    @Published var status: ModelStatus = .notDownloaded
    @Published var isGenerating: Bool = false
    @Published var streamingReply: String = ""

    private var loadedBot: LLM?
    private var downloadTask: URLSessionDownloadTask?
    private lazy var downloadSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    override init() {
        super.init()
        if let saved = UserDefaults.standard.string(forKey: "lockin.ai.selectedModel"),
           let opt = LocalAIModelOption(rawValue: saved) {
            self.selectedModel = opt
        }
        refreshModelStatus()
    }

    var modelsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("LOCKIN/Models", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func localURL(for model: LocalAIModelOption) -> URL {
        modelsDirectory.appendingPathComponent(model.filename)
    }

    func isDownloaded(_ model: LocalAIModelOption) -> Bool {
        let url = localURL(for: model)
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int64 else { return false }
        return size > 50_000_000 // Must be > 50 MB to confirm intact GGUF
    }

    func refreshModelStatus() {
        if loadedBot != nil {
            status = .ready
        } else if isDownloaded(selectedModel) {
            status = .ready
        } else {
            status = .notDownloaded
        }
    }

    func startDownload() {
        guard downloadTask == nil else { return }
        status = .downloading(progress: 0, mbDownloaded: 0, mbTotal: 0)
        let task = downloadSession.downloadTask(with: selectedModel.downloadURL)
        downloadTask = task
        task.resume()
    }

    func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        refreshModelStatus()
    }

    func deleteDownloadedModel() {
        loadedBot = nil
        try? FileManager.default.removeItem(at: localURL(for: selectedModel))
        refreshModelStatus()
    }

    private func ensureLoaded() async -> LLM? {
        if let loadedBot { return loadedBot }
        guard isDownloaded(selectedModel) else {
            status = .notDownloaded
            return nil
        }
        status = .loading
        let url = localURL(for: selectedModel)
        let bot: LLM? = await Task.detached(priority: .userInitiated) {
            LLM(from: url, temp: 0.7, maxTokenCount: 2048)
        }.value

        if let bot {
            self.loadedBot = bot
            self.status = .ready
            return bot
        } else {
            self.status = .error("Failed to load model into memory. Try Qwen 2.5 0.5B.")
            return nil
        }
    }

    func generateReply(systemPrompt: String, userPrompt: String, resetHistory: Bool = false) async -> String? {
        guard !isGenerating else { return nil }
        guard let bot = await ensureLoaded() else { return nil }

        isGenerating = true
        streamingReply = ""
        defer { isGenerating = false }

        if resetHistory {
            bot.history = []
        }
        bot.systemPrompt = systemPrompt
        bot.update = { [weak self] delta in
            guard let delta else { return }
            Task { @MainActor in
                self?.streamingReply += delta
            }
        }

        await bot.respond(to: userPrompt, thinking: .suppressed)
        let finalText = bot.output.trimmingCharacters(in: .whitespacesAndNewlines)
        streamingReply = finalText
        return finalText.isEmpty ? nil : finalText
    }
}

extension LocalLLMService: URLSessionDownloadDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let total = max(totalBytesExpectedToWrite, 1)
        let progress = Double(totalBytesWritten) / Double(total)
        let mbDone = Int(totalBytesWritten / 1_048_576)
        let mbTotal = Int(total / 1_048_576)
        Task { @MainActor in
            self.status = .downloading(progress: min(max(progress, 0), 1), mbDownloaded: mbDone, mbTotal: mbTotal)
        }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let tempCopy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".gguf")
        do {
            try FileManager.default.moveItem(at: location, to: tempCopy)
            Task { @MainActor in
                let dest = self.localURL(for: self.selectedModel)
                try? FileManager.default.removeItem(at: dest)
                try FileManager.default.moveItem(at: tempCopy, to: dest)
                self.downloadTask = nil
                self.status = .ready
                LockinHaptics.success()
            }
        } catch {
            Task { @MainActor in
                self.downloadTask = nil
                self.status = .error("Download failed: \(error.localizedDescription)")
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        let nsErr = error as NSError
        if nsErr.code == NSURLErrorCancelled { return }
        Task { @MainActor in
            self.downloadTask = nil
            self.status = .error("Network error: \(error.localizedDescription)")
        }
    }
}
