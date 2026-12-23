import AppKit

struct StatusItemReadings: Equatable {
    static let itemWidth: CGFloat = 88
    private static let imageSize = NSSize(width: 78, height: 22)

    private struct Row: Equatable {
        let chip: String
        let utilization: String
        let temperature: String

        var accessibilityText: String {
            "\(chip) \(utilization), \(temperature)"
        }
    }

    private let cpu: Row
    private let gpu: Row

    init(sample: SamplePoint?) {
        cpu = Row(chip: "CPU", utilization: formatPercent(sample?.cpuUtilization), temperature: formatTemperature(sample?.cpuTemperatureC))
        gpu = Row(chip: "GPU", utilization: formatPercent(sample?.gpuUtilization), temperature: formatTemperature(sample?.gpuTemperatureC))
    }

    var accessibilityLabel: String {
        "\(cpu.accessibilityText); \(gpu.accessibilityText)"
    }

    @MainActor
    func makeImage() -> NSImage {
        // A template image lets the system tint the readings without adding subviews to the status button.
        let chipFont = NSFont.monospacedSystemFont(ofSize: 9.5, weight: .semibold)
        let readingFont = NSFont.monospacedSystemFont(ofSize: 9.5, weight: .medium)
        let image = NSImage(size: Self.imageSize, flipped: true) { _ in
            func draw(_ text: String, font: NSFont, centerX: CGFloat, centerY: CGFloat) {
                let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
                let string = text as NSString
                let size = string.size(withAttributes: attributes)
                string.draw(at: NSPoint(x: centerX - size.width / 2, y: centerY - size.height / 2),
                            withAttributes: attributes)
            }

            for (row, centerY) in [(cpu, CGFloat(5.5)), (gpu, CGFloat(16.5))] {
                draw(row.chip, font: chipFont, centerX: 11, centerY: centerY)
                draw(row.utilization, font: readingFont, centerX: 36, centerY: centerY)
                draw(row.temperature, font: readingFont, centerX: 64, centerY: centerY)
            }
            return true
        }
        image.isTemplate = true
        return image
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
