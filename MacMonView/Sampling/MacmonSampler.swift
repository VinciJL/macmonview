import Foundation
import OSLog
import AppKit

@MainActor
final class MacmonSampler {
    private let store: MonitorStore
    private let logger = Logger(subsystem: "com.vincijl.MacMonView", category: "sampling")
    private var process: Process?
    private var stdoutHandle: FileHandle?
    private var stderrHandle: FileHandle?
    private var runID = UUID()
    private var retryTask: Task<Void, Never>?
    private var staleTask: Task<Void, Never>?
    private var retryDelay: Duration = .seconds(1)
    private var lastSampleAt: ContinuousClock.Instant?
    private var outputBuffer = Data()
    private var discardingOversizedLine = false
    private var stopping = false
    private var isSleeping = false
    private var workspaceObservers: [NSObjectProtocol] = []
    private var intervalMilliseconds: Int

    init(store: MonitorStore, intervalMilliseconds: Int = 500) {
        self.store = store
        self.intervalMilliseconds = intervalMilliseconds
        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.prepareForSleep() }
        })
        workspaceObservers.append(center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.resumeAfterWake() }
        })
    }

    func start() {
        stopping = false
        isSleeping = false
        launch()
    }

    func stop() {
        stopping = true
        retryTask?.cancel()
        staleTask?.cancel()
        process?.terminate()
        process = nil
        stdoutHandle?.readabilityHandler = nil
        stderrHandle?.readabilityHandler = nil
        stdoutHandle = nil
        stderrHandle = nil
    }

    func setInterval(milliseconds: Int) {
        guard [250, 500, 1_000, 2_000].contains(milliseconds), milliseconds != intervalMilliseconds else { return }
        intervalMilliseconds = milliseconds
        retryDelay = .seconds(1)
        guard process != nil else { launch(); return }
        let previousRun = runID
        process?.terminationHandler = nil
        process?.terminate()
        process = nil
        stdoutHandle?.readabilityHandler = nil
        stderrHandle?.readabilityHandler = nil
        stdoutHandle = nil
        stderrHandle = nil
        runID = UUID()
        store.markStarting()
        retryTask?.cancel()
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, let self, self.runID != previousRun else { return }
            self.launch()
        }
    }

    private func launch() {
        guard !stopping, !isSleeping, process == nil else { return }
        store.markStarting()
        let bundledExecutable = Bundle.main.bundleURL
            .appendingPathComponent("Contents/Helpers/macmon")
        let executable = FileManager.default.isExecutableFile(atPath: bundledExecutable.path)
            ? bundledExecutable
            : URL(fileURLWithPath: "/opt/homebrew/bin/macmon")
        let child = Process()
        let output = Pipe()
        let errors = Pipe()
        child.executableURL = executable
        child.arguments = ["pipe", "--interval", String(intervalMilliseconds), "--samples", "0"]
        child.standardOutput = output
        child.standardError = errors
        let currentRun = UUID()
        runID = currentRun
        outputBuffer.removeAll(keepingCapacity: true)
        discardingOversizedLine = false

        output.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            Task { @MainActor [weak self] in
                guard let self, self.runID == currentRun else { return }
                if data.isEmpty {
                    self.finishRun(currentRun, reason: "macmon output ended")
                } else {
                    self.consume(data, run: currentRun)
                }
            }
        }
        errors.fileHandleForReading.readabilityHandler = { [logger] handle in
            let data = handle.availableData
            if !data.isEmpty {
                let message = String(decoding: data.prefix(2048), as: UTF8.self)
                logger.debug("macmon: \(message, privacy: .private(mask: .hash))")
            }
        }
        stdoutHandle = output.fileHandleForReading
        stderrHandle = errors.fileHandleForReading
        child.terminationHandler = { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.finishRun(currentRun, reason: "macmon exited")
            }
        }

        do {
            try child.run()
            process = child
            scheduleStaleCheck(for: currentRun)
        } catch {
            logger.error("Could not start bundled macmon: \(error.localizedDescription, privacy: .public)")
            scheduleRetry(reason: "macmon could not start")
        }
    }

    private func prepareForSleep() {
        isSleeping = true
        retryTask?.cancel()
        staleTask?.cancel()
        if let process {
            process.terminationHandler = nil
            process.terminate()
            self.process = nil
            stdoutHandle?.readabilityHandler = nil
            stderrHandle?.readabilityHandler = nil
            stdoutHandle = nil
            stderrHandle = nil
            outputBuffer.removeAll(keepingCapacity: true)
            runID = UUID()
        }
        store.markStarting()
    }

    private func resumeAfterWake() {
        guard isSleeping else { return }
        isSleeping = false
        lastSampleAt = nil
        retryDelay = .seconds(1)
        launch()
    }

    private func consume(_ data: Data, run: UUID) {
        outputBuffer.append(data)
        while let newline = outputBuffer.firstIndex(of: 0x0A) {
            if !discardingOversizedLine {
                let line = Data(outputBuffer[..<newline])
                decode(line)
            }
            outputBuffer.removeSubrange(...newline)
            discardingOversizedLine = false
        }
        if outputBuffer.count > 256 * 1024 {
            outputBuffer.removeAll(keepingCapacity: true)
            discardingOversizedLine = true
        }
    }

    private func decode(_ line: Data) {
        guard !line.isEmpty else { return }
        do {
            let sample = try JSONDecoder().decode(MacmonSample.self, from: line)
            let now = ContinuousClock.now
            lastSampleAt = now
            store.receive(sample, at: now)
            retryDelay = .seconds(1)
        } catch {
            logger.warning("Ignoring invalid macmon sample: \(error.localizedDescription, privacy: .private(mask: .hash))")
        }
    }

    private func scheduleStaleCheck(for run: UUID) {
        staleTask?.cancel()
        staleTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled, let self, self.runID == run else { return }
            guard let last = self.lastSampleAt, last.duration(to: .now) < .seconds(8) else {
                self.finishRun(run, reason: "no recent samples")
                return
            }
            self.scheduleStaleCheck(for: run)
        }
    }

    private func finishRun(_ run: UUID, reason: String) {
        guard runID == run, !stopping, process != nil else { return }
        staleTask?.cancel()
        process?.terminate()
        process = nil
        stdoutHandle?.readabilityHandler = nil
        stderrHandle?.readabilityHandler = nil
        stdoutHandle = nil
        stderrHandle = nil
        outputBuffer.removeAll(keepingCapacity: true)
        discardingOversizedLine = false
        store.markInterrupted(reason)
        scheduleRetry(reason: reason)
    }

    private func scheduleRetry(reason: String) {
        guard !stopping else { return }
        store.markInterrupted(reason)
        let delay = retryDelay
        retryDelay = min(retryDelay * 2, .seconds(30))
        retryTask?.cancel()
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.launch()
        }
    }
}
