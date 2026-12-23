import SwiftUI

struct MonitorPanel: View {
    @Bindable var store: MonitorStore
    @Binding var samplingIntervalMilliseconds: Int
    @Binding var showUtilization: Bool
    @Binding var showTemperature: Bool
    @Binding var showPower: Bool
    let setSamplingInterval: (Int) -> Void
    let displayOptionsChanged: () -> Void
    let checkForUpdates: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("MacMonView").font(.headline)
                Spacer()
                Label(stateText, systemImage: stateSymbol)
                    .font(.caption)
                    .foregroundStyle(stateColor)
            }
            currentValues
            VStack(alignment: .leading, spacing: 6) {
                Text("Menu bar items").font(.subheadline.weight(.medium))
                HStack(spacing: 12) {
                    Toggle("Usage", isOn: $showUtilization)
                    Toggle("Temp", isOn: $showTemperature)
                    Toggle("Power", isOn: $showPower)
                }
                .font(.caption)
                .toggleStyle(.checkbox)
                .onChange(of: showUtilization) { _, _ in displayOptionsChanged() }
                .onChange(of: showTemperature) { _, _ in displayOptionsChanged() }
                .onChange(of: showPower) { _, _ in displayOptionsChanged() }
            }
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Temperature").font(.subheadline.weight(.medium))
                    TrendChart(samples: store.samples, metric: .temperature)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Usage").font(.subheadline.weight(.medium))
                    TrendChart(samples: store.samples, metric: .utilization)
                }
            }
            HStack {
                Picker("Refresh", selection: $samplingIntervalMilliseconds) {
                    ForEach(SamplingInterval.allCases, id: \.rawValue) { interval in
                        Text(interval.title).tag(interval.rawValue)
                    }
                }
                .labelsHidden()
                .onChange(of: samplingIntervalMilliseconds) { _, value in
                    setSamplingInterval(value)
                }
                if store.latest != nil {
                    Text("Updated just now")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Quit MacMonView", action: quit)
                    .keyboardShortcut("q", modifiers: .command)
            }
            HStack {
                Button("Check for Updates…", action: checkForUpdates)
                Spacer()
                Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(width: 340)
    }

    private var currentValues: some View {
        Grid(alignment: .leading, horizontalSpacing: 22, verticalSpacing: 5) {
            GridRow {
                Text("Device").foregroundStyle(.secondary)
                Text("Temperature").foregroundStyle(.secondary)
                Text("Usage").foregroundStyle(.secondary)
                Text("Power").foregroundStyle(.secondary)
            }.font(.caption)
            row("CPU", temperature: store.latest?.cpuTemperatureC, utilization: store.latest?.cpuUtilization, power: store.latest?.cpuPowerW)
            row("GPU", temperature: store.latest?.gpuTemperatureC, utilization: store.latest?.gpuUtilization, power: store.latest?.gpuPowerW)
        }
        .font(.system(.body, design: .monospaced))
    }

    private func row(_ name: String, temperature: Double?, utilization: Double?, power: Double?) -> some View {
        GridRow {
            Text(name).fontWeight(.semibold)
            Text(formatTemperature(temperature) + (temperature == nil ? "" : "C"))
            Text(formatPercent(utilization))
            Text(formatPower(power))
        }
    }

    private var stateText: String {
        switch store.state {
        case .starting: "Starting"
        case .running: "Collecting"
        case .interrupted: "Reconnecting"
        }
    }

    private var stateSymbol: String {
        switch store.state {
        case .starting: "hourglass"
        case .running: "checkmark.circle.fill"
        case .interrupted: "arrow.clockwise.circle"
        }
    }

    private var stateColor: Color {
        switch store.state {
        case .starting: .secondary
        case .running: .green
        case .interrupted: .orange
        }
    }
}
