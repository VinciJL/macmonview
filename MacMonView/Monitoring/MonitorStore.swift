import Foundation
import Observation

enum SamplingState: Equatable {
    case starting
    case running
    case interrupted(String)
}

struct SamplePoint: Identifiable, Equatable {
    let id = UUID()
    let receivedAt: ContinuousClock.Instant
    let cpuTemperatureC: Double?
    let gpuTemperatureC: Double?
    let cpuPowerW: Double?
    let gpuPowerW: Double?
    let cpuUtilization: Double
    let gpuUtilization: Double
}

@MainActor
@Observable
final class MonitorStore {
    private(set) var state: SamplingState = .starting
    @ObservationIgnored var onLatestSampleChanged: ((SamplePoint?) -> Void)?
    private(set) var latest: SamplePoint? {
        didSet {
            onLatestSampleChanged?(latest)
        }
    }
    private(set) var samples: [SamplePoint] = []

    func receive(_ sample: MacmonSample, at instant: ContinuousClock.Instant = .now) {
        let point = SamplePoint(
            receivedAt: instant,
            cpuTemperatureC: sample.cpuTemperatureC,
            gpuTemperatureC: sample.gpuTemperatureC,
            cpuPowerW: sample.cpuPowerW,
            gpuPowerW: sample.gpuPowerW,
            cpuUtilization: sample.cpuActiveRatio,
            gpuUtilization: sample.gpuActiveRatio
        )
        latest = point
        samples.append(point)
        let cutoff = instant - .seconds(60)
        samples.removeAll { $0.receivedAt < cutoff }
        state = .running
    }

    func markInterrupted(_ reason: String) {
        latest = nil
        state = .interrupted(reason)
    }

    func markStarting() {
        latest = nil
        state = .starting
    }
}
