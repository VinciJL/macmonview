import Foundation

struct MacmonSample: Decodable, Equatable {
    let timestamp: String?
    let cpuActiveRatio: Double
    let gpuActiveRatio: Double
    let cpuTemperatureC: Double?
    let gpuTemperatureC: Double?
    let cpuPowerW: Double?
    let gpuPowerW: Double?

    private enum CodingKeys: String, CodingKey {
        case timestamp
        case cpuActiveRatio = "cpu_active_ratio"
        case gpuActiveRatio = "gpu_active_ratio"
        case cpuPowerW = "cpu_power"
        case gpuPowerW = "gpu_power"
        case temp
    }

    private enum TemperatureKeys: String, CodingKey {
        case cpuTemperatureC = "cpu_temp_avg"
        case gpuTemperatureC = "gpu_temp_avg"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        timestamp = try container.decodeIfPresent(String.self, forKey: .timestamp)
        cpuActiveRatio = try Self.validRatio(container.decode(Double.self, forKey: .cpuActiveRatio))
        gpuActiveRatio = try Self.validRatio(container.decode(Double.self, forKey: .gpuActiveRatio))
        cpuPowerW = Self.validPower(try container.decodeIfPresent(Double.self, forKey: .cpuPowerW))
        gpuPowerW = Self.validPower(try container.decodeIfPresent(Double.self, forKey: .gpuPowerW))

        let temperatures = try container.nestedContainer(keyedBy: TemperatureKeys.self, forKey: .temp)
        cpuTemperatureC = try Self.validTemperature(temperatures.decodeIfPresent(Double.self, forKey: .cpuTemperatureC))
        gpuTemperatureC = try Self.validTemperature(temperatures.decodeIfPresent(Double.self, forKey: .gpuTemperatureC))
    }

    private static func validRatio(_ value: Double) throws -> Double {
        guard value.isFinite, (0...1).contains(value) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Usage ratio must be between 0 and 1."))
        }
        return value
    }

    private static func validTemperature(_ value: Double?) throws -> Double? {
        guard let value else { return nil }
        guard value.isFinite, (-20...150).contains(value) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Temperature is outside the supported range."))
        }
        return value
    }

    private static func validPower(_ value: Double?) -> Double? {
        guard let value, value.isFinite, (0...1_000).contains(value) else { return nil }
        return value
    }
}
