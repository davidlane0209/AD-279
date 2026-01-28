//
//  TextOverlay.swift
//  SCRFIN
//
//  Screen Recorder - Text Overlay Model for Video Editor
//

import Foundation
import SwiftUI

struct TextOverlay: Identifiable, Equatable {
    let id: UUID
    var text: String
    var position: CGPoint
    var fontSize: CGFloat
    var color: Color
    var startTime: TimeInterval
    var endTime: TimeInterval
    
    init(
        id: UUID = UUID(),
        text: String = "Text",
        position: CGPoint = CGPoint(x: 0.5, y: 0.5),  // Normalized (0-1)
        fontSize: CGFloat = 24,
        color: Color = .white,
        startTime: TimeInterval = 0,
        endTime: TimeInterval = .infinity
    ) {
        self.id = id
        self.text = text
        self.position = position
        self.fontSize = fontSize
        self.color = color
        self.startTime = startTime
        self.endTime = endTime
    }
}

// MARK: - Video Edit Settings
struct VideoEditSettings {
    var trimStart: TimeInterval = 0
    var trimEnd: TimeInterval = .infinity
    var playbackSpeed: Float = 1.0
    var rotationAngle: Int = 0  // 0, 90, 180, 270
    var textOverlays: [TextOverlay] = []
    
    var hasChanges: Bool {
        trimStart > 0 ||
        trimEnd < .infinity ||
        playbackSpeed != 1.0 ||
        rotationAngle != 0 ||
        !textOverlays.isEmpty
    }
    
    mutating func reset() {
        trimStart = 0
        trimEnd = .infinity
        playbackSpeed = 1.0
        rotationAngle = 0
        textOverlays = []
    }
}
