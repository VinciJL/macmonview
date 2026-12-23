import SwiftUI

struct StatusItemLabel: View {
    let sample: SamplePoint?

    var body: some View {
        HStack(spacing: 10) {
            metric("CPU", utilization: sample?.cpuUtilization, temperature: sample?.cpuTemperatureC)
            metric("GPU", utilization: sample?.gpuUtilization, temperature: sample?.gpuTemperatureC)
        }
        .font(.system(.caption, design: .monospaced).weight(.medium))
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let sample else { return "MacMonView, collecting system metrics" }
        return "CPU \(formatPercent(sample.cpuUtilization)), \(formatTemperature(sample.cpuTemperatureC)); GPU \(formatPercent(sample.gpuUtilization)), \(formatTemperature(sample.gpuTemperatureC))"
    }

    private func metric(_ name: String, utilization: Double?, temperature: Double?) -> some View {
        HStack(spacing: 3) {
            Text(name).fontWeight(.semibold)
            Text(formatPercent(utilization))
                .frame(width: 35, alignment: .trailing)
            Text(formatTemperature(temperature))
                .frame(width: 29, alignment: .trailing)
        }
        .fixedSize(horizontal: true, vertical: false)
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
