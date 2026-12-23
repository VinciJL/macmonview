import SwiftUI

struct StatusItemLabel: View {
    let sample: SamplePoint?

    var body: some View {
        Text(statusText)
            .font(.system(.caption, design: .monospaced).weight(.semibold))
            .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var statusText: String {
        guard let sample else { return "CPU — —  GPU — —" }
        return "CPU \(formatPercent(sample.cpuUtilization)) \(formatTemperature(sample.cpuTemperatureC))  GPU \(formatPercent(sample.gpuUtilization)) \(formatTemperature(sample.gpuTemperatureC))"
    }

    private var accessibilityText: String {
        guard let sample else { return "MacMonView, collecting system metrics" }
        return "CPU \(formatPercent(sample.cpuUtilization)), \(formatTemperature(sample.cpuTemperatureC)); GPU \(formatPercent(sample.gpuUtilization)), \(formatTemperature(sample.gpuTemperatureC))"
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
