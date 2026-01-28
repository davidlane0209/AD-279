//
//  DebugLogger.swift
//  SCRFIN
//
//  Screen Recorder - Debug Logger
//

import Foundation

final class DebugLogger {
    static let shared = DebugLogger()
    
    private var logs: [LogEntry] = []
    private let maxLogs = 500
    private let dateFormatter: DateFormatter
    
    private init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "HH:mm:ss.SSS"
    }
    
    // MARK: - Log Entry
    
    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp: Date
        let category: Category
        let message: String
        let file: String
        let function: String
        let line: Int
        
        enum Category: String {
            case info = "ℹ️"
            case success = "✅"
            case warning = "⚠️"
            case error = "❌"
            case system = "🔧"
            case recording = "🎬"
        }
        
        var formattedTimestamp: String {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm:ss.SSS"
            return formatter.string(from: timestamp)
        }
        
        var formattedMessage: String {
            "[\(formattedTimestamp)] \(category.rawValue) \(message)"
        }
    }
    
    // MARK: - Logging Methods
    
    func log(
        _ message: String,
        category: LogEntry.Category = .info,
        file: String = #file,
        function: String = #function,
        line: Int = #line
    ) {
        let entry = LogEntry(
            timestamp: Date(),
            category: category,
            message: message,
            file: (file as NSString).lastPathComponent,
            function: function,
            line: line
        )
        
        logs.append(entry)
        
        // Keep only recent logs
        if logs.count > maxLogs {
            logs.removeFirst(logs.count - maxLogs)
        }
        
        #if DEBUG
        print(entry.formattedMessage)
        #endif
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .info, file: file, function: function, line: line)
    }
    
    func success(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .success, file: file, function: function, line: line)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .warning, file: file, function: function, line: line)
    }
    
    func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .error, file: file, function: function, line: line)
    }
    
    func system(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .system, file: file, function: function, line: line)
    }
    
    func recording(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, category: .recording, file: file, function: function, line: line)
    }
    
    // MARK: - Log Access
    
    func getAllLogs() -> [LogEntry] {
        return logs
    }
    
    func getRecentLogs(count: Int = 100) -> [LogEntry] {
        return Array(logs.suffix(count))
    }
    
    func clearLogs() {
        logs.removeAll()
    }
    
    func exportLogs() -> String {
        var result = "=== MAIN APP LOGS ===\n"
        result += logs.map { $0.formattedMessage }.joined(separator: "\n")
        
        // Also include extension logs
        result += "\n\n=== BROADCAST EXTENSION LOGS ===\n"
        if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier
        ) {
            let statusURL = containerURL.appendingPathComponent(Constants.extensionStatusFileName)
            if let extensionLogs = try? String(contentsOf: statusURL, encoding: .utf8) {
                result += extensionLogs
            } else {
                result += "(No extension logs found)"
            }
        } else {
            result += "(Cannot access App Group)"
        }
        
        return result
    }
    
    // MARK: - App Group Debug
    
    func logAppGroupStatus() {
        system("🔍 Checking App Group status...")
        
        if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier
        ) {
            success("App Group: AVAILABLE")
            system("Container: \(containerURL.path)")
            
            let recordingsURL = containerURL.appendingPathComponent(Constants.recordingsFolderName)
            if FileManager.default.fileExists(atPath: recordingsURL.path) {
                success("Recordings folder: EXISTS")
                
                // Count MP4 files
                if let files = try? FileManager.default.contentsOfDirectory(at: recordingsURL, includingPropertiesForKeys: nil) {
                    let mp4Files = files.filter { $0.pathExtension.lowercased() == "mp4" }
                    info("MP4 files in Recordings: \(mp4Files.count)")
                    
                    for file in mp4Files.prefix(5) {
                        let size = file.fileSize ?? 0
                        info("  📹 \(file.lastPathComponent) (\(size.fileSizeFormatted))")
                    }
                }
            } else {
                warning("Recordings folder: MISSING")
            }
            
            // Check extension status file
            let statusURL = containerURL.appendingPathComponent(Constants.extensionStatusFileName)
            if let statusContent = try? String(contentsOf: statusURL, encoding: .utf8) {
                info("Extension status: \(statusContent)")
            } else {
                warning("Extension status file: NOT FOUND")
            }
            
        } else {
            error("App Group: NOT AVAILABLE")
        }
    }
}

// MARK: - Global Logging Functions
func logInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    DebugLogger.shared.info(message, file: file, function: function, line: line)
}

func logSuccess(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    DebugLogger.shared.success(message, file: file, function: function, line: line)
}

func logWarning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    DebugLogger.shared.warning(message, file: file, function: function, line: line)
}

func logError(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    DebugLogger.shared.error(message, file: file, function: function, line: line)
}
