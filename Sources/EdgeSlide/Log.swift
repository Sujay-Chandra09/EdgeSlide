import Foundation

enum Log {
    static let enabled = ProcessInfo.processInfo.environment["EDGESLIDE_DEBUG"] != nil
    static func d(_ message: @autoclosure () -> String) {
        if enabled { print(message()) }
    }
}
