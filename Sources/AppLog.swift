import OSLog

enum AppLog {
    static func info(_ category: String, _ message: String) {
        Logger(subsystem: "com.marcusfei.InspectShooter", category: category).info("\(message)")
    }

    static func error(_ category: String, _ message: String) {
        Logger(subsystem: "com.marcusfei.InspectShooter", category: category).error("\(message)")
    }
}
