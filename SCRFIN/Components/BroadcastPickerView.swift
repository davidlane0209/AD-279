//
//  BroadcastPickerView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Style Broadcast Picker
//

import SwiftUI
import ReplayKit

/// Wraps RPSystemBroadcastPickerView for SwiftUI
struct BroadcastPickerView: UIViewRepresentable {
    let preferredExtension: String
    let showsMicrophoneButton: Bool
    
    init(
        preferredExtension: String = Constants.broadcastExtensionBundleId,
        showsMicrophoneButton: Bool = false
    ) {
        self.preferredExtension = preferredExtension
        self.showsMicrophoneButton = showsMicrophoneButton
    }
    
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let pickerView = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        
        // Set the extension to use
        pickerView.preferredExtension = preferredExtension
        
        // Hide the built-in microphone button (we have our own toggle)
        pickerView.showsMicrophoneButton = showsMicrophoneButton
        
        // Style the picker button
        stylePickerButton(pickerView)
        
        return pickerView
    }
    
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {
        uiView.preferredExtension = preferredExtension
        uiView.showsMicrophoneButton = showsMicrophoneButton
    }
    
    private func stylePickerButton(_ pickerView: RPSystemBroadcastPickerView) {
        // Find and style the button inside the picker
        for subview in pickerView.subviews {
            if let button = subview as? UIButton {
                // Clear default image
                button.setImage(nil, for: .normal)
                
                // Make button fill the entire view
                button.frame = pickerView.bounds
                button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                
                // Remove any background
                button.backgroundColor = .clear
                button.tintColor = .clear
            }
        }
    }
}

// MARK: - Styled Broadcast Button (Cinema Lens Style)

/// A styled broadcast button that overlays the system picker with cinema camera aesthetic
struct StyledBroadcastButton: View {
    @ObservedObject var recorderManager: ScreenRecorderManager
    let size: CGFloat
    
    init(recorderManager: ScreenRecorderManager = .shared, size: CGFloat = 100) {
        self.recorderManager = recorderManager
        self.size = size
    }
    
    var body: some View {
        ZStack {
            // Cinema lens button visual
            CinemaLensButton(
                size: size,
                isRecording: recorderManager.recordingState.isRecording,
                isProcessing: recorderManager.recordingState.isProcessing
            )
            .allowsHitTesting(false) // Let touches pass through to picker
            
            // Broadcast picker overlay - MUST be on top and receive touches
            BroadcastPickerView(showsMicrophoneButton: recorderManager.isMicrophoneEnabled)
                .frame(width: size, height: size)
        }
        .pulsingAnimation(isActive: recorderManager.recordingState.isRecording)
    }
}

// MARK: - Alternative: Vintage Projector Button

struct VintageProjectorButton: View {
    let size: CGFloat
    let isRecording: Bool
    let isProcessing: Bool
    
    @State private var reelRotation: Double = 0
    @State private var lightFlicker: Bool = false
    
    var body: some View {
        ZStack {
            // Projector body
            RoundedRectangle(cornerRadius: size * 0.15)
                .fill(
                    LinearGradient(
                        colors: [Color.cinemaSurfaceLight, Color.cinemaSurface, Color.cinemaDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
            
            // Gold trim
            RoundedRectangle(cornerRadius: size * 0.15)
                .stroke(
                    LinearGradient(
                        colors: [Color.cinemaGoldLight, Color.cinemaGold, Color.cinemaGoldDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3
                )
                .frame(width: size, height: size)
            
            // Film reels (top)
            HStack(spacing: size * 0.15) {
                filmReel(size: size * 0.25)
                    .rotationEffect(.degrees(isRecording ? reelRotation : 0))
                
                filmReel(size: size * 0.25)
                    .rotationEffect(.degrees(isRecording ? -reelRotation : 0))
            }
            .offset(y: -size * 0.15)
            
            // Lens
            ZStack {
                // Lens housing
                Circle()
                    .fill(Color.cinemaDark)
                    .frame(width: size * 0.45, height: size * 0.45)
                
                // Lens glass
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                lensColor.opacity(0.9),
                                lensColor,
                                Color.cinemaDark.opacity(0.8)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.2
                        )
                    )
                    .frame(width: size * 0.35, height: size * 0.35)
                
                // Lens reflection
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(Color.white.opacity(0.4), lineWidth: 2)
                    .rotationEffect(.degrees(-45))
                    .frame(width: size * 0.28, height: size * 0.28)
                
                // Icon
                Image(systemName: iconName)
                    .font(.system(size: size * 0.12, weight: .bold))
                    .foregroundColor(iconColor)
            }
            .offset(y: size * 0.1)
            
            // Light beam (when recording)
            if isRecording {
                Triangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cinemaGold.opacity(lightFlicker ? 0.3 : 0.2),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.6, height: size * 0.8)
                    .offset(y: size * 0.7)
                    .blur(radius: 5)
            }
        }
        .goldenGlow(radius: isRecording ? 15 : 8)
        .onAppear {
            if isRecording {
                startAnimations()
            }
        }
        .onChange(of: isRecording) { recording in
            if recording {
                startAnimations()
            } else {
                reelRotation = 0
                lightFlicker = false
            }
        }
    }
    
    private func startAnimations() {
        withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
            reelRotation = 360
        }
        withAnimation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true)) {
            lightFlicker = true
        }
    }
    
    private func filmReel(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color.cinemaDark)
                .frame(width: size, height: size)
            
            Circle()
                .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
                .frame(width: size, height: size)
            
            // Reel spokes
            ForEach(0..<6, id: \.self) { i in
                Rectangle()
                    .fill(Color.cinemaGold.opacity(0.3))
                    .frame(width: 1, height: size * 0.4)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
            
            Circle()
                .fill(Color.cinemaGold.opacity(0.4))
                .frame(width: size * 0.3, height: size * 0.3)
        }
    }
    
    private var lensColor: Color {
        if isRecording { return .cinemaRecording }
        if isProcessing { return .cinemaWarning }
        return .cinemaGold
    }
    
    private var iconName: String {
        if isRecording { return "stop.fill" }
        if isProcessing { return "hourglass" }
        return "record.circle"
    }
    
    private var iconColor: Color {
        if isRecording { return .white }
        return .cinemaDark
    }
}

// MARK: - Clapperboard Button Style

struct ClapperboardButton: View {
    let size: CGFloat
    let isRecording: Bool
    
    @State private var clapperOpen = false
    
    var body: some View {
        ZStack {
            // Main board
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.cinemaDark)
                .frame(width: size, height: size * 0.8)
            
            // Diagonal stripes on clapper
            VStack(spacing: 0) {
                // Clapper (animated)
                ZStack {
                    Rectangle()
                        .fill(Color.cinemaSurface)
                        .frame(height: size * 0.2)
                    
                    // Stripes
                    HStack(spacing: size * 0.08) {
                        ForEach(0..<6, id: \.self) { i in
                            Rectangle()
                                .fill(i % 2 == 0 ? Color.cinemaIvory : Color.cinemaDark)
                                .frame(width: size * 0.1)
                        }
                    }
                }
                .rotationEffect(.degrees(clapperOpen ? -30 : 0), anchor: .leading)
                
                // Board body
                Rectangle()
                    .fill(Color.cinemaDark)
                    .frame(height: size * 0.6)
                    .overlay(
                        VStack(spacing: 4) {
                            // SCENE text
                            Text("REC")
                                .font(.cinemaMono(size * 0.15, weight: .bold))
                                .foregroundColor(.cinemaIvory)
                            
                            // Recording status
                            Circle()
                                .fill(isRecording ? Color.cinemaRecording : Color.cinemaGold)
                                .frame(width: size * 0.15, height: size * 0.15)
                        }
                    )
            }
            
            // Gold border
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.cinemaGold, lineWidth: 2)
                .frame(width: size, height: size * 0.8)
        }
        .onAppear {
            if isRecording {
                animateClapper()
            }
        }
        .onChange(of: isRecording) { recording in
            if recording {
                animateClapper()
            } else {
                withAnimation(.spring()) {
                    clapperOpen = false
                }
            }
        }
    }
    
    private func animateClapper() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            clapperOpen = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                clapperOpen = false
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct BroadcastPickerView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            VStack(spacing: 40) {
                CinemaLensButton(size: 120, isRecording: false, isProcessing: false)
                
                VintageProjectorButton(size: 120, isRecording: true, isProcessing: false)
                
                ClapperboardButton(size: 100, isRecording: false)
            }
        }
        .preferredColorScheme(.dark)
    }
}
#endif
