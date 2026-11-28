import Foundation

struct LaunchConfiguration: Equatable {
    enum Scenario: Equatable {
        case success
        case loading
        case failFirst
        case none
    }

    let scenario: Scenario
    let shouldReset: Bool

    init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        switch environment["CATINDER_SCENARIO"] {
        case "success": scenario = .success
        case "loading": scenario = .loading
        case "fail-first": scenario = .failFirst
        default: scenario = .none
        }
        shouldReset = environment["CATINDER_RESET"] == "1"
    }

    var failFirst: Bool { scenario == .failFirst }
}
