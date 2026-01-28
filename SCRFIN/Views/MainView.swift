//
//  MainView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Theater Main Screen
//

import SwiftUI
import ReplayKit

struct MainView: View {
    @StateObject private var recorderManager = ScreenRecorderManager.shared
    @State private var showSettings = false
    @State private var showRecordings = false
    @State private var showDebug = false
    @State private var showQualityPicker = false
    @State private var curtainRevealed = false
    @State private var spotlightActive = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Theater background
                theaterBackground
                
                // Main content in ScrollView for small screens
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Top spacer - adapts to screen size
                        Spacer()
                            .frame(minHeight: 10, maxHeight: 40)
                        
                        // Cinema title marquee
                        titleMarquee
                        
                        Spacer()
                            .frame(minHeight: 16, maxHeight: 32)
                        
                        // Status display - like cinema scoreboard
                        statusSection
                        
                        Spacer()
                            .frame(minHeight: 20, maxHeight: 40)
                        
                        // Record button - Cinema camera lens
                        recordButtonSection
                        
                        Spacer()
                            .frame(minHeight: 16, maxHeight: 24)
                        
                        // Quick settings - styled as ticket booth controls
                        quickSettingsSection
                        
                        // Instructions - like movie credits
                        instructionsSection
                        
                        // Bottom spacer
                        Spacer()
                            .frame(minHeight: 10, maxHeight: 20)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .curtainReveal(isRevealed: curtainRevealed)
                
                // Decorative film strips on sides
                filmStripDecorations
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showDebug = true }) {
                        Image(systemName: "film.stack")
                            .foregroundColor(.cinemaGold)
                    }
                }
                
                ToolbarItem(placement: .principal) {
                    Text("SCRFIN")
                        .font(.cinemaHeadline)
                        .foregroundColor(.cinemaGold)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button(action: { showRecordings = true }) {
                            Image(systemName: "ticket")
                                .foregroundColor(.cinemaGold)
                        }
                        
                        Button(action: { showSettings = true }) {
                            Image(systemName: "gearshape")
                                .foregroundColor(.cinemaGold)
                        }
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showRecordings) {
                RecordingsView()
            }
            .sheet(isPresented: $showDebug) {
                DebugView()
            }
            .onAppear {
                withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
                    curtainRevealed = true
                }
                withAnimation(.easeInOut(duration: 0.5).delay(1.0)) {
                    spotlightActive = true
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Theater Background
    
    private var theaterBackground: some View {
        ZStack {
            // Base color - deep theater black
            Color.cinemaBlack
                .ignoresSafeArea()
            
            // Velvet texture gradient
            RadialGradient(
                colors: [
                    Color.velvetDeep.opacity(0.3),
                    Color.cinemaBlack
                ],
                center: .top,
                startRadius: 0,
                endRadius: 600
            )
            .ignoresSafeArea()
            
            // Spotlight effect
            if spotlightActive {
                RadialGradient(
                    colors: [
                        recorderManager.recordingState.isRecording ?
                            Color.cinemaRecording.opacity(0.15) :
                            Color.cinemaGold.opacity(0.1),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 50,
                    endRadius: 350
                )
                .ignoresSafeArea()
            }
            
            // Art deco pattern overlay
            ArtDecoPatternView()
                .opacity(0.03)
                .ignoresSafeArea()
        }
    }
    
    // MARK: - Title Marquee
    
    private var titleMarquee: some View {
        VStack(spacing: 8) {
            // Decorative line
            HStack(spacing: 12) {
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .cinemaGold], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)
                
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.cinemaGold)
                
                Text("NOW SHOWING")
                    .font(.cinemaMono(10, weight: .bold))
                    .foregroundColor(.cinemaGold)
                
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.cinemaGold)
                
                Rectangle()
                    .fill(LinearGradient(colors: [.cinemaGold, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)
            }
            .padding(.horizontal, 20)
            
            Text("SCREEN RECORDER")
                .font(.cinemaTitle)
                .foregroundColor(.cinemaIvory)
        }
    }
    
    // MARK: - Status Section
    
    private var statusSection: some View {
        VStack(spacing: 16) {
            // Status text with art deco frame - dynamic height
            VStack(spacing: 4) {
                Text(recorderManager.recordingState.statusText.uppercased())
                    .font(.cinemaHeadline)
                    .foregroundColor(statusColor)
                
                // Duration timer (only when recording)
                if recorderManager.recordingState.isRecording {
                    Text(recorderManager.recordingDuration.durationFormatted)
                        .font(.system(size: 42, weight: .bold, design: .monospaced))
                        .foregroundColor(.cinemaRecording)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.cinemaSurface.opacity(0.8))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(
                        LinearGradient(
                            colors: [Color.cinemaGoldDark, Color.cinemaGold, Color.cinemaGoldDark],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 2
                    )
            )
            .padding(.horizontal, 40)
            .spotlightGlow(color: statusColor.opacity(0.3), radius: 10)
            
            // Quality indicator - like a film rating
            HStack(spacing: 12) {
                // Recording indicator dot
                Circle()
                    .fill(recorderManager.recordingState.isRecording ? Color.cinemaRecording : Color.cinemaGold)
                    .frame(width: 8, height: 8)
                    .pulsingAnimation(isActive: recorderManager.recordingState.isRecording)
                
                // Quality badge
                HStack(spacing: 4) {
                    Image(systemName: "film")
                        .font(.system(size: 12))
                    Text(recorderManager.recordingQuality.shortName)
                }
                .font(.cinemaMono(12, weight: .medium))
                .foregroundColor(.cinemaGold)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.cinemaSurface)
                .cornerRadius(4)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
                )
            }
        }
        .animation(.easeInOut, value: recorderManager.recordingState)
    }
    
    private var statusColor: Color {
        switch recorderManager.recordingState {
        case .idle: return .cinemaGold
        case .recording: return .cinemaRecording
        case .processing: return .cinemaWarning
        case .error: return .cinemaError
        }
    }
    
    // MARK: - Record Button Section
    
    private var recordButtonSection: some View {
        VStack(spacing: 16) {
            // Cinema lens button with broadcast picker overlay
            ZStack {
                CinemaLensButton(
                    size: 120,
                    isRecording: recorderManager.recordingState.isRecording,
                    isProcessing: recorderManager.recordingState.isProcessing
                )
                .allowsHitTesting(false)
                
                // Broadcast picker overlay
                BroadcastPickerView(showsMicrophoneButton: recorderManager.isMicrophoneEnabled)
                    .frame(width: 120, height: 120)
            }
            
            // Hint text - styled as movie tagline
            Text(buttonHintText)
                .font(.cinemaCaption)
                .foregroundColor(.cinemaTextSecondary)
                .italic()
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    
    private var buttonHintText: String {
        switch recorderManager.recordingState {
        case .idle:
            return "\"Tap to begin your masterpiece\""
        case .recording:
            return "\"And... ACTION! Use Control Center to stop\""
        case .processing:
            return "\"Developing your footage...\""
        case .error(let message):
            return message
        }
    }
    
    // MARK: - Quick Settings Section
    
    private var quickSettingsSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 24) {
                // Microphone toggle - styled as vintage switch
                VStack(spacing: 6) {
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            recorderManager.isMicrophoneEnabled.toggle()
                        }
                        HapticManager.shared.toggleChanged()
                    }) {
                        ZStack {
                            // Brass plate background
                            RoundedRectangle(cornerRadius: 8)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.cinemaSurface, Color.cinemaSurfaceLight],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 54, height: 54)
                            
                            // Gold border
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(
                                    recorderManager.isMicrophoneEnabled ?
                                        Color.cinemaGold : Color.cinemaGold.opacity(0.3),
                                    lineWidth: 2
                                )
                                .frame(width: 54, height: 54)
                            
                            // Icon
                            Image(systemName: recorderManager.isMicrophoneEnabled ? "mic.fill" : "mic.slash.fill")
                                .font(.system(size: 22))
                                .foregroundColor(recorderManager.isMicrophoneEnabled ? .cinemaGold : .cinemaTextSecondary)
                        }
                    }
                    .disabled(recorderManager.recordingState.isRecording)
                    .opacity(recorderManager.recordingState.isRecording ? 0.5 : 1)
                    
                    Text("Sound")
                        .font(.cinemaCaption)
                        .foregroundColor(recorderManager.isMicrophoneEnabled ? .cinemaGold : .cinemaTextSecondary)
                }
                
                // Quality selector
                VStack(spacing: 6) {
                    Button(action: {
                        showQualityPicker = true
                        HapticManager.shared.lightImpact()
                    }) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.cinemaSurface, Color.cinemaSurfaceLight],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 54, height: 54)
                            
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.cinemaGold, lineWidth: 2)
                                .frame(width: 54, height: 54)
                            
                            Image(systemName: "sparkles")
                                .font(.system(size: 22))
                                .foregroundColor(.cinemaGold)
                        }
                    }
                    .disabled(recorderManager.recordingState.isRecording)
                    .opacity(recorderManager.recordingState.isRecording ? 0.5 : 1)
                    
                    Text(recorderManager.recordingQuality.shortName)
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaGold)
                }
            }
            
            // Microphone warning - compact version
            if recorderManager.isMicrophoneEnabled && recorderManager.recordingState.isIdle {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.cinemaWarning)
                    
                    Text("Enable microphone in the iOS system dialog")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(Color.cinemaWarning.opacity(0.1))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.cinemaWarning.opacity(0.3), lineWidth: 1)
                )
            }
        }
        .padding(.vertical, 12)
        .actionSheet(isPresented: $showQualityPicker) {
            ActionSheet(
                title: Text("Select Film Quality"),
                message: Text("Choose your recording resolution"),
                buttons: [
                    .default(Text("📽 720p Standard (~22 MB/min)")) {
                        recorderManager.recordingQuality = .standard
                        HapticManager.shared.selectionChanged()
                    },
                    .default(Text("🎬 1080p Cinematic (~45 MB/min)")) {
                        recorderManager.recordingQuality = .high
                        HapticManager.shared.selectionChanged()
                    },
                    .cancel()
                ]
            )
        }
    }
    
    // MARK: - Instructions Section
    
    private var instructionsSection: some View {
        Group {
            if recorderManager.recordingState.isIdle {
                VStack(alignment: .leading, spacing: 6) {
                    // Title like movie credits
                    HStack {
                        Image(systemName: "film.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.cinemaGold)
                        Text("PRODUCTION NOTES")
                            .font(.cinemaMono(10, weight: .bold))
                            .foregroundColor(.cinemaGold)
                    }
                    
                    CinemaDivider()
                    
                    // Compact grid layout for instructions
                    VStack(alignment: .leading, spacing: 4) {
                        instructionRow(number: 1, text: "Tap the camera lens above")
                        instructionRow(number: 2, text: "Select \"SCRFIN\" from the list")
                        if recorderManager.isMicrophoneEnabled {
                            instructionRow(number: 3, text: "Enable Microphone switch!", highlight: true)
                            instructionRow(number: 4, text: "Tap \"Start Broadcast\"")
                            instructionRow(number: 5, text: "Use Control Center to stop")
                        } else {
                            instructionRow(number: 3, text: "Tap \"Start Broadcast\"")
                            instructionRow(number: 4, text: "Use Control Center to stop")
                        }
                    }
                }
                .padding(12)
                .artDecoCard()
            }
        }
    }
    
    private func instructionRow(number: Int, text: String, highlight: Bool = false) -> some View {
        HStack(spacing: 8) {
            // Number in film frame style - compact
            Text("\(number)")
                .font(.cinemaMono(10, weight: .bold))
                .foregroundColor(highlight ? .cinemaDark : .cinemaIvory)
                .frame(width: 20, height: 20)
                .background(highlight ? Color.cinemaWarning : Color.cinemaGold)
                .cornerRadius(3)
            
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(highlight ? .cinemaWarning : .cinemaTextSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
    
    // MARK: - Film Strip Decorations
    
    private var filmStripDecorations: some View {
        HStack {
            FilmStripView(height: 16, isVertical: true)
                .frame(width: 16)
                .opacity(0.2)
            
            Spacer()
            
            FilmStripView(height: 16, isVertical: true)
                .frame(width: 16)
                .opacity(0.2)
        }
        .allowsHitTesting(false) // Don't block touches
        .ignoresSafeArea()
    }
}

// MARK: - Art Deco Pattern View
struct ArtDecoPatternView: View {
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let spacing: CGFloat = 60
                let lineWidth: CGFloat = 0.5
                
                // Draw art deco fan pattern
                for x in stride(from: 0, through: size.width, by: spacing) {
                    for y in stride(from: 0, through: size.height, by: spacing) {
                        var path = Path()
                        let center = CGPoint(x: x, y: y)
                        
                        // Draw radiating lines
                        for angle in stride(from: 0, to: 180, by: 30) {
                            let radian = CGFloat(angle) * .pi / 180
                            let endX = center.x + cos(radian) * spacing / 2
                            let endY = center.y + sin(radian) * spacing / 2
                            
                            path.move(to: center)
                            path.addLine(to: CGPoint(x: endX, y: endY))
                        }
                        
                        context.stroke(path, with: .color(.cinemaGold), lineWidth: lineWidth)
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct MainView_Previews: PreviewProvider {
    static var previews: some View {
        MainView()
            .preferredColorScheme(.dark)
    }
}
#endif
