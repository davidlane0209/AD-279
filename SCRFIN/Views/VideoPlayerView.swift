//
//  VideoPlayerView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Screening Room
//

import SwiftUI
import AVKit
import AVFoundation

struct VideoPlayerView: View {
    @Environment(\.presentationMode) var presentationMode
    let recording: Recording
    
    @State private var player: AVPlayer?
    @State private var isReady = false
    @State private var showEditor = false
    @State private var showSystemEditor = false
    @State private var shareItem: ShareableURL?
    @State private var errorMessage: String?
    @State private var showSaveSuccess = false
    @State private var currentVideoURL: URL
    @State private var showCurtains = true
    
    init(recording: Recording) {
        self.recording = recording
        _currentVideoURL = State(initialValue: recording.url)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Theater black background
                Color.cinemaBlack
                    .ignoresSafeArea()
                
                // Main content
                if let player = player, isReady {
                    // Video player with cinema frame
                    VStack(spacing: 0) {
                        // Top film strip
                        FilmStripView(height: 16)
                            .opacity(0.5)
                        
                        VideoPlayer(player: player)
                        
                        // Bottom film strip
                        FilmStripView(height: 16)
                            .opacity(0.5)
                    }
                    .transition(.opacity)
                } else if let error = errorMessage {
                    errorView(message: error)
                } else {
                    loadingView
                }
                
                // Fade-in overlay instead of curtains (works better in sheets)
                if showCurtains {
                    Color.cinemaBlack
                        .ignoresSafeArea()
                        .transition(.opacity)
                }
                
                // Success overlay
                if showSaveSuccess {
                    saveSuccessOverlay
                }
            }
            .navigationTitle(recording.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        player?.pause()
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaGold)
                }
                
                ToolbarItem(placement: .principal) {
                    // Cinema-style title
                    VStack(spacing: 0) {
                        Text("NOW PLAYING")
                            .font(.cinemaMono(8, weight: .bold))
                            .foregroundColor(.cinemaGold.opacity(0.6))
                        
                        Text(recording.displayName)
                            .font(.cinemaCaption)
                            .foregroundColor(.cinemaIvory)
                            .lineLimit(1)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        // System Editor
                        Button(action: {
                            player?.pause()
                            showSystemEditor = true
                        }) {
                            Label("Edit (Trim)", systemImage: "scissors")
                        }
                        
                        // Custom Editor
                        Button(action: { showEditor = true }) {
                            Label("Advanced Editor", systemImage: "slider.horizontal.3")
                        }
                        
                        Divider()
                        
                        // Share
                        Button(action: { shareItem = ShareableURL(url: currentVideoURL) }) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundColor(.cinemaGold)
                    }
                }
            }
            .onAppear {
                setupPlayer()
                
                // Curtain animation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                        showCurtains = false
                    }
                }
            }
            .onDisappear {
                player?.pause()
            }
            .sheet(isPresented: $showEditor) {
                VideoEditorView(recording: recording)
            }
            .systemVideoEditor(
                isPresented: $showSystemEditor,
                videoURL: currentVideoURL,
                onSave: handleEditedVideo
            )
            .shareSheet(item: $shareItem)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Handle Edited Video
    
    private func handleEditedVideo(_ editedURL: URL) {
        Task {
            do {
                let savedURL = try await saveEditedVideo(from: editedURL)
                
                await MainActor.run {
                    currentVideoURL = savedURL
                    setupPlayer()
                    
                    withAnimation {
                        showSaveSuccess = true
                    }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation {
                            showSaveSuccess = false
                        }
                    }
                }
                
                await RecordingsManager.shared.loadRecordings()
                
            } catch {
                logError("Failed to save edited video: \(error.localizedDescription)")
            }
        }
    }
    
    private func saveEditedVideo(from tempURL: URL) async throws -> URL {
        let fileManager = FileManager.default
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())
        let newFileName = "Edited_\(timestamp).mp4"
        
        guard let containerURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: "group.SR1.ScreenRec1") else {
            throw NSError(domain: "VideoEditor", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot access App Group"])
        }
        
        let recordingsURL = containerURL.appendingPathComponent("Recordings")
        
        if !fileManager.fileExists(atPath: recordingsURL.path) {
            try fileManager.createDirectory(at: recordingsURL, withIntermediateDirectories: true)
        }
        
        let destinationURL = recordingsURL.appendingPathComponent(newFileName)
        try fileManager.copyItem(at: tempURL, to: destinationURL)
        
        logSuccess("Edited video saved: \(newFileName)")
        return destinationURL
    }
    
    // MARK: - Save Success Overlay
    
    private var saveSuccessOverlay: some View {
        VStack(spacing: 16) {
            // Success star burst
            ZStack {
                ForEach(0..<8, id: \.self) { i in
                    Rectangle()
                        .fill(Color.cinemaGold)
                        .frame(width: 2, height: 20)
                        .offset(y: -30)
                        .rotationEffect(.degrees(Double(i) * 45))
                }
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.cinemaSuccess)
            }
            
            Text("Film Saved")
                .font(.cinemaHeadline)
                .foregroundColor(.cinemaIvory)
        }
        .padding(32)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.cinemaSurface.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.cinemaGold, lineWidth: 2)
                )
        )
        .goldenGlow(radius: 10)
        .transition(.scale.combined(with: .opacity))
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 24) {
            // Projector animation
            ZStack {
                // Projector light beam
                Triangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.cinemaGold.opacity(0.3), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 100, height: 150)
                    .blur(radius: 10)
                
                // Lens
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.cinemaGold, Color.cinemaGoldDark],
                            center: .center,
                            startRadius: 0,
                            endRadius: 25
                        )
                    )
                    .frame(width: 50, height: 50)
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Color.cinemaGoldLight, Color.cinemaGold],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                    )
            }
            
            Text("Preparing your screening...")
                .font(.cinemaBody)
                .foregroundColor(.cinemaTextSecondary)
                .italic()
        }
    }
    
    // MARK: - Error View
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 24) {
            // Broken film reel icon
            ZStack {
                Circle()
                    .stroke(Color.cinemaError.opacity(0.5), lineWidth: 3)
                    .frame(width: 80, height: 80)
                
                Image(systemName: "film")
                    .font(.system(size: 32))
                    .foregroundColor(.cinemaError)
                
                // X overlay
                Image(systemName: "xmark")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(.cinemaError.opacity(0.3))
            }
            
            VStack(spacing: 8) {
                Text("Unable to Play")
                    .font(.cinemaTitle)
                    .foregroundColor(.cinemaTextPrimary)
                
                Text(message)
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Setup
    
    private func setupPlayer() {
        guard FileManager.default.fileExists(atPath: recording.url.path) else {
            errorMessage = "Video file not found"
            logError("Video file not found: \(recording.url.path)")
            return
        }
        
        configureAudioSession()
        
        let playerItem = AVPlayerItem(url: currentVideoURL)
        let newPlayer = AVPlayer(playerItem: playerItem)
        
        newPlayer.isMuted = false
        newPlayer.volume = 1.0
        
        Task {
            for _ in 0..<30 {
                if playerItem.status == .readyToPlay {
                    break
                }
                if playerItem.status == .failed {
                    await MainActor.run {
                        errorMessage = playerItem.error?.localizedDescription ?? "Failed to load video"
                    }
                    return
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            
            await MainActor.run {
                if playerItem.status == .readyToPlay {
                    self.player = newPlayer
                    self.isReady = true
                    newPlayer.play()
                    logSuccess("Video player ready: \(recording.fileName)")
                } else {
                    self.errorMessage = "Video took too long to load"
                    logError("Video loading timeout: \(recording.fileName)")
                }
            }
        }
    }
    
    private func configureAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .moviePlayback, options: [])
            try audioSession.setActive(true)
        } catch {
            logError("Failed to configure audio session: \(error.localizedDescription)")
        }
    }
}

// MARK: - Full Screen Video Player (Alternative)

struct FullScreenVideoPlayer: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        let player = AVPlayer(url: url)
        controller.player = player
        controller.showsPlaybackControls = true
        controller.videoGravity = .resizeAspect
        return controller
    }
    
    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}

// MARK: - Preview

#if DEBUG
struct VideoPlayerView_Previews: PreviewProvider {
    static var previews: some View {
        VideoPlayerView(recording: Recording(
            url: URL(fileURLWithPath: "/test/video.mp4"),
            fileName: "Test_Video.mp4",
            duration: 120,
            fileSize: 25_000_000
        ))
        .preferredColorScheme(.dark)
    }
}
#endif
