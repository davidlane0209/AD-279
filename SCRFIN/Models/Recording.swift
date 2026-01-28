//
//  Recording.swift
//  SCRFIN
//
//  Screen Recorder - Recording Model
//

import Foundation
import UIKit

struct Recording: Identifiable, Equatable {
    let id: UUID
    let url: URL
    var fileName: String
    let createdAt: Date
    let duration: TimeInterval
    let fileSize: Int64
    var thumbnail: UIImage?
    
    // MARK: - Computed Properties
    
    var displayName: String {
        // Remove extension for display
        return (fileName as NSString).deletingPathExtension
    }
    
    var durationText: String {
        duration.durationFormatted
    }
    
    var fileSizeText: String {
        fileSize.fileSizeFormatted
    }
    
    var dateText: String {
        createdAt.displayFormatted
    }
    
    var relativeDateText: String {
        createdAt.relativeFormatted
    }
    
    // MARK: - Initialization
    
    init(
        id: UUID = UUID(),
        url: URL,
        fileName: String? = nil,
        createdAt: Date? = nil,
        duration: TimeInterval = 0,
        fileSize: Int64? = nil,
        thumbnail: UIImage? = nil
    ) {
        self.id = id
        self.url = url
        self.fileName = fileName ?? url.lastPathComponent
        self.createdAt = createdAt ?? url.creationDate ?? Date()
        self.duration = duration
        self.fileSize = fileSize ?? url.fileSize ?? 0
        self.thumbnail = thumbnail
    }
    
    // MARK: - Equatable
    
    static func == (lhs: Recording, rhs: Recording) -> Bool {
        lhs.id == rhs.id && lhs.url == rhs.url
    }
}

// MARK: - Recording Source
enum RecordingSource {
    case appGroup      // App Group/Recordings/
    case documents     // Documents/
    case photos        // Photos Library
}
