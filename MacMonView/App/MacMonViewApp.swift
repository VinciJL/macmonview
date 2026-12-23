import AppKit
import SwiftUI

@main
struct MacMonViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: MonitorStore
    @State private var sampler: MacmonSampler
    @AppStorage("samplingIntervalMilliseconds") private var samplingIntervalMilliseconds = 500

    init() {
        let store = MonitorStore()
        _store = State(initialValue: store)
        let savedInterval = UserDefaults.standard.integer(forKey: "samplingIntervalMilliseconds")
        let interval = [250, 500, 1_000, 2_000].contains(savedInterval) ? savedInterval : 500
        _samplingIntervalMilliseconds = AppStorage(wrappedValue: interval, "samplingIntervalMilliseconds")
        let sampler = MacmonSampler(store: store, intervalMilliseconds: interval)
        _sampler = State(initialValue: sampler)
        Task { @MainActor in sampler.start() }
    }

    var body: some Scene {
        MenuBarExtra {
            MonitorPanel(store: store, samplingIntervalMilliseconds: $samplingIntervalMilliseconds) { value in
                sampler.setInterval(milliseconds: value)
            } quit: {
                sampler.stop()
                NSApplication.shared.terminate(nil)
            }
        } label: {
            StatusItemLabel(sample: store.latest)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
