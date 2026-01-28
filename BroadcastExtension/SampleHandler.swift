//
//  SampleHandler.swift
//  BroadcastExtension
//
//  Screen Recorder - Broadcast Upload Extension Sample Handler
//

import ReplayKit
import AVFoundation

class SampleHandler: RPBroadcastSampleHandler {
    
    // MARK: - Properties
    
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var audioInput: AVAssetWriterInput?
    
    private var isRecording = false
    private var sessionStarted = false
    private var videoSize: CGSize?
    private var firstSampleTime: CMTime?
    private var hasAudioStarted = false
    
    // Cached samples and format
    private var pendingVideoSamples: [CMSampleBuffer] = []
    private var pendingAudioSamples: [CMSampleBuffer] = []
    private var audioFormatDescription: CMFormatDescription?
    private var writerSetupComplete = false
    
    private let fileManager = FileManager.default
    private var outputURL: URL?
    
    // MARK: - App Group
    
    private let appGroupIdentifier = "group.SR1.ScreenRec1"
    
    private var appGroupContainerURL: URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }
    
    private var recordingsDirectoryURL: URL? {
        appGroupContainerURL?.appendingPathComponent("Recordings")
    }
    
    // MARK: - User Defaults (App Group)
    
    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }
    
    private var isMicrophoneEnabled: Bool {
        sharedDefaults?.bool(forKey: "isMicrophoneEnabled") ?? false
    }
    
    private var recordingQuality: String {
        sharedDefaults?.string(forKey: "recordingQuality") ?? "high"
    }
    
    private var autoSaveToPhotos: Bool {
        sharedDefaults?.bool(forKey: "autoSaveToPhotos") ?? true
    }
    
    private var bitrate: Int {
        recordingQuality == "standard" ? 3_000_000 : 6_000_000
    }
    
    // MARK: - Broadcast Lifecycle
    
    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        writeStatus("STARTED at \(Date())")
        writeStatus("Mic enabled: \(isMicrophoneEnabled), Quality: \(recordingQuality)")
        sendDarwinNotification("SR1.ScreenRec1.recordingStarted")
        
        // Reset all state
        sessionStarted = false
        firstSampleTime = nil
        hasAudioStarted = false
        audioAppSampleCount = 0
        audioMicSampleCount = 0
        audioAppFormatDescription = nil
        audioMicFormatDescription = nil
        usingMicrophoneAudio = false
        audioSamplesWritten = 0
        audioSamplesDropped = 0
        videoSampleCount = 0
        pendingVideoSamples = []
        pendingAudioSamples = []
        audioFormatDescription = nil
        writerSetupComplete = false
        assetWriter = nil
        videoInput = nil
        audioInput = nil
        videoSize = nil
        
        // Create recordings directory
        createRecordingsDirectoryIfNeeded()
        
        // Generate output URL
        let fileName = "ScreenRec_\(dateString()).mp4"
        guard let recordingsURL = recordingsDirectoryURL else {
            writeStatus("ERROR: Cannot access App Group container")
            finishBroadcastWithError(NSError(domain: "SampleHandler", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Cannot access App Group container"
            ]))
            return
        }
        
        outputURL = recordingsURL.appendingPathComponent(fileName)
        writeStatus("Output URL: \(outputURL?.path ?? "nil")")
    }
    
    override func broadcastPaused() {
        writeStatus("PAUSED")
    }
    
    override func broadcastResumed() {
        writeStatus("RESUMED")
    }
    
    override func broadcastFinished() {
        writeStatus("FINISHING...")
        writeStatus("  audioApp samples: \(audioAppSampleCount), audioMic samples: \(audioMicSampleCount)")
        writeStatus("  micEnabled: \(isMicrophoneEnabled), usingMic: \(usingMicrophoneAudio)")
        writeStatus("  audioWritten: \(audioSamplesWritten), audioDropped: \(audioSamplesDropped)")
        writeStatus("  hasAudioStarted: \(hasAudioStarted), sessionStarted: \(sessionStarted)")
        
        // Send notification IMMEDIATELY
        sendDarwinNotification("SR1.ScreenRec1.recordingStopped")
        
        guard isRecording else {
            writeStatus("No recording in progress")
            return
        }
        
        isRecording = false
        
        videoInput?.markAsFinished()
        audioInput?.markAsFinished()
        
        assetWriter?.finishWriting { [weak self] in
            guard let self = self else { return }
            
            if let error = self.assetWriter?.error {
                self.writeStatus("ERROR finishing: \(error.localizedDescription)")
            } else if let url = self.outputURL {
                let fileSize = (try? self.fileManager.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
                self.writeStatus("SUCCESS: \(fileSize / 1024)KB saved at \(Date())")
                
                if self.autoSaveToPhotos {
                    self.saveToPhotosLibrary(url: url)
                }
            }
        }
    }
    
    // MARK: - Sample Buffer Processing
    
    private var audioAppSampleCount = 0
    private var audioMicSampleCount = 0
    private var audioAppFormatDescription: CMFormatDescription?
    private var audioMicFormatDescription: CMFormatDescription?
    private var usingMicrophoneAudio = false
    
    // Threshold for fallback: if mic enabled but no mic samples after N app samples, fall back to app audio
    private let micFallbackThreshold = 30
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard CMSampleBufferDataIsReady(sampleBuffer) else { return }
        
        switch sampleBufferType {
        case .video:
            handleVideoSample(sampleBuffer)
            
        case .audioApp:
            audioAppSampleCount += 1
            if audioAppSampleCount == 1 {
                if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
                   let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                    writeStatus("audioApp format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
                }
                audioAppFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
            }
            
            // If microphone is DISABLED, use app audio (system sound)
            if !isMicrophoneEnabled {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioAppFormatDescription
                    writeStatus("Using audioApp (system sound) for recording")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            // Fallback: if mic enabled but no mic samples coming, use app audio
            else if isMicrophoneEnabled && audioMicSampleCount == 0 && audioAppSampleCount >= micFallbackThreshold {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioAppFormatDescription
                    writeStatus("FALLBACK: Mic enabled but no mic samples, using audioApp (system sound)")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            // If we're using mic audio but also want to process any pending app audio samples
            else if usingMicrophoneAudio {
                // We're committed to mic audio, ignore app audio
            }
            
        case .audioMic:
            audioMicSampleCount += 1
            if audioMicSampleCount == 1 {
                if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
                   let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee {
                    writeStatus("audioMic format: \(asbd.mSampleRate)Hz, \(asbd.mChannelsPerFrame)ch")
                }
                audioMicFormatDescription = CMSampleBufferGetFormatDescription(sampleBuffer)
            }
            
            // If microphone is ENABLED, use microphone audio
            if isMicrophoneEnabled {
                if audioFormatDescription == nil {
                    audioFormatDescription = audioMicFormatDescription
                    usingMicrophoneAudio = true
                    writeStatus("Using audioMic (microphone) for recording")
                    trySetupWriter()
                }
                handleAudioSample(sampleBuffer)
            }
            
        @unknown default:
            break
        }
    }
    
    // MARK: - Video Handling
    
    private func handleVideoSample(_ sampleBuffer: CMSampleBuffer) {
        videoSampleCount += 1
        
        // Get video size from first sample
        if videoSize == nil {
            if let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer) {
                let dimensions = CMVideoFormatDescriptionGetDimensions(formatDesc)
                videoSize = CGSize(width: CGFloat(dimensions.width), height: CGFloat(dimensions.height))
                writeStatus("Video size: \(dimensions.width)x\(dimensions.height)")
                trySetupWriter()
            }
        }
        
        // If writer not ready, cache samples (limit to avoid memory issues)
        if !writerSetupComplete {
            if pendingVideoSamples.count < 60 { // ~2 seconds at 30fps
                pendingVideoSamples.append(sampleBuffer)
            }
            
            // Periodically try to setup writer (in case we need to record video-only)
            if videoSampleCount % 15 == 0 {
                trySetupWriter()
            }
            return
        }
        
        processVideoSample(sampleBuffer)
    }
    
    private func handleAudioSample(_ sampleBuffer: CMSampleBuffer) {
        // If writer not ready, cache samples
        if !writerSetupComplete {
            if pendingAudioSamples.count < 50 {
                pendingAudioSamples.append(sampleBuffer)
            }
            return
        }
        
        processAudioSample(sampleBuffer)
    }
    
    // MARK: - Video Processing
    
    private func processVideoSample(_ sampleBuffer: CMSampleBuffer) {
        guard let writer = assetWriter,
              let input = videoInput,
              writer.status == .writing,
              input.isReadyForMoreMediaData else {
            return
        }
        
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        
        if !sessionStarted {
            firstSampleTime = timestamp
            writer.startSession(atSourceTime: timestamp)
            sessionStarted = true
            writeStatus("Session started at: \(timestamp.seconds)")
        }
        
        input.append(sampleBuffer)
    }
    
    // MARK: - Audio Processing
    
    private var audioSamplesWritten = 0
    private var audioSamplesDropped = 0
    
    private func processAudioSample(_ sampleBuffer: CMSampleBuffer) {
        guard let writer = assetWriter else {
            audioSamplesDropped += 1
            return
        }
        
        guard writer.status == .writing else {
            if audioSamplesDropped < 5 {
                writeStatus("Audio dropped: writer status = \(writer.status.rawValue)")
            }
            audioSamplesDropped += 1
            return
        }
        
        guard sessionStarted else {
            // Session not started yet - this shouldn't happen after pending samples processing
            audioSamplesDropped += 1
            return
        }
        
        guard let input = audioInput else {
            if audioSamplesDropped < 5 {
                writeStatus("Audio dropped: no audio input")
            }
            audioSamplesDropped += 1
            return
        }
        
        guard input.isReadyForMoreMediaData else {
            audioSamplesDropped += 1
            return
        }
        
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        
        // Only skip samples that are WAY before the session start (more than 1 second)
        if let firstTime = firstSampleTime {
            let timeDiff = timestamp.seconds - firstTime.seconds
            if timeDiff < -1.0 {
                audioSamplesDropped += 1
                return
            }
        }
        
        if !hasAudioStarted {
            hasAudioStarted = true
            writeStatus("Audio recording started at: \(timestamp.seconds)s, firstTime: \(firstSampleTime?.seconds ?? -1)s")
        }
        
        let success = input.append(sampleBuffer)
        if success {
            audioSamplesWritten += 1
        } else {
            audioSamplesDropped += 1
            if audioSamplesDropped < 10 {
                writeStatus("Audio append FAILED at \(timestamp.seconds)s, writer status: \(writer.status.rawValue), error: \(writer.error?.localizedDescription ?? "none")")
            }
        }
    }
    
    // MARK: - Asset Writer Setup
    
    private var videoSampleCount = 0
    private let audioWaitThreshold = 60 // Wait for ~2 seconds of video before giving up on audio
    
    private func trySetupWriter() {
        guard !writerSetupComplete else { return }
        guard let videoSize = videoSize else {
            writeStatus("Waiting for video...")
            return
        }
        
        // If we have audio format, use it
        if let audioFormat = audioFormatDescription {
            setupAssetWriter(videoSize: videoSize, audioFormat: audioFormat)
            return
        }
        
        // If we've waited long enough and still no audio, record video-only
        if videoSampleCount >= audioWaitThreshold {
            writeStatus("No audio samples received after \(videoSampleCount) video frames, recording video-only")
            setupAssetWriter(videoSize: videoSize, audioFormat: nil)
            return
        }
        
        writeStatus("Waiting for audio... (video frames: \(videoSampleCount))")
    }
    
    private func setupAssetWriter(videoSize: CGSize, audioFormat: CMFormatDescription?) {
        guard let outputURL = outputURL else {
            writeStatus("ERROR: No output URL")
            return
        }
        
        try? fileManager.removeItem(at: outputURL)
        
        do {
            assetWriter = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
            
            // Video Input
            let videoSettings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: videoSize.width,
                AVVideoHeightKey: videoSize.height,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: bitrate,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                    AVVideoExpectedSourceFrameRateKey: 30
                ]
            ]
            
            videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            videoInput?.expectsMediaDataInRealTime = true
            
            if let vi = videoInput, assetWriter?.canAdd(vi) == true {
                assetWriter?.add(vi)
                writeStatus("Video input added")
            }
            
            // Audio Input - only add if we have audio format
            if let audioFormat = audioFormat {
                let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(audioFormat)?.pointee
                let sampleRate = asbd?.mSampleRate ?? 44100.0
                let channels = asbd?.mChannelsPerFrame ?? 2
                
                writeStatus("Audio config: \(sampleRate)Hz, \(channels)ch")
                
                // Use more flexible audio settings
                var audioSettings: [String: Any] = [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: sampleRate,
                    AVNumberOfChannelsKey: channels,
                    AVEncoderBitRateKey: 128000
                ]
                
                // For mono input (like microphone), adjust bitrate
                if channels == 1 {
                    audioSettings[AVEncoderBitRateKey] = 64000
                }
                
                audioInput = AVAssetWriterInput(
                    mediaType: .audio,
                    outputSettings: audioSettings,
                    sourceFormatHint: audioFormat
                )
                audioInput?.expectsMediaDataInRealTime = true
                
                if let ai = audioInput, assetWriter?.canAdd(ai) == true {
                    assetWriter?.add(ai)
                    writeStatus("Audio input added")
                } else {
                    writeStatus("WARNING: Cannot add audio input")
                }
            } else {
                writeStatus("Recording VIDEO ONLY (no audio)")
            }
            
            // Start writing
            guard assetWriter?.startWriting() == true else {
                writeStatus("ERROR: Failed to start writing: \(assetWriter?.error?.localizedDescription ?? "unknown")")
                return
            }
            
            isRecording = true
            writerSetupComplete = true
            hasAudioStarted = false
            
            let pendingVideoCount = pendingVideoSamples.count
            let pendingAudioCount = pendingAudioSamples.count
            writeStatus("Writer ready - processing \(pendingVideoCount) video, \(pendingAudioCount) audio pending samples")
            
            // Process pending VIDEO samples first (to start session)
            for sample in pendingVideoSamples {
                processVideoSample(sample)
            }
            pendingVideoSamples.removeAll()
            
            writeStatus("Video pending done, sessionStarted: \(sessionStarted), firstSampleTime: \(firstSampleTime?.seconds ?? -1)")
            
            // Process pending AUDIO samples
            if audioInput != nil {
                let audioDroppedBefore = audioSamplesDropped
                let audioWrittenBefore = audioSamplesWritten
                for sample in pendingAudioSamples {
                    processAudioSample(sample)
                }
                pendingAudioSamples.removeAll()
                
                writeStatus("Audio pending done - written: \(audioSamplesWritten - audioWrittenBefore), dropped: \(audioSamplesDropped - audioDroppedBefore)")
            } else {
                pendingAudioSamples.removeAll()
            }
            
        } catch {
            writeStatus("ERROR creating writer: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Save to Photos
    
    private func saveToPhotosLibrary(url: URL) {
        writeStatus("Marking for Photos save: \(url.lastPathComponent)")
        
        if let containerURL = appGroupContainerURL {
            let markerURL = containerURL.appendingPathComponent("pending_photos_save.txt")
            try? url.path.write(to: markerURL, atomically: true, encoding: .utf8)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createRecordingsDirectoryIfNeeded() {
        guard let recordingsURL = recordingsDirectoryURL else { return }
        
        if !fileManager.fileExists(atPath: recordingsURL.path) {
            do {
                try fileManager.createDirectory(at: recordingsURL, withIntermediateDirectories: true)
                writeStatus("Created Recordings directory")
            } catch {
                writeStatus("ERROR creating directory: \(error.localizedDescription)")
            }
        }
    }
    
    private func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: Date())
    }
    
    private func writeStatus(_ message: String) {
        guard let containerURL = appGroupContainerURL else { return }
        
        let statusURL = containerURL.appendingPathComponent("extension_status.txt")
        let timestampedMessage = "[\(dateString())] \(message)"
        
        do {
            var existingContent = ""
            if fileManager.fileExists(atPath: statusURL.path) {
                existingContent = try String(contentsOf: statusURL, encoding: .utf8)
            }
            
            var lines = existingContent.components(separatedBy: "\n")
            if lines.count > 100 {
                lines = Array(lines.suffix(100))
            }
            lines.append(timestampedMessage)
            
            try lines.joined(separator: "\n").write(to: statusURL, atomically: true, encoding: .utf8)
        } catch {}
        
        #if DEBUG
        print("[Broadcast] \(message)")
        #endif
    }
    
    private func sendDarwinNotification(_ name: String) {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name as CFString),
            nil, nil, true
        )
    }
}
