//
//  VideoEditorView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Post-Production Suite
//

import SwiftUI
import AVKit

struct VideoEditorView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var editorManager = VideoEditorManager()
    
    let recording: Recording
    
    @State private var settings = VideoEditSettings()
    @State private var videoDuration: TimeInterval = 0
    @State private var currentTime: TimeInterval = 0
    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var showExportSuccess = false
    @State private var showAddText = false
    @State private var newTextOverlay = ""
    @State private var timeObserver: Any?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Cinema dark background
                Color.cinemaBlack
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Video preview
                        videoPreviewSection
                        
                        // Trim controls
                        trimSection
                        
                        // Speed controls
                        speedSection
                        
                        // Rotation controls
                        rotationSection
                        
                        // Text overlays
                        textOverlaysSection
                        
                        // Export button
                        exportSection
                    }
                    .padding()
                }
                
                // Export progress overlay
                if editorManager.isExporting {
                    exportProgressOverlay
                }
            }
            .navigationTitle("Post-Production")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaGold)
                }
                
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text("EDITING SUITE")
                            .font(.cinemaMono(8, weight: .bold))
                            .foregroundColor(.cinemaGold.opacity(0.6))
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Reset") {
                        settings.reset()
                        HapticManager.shared.lightImpact()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaWarning)
                    .disabled(!settings.hasChanges)
                }
            }
            .onAppear {
                setupEditor()
            }
            .onDisappear {
                cleanupPlayer()
            }
            .onChange(of: settings.trimStart) { newValue in
                // Seek to new trim start position when user adjusts slider
                guard let player = player else { return }
                let time = CMTime(seconds: newValue, preferredTimescale: 600)
                player.seek(to: time)
                currentTime = newValue
            }
            .onChange(of: settings.trimEnd) { newValue in
                // If current time is past the new end, seek back
                guard let player = player else { return }
                if currentTime > newValue {
                    let time = CMTime(seconds: settings.trimStart, preferredTimescale: 600)
                    player.seek(to: time)
                    currentTime = settings.trimStart
                }
            }
            .onChange(of: settings.playbackSpeed) { newValue in
                // Apply new playback speed to player
                guard let player = player else { return }
                if isPlaying {
                    player.rate = newValue
                }
            }
            .alert("Export Complete", isPresented: $showExportSuccess) {
                Button("OK") {
                    presentationMode.wrappedValue.dismiss()
                }
            } message: {
                Text("Your film has been processed and saved successfully.")
            }
            .alert("Add Text", isPresented: $showAddText) {
                TextField("Enter text", text: $newTextOverlay)
                Button("Cancel", role: .cancel) {}
                Button("Add") {
                    addTextOverlay()
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Video Preview Section
    
    private var videoPreviewSection: some View {
        VStack(spacing: 12) {
            HStack {
                sectionTitle("SCREENING ROOM")
                
                Spacer()
                
                // Play/Pause button
                if player != nil {
                    Button(action: togglePlayback) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.cinemaGold)
                    }
                }
            }
            
            ZStack {
                if let player = player {
                    VStack(spacing: 0) {
                        // Top film strip
                        FilmStripView(height: 12)
                            .opacity(0.4)
                        
                        // Container for rotation with clipping
                        GeometryReader { geometry in
                            let isRotated90or270 = settings.rotationAngle == 90 || settings.rotationAngle == 270
                            let containerSize = geometry.size
                            
                            let scale: CGFloat = isRotated90or270 ? 
                                min(containerSize.width / containerSize.height, containerSize.height / containerSize.width) : 1.0
                            
                            ZStack {
                                VideoPlayer(player: player)
                                    .frame(
                                        width: isRotated90or270 ? containerSize.height : containerSize.width,
                                        height: isRotated90or270 ? containerSize.width : containerSize.height
                                    )
                                    .rotationEffect(.degrees(Double(settings.rotationAngle)))
                                    .scaleEffect(scale)
                                    .frame(width: containerSize.width, height: containerSize.height)
                                    .clipped()
                                    .animation(.easeInOut(duration: 0.3), value: settings.rotationAngle)
                                
                                // Text overlays preview
                                ForEach(settings.textOverlays) { overlay in
                                    if currentTime >= overlay.startTime && currentTime <= overlay.endTime {
                                        Text(overlay.text)
                                            .font(.system(size: overlay.fontSize * 0.5, weight: .bold, design: .monospaced))
                                            .foregroundColor(overlay.color)
                                            .shadow(color: .black, radius: 2, x: 1, y: 1)
                                            .position(
                                                x: overlay.position.x * containerSize.width,
                                                y: overlay.position.y * containerSize.height
                                            )
                                            .rotationEffect(.degrees(Double(settings.rotationAngle)))
                                    }
                                }
                            }
                            .frame(width: containerSize.width, height: containerSize.height)
                        }
                        .frame(height: 200)
                        
                        // Bottom film strip
                        FilmStripView(height: 12)
                            .opacity(0.4)
                    }
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
                    )
                    .onTapGesture {
                        togglePlayback()
                    }
                } else {
                    Rectangle()
                        .fill(Color.cinemaSurface)
                        .frame(height: 220)
                        .cornerRadius(8)
                        .overlay(
                            VStack(spacing: 12) {
                                // Projector loading animation
                                ZStack {
                                    Circle()
                                        .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 2)
                                        .frame(width: 40, height: 40)
                                    
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .cinemaGold))
                                }
                                
                                Text("Loading footage...")
                                    .font(.cinemaCaption)
                                    .foregroundColor(.cinemaTextSecondary)
                                    .italic()
                            }
                        )
                }
            }
            
            // Duration and time info
            HStack {
                // Current playback position
                HStack(spacing: 4) {
                    Image(systemName: "play.circle")
                        .font(.system(size: 10))
                    Text(currentTime.durationFormatted)
                }
                .font(.cinemaMono(11, weight: .medium))
                .foregroundColor(.cinemaGold)
                
                Spacer()
                
                // Playback speed indicator
                if settings.playbackSpeed != 1.0 {
                    HStack(spacing: 4) {
                        Image(systemName: "speedometer")
                            .font(.system(size: 10))
                        Text("\(settings.playbackSpeed, specifier: "%.2f")x")
                    }
                    .font(.cinemaMono(11, weight: .medium))
                    .foregroundColor(.cinemaWarning)
                    
                    Spacer()
                }
                
                // Trimmed duration
                HStack(spacing: 4) {
                    Image(systemName: "scissors")
                        .font(.system(size: 10))
                    let trimmedDuration = min(settings.trimEnd, videoDuration) - settings.trimStart
                    Text(trimmedDuration.durationFormatted)
                }
                .font(.cinemaMono(11, weight: .regular))
                .foregroundColor(.cinemaTextSecondary)
                
                Spacer()
                
                if settings.hasChanges {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10))
                        Text("Modified")
                    }
                    .font(.cinemaMono(11, weight: .medium))
                    .foregroundColor(.cinemaWarning)
                }
            }
        }
        .padding(16)
        .artDecoCard()
    }
    
    private func togglePlayback() {
        guard let player = player else { return }
        if isPlaying {
            player.pause()
        } else {
            // If current time is outside trim range, seek to trim start
            if currentTime < settings.trimStart || currentTime >= settings.trimEnd {
                let startTime = CMTime(seconds: settings.trimStart, preferredTimescale: 600)
                player.seek(to: startTime)
                currentTime = settings.trimStart
            }
            // Apply playback speed and play
            player.rate = settings.playbackSpeed
        }
        isPlaying.toggle()
    }
    
    // MARK: - Trim Section
    
    private var trimSection: some View {
        VStack(spacing: 16) {
            HStack {
                sectionTitle("FILM CUTTING")
                
                Spacer()
                
                Text("\(settings.trimStart.durationFormatted) - \(min(settings.trimEnd, videoDuration).durationFormatted)")
                    .font(.cinemaMono(11, weight: .regular))
                    .foregroundColor(.cinemaTextSecondary)
            }
            
            if videoDuration > 1 {
                VStack(spacing: 12) {
                    // Start slider
                    HStack {
                        Text("IN")
                            .font(.cinemaMono(10, weight: .bold))
                            .foregroundColor(.cinemaGold)
                            .frame(width: 40, alignment: .leading)
                        
                        Slider(value: $settings.trimStart, in: 0...max(videoDuration - 1, 1))
                            .accentColor(.cinemaGold)
                        
                        Text(settings.trimStart.durationFormatted)
                            .font(.cinemaMono(11, weight: .regular))
                            .foregroundColor(.cinemaGold)
                            .frame(width: 55)
                    }
                    
                    // End slider
                    HStack {
                        Text("OUT")
                            .font(.cinemaMono(10, weight: .bold))
                            .foregroundColor(.cinemaGold)
                            .frame(width: 40, alignment: .leading)
                        
                        Slider(
                            value: Binding(
                                get: { min(settings.trimEnd, videoDuration) },
                                set: { settings.trimEnd = $0 }
                            ),
                            in: max(settings.trimStart + 0.1, 0.1)...max(videoDuration, 1)
                        )
                        .accentColor(.cinemaGold)
                        
                        Text(min(settings.trimEnd, videoDuration).durationFormatted)
                            .font(.cinemaMono(11, weight: .regular))
                            .foregroundColor(.cinemaGold)
                            .frame(width: 55)
                    }
                }
            } else {
                Text("Film too short to cut")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .padding(.vertical, 8)
            }
        }
        .padding(16)
        .artDecoCard()
    }
    
    // MARK: - Speed Section
    
    private var speedSection: some View {
        VStack(spacing: 16) {
            HStack {
                sectionTitle("PLAYBACK SPEED")
                
                Spacer()
                
                Text("\(settings.playbackSpeed, specifier: "%.2f")x")
                    .font(.cinemaMono(14, weight: .semibold))
                    .foregroundColor(.cinemaGold)
            }
            
            HStack(spacing: 8) {
                ForEach(Constants.playbackSpeeds, id: \.self) { speed in
                    Button(action: {
                        settings.playbackSpeed = speed
                        HapticManager.shared.selectionChanged()
                    }) {
                        Text("\(speed, specifier: speed == floor(speed) ? "%.0f" : "%.2f")x")
                            .font(.cinemaMono(11, weight: .medium))
                            .foregroundColor(settings.playbackSpeed == speed ? .cinemaDark : .cinemaTextPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                settings.playbackSpeed == speed ?
                                    Color.cinemaGold :
                                    Color.cinemaSurface
                            )
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(
                                        settings.playbackSpeed == speed ?
                                            Color.cinemaGold : Color.cinemaGold.opacity(0.3),
                                        lineWidth: 1
                                    )
                            )
                    }
                }
            }
        }
        .padding(16)
        .artDecoCard()
    }
    
    // MARK: - Rotation Section
    
    private var rotationSection: some View {
        VStack(spacing: 16) {
            HStack {
                sectionTitle("FRAME ROTATION")
                
                Spacer()
                
                Text("\(settings.rotationAngle)°")
                    .font(.cinemaMono(14, weight: .semibold))
                    .foregroundColor(.cinemaGold)
            }
            
            HStack(spacing: 12) {
                ForEach(Constants.rotationAngles, id: \.self) { angle in
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            settings.rotationAngle = angle
                        }
                        HapticManager.shared.selectionChanged()
                    }) {
                        VStack(spacing: 4) {
                            Image(systemName: "rotate.right")
                                .font(.system(size: 18))
                                .rotationEffect(.degrees(Double(angle)))
                            
                            Text("\(angle)°")
                                .font(.cinemaMono(10, weight: .medium))
                        }
                        .foregroundColor(settings.rotationAngle == angle ? .cinemaDark : .cinemaTextPrimary)
                        .frame(width: 55, height: 55)
                        .background(
                            settings.rotationAngle == angle ?
                                Color.cinemaGold :
                                Color.cinemaSurface
                        )
                        .cornerRadius(4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(
                                    settings.rotationAngle == angle ?
                                        Color.cinemaGold : Color.cinemaGold.opacity(0.3),
                                    lineWidth: 1
                                )
                        )
                    }
                }
            }
        }
        .padding(16)
        .artDecoCard()
    }
    
    // MARK: - Text Overlays Section
    
    private var textOverlaysSection: some View {
        VStack(spacing: 16) {
            HStack {
                sectionTitle("TITLE CARDS")
                
                Spacer()
                
                Button(action: { showAddText = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                        Text("Add")
                            .font(.cinemaMono(11, weight: .medium))
                    }
                    .foregroundColor(.cinemaGold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.cinemaSurface)
                    .cornerRadius(4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
                    )
                }
            }
            
            if settings.textOverlays.isEmpty {
                Text("No title cards added")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                ForEach(settings.textOverlays) { overlay in
                    HStack {
                        Image(systemName: "text.quote")
                            .font(.system(size: 12))
                            .foregroundColor(.cinemaGold)
                        
                        Text(overlay.text)
                            .font(.cinemaBody)
                            .foregroundColor(.cinemaTextPrimary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Button(action: {
                            settings.textOverlays.removeAll { $0.id == overlay.id }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.cinemaError)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .artDecoCard()
    }
    
    // MARK: - Export Section
    
    private var exportSection: some View {
        VStack(spacing: 12) {
            Button(action: exportVideo) {
                HStack(spacing: 8) {
                    Image(systemName: "film.fill")
                    Text("Export Film")
                }
                .font(.cinemaHeadline)
                .foregroundColor(.cinemaDark)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.cinemaGoldLight, Color.cinemaGold, Color.cinemaGoldDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.cinemaGold, lineWidth: 2)
                )
            }
            .disabled(!settings.hasChanges || editorManager.isExporting)
            .opacity(settings.hasChanges ? 1 : 0.5)
            .goldenGlow(radius: settings.hasChanges ? 8 : 0)
            
            if !settings.hasChanges {
                Text("Make changes to enable export")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
            }
        }
    }
    
    // MARK: - Export Progress Overlay
    
    private var exportProgressOverlay: some View {
        ZStack {
            Color.black.opacity(0.85)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Film reel animation
                ZStack {
                    Circle()
                        .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 4)
                        .frame(width: 80, height: 80)
                    
                    Circle()
                        .trim(from: 0, to: editorManager.exportProgress)
                        .stroke(Color.cinemaGold, lineWidth: 4)
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(Int(editorManager.exportProgress * 100))%")
                        .font(.cinemaMono(18, weight: .bold))
                        .foregroundColor(.cinemaGold)
                }
                
                VStack(spacing: 4) {
                    Text("Processing Film...")
                        .font(.cinemaHeadline)
                        .foregroundColor(.cinemaIvory)
                    
                    Text("Please wait")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                        .italic()
                }
            }
            .padding(40)
            .background(Color.cinemaSurface)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.cinemaGold, lineWidth: 2)
            )
            .goldenGlow(radius: 10)
        }
    }
    
    // MARK: - Helper Views
    
    private func sectionTitle(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill")
                .font(.system(size: 6))
            Text(text)
            Image(systemName: "star.fill")
                .font(.system(size: 6))
        }
        .font(.cinemaMono(10, weight: .bold))
        .foregroundColor(.cinemaGold)
    }
    
    // MARK: - Actions
    
    private func setupEditor() {
        Task {
            videoDuration = await editorManager.getVideoDuration(url: recording.url)
            settings.trimEnd = videoDuration
            
            await MainActor.run {
                let newPlayer = AVPlayer(url: recording.url)
                player = newPlayer
                
                // Add time observer to track current playback time
                let interval = CMTime(seconds: 0.1, preferredTimescale: 600)
                timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [self] time in
                    currentTime = time.seconds
                    
                    // Check if we've reached trim end point
                    if currentTime >= settings.trimEnd {
                        newPlayer.pause()
                        isPlaying = false
                        // Seek back to trim start
                        let startTime = CMTime(seconds: settings.trimStart, preferredTimescale: 600)
                        newPlayer.seek(to: startTime)
                        currentTime = settings.trimStart
                    }
                }
                
                // Seek to trim start position
                let startTime = CMTime(seconds: settings.trimStart, preferredTimescale: 600)
                newPlayer.seek(to: startTime)
            }
        }
    }
    
    private func cleanupPlayer() {
        if let observer = timeObserver, let player = player {
            player.removeTimeObserver(observer)
        }
        timeObserver = nil
    }
    
    private func addTextOverlay() {
        guard !newTextOverlay.isEmpty else { return }
        
        let overlay = TextOverlay(
            text: newTextOverlay,
            position: CGPoint(x: 0.5, y: 0.9),
            fontSize: 32,
            color: .white
        )
        settings.textOverlays.append(overlay)
        newTextOverlay = ""
        HapticManager.shared.success()
    }
    
    private func exportVideo() {
        editorManager.exportVideo(from: recording.url, with: settings) { result in
            switch result {
            case .success(let url):
                logSuccess("Video exported to: \(url.path)")
                showExportSuccess = true
                NotificationCenter.default.post(name: .recordingsDidUpdate, object: nil)
                
            case .failure(let error):
                logError("Export failed: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct VideoEditorView_Previews: PreviewProvider {
    static var previews: some View {
        VideoEditorView(recording: Recording(
            url: URL(fileURLWithPath: "/test/video.mp4"),
            fileName: "Test_Video.mp4",
            duration: 120
        ))
        .preferredColorScheme(.dark)
    }
}
#endif
