import SwiftUI

struct StatusItemLabel: View {
    let sample: SamplePoint?

    var body: some View {
        HStack(spacing: 7) {
            metric("CPU", temperature: sample?.cpuTemperatureC, utilization: sample?.cpuUtilization)
            Text("·").foregroundStyle(.secondary)
            metric("GPU", temperature: sample?.gpuTemperatureC, utilization: sample?.gpuUtilization)
        }
        .font(.system(.caption, design: .monospaced))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let sample else { return "MacMonView, collecting system metrics" }
        return "CPU \(formatTemperature(sample.cpuTemperatureC)), \(formatPercent(sample.cpuUtilization)); GPU \(formatTemperature(sample.gpuTemperatureC)), \(formatPercent(sample.gpuUtilization))"
    }

    private func metric(_ name: String, temperature: Double?, utilization: Double?) -> some View {
        HStack(spacing: 3) {
            Text(name).fontWeight(.semibold)
            Text(formatTemperature(temperature))
            Text(formatPercent(utilization))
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
