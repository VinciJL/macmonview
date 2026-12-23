import AppKit
import Sparkle
import SwiftUI

@main
struct MacMonViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )
    private let store = MonitorStore()
    private var sampler: MacmonSampler!
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private var displayedReadings: StatusItemReadings?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        sampler = MacmonSampler(store: store, intervalMilliseconds: SamplingInterval.saved.rawValue)
        statusItem = NSStatusBar.system.statusItem(withLength: StatusItemReadings.itemWidth)
        statusItem.button?.imagePosition = .imageOnly
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)
        updateStatusItem(with: nil)

        popover.behavior = .transient
        popover.contentSize = NSSize(width: 340, height: 560)
        popover.delegate = self
        store.onLatestSampleChanged = { [weak self] sample in
            self?.updateStatusItem(with: sample)
        }
        sampler.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        sampler.stop()
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.contentViewController = NSHostingController(
                rootView: StatusPopoverHost(
                    store: store,
                    sampler: sampler,
                    checkForUpdates: { [weak self] in
                        self?.updaterController.checkForUpdates(nil)
                    }
                )
            )
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }

    private func updateStatusItem(with sample: SamplePoint?) {
        let readings = StatusItemReadings(sample: sample)
        guard readings != displayedReadings, let button = statusItem.button else { return }
        displayedReadings = readings
        button.image = readings.makeImage()
        button.setAccessibilityLabel(readings.accessibilityLabel)
    }
}

private struct StatusPopoverHost: View {
    @AppStorage(SamplingInterval.preferenceKey) private var samplingIntervalMilliseconds = SamplingInterval.normal.rawValue
    @Bindable var store: MonitorStore
    let sampler: MacmonSampler
    let checkForUpdates: () -> Void

    var body: some View {
        MonitorPanel(store: store, samplingIntervalMilliseconds: $samplingIntervalMilliseconds) { value in
            sampler.setInterval(milliseconds: value)
        } checkForUpdates: {
            checkForUpdates()
        } quit: {
            NSApplication.shared.terminate(nil)
        }
    }
}
