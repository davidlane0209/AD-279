//
//  RecordingsManager.swift
//  SCRFIN
//
//  Screen Recorder - Recordings File Manager
//

import Foundation
import AVFoundation
import Photos
import UIKit

@MainActor
final class RecordingsManager: ObservableObject {
    static let shared = RecordingsManager()
    
    // MARK: - Published Properties
    
    @Published var recordings: [Recording] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // MARK: - Private Properties
    
    private let fileManager = FileManager.default
    private var thumbnailCache: [URL: UIImage] = [:]
    
    // MARK: - Computed Properties
    
    var appGroupContainerURL: URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier)
    }
    
    var recordingsDirectoryURL: URL? {
        appGroupContainerURL?.appendingPathComponent(Constants.recordingsFolderName)
    }
    
    var documentsDirectoryURL: URL? {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
    }
    
    // MARK: - Initialization
    
    private init() {
        setupRecordingsDirectory()
        setupNotifications()
        
        Task {
            await loadRecordings()
        }
    }
    
    // MARK: - Setup
    
    private func setupRecordingsDirectory() {
        guard let recordingsURL = recordingsDirectoryURL else {
            logError("Cannot access App Group container")
            return
        }
        
        if !fileManager.fileExists(atPath: recordingsURL.path) {
            do {
                try fileManager.createDirectory(at: recordingsURL, withIntermediateDirectories: true)
                logSuccess("Created Recordings directory: \(recordingsURL.path)")
            } catch {
                logError("Failed to create Recordings directory: \(error.localizedDescription)")
            }
        }
    }
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            forName: .recordingsDidUpdate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.loadRecordings()
            }
        }
    }
    
    // MARK: - Load Recordings
    
    func loadRecordings() async {
        isLoading = true
        errorMessage = nil
        
        var allRecordings: [Recording] = []
        
        // 1. Load from App Group/Recordings/
        if let recordingsURL = recordingsDirectoryURL {
            let appGroupRecordings = await loadRecordingsFromDirectory(recordingsURL)
            allRecordings.append(contentsOf: appGroupRecordings)
            logInfo("Loaded \(appGroupRecordings.count) recordings from App Group")
        }
        
        // 2. Load from Documents/
        if let documentsURL = documentsDirectoryURL {
            let documentsRecordings = await loadRecordingsFromDirectory(documentsURL)
            allRecordings.append(contentsOf: documentsRecordings)
            logInfo("Loaded \(documentsRecordings.count) recordings from Documents")
        }
        
        // Sort by date (newest first)
        allRecordings.sort { $0.createdAt > $1.createdAt }
        
        // Remove duplicates based on file name
        var seenNames = Set<String>()
        allRecordings = allRecordings.filter { recording in
            if seenNames.contains(recording.fileName) {
                return false
            }
            seenNames.insert(recording.fileName)
            return true
        }
        
        recordings = allRecordings
        isLoading = false
        
        logSuccess("Total recordings loaded: \(recordings.count)")
    }
    
    private func loadRecordingsFromDirectory(_ directoryURL: URL) async -> [Recording] {
        guard fileManager.fileExists(atPath: directoryURL.path) else {
            return []
        }
        
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: directoryURL,
                includingPropertiesForKeys: [.creationDateKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            )
            
            let mp4Files = fileURLs.filter { $0.pathExtension.lowercased() == "mp4" }
            
            var recordings: [Recording] = []
            
            for fileURL in mp4Files {
                let recording = await createRecording(from: fileURL)
                recordings.append(recording)
            }
            
            return recordings
            
        } catch {
            logError("Failed to read directory: \(error.localizedDescription)")
            return []
        }
    }
    
    private func createRecording(from url: URL) async -> Recording {
        let asset = AVAsset(url: url)
        let duration = asset.videoDuration
        
        // Get or generate thumbnail
        let thumbnail: UIImage?
        if let cached = thumbnailCache[url] {
            thumbnail = cached
        } else {
            thumbnail = await asset.generateThumbnail()
            if let thumbnail = thumbnail {
                thumbnailCache[url] = thumbnail
            }
        }
        
        return Recording(
            url: url,
            duration: duration,
            thumbnail: thumbnail
        )
    }
    
    // MARK: - Delete Recording
    
    func deleteRecording(_ recording: Recording) async throws {
        do {
            try fileManager.removeItem(at: recording.url)
            
            // Remove from cache
            thumbnailCache.removeValue(forKey: recording.url)
            
            // Remove from list
            recordings.removeAll { $0.id == recording.id }
            
            logSuccess("Deleted recording: \(recording.fileName)")
            HapticManager.shared.deleteAction()
            
        } catch {
            logError("Failed to delete recording: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Rename Recording
    
    func renameRecording(_ recording: Recording, to newName: String) async throws {
        let newFileName = newName.hasSuffix(".mp4") ? newName : "\(newName).mp4"
        let newURL = recording.url.deletingLastPathComponent().appendingPathComponent(newFileName)
        
        guard !fileManager.fileExists(atPath: newURL.path) else {
            throw RecordingError.fileAlreadyExists
        }
        
        do {
            try fileManager.moveItem(at: recording.url, to: newURL)
            
            // Update cache
            if let thumbnail = thumbnailCache[recording.url] {
                thumbnailCache.removeValue(forKey: recording.url)
                thumbnailCache[newURL] = thumbnail
            }
            
            // Update list
            if let index = recordings.firstIndex(where: { $0.id == recording.id }) {
                recordings[index] = Recording(
                    id: recording.id,
                    url: newURL,
                    fileName: newFileName,
                    createdAt: recording.createdAt,
                    duration: recording.duration,
                    fileSize: recording.fileSize,
                    thumbnail: recording.thumbnail
                )
            }
            
            logSuccess("Renamed recording to: \(newFileName)")
            HapticManager.shared.success()
            
        } catch {
            logError("Failed to rename recording: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Duplicate Recording
    
    func duplicateRecording(_ recording: Recording) async throws {
        let baseName = (recording.fileName as NSString).deletingPathExtension
        let newName = "\(baseName)_copy_\(Date().fileNameFormatted).mp4"
        let newURL = recording.url.deletingLastPathComponent().appendingPathComponent(newName)
        
        do {
            try fileManager.copyItem(at: recording.url, to: newURL)
            
            // Reload to include the new file
            await loadRecordings()
            
            logSuccess("Duplicated recording: \(newName)")
            HapticManager.shared.success()
            
        } catch {
            logError("Failed to duplicate recording: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Save to Photos
    
    func saveToPhotos(_ recording: Recording) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        
        guard status == .authorized || status == .limited else {
            throw RecordingError.photoLibraryAccessDenied
        }
        
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: recording.url)
        }
        
        logSuccess("Saved to Photos: \(recording.fileName)")
        HapticManager.shared.success()
    }
    
    // MARK: - Get Recording URL for Sharing
    
    func getShareURL(for recording: Recording) -> URL {
        return recording.url
    }
    
    // MARK: - Refresh Thumbnail
    
    func refreshThumbnail(for recording: Recording) async {
        let asset = AVAsset(url: recording.url)
        if let thumbnail = await asset.generateThumbnail() {
            thumbnailCache[recording.url] = thumbnail
            
            if let index = recordings.firstIndex(where: { $0.id == recording.id }) {
                recordings[index].thumbnail = thumbnail
            }
        }
    }
    
    // MARK: - Storage Info
    
    var totalRecordingsSize: Int64 {
        recordings.reduce(0) { $0 + $1.fileSize }
    }
    
    var totalRecordingsSizeFormatted: String {
        totalRecordingsSize.fileSizeFormatted
    }
}

// MARK: - Recording Errors

enum RecordingError: LocalizedError {
    case fileAlreadyExists
    case photoLibraryAccessDenied
    case fileNotFound
    case exportFailed
    
    var errorDescription: String? {
        switch self {
        case .fileAlreadyExists:
            return "A file with this name already exists"
        case .photoLibraryAccessDenied:
            return "Photo Library access denied"
        case .fileNotFound:
            return "Recording file not found"
        case .exportFailed:
            return "Failed to export video"
        }
    }
}
