//
//  RecordingState.swift
//  SCRFIN
//
//  Screen Recorder - Recording State
//

import Foundation

enum RecordingState: Equatable {
    case idle
    case recording
    case processing
    case error(String)
    
    // MARK: - Computed Properties
    
    var isRecording: Bool {
        if case .recording = self {
            return true
        }
        return false
    }
    
    var isProcessing: Bool {
        if case .processing = self {
            return true
        }
        return false
    }
    
    var isIdle: Bool {
        if case .idle = self {
            return true
        }
        return false
    }
    
    var hasError: Bool {
        if case .error = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let message) = self {
            return message
        }
        return nil
    }
    
    // MARK: - Display Text
    
    var statusText: String {
        switch self {
        case .idle:
            return "Ready to Record"
        case .recording:
            return "Recording..."
        case .processing:
            return "Processing..."
        case .error(let message):
            return "Error: \(message)"
        }
    }
    
    var statusIcon: String {
        switch self {
        case .idle:
            return "circle"
        case .recording:
            return "record.circle"
        case .processing:
            return "arrow.clockwise"
        case .error:
            return "exclamationmark.triangle"
        }
    }
}
