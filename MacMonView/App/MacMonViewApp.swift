import AppKit
import SwiftUI

@main
struct MacMonViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = MonitorStore()
    private var sampler: MacmonSampler!
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private var refreshTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        sampler = MacmonSampler(store: store)
        sampler.start()

        statusItem = NSStatusBar.system.statusItem(withLength: 250)
        statusItem.button?.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize(for: .small), weight: .medium)
        statusItem.button?.title = Self.statusTitle(for: nil)
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)

        popover.behavior = .transient
        popover.contentSize = NSSize(width: 340, height: 560)
        popover.contentViewController = NSHostingController(
            rootView: StatusPopoverHost(store: store, sampler: sampler) {
                NSApplication.shared.terminate(nil)
            }
        )

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshStatusTitle() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        refreshTimer?.invalidate()
        sampler.stop()
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func refreshStatusTitle() {
        statusItem.button?.title = Self.statusTitle(for: store.latest)
    }

    private static func statusTitle(for sample: SamplePoint?) -> String {
        guard let sample else { return "CPU   —%  —°   GPU   —%  —°" }
        let cpuUtilization = String(format: "%3d%%", Int((sample.cpuUtilization * 100).rounded()))
        let gpuUtilization = String(format: "%3d%%", Int((sample.gpuUtilization * 100).rounded()))
        let cpuTemperature = temperature(sample.cpuTemperatureC)
        let gpuTemperature = temperature(sample.gpuTemperatureC)
        return "CPU \(cpuUtilization) \(cpuTemperature)   GPU \(gpuUtilization) \(gpuTemperature)"
    }

    private static func temperature(_ value: Double?) -> String {
        guard let value else { return " --°" }
        return String(format: "%3d°", Int(value.rounded()))
    }
}

private struct StatusPopoverHost: View {
    @AppStorage("samplingIntervalMilliseconds") private var samplingIntervalMilliseconds = 500
    @Bindable var store: MonitorStore
    let sampler: MacmonSampler
    let quit: () -> Void

    var body: some View {
        MonitorPanel(store: store, samplingIntervalMilliseconds: $samplingIntervalMilliseconds) { value in
            sampler.setInterval(milliseconds: value)
        } quit: {
            quit()
        }
    }
}
