//
//  VideoEditorManager.swift
//  SCRFIN
//
//  Screen Recorder - Video Editor Manager
//

import Foundation
import AVFoundation
import UIKit
import CoreImage

@MainActor
final class VideoEditorManager: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var isExporting: Bool = false
    @Published var exportProgress: Double = 0
    @Published var errorMessage: String?
    
    // MARK: - Export Video with Edits
    
    func exportVideo(
        from sourceURL: URL,
        with settings: VideoEditSettings,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        isExporting = true
        exportProgress = 0
        errorMessage = nil
        
        Task.detached { [weak self] in
            do {
                let outputURL = try await self?.processVideo(sourceURL: sourceURL, settings: settings)
                
                await MainActor.run {
                    self?.isExporting = false
                    self?.exportProgress = 1.0
                    if let url = outputURL {
                        completion(.success(url))
                        HapticManager.shared.success()
                    } else {
                        completion(.failure(RecordingError.exportFailed))
                    }
                }
            } catch {
                await MainActor.run {
                    self?.isExporting = false
                    self?.errorMessage = error.localizedDescription
                    completion(.failure(error))
                    HapticManager.shared.errorOccurred()
                }
            }
        }
    }
    
    // MARK: - Video Processing
    
    private func processVideo(sourceURL: URL, settings: VideoEditSettings) async throws -> URL {
        let asset = AVAsset(url: sourceURL)
        
        // Create composition
        let composition = AVMutableComposition()
        
        // Get video and audio tracks
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
            throw RecordingError.exportFailed
        }
        
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        
        // Calculate time range for trimming
        let duration = try await asset.load(.duration)
        let startTime = CMTime(seconds: settings.trimStart, preferredTimescale: 600)
        var endTime = CMTime(seconds: settings.trimEnd, preferredTimescale: 600)
        
        if settings.trimEnd == .infinity || endTime > duration {
            endTime = duration
        }
        
        let timeRange = CMTimeRange(start: startTime, end: endTime)
        
        // Add video track to composition
        guard let compositionVideoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) else {
            throw RecordingError.exportFailed
        }
        
        try compositionVideoTrack.insertTimeRange(timeRange, of: videoTrack, at: .zero)
        
        // Add audio track if available
        if let audioTrack = audioTracks.first {
            if let compositionAudioTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            ) {
                try compositionAudioTrack.insertTimeRange(timeRange, of: audioTrack, at: .zero)
            }
        }
        
        // Apply speed change if needed
        if settings.playbackSpeed != 1.0 {
            let scaledDuration = CMTimeMultiplyByFloat64(
                CMTimeSubtract(endTime, startTime),
                multiplier: Float64(1.0 / settings.playbackSpeed)
            )
            compositionVideoTrack.scaleTimeRange(
                CMTimeRange(start: .zero, duration: CMTimeSubtract(endTime, startTime)),
                toDuration: scaledDuration
            )
        }
        
        // Create video composition for rotation and text overlays
        let videoComposition = AVMutableVideoComposition()
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        
        let naturalSize = try await videoTrack.load(.naturalSize)
        let preferredTransform = try await videoTrack.load(.preferredTransform)
        
        // Calculate render size based on rotation
        var renderSize = naturalSize
        let rotationRadians = CGFloat(settings.rotationAngle) * .pi / 180
        
        if settings.rotationAngle == 90 || settings.rotationAngle == 270 {
            renderSize = CGSize(width: naturalSize.height, height: naturalSize.width)
        }
        
        videoComposition.renderSize = renderSize
        
        // Create instruction
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: composition.duration)
        
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
        
        // Apply rotation transform
        var transform = preferredTransform
        
        if settings.rotationAngle != 0 {
            let centerX = naturalSize.width / 2
            let centerY = naturalSize.height / 2
            
            transform = CGAffineTransform.identity
                .translatedBy(x: renderSize.width / 2, y: renderSize.height / 2)
                .rotated(by: rotationRadians)
                .translatedBy(x: -centerX, y: -centerY)
        }
        
        layerInstruction.setTransform(transform, at: .zero)
        instruction.layerInstructions = [layerInstruction]
        videoComposition.instructions = [instruction]
        
        // Add text overlays if any
        if !settings.textOverlays.isEmpty {
            addTextOverlays(to: videoComposition, overlays: settings.textOverlays, size: renderSize)
        }
        
        // Export
        let outputURL = generateOutputURL()
        
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetHighestQuality
        ) else {
            throw RecordingError.exportFailed
        }
        
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.videoComposition = videoComposition
        
        // Monitor progress
        let progressTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] timer in
            Task { @MainActor [weak self] in
                self?.exportProgress = Double(exportSession.progress)
            }
        }
        
        await exportSession.export()
        progressTimer.invalidate()
        
        if let error = exportSession.error {
            throw error
        }
        
        guard exportSession.status == .completed else {
            throw RecordingError.exportFailed
        }
        
        return outputURL
    }
    
    // MARK: - Text Overlay
    
    private func addTextOverlays(
        to composition: AVMutableVideoComposition,
        overlays: [TextOverlay],
        size: CGSize
    ) {
        let parentLayer = CALayer()
        let videoLayer = CALayer()
        
        parentLayer.frame = CGRect(origin: .zero, size: size)
        videoLayer.frame = CGRect(origin: .zero, size: size)
        parentLayer.addSublayer(videoLayer)
        
        for overlay in overlays {
            let textLayer = CATextLayer()
            textLayer.string = overlay.text
            textLayer.font = UIFont.monospacedSystemFont(ofSize: overlay.fontSize, weight: .bold)
            textLayer.fontSize = overlay.fontSize
            textLayer.foregroundColor = UIColor(overlay.color).cgColor
            textLayer.alignmentMode = .center
            textLayer.contentsScale = UIScreen.main.scale
            
            // Position based on normalized coordinates
            let x = overlay.position.x * size.width
            let y = (1 - overlay.position.y) * size.height  // Flip Y coordinate
            
            let textSize = CGSize(width: 500, height: overlay.fontSize * 1.5)
            textLayer.frame = CGRect(
                x: x - textSize.width / 2,
                y: y - textSize.height / 2,
                width: textSize.width,
                height: textSize.height
            )
            
            // Add shadow for better visibility
            textLayer.shadowColor = UIColor.black.cgColor
            textLayer.shadowOffset = CGSize(width: 2, height: 2)
            textLayer.shadowRadius = 3
            textLayer.shadowOpacity = 0.8
            
            parentLayer.addSublayer(textLayer)
        }
        
        composition.animationTool = AVVideoCompositionCoreAnimationTool(
            postProcessingAsVideoLayer: videoLayer,
            in: parentLayer
        )
    }
    
    // MARK: - Helper Methods
    
    private func generateOutputURL() -> URL {
        let fileName = "\(Constants.recordingFilePrefix)_edited_\(Date().fileNameFormatted).mp4"
        
        if let recordingsURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier
        )?.appendingPathComponent(Constants.recordingsFolderName) {
            return recordingsURL.appendingPathComponent(fileName)
        }
        
        // Fallback to documents
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsURL.appendingPathComponent(fileName)
    }
    
    // MARK: - Trim Only (Quick Export)
    
    func trimVideo(
        from sourceURL: URL,
        startTime: TimeInterval,
        endTime: TimeInterval,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        var settings = VideoEditSettings()
        settings.trimStart = startTime
        settings.trimEnd = endTime
        
        exportVideo(from: sourceURL, with: settings, completion: completion)
    }
    
    // MARK: - Get Video Info
    
    func getVideoDuration(url: URL) async -> TimeInterval {
        let asset = AVAsset(url: url)
        return asset.videoDuration
    }
    
    func generatePreviewThumbnail(url: URL, at time: TimeInterval) async -> UIImage? {
        let asset = AVAsset(url: url)
        let cmTime = CMTime(seconds: time, preferredTimescale: 600)
        return await asset.generateThumbnail(at: cmTime)
    }
}
