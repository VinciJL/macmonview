import AppKit

struct StatusItemDisplayOptions: Equatable {
    static let utilizationKey = "statusBarShowsUtilization"
    static let temperatureKey = "statusBarShowsTemperature"
    static let powerKey = "statusBarShowsPower"

    var utilization: Bool
    var temperature: Bool
    var power: Bool

    var metricCount: Int {
        [utilization, temperature, power].filter { $0 }.count
    }

    static var saved: Self {
        let defaults = UserDefaults.standard
        return Self(
            utilization: defaults.object(forKey: utilizationKey) as? Bool ?? true,
            temperature: defaults.object(forKey: temperatureKey) as? Bool ?? true,
            power: defaults.object(forKey: powerKey) as? Bool ?? true
        )
    }
}

struct StatusItemReadings: Equatable {
    private static let imageHeight: CGFloat = 22

    private struct Row: Equatable {
        let chip: String
        let readings: [String]

        var accessibilityText: String {
            ([chip] + readings).joined(separator: " ")
        }
    }

    private let options: StatusItemDisplayOptions
    private let cpu: Row
    private let gpu: Row

    init(sample: SamplePoint?, options: StatusItemDisplayOptions = .saved) {
        self.options = options
        cpu = Self.row(
            chip: "CPU",
            utilization: sample?.cpuUtilization,
            temperature: sample?.cpuTemperatureC,
            power: sample?.cpuPowerW,
            options: options
        )
        gpu = Self.row(
            chip: "GPU",
            utilization: sample?.gpuUtilization,
            temperature: sample?.gpuTemperatureC,
            power: sample?.gpuPowerW,
            options: options
        )
    }

    static func itemWidth(for options: StatusItemDisplayOptions) -> CGFloat {
        imageWidth(for: options) + 10
    }

    private static func imageWidth(for options: StatusItemDisplayOptions) -> CGFloat {
        28 + CGFloat(options.metricCount) * 26
    }

    private static func row(
        chip: String,
        utilization: Double?,
        temperature: Double?,
        power: Double?,
        options: StatusItemDisplayOptions
    ) -> Row {
        var values: [String] = []
        if options.utilization { values.append(formatPercent(utilization)) }
        if options.temperature { values.append(formatTemperature(temperature)) }
        if options.power { values.append(formatPower(power)) }
        return Row(chip: chip, readings: values)
    }

    var accessibilityLabel: String {
        "\(cpu.accessibilityText); \(gpu.accessibilityText)"
    }

    @MainActor
    func makeImage() -> NSImage {
        // The width depends only on selected metrics, never on the changing readings.
        let imageSize = NSSize(width: Self.imageWidth(for: options), height: Self.imageHeight)
        let chipFont = NSFont.monospacedSystemFont(ofSize: 9.5, weight: .semibold)
        let readingFont = NSFont.monospacedSystemFont(ofSize: 9.5, weight: .medium)
        let image = NSImage(size: imageSize, flipped: true) { _ in
            func draw(_ text: String, font: NSFont, centerX: CGFloat, centerY: CGFloat) {
                let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
                let string = text as NSString
                let size = string.size(withAttributes: attributes)
                string.draw(at: NSPoint(x: centerX - size.width / 2, y: centerY - size.height / 2),
                            withAttributes: attributes)
            }

            for (row, centerY) in [(cpu, CGFloat(5.5)), (gpu, CGFloat(16.5))] {
                draw(row.chip, font: chipFont, centerX: 10, centerY: centerY)
                for (index, value) in row.readings.enumerated() {
                    draw(value, font: readingFont, centerX: 35 + CGFloat(index) * 26, centerY: centerY)
                }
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

func formatPower(_ watts: Double?) -> String {
    guard let watts else { return "—" }
    if watts >= 100 {
        return "\(Int(watts.rounded()))W"
    }
    return "\(watts.formatted(.number.precision(.fractionLength(1))))W"
}
