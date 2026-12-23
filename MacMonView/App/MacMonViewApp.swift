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
    private var cpuUtilizationLabel: NSTextField!
    private var cpuTemperatureLabel: NSTextField!
    private var gpuUtilizationLabel: NSTextField!
    private var gpuTemperatureLabel: NSTextField!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        sampler = MacmonSampler(store: store)
        sampler.start()

        statusItem = NSStatusBar.system.statusItem(withLength: 112)
        configureStatusItemView()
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

    private func configureStatusItemView() {
        guard let button = statusItem.button else { return }
        let grid = NSGridView(views: [
            [makeCell("CPU", emphasized: true), makeCell("—%"), makeCell("—°")],
            [makeCell("GPU", emphasized: true), makeCell("—%"), makeCell("—°")]
        ])
        grid.rowSpacing = 0
        grid.columnSpacing = 5
        grid.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            grid.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            grid.leadingAnchor.constraint(greaterThanOrEqualTo: button.leadingAnchor, constant: 2),
            grid.trailingAnchor.constraint(lessThanOrEqualTo: button.trailingAnchor, constant: -2)
        ])
        cpuUtilizationLabel = grid.cell(atColumnIndex: 1, rowIndex: 0).contentView as? NSTextField
        gpuUtilizationLabel = grid.cell(atColumnIndex: 1, rowIndex: 1).contentView as? NSTextField
        cpuTemperatureLabel = grid.cell(atColumnIndex: 2, rowIndex: 0).contentView as? NSTextField
        gpuTemperatureLabel = grid.cell(atColumnIndex: 2, rowIndex: 1).contentView as? NSTextField
        [cpuUtilizationLabel, gpuUtilizationLabel, cpuTemperatureLabel, gpuTemperatureLabel].forEach {
            $0?.alignment = .center
            $0?.widthAnchor.constraint(equalToConstant: 32).isActive = true
        }
    }

    private func makeCell(_ title: String, emphasized: Bool = false) -> NSTextField {
        let field = NSTextField(labelWithString: title)
        field.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize(for: .small), weight: emphasized ? .semibold : .medium)
        field.alignment = .center
        field.setContentCompressionResistancePriority(.required, for: .horizontal)
        field.widthAnchor.constraint(equalToConstant: emphasized ? 30 : 28).isActive = true
        return field
    }

    private func refreshStatusTitle() {
        guard let sample = store.latest else { return }
        cpuUtilizationLabel.stringValue = percent(sample.cpuUtilization)
        gpuUtilizationLabel.stringValue = percent(sample.gpuUtilization)
        cpuTemperatureLabel.stringValue = temperature(sample.cpuTemperatureC)
        gpuTemperatureLabel.stringValue = temperature(sample.gpuTemperatureC)
    }

    private func percent(_ ratio: Double) -> String {
        String(format: "%2d%%", Int((ratio * 100).rounded()))
    }

    private func temperature(_ value: Double?) -> String {
        guard let value else { return "—°" }
        return String(format: "%2d°", Int(value.rounded()))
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
