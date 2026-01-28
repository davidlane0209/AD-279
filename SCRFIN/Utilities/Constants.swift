//
//  Constants.swift
//  SCRFIN
//
//  Screen Recorder - Constants and Configuration
//

import Foundation

enum Constants {
    // MARK: - App Group
    static let appGroupIdentifier = "group.SR1.ScreenRec1"
    
    // MARK: - Bundle IDs
    static let mainAppBundleId = "SR1.ScreenRec1"
    static let broadcastExtensionBundleId = "SR1.ScreenRec1.BroadcastExtension"
    
    // MARK: - Folders
    static let recordingsFolderName = "Recordings"
    
    // MARK: - File Names
    static let extensionStatusFileName = "extension_status.txt"
    static let recordingFilePrefix = "ScreenRec"
    
    // MARK: - Darwin Notifications
    static let recordingStartedNotification = "SR1.ScreenRec1.recordingStarted"
    static let recordingStoppedNotification = "SR1.ScreenRec1.recordingStopped"
    
    // MARK: - UserDefaults Keys
    enum UserDefaultsKeys {
        static let recordingQuality = "recordingQuality"
        static let isMicrophoneEnabled = "isMicrophoneEnabled"
        static let autoSaveToPhotos = "autoSaveToPhotos"
    }
    
    // MARK: - Video Settings
    enum VideoSettings {
        static let standardBitrate = 3_000_000  // 720p - 3 Mbps
        static let highBitrate = 6_000_000      // 1080p - 6 Mbps
        static let audioSampleRate = 44100.0
        static let audioChannels = 2
    }
    
    // MARK: - Playback Speeds
    static let playbackSpeeds: [Float] = [0.25, 0.5, 1.0, 1.5, 2.0, 3.0]
    
    // MARK: - Rotation Angles
    static let rotationAngles: [Int] = [0, 90, 180, 270]
}
