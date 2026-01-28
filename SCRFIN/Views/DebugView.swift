//
//  DebugView.swift
//  SCRFIN
//
//  Screen Recorder - Backstage Debug Console
//

import SwiftUI
import ReplayKit
import Photos
import AVFoundation

struct DebugView: View {
    @Environment(\.presentationMode) var presentationMode
    
    @State private var appGroupStatus: String = "Checking..."
    @State private var containerPath: String = ""
    @State private var recordingsInFolder: [String] = []
    @State private var extensionStatus: String = "Unknown"
    @State private var photosPermission: String = "Checking..."
    @State private var microphonePermission: String = "Checking..."
    @State private var screenRecordingAvailable: String = "Checking..."
    @State private var logs: [DebugLogger.LogEntry] = []
    @State private var shareItem: ShareableURL?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Dark backstage background
                Color.cinemaBlack.ignoresSafeArea()
                
                List {
                    // App Group Status
                    appGroupSection
                    
                    // Recordings Files
                    recordingsFilesSection
                    
                    // Extension Status
                    extensionStatusSection
                    
                    // Permissions
                    permissionsSection
                    
                    // System Info
                    systemInfoSection
                    
                    // Logs
                    logsSection
                    
                    // Actions
                    actionsSection
                }
                .listStyle(InsetGroupedListStyle())
                .onAppear {
                    UITableView.appearance().backgroundColor = .clear
                }
            }
            .navigationTitle("Backstage")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaGold)
                }
            }
            .onAppear {
                refreshAll()
            }
            .shareSheet(item: $shareItem)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - App Group Section
    
    private var appGroupSection: some View {
        Section {
            debugRow(title: "App Group ID", value: Constants.appGroupIdentifier)
            debugRow(title: "Status", value: appGroupStatus, isStatus: true)
            
            if !containerPath.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Container Path")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                    
                    Text(containerPath)
                        .font(.cinemaMono(9, weight: .regular))
                        .foregroundColor(.cinemaGold)
                        .lineLimit(3)
                }
                .listRowBackground(Color.cinemaSurface)
            }
        } header: {
            sectionHeader(title: "APP GROUP", icon: "folder.fill")
        }
    }
    
    // MARK: - Recordings Files Section
    
    private var recordingsFilesSection: some View {
        Section {
            debugRow(title: "Film Reels Count", value: "\(recordingsInFolder.count)")
            
            if recordingsInFolder.isEmpty {
                Text("No recordings found")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .listRowBackground(Color.cinemaSurface)
            } else {
                ForEach(recordingsInFolder.prefix(10), id: \.self) { file in
                    HStack(spacing: 8) {
                        Image(systemName: "film")
                            .font(.system(size: 12))
                            .foregroundColor(.cinemaGold)
                        
                        Text(file)
                            .font(.cinemaMono(10, weight: .regular))
                            .foregroundColor(.cinemaTextPrimary)
                            .lineLimit(1)
                    }
                    .listRowBackground(Color.cinemaSurface)
                }
                
                if recordingsInFolder.count > 10 {
                    Text("... and \(recordingsInFolder.count - 10) more")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                        .italic()
                        .listRowBackground(Color.cinemaSurface)
                }
            }
        } header: {
            sectionHeader(title: "FILM ARCHIVE", icon: "film.stack.fill")
        }
    }
    
    // MARK: - Extension Status Section
    
    private var extensionStatusSection: some View {
        Section {
            debugRow(title: "Extension Bundle ID", value: Constants.broadcastExtensionBundleId)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Last Extension Status")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                
                Text(extensionStatus)
                    .font(.cinemaMono(10, weight: .regular))
                    .foregroundColor(extensionStatus.contains("SUCCESS") ? .cinemaSuccess : .cinemaTextPrimary)
                    .lineLimit(5)
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "BROADCAST EXTENSION", icon: "antenna.radiowaves.left.and.right")
        }
    }
    
    // MARK: - Permissions Section
    
    private var permissionsSection: some View {
        Section {
            debugRow(title: "Photo Library", value: photosPermission, isStatus: true)
            debugRow(title: "Microphone", value: microphonePermission, isStatus: true)
            debugRow(title: "Screen Recording", value: screenRecordingAvailable, isStatus: true)
        } header: {
            sectionHeader(title: "PERMISSIONS", icon: "checkmark.shield.fill")
        }
    }
    
    // MARK: - System Info Section
    
    private var systemInfoSection: some View {
        Section {
            debugRow(title: "iOS Version", value: UIDevice.current.systemVersion)
            debugRow(title: "Device", value: UIDevice.current.model)
            debugRow(title: "App Version", value: appVersion)
            debugRow(title: "Build", value: buildNumber)
        } header: {
            sectionHeader(title: "SYSTEM", icon: "gear")
        }
    }
    
    // MARK: - Logs Section
    
    private var logsSection: some View {
        Section {
            if logs.isEmpty {
                Text("No logs available")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .listRowBackground(Color.cinemaSurface)
            } else {
                ForEach(logs.suffix(20).reversed()) { log in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(log.formattedTimestamp)
                            .font(.cinemaMono(8, weight: .regular))
                            .foregroundColor(.cinemaTextSecondary)
                        
                        Text("\(log.category.rawValue) \(log.message)")
                            .font(.cinemaMono(10, weight: .regular))
                            .foregroundColor(logColor(for: log.category))
                            .lineLimit(2)
                    }
                    .listRowBackground(Color.cinemaSurface)
                }
            }
        } header: {
            sectionHeader(title: "PRODUCTION LOGS", icon: "doc.text.fill")
        }
    }
    
    // MARK: - Actions Section
    
    private var actionsSection: some View {
        Section {
            Button(action: refreshAll) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.cinemaGold)
                    Text("Refresh All")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaGold)
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
            Button(action: exportLogs) {
                HStack(spacing: 12) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.cinemaGold)
                    Text("Export Logs")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaGold)
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
            Button(action: {
                DebugLogger.shared.clearLogs()
                logs = []
                HapticManager.shared.success()
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "trash")
                        .foregroundColor(.cinemaError)
                    Text("Clear Logs")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaError)
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "ACTIONS", icon: "wrench.and.screwdriver.fill")
        }
    }
    
    // MARK: - Helper Views
    
    private func sectionHeader(title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "star.fill")
                .font(.system(size: 6))
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(title)
            Image(systemName: "star.fill")
                .font(.system(size: 6))
        }
        .font(.cinemaMono(10, weight: .bold))
        .foregroundColor(.cinemaGold)
    }
    
    private func debugRow(title: String, value: String, isStatus: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.cinemaCaption)
                .foregroundColor(.cinemaTextSecondary)
            
            Spacer()
            
            Text(value)
                .font(.cinemaMono(11, weight: .regular))
                .foregroundColor(isStatus ? statusColor(for: value) : .cinemaTextPrimary)
                .lineLimit(1)
        }
        .listRowBackground(Color.cinemaSurface)
    }
    
    private func statusColor(for value: String) -> Color {
        let lowercased = value.lowercased()
        if lowercased.contains("available") || lowercased.contains("granted") || 
           lowercased.contains("authorized") || lowercased.contains("success") ||
           lowercased.contains("✅") {
            return .cinemaSuccess
        } else if lowercased.contains("denied") || lowercased.contains("error") ||
                  lowercased.contains("not available") || lowercased.contains("❌") {
            return .cinemaError
        }
        return .cinemaWarning
    }
    
    private func logColor(for category: DebugLogger.LogEntry.Category) -> Color {
        switch category {
        case .info: return .cinemaTextPrimary
        case .success: return .cinemaSuccess
        case .warning: return .cinemaWarning
        case .error: return .cinemaError
        case .system, .recording: return .cinemaGold
        }
    }
    
    // MARK: - Data Loading
    
    private func refreshAll() {
        checkAppGroup()
        checkPermissions()
        loadLogs()
        HapticManager.shared.lightImpact()
    }
    
    private func checkAppGroup() {
        if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier
        ) {
            appGroupStatus = "✅ AVAILABLE"
            containerPath = containerURL.path
            
            let recordingsURL = containerURL.appendingPathComponent(Constants.recordingsFolderName)
            if FileManager.default.fileExists(atPath: recordingsURL.path) {
                if let files = try? FileManager.default.contentsOfDirectory(at: recordingsURL, includingPropertiesForKeys: [.fileSizeKey]) {
                    recordingsInFolder = files
                        .filter { $0.pathExtension.lowercased() == "mp4" }
                        .map { file in
                            let size = file.fileSize ?? 0
                            return "\(file.lastPathComponent) (\(size.fileSizeFormatted))"
                        }
                }
            }
            
            let statusURL = containerURL.appendingPathComponent(Constants.extensionStatusFileName)
            if let content = try? String(contentsOf: statusURL, encoding: .utf8) {
                extensionStatus = content
            } else {
                extensionStatus = "No status file found"
            }
            
        } else {
            appGroupStatus = "❌ NOT AVAILABLE"
            containerPath = ""
            recordingsInFolder = []
            extensionStatus = "Cannot access App Group"
        }
    }
    
    private func checkPermissions() {
        let photoStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch photoStatus {
        case .authorized: photosPermission = "✅ AUTHORIZED"
        case .limited: photosPermission = "⚠️ LIMITED"
        case .denied: photosPermission = "❌ DENIED"
        case .notDetermined: photosPermission = "⏳ NOT DETERMINED"
        case .restricted: photosPermission = "🚫 RESTRICTED"
        @unknown default: photosPermission = "❓ UNKNOWN"
        }
        
        let micStatus = AVAudioSession.sharedInstance().recordPermission
        switch micStatus {
        case .granted: microphonePermission = "✅ GRANTED"
        case .denied: microphonePermission = "❌ DENIED"
        case .undetermined: microphonePermission = "⏳ UNDETERMINED"
        @unknown default: microphonePermission = "❓ UNKNOWN"
        }
        
        screenRecordingAvailable = RPScreenRecorder.shared().isAvailable ? "✅ AVAILABLE" : "❌ NOT AVAILABLE"
    }
    
    private func loadLogs() {
        logs = DebugLogger.shared.getAllLogs()
    }
    
    private func exportLogs() {
        let logsText = DebugLogger.shared.exportLogs()
        let fileName = "SCRFIN_logs_\(Date().fileNameFormatted).txt"
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        do {
            try logsText.write(to: tempURL, atomically: true, encoding: .utf8)
            shareItem = ShareableURL(url: tempURL)
        } catch {
            logError("Failed to export logs: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Helpers
    
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

// MARK: - Preview

#if DEBUG
struct DebugView_Previews: PreviewProvider {
    static var previews: some View {
        DebugView()
            .preferredColorScheme(.dark)
    }
}
#endif
