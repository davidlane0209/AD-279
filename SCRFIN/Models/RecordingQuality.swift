//
//  RecordingQuality.swift
//  SCRFIN
//
//  Screen Recorder - Recording Quality Settings
//

import Foundation

enum RecordingQuality: String, CaseIterable, Identifiable {
    case standard  // 720p, 3 Mbps
    case high      // 1080p, 6 Mbps
    
    var id: String { rawValue }
    
    // MARK: - Display Properties
    
    var displayName: String {
        switch self {
        case .standard:
            return "Standard (720p)"
        case .high:
            return "High (1080p)"
        }
    }
    
    var shortName: String {
        switch self {
        case .standard:
            return "720p"
        case .high:
            return "1080p"
        }
    }
    
    var description: String {
        switch self {
        case .standard:
            return "Balanced quality and file size"
        case .high:
            return "Best quality, larger files"
        }
    }
    
    // MARK: - Technical Properties
    
    var bitrate: Int {
        switch self {
        case .standard:
            return Constants.VideoSettings.standardBitrate  // 3 Mbps
        case .high:
            return Constants.VideoSettings.highBitrate      // 6 Mbps
        }
    }
    
    var resolution: (width: Int, height: Int) {
        switch self {
        case .standard:
            return (1280, 720)
        case .high:
            return (1920, 1080)
        }
    }
    
    var estimatedMBPerMinute: Double {
        // Bitrate in bits per second / 8 * 60 / 1024 / 1024 = MB per minute
        return Double(bitrate) / 8.0 * 60.0 / 1024.0 / 1024.0
    }
    
    var estimatedSizeText: String {
        String(format: "~%.0f MB/min", estimatedMBPerMinute)
    }
}
