import OSLog

enum AppLog {
    static func info(_ category: String, _ message: String) {
        Logger(subsystem: "com.marcusfei.Enspector", category: category).info("\(message)")
    }

    static func error(_ category: String, _ message: String) {
        Logger(subsystem: "com.marcusfei.Enspector", category: category).error("\(message)")
    }
}
