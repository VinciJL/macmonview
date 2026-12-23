import SwiftUI

struct StatusItemLabel: View {
    let sample: SamplePoint?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "thermometer.medium")
                .foregroundStyle(.secondary)
            metric("CPU", temperature: sample?.cpuTemperatureC, utilization: sample?.cpuUtilization)
            metric("GPU", temperature: sample?.gpuTemperatureC, utilization: sample?.gpuUtilization)
        }
        .font(.system(.caption, design: .monospaced))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let sample else { return "MacMonView, collecting system metrics" }
        return "CPU \(formatPercent(sample.cpuUtilization)), \(formatTemperature(sample.cpuTemperatureC)); GPU \(formatPercent(sample.gpuUtilization)), \(formatTemperature(sample.gpuTemperatureC))"
    }

    private func metric(_ name: String, temperature: Double?, utilization: Double?) -> some View {
        HStack(spacing: 3) {
            Text(name).fontWeight(.semibold)
            Text(formatPercent(utilization))
            Text(formatTemperature(temperature))
        }
    }
}

func formatTemperature(_ value: Double?) -> String {
    guard let value else { return "—" }
    return "\(Int(value.rounded()))°"
}

func formatPercent(_ ratio: Double?) -> String {
    guard let ratio else { return "—" }
    return "\(Int((ratio * 100).rounded()))%"
}
