//
//  ScreenRecorderManager.swift
//  SCRFIN
//
//  Screen Recorder - Recording State Manager
//

import Foundation
import ReplayKit
import Combine

@MainActor
final class ScreenRecorderManager: ObservableObject {
    static let shared = ScreenRecorderManager()
    
    // MARK: - Published Properties
    
    @Published var recordingState: RecordingState = .idle
    @Published var recordingDuration: TimeInterval = 0
    @Published var isMicrophoneEnabled: Bool {
        didSet {
            saveSetting(isMicrophoneEnabled, forKey: Constants.UserDefaultsKeys.isMicrophoneEnabled)
        }
    }
    @Published var recordingQuality: RecordingQuality {
        didSet {
            saveSetting(recordingQuality.rawValue, forKey: Constants.UserDefaultsKeys.recordingQuality)
        }
    }
    @Published var autoSaveToPhotos: Bool {
        didSet {
            saveSetting(autoSaveToPhotos, forKey: Constants.UserDefaultsKeys.autoSaveToPhotos)
        }
    }
    
    // MARK: - Private Properties
    
    private var durationTimer: Timer?
    private var recordingStartTime: Date?
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults: UserDefaults?
    
    // MARK: - Constants
    
    let broadcastExtensionBundleId = Constants.broadcastExtensionBundleId
    let appGroupIdentifier = Constants.appGroupIdentifier
    
    // MARK: - Initialization
    
    private init() {
        // Initialize UserDefaults with App Group
        userDefaults = UserDefaults(suiteName: Constants.appGroupIdentifier)
        
        // Load saved settings
        isMicrophoneEnabled = userDefaults?.bool(forKey: Constants.UserDefaultsKeys.isMicrophoneEnabled) ?? true
        autoSaveToPhotos = userDefaults?.bool(forKey: Constants.UserDefaultsKeys.autoSaveToPhotos) ?? true
        
        if let qualityRaw = userDefaults?.string(forKey: Constants.UserDefaultsKeys.recordingQuality),
           let quality = RecordingQuality(rawValue: qualityRaw) {
            recordingQuality = quality
        } else {
            recordingQuality = .high
        }
        
        setupDarwinNotifications()
        logInfo("ScreenRecorderManager initialized")
    }
    
    // MARK: - Darwin Notifications (Inter-process Communication)
    
    private func setupDarwinNotifications() {
        // Listen for recording started notification from Extension
        let startedName = Constants.recordingStartedNotification as CFString
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let manager = Unmanaged<ScreenRecorderManager>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    manager.handleRecordingStarted()
                }
            },
            startedName,
            nil,
            .deliverImmediately
        )
        
        // Listen for recording stopped notification from Extension
        let stoppedName = Constants.recordingStoppedNotification as CFString
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let manager = Unmanaged<ScreenRecorderManager>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    manager.handleRecordingStopped()
                }
            },
            stoppedName,
            nil,
            .deliverImmediately
        )
        
        logInfo("Darwin notifications configured")
    }
    
    // MARK: - Recording State Handlers
    
    private func handleRecordingStarted() {
        logInfo("📹 Recording started (Darwin notification)")
        recordingState = .recording
        recordingStartTime = Date()
        startDurationTimer()
        HapticManager.shared.recordingStarted()
    }
    
    private func handleRecordingStopped() {
        logInfo("📹 Recording stopped (Darwin notification)")
        stopDurationTimer()
        recordingState = .processing
        
        // After a short delay, process the new recording
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self else { return }
            
            self.recordingState = .idle
            self.recordingDuration = 0
            HapticManager.shared.recordingStopped()
            
            // Check for pending photos save and save if enabled
            if self.autoSaveToPhotos {
                self.processPendingPhotosSave()
            }
            
            // Notify RecordingsManager to refresh
            NotificationCenter.default.post(name: .recordingsDidUpdate, object: nil)
        }
    }
    
    // MARK: - Auto-save to Photos
    
    private func processPendingPhotosSave() {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier
        ) else { return }
        
        let markerURL = containerURL.appendingPathComponent("pending_photos_save.txt")
        
        guard FileManager.default.fileExists(atPath: markerURL.path),
              let videoPath = try? String(contentsOf: markerURL, encoding: .utf8),
              !videoPath.isEmpty else {
            return
        }
        
        let videoURL = URL(fileURLWithPath: videoPath)
        
        guard FileManager.default.fileExists(atPath: videoURL.path) else {
            logWarning("Pending video file not found: \(videoPath)")
            try? FileManager.default.removeItem(at: markerURL)
            return
        }
        
        logInfo("Auto-saving to Photos: \(videoURL.lastPathComponent)")
        
        Task {
            do {
                try await RecordingsManager.shared.saveToPhotos(
                    Recording(url: videoURL)
                )
                logSuccess("Auto-saved to Photos: \(videoURL.lastPathComponent)")
                
                // Remove marker file
                try? FileManager.default.removeItem(at: markerURL)
            } catch {
                logError("Auto-save to Photos failed: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Duration Timer
    
    private func startDurationTimer() {
        durationTimer?.invalidate()
        durationTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self, let startTime = self.recordingStartTime else { return }
                self.recordingDuration = Date().timeIntervalSince(startTime)
            }
        }
    }
    
    private func stopDurationTimer() {
        durationTimer?.invalidate()
        durationTimer = nil
        recordingStartTime = nil
    }
    
    // MARK: - Settings Persistence
    
    private func saveSetting<T>(_ value: T, forKey key: String) {
        userDefaults?.set(value, forKey: key)
        logInfo("Setting saved: \(key) = \(value)")
    }
    
    // MARK: - Public Methods
    
    func checkRecordingAvailability() -> Bool {
        return RPScreenRecorder.shared().isAvailable
    }
    
    func resetState() {
        recordingState = .idle
        recordingDuration = 0
        stopDurationTimer()
    }
    
    func setError(_ message: String) {
        recordingState = .error(message)
        HapticManager.shared.errorOccurred()
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let recordingsDidUpdate = Notification.Name("recordingsDidUpdate")
}
