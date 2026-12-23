import Foundation

enum SamplingInterval: Int, CaseIterable {
    case fastest = 250
    case normal = 500
    case oneSecond = 1_000
    case twoSeconds = 2_000

    static let preferenceKey = "samplingIntervalMilliseconds"

    static var saved: Self {
        Self(rawValue: UserDefaults.standard.integer(forKey: preferenceKey)) ?? .normal
    }

    var title: String {
        switch self {
        case .fastest: "0.25 sec"
        case .normal: "0.5 sec"
        case .oneSecond: "1 sec"
        case .twoSeconds: "2 sec"
        }
    }
}
