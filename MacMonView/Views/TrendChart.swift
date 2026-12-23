import Charts
import SwiftUI

struct TrendChart: View {
    let samples: [SamplePoint]
    let metric: Metric

    enum Metric {
        case temperature
        case utilization
    }

    var body: some View {
        Chart {
            ForEach(Array(samples.enumerated()), id: \.element.id) { index, point in
                if let value = value(point, cpu: true) {
                    LineMark(x: .value("Time", index), y: .value(metric == .temperature ? "°C" : "%", scaled(value)), series: .value("Segment", "CPU-\(segment(index, cpu: true))"))
                        .foregroundStyle(by: .value("Chip", "CPU"))
                    if isIsolated(index, cpu: true) {
                        PointMark(x: .value("Time", index), y: .value(metric == .temperature ? "°C" : "%", scaled(value)))
                            .foregroundStyle(by: .value("Chip", "CPU"))
                    }
                }
                if let value = value(point, cpu: false) {
                    LineMark(x: .value("Time", index), y: .value(metric == .temperature ? "°C" : "%", scaled(value)), series: .value("Segment", "GPU-\(segment(index, cpu: false))"))
                        .foregroundStyle(by: .value("Chip", "GPU"))
                    if isIsolated(index, cpu: false) {
                        PointMark(x: .value("Time", index), y: .value(metric == .temperature ? "°C" : "%", scaled(value)))
                            .foregroundStyle(by: .value("Chip", "GPU"))
                    }
                }
            }
        }
        .chartYScale(domain: utilizationDomain)
        .chartForegroundStyleScale(["CPU": Color.orange, "GPU": Color.blue])
        .chartLegend(position: .bottom, alignment: .leading)
        .chartXAxis(.hidden)
        .frame(height: 92)
    }

    private func value(_ point: SamplePoint, cpu: Bool) -> Double? {
        switch metric {
        case .temperature: cpu ? point.cpuTemperatureC : point.gpuTemperatureC
        case .utilization: (cpu ? point.cpuUtilization : point.gpuUtilization) * 100
        }
    }

    private func scaled(_ value: Double) -> Double { metric == .utilization ? value : value }

    private var utilizationDomain: ClosedRange<Double> {
        metric == .utilization ? 0...100 : temperatureDomain
    }

    private var temperatureDomain: ClosedRange<Double> {
        let values = samples.compactMap { value($0, cpu: true) } + samples.compactMap { value($0, cpu: false) }
        guard let minimum = values.min(), let maximum = values.max() else { return 0...100 }
        let padding = max((maximum - minimum) * 0.12, 1)
        return (minimum - padding)...(maximum + padding)
    }

    private func segment(_ index: Int, cpu: Bool) -> Int {
        var result = 0
        for position in 0...index where value(samples[position], cpu: cpu) == nil { result += 1 }
        return result
    }

    private func isIsolated(_ index: Int, cpu: Bool) -> Bool {
        let previousMissing = index == 0 || value(samples[index - 1], cpu: cpu) == nil
        let nextMissing = index == samples.count - 1 || value(samples[index + 1], cpu: cpu) == nil
        return previousMissing && nextMissing
    }
}
