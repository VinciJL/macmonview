import AppKit
import SwiftUI

@main
struct MacMonViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: MonitorStore
    @State private var sampler: MacmonSampler

    init() {
        let store = MonitorStore()
        _store = State(initialValue: store)
        let sampler = MacmonSampler(store: store)
        _sampler = State(initialValue: sampler)
        Task { @MainActor in sampler.start() }
    }

    var body: some Scene {
        MenuBarExtra {
            MonitorPanel(store: store) {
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
