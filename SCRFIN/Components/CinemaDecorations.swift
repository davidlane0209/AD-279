//
//  CinemaDecorations.swift
//  SCRFIN
//
//  Cinema & Art Deco Theater - Decorative Components
//

import SwiftUI

// MARK: - Theater Curtain View
struct TheaterCurtainView: View {
    let isOpen: Bool
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Left curtain
                CurtainFold()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.velvetDeep,
                                Color.velvetMaroon,
                                Color.velvetBright,
                                Color.velvetMaroon,
                                Color.velvetDeep
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geometry.size.width / 2 + 20)
                    .offset(x: isOpen ? -geometry.size.width / 2 - 10 : -geometry.size.width / 4)
                    .shadow(color: .black.opacity(0.5), radius: 10, x: 5, y: 0)
                
                // Right curtain
                CurtainFold()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.velvetDeep,
                                Color.velvetMaroon,
                                Color.velvetBright,
                                Color.velvetMaroon,
                                Color.velvetDeep
                            ],
                            startPoint: .trailing,
                            endPoint: .leading
                        )
                    )
                    .frame(width: geometry.size.width / 2 + 20)
                    .offset(x: isOpen ? geometry.size.width / 2 + 10 : geometry.size.width / 4)
                    .scaleEffect(x: -1, y: 1)
                    .shadow(color: .black.opacity(0.5), radius: 10, x: -5, y: 0)
                
                // Gold trim at top
                VStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.cinemaGoldDark, Color.cinemaGold, Color.cinemaGoldLight, Color.cinemaGold, Color.cinemaGoldDark],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 12)
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                    
                    // Decorative swag
                    CurtainSwag()
                        .fill(Color.velvetMaroon)
                        .frame(height: 30)
                        .overlay(
                            CurtainSwag()
                                .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
                        )
                        .offset(y: -5)
                    
                    Spacer()
                }
            }
        }
        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: isOpen)
    }
}

// MARK: - Curtain Fold Shape
struct CurtainFold: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let foldCount = 6
        let foldWidth = rect.width / CGFloat(foldCount)
        
        path.move(to: CGPoint(x: 0, y: 0))
        
        // Create wavy folds
        for i in 0..<foldCount {
            let x = CGFloat(i) * foldWidth + foldWidth / 2
            let controlY1 = rect.height * 0.3
            let controlY2 = rect.height * 0.7
            
            path.addQuadCurve(
                to: CGPoint(x: x, y: rect.height),
                control: CGPoint(x: x - foldWidth / 4, y: i % 2 == 0 ? controlY1 : controlY2)
            )
        }
        
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.closeSubpath()
        
        return path
    }
}

// MARK: - Curtain Swag Shape
struct CurtainSwag: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        path.move(to: CGPoint(x: 0, y: 0))
        
        // Create decorative swag
        let swagCount = 5
        let swagWidth = rect.width / CGFloat(swagCount)
        
        for i in 0..<swagCount {
            let startX = CGFloat(i) * swagWidth
            let endX = startX + swagWidth
            let midX = startX + swagWidth / 2
            
            path.addQuadCurve(
                to: CGPoint(x: endX, y: 0),
                control: CGPoint(x: midX, y: rect.height)
            )
        }
        
        path.addLine(to: CGPoint(x: rect.width, y: -5))
        path.addLine(to: CGPoint(x: 0, y: -5))
        path.closeSubpath()
        
        return path
    }
}

// MARK: - Art Deco Frame View
struct ArtDecoFrame: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Outer frame
                RoundedRectangle(cornerRadius: 4)
                    .stroke(
                        LinearGradient(
                            colors: [Color.cinemaGold, Color.cinemaGoldDark, Color.cinemaGold],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                
                // Inner decorative line
                RoundedRectangle(cornerRadius: 2)
                    .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
                    .padding(6)
                
                // Corner decorations
                VStack {
                    HStack {
                        ArtDecoCornerPiece()
                        Spacer()
                        ArtDecoCornerPiece()
                            .rotationEffect(.degrees(90))
                    }
                    Spacer()
                    HStack {
                        ArtDecoCornerPiece()
                            .rotationEffect(.degrees(-90))
                        Spacer()
                        ArtDecoCornerPiece()
                            .rotationEffect(.degrees(180))
                    }
                }
                .padding(2)
            }
        }
    }
}

// MARK: - Art Deco Corner Piece
struct ArtDecoCornerPiece: View {
    var body: some View {
        Canvas { context, size in
            let gold = Color.cinemaGold
            
            // Draw art deco corner pattern
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: 20, y: 0))
            path.addLine(to: CGPoint(x: 20, y: 5))
            path.addLine(to: CGPoint(x: 5, y: 5))
            path.addLine(to: CGPoint(x: 5, y: 20))
            path.addLine(to: CGPoint(x: 0, y: 20))
            path.closeSubpath()
            
            context.fill(path, with: .color(gold))
            
            // Inner detail
            var innerPath = Path()
            innerPath.move(to: CGPoint(x: 8, y: 2))
            innerPath.addLine(to: CGPoint(x: 16, y: 2))
            innerPath.move(to: CGPoint(x: 2, y: 8))
            innerPath.addLine(to: CGPoint(x: 2, y: 16))
            
            context.stroke(innerPath, with: .color(gold.opacity(0.6)), lineWidth: 1)
        }
        .frame(width: 20, height: 20)
    }
}

// MARK: - Cinema Projector Light
struct ProjectorLightView: View {
    @State private var isAnimating = false
    let isActive: Bool
    
    var body: some View {
        ZStack {
            // Light beam
            if isActive {
                Triangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cinemaGold.opacity(0.4),
                                Color.cinemaGold.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 200, height: 300)
                    .blur(radius: 10)
                    .opacity(isAnimating ? 0.7 : 1.0)
            }
            
            // Projector lens
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.cinemaGold,
                            Color.cinemaGoldDark,
                            Color.cinemaDark
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 30
                    )
                )
                .frame(width: 60, height: 60)
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.cinemaGoldLight, Color.cinemaGold, Color.cinemaGoldDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 4
                        )
                )
                .goldenGlow(radius: isActive ? 15 : 5)
        }
        .onAppear {
            if isActive {
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
        }
        .onChange(of: isActive) { newValue in
            if newValue {
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            } else {
                isAnimating = false
            }
        }
    }
}

// MARK: - Triangle Shape
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Cinema Camera Lens Button
struct CinemaLensButton: View {
    let size: CGFloat
    let isRecording: Bool
    let isProcessing: Bool
    
    @State private var lensRotation: Double = 0
    @State private var innerGlow: Bool = false
    
    var body: some View {
        ZStack {
            // Outer ring - brass/gold casing
            Circle()
                .fill(
                    AngularGradient(
                        colors: [
                            Color.cinemaGoldDark,
                            Color.cinemaGold,
                            Color.cinemaGoldLight,
                            Color.cinemaGold,
                            Color.cinemaGoldDark,
                            Color.cinemaGold,
                            Color.cinemaGoldLight,
                            Color.cinemaGold,
                            Color.cinemaGoldDark
                        ],
                        center: .center
                    )
                )
                .frame(width: size, height: size)
            
            // Middle ring - lens barrel
            Circle()
                .fill(Color.cinemaDark)
                .frame(width: size * 0.85, height: size * 0.85)
            
            // Lens rings
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
                    .frame(width: size * (0.75 - CGFloat(i) * 0.15),
                           height: size * (0.75 - CGFloat(i) * 0.15))
            }
            
            // Inner lens - glass effect
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            lensColor.opacity(0.8),
                            lensColor,
                            lensColor.opacity(0.9),
                            Color.cinemaDark
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.35
                    )
                )
                .frame(width: size * 0.6, height: size * 0.6)
                .overlay(
                    // Lens reflection
                    Circle()
                        .trim(from: 0, to: 0.3)
                        .stroke(Color.white.opacity(0.3), lineWidth: 2)
                        .rotationEffect(.degrees(-45))
                        .frame(width: size * 0.45, height: size * 0.45)
                )
            
            // Aperture blades (when recording)
            if isRecording {
                ApertureView(size: size * 0.5, isOpen: !isRecording)
                    .rotationEffect(.degrees(lensRotation))
            }
            
            // Center icon
            Image(systemName: iconName)
                .font(.system(size: size * 0.2, weight: .bold))
                .foregroundColor(iconColor)
            
            // Recording indicator ring
            if isRecording {
                Circle()
                    .stroke(Color.cinemaRecording, lineWidth: 3)
                    .frame(width: size + 10, height: size + 10)
                    .opacity(innerGlow ? 0.5 : 1.0)
            }
        }
        .goldenGlow(radius: isRecording ? 20 : 10)
        .onAppear {
            if isRecording {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                    lensRotation = 360
                }
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    innerGlow = true
                }
            }
        }
        .onChange(of: isRecording) { recording in
            if recording {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                    lensRotation = 360
                }
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    innerGlow = true
                }
            } else {
                lensRotation = 0
                innerGlow = false
            }
        }
    }
    
    private var lensColor: Color {
        if isRecording {
            return .cinemaRecording
        } else if isProcessing {
            return .cinemaWarning
        }
        return .cinemaGold
    }
    
    private var iconName: String {
        if isRecording {
            return "stop.fill"
        } else if isProcessing {
            return "hourglass"
        }
        return "record.circle"
    }
    
    private var iconColor: Color {
        if isRecording {
            return .white
        }
        return .cinemaDark
    }
}

// MARK: - Aperture View
struct ApertureView: View {
    let size: CGFloat
    let isOpen: Bool
    
    var body: some View {
        ZStack {
            ForEach(0..<6) { i in
                ApertureBlade()
                    .fill(Color.cinemaDark.opacity(0.8))
                    .frame(width: size * 0.4, height: size * 0.6)
                    .rotationEffect(.degrees(Double(i) * 60))
                    .offset(y: isOpen ? -size * 0.1 : -size * 0.3)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isOpen)
    }
}

// MARK: - Aperture Blade Shape
struct ApertureBlade: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Cinema Star Rating
struct CinemaStars: View {
    let count: Int
    let maxCount: Int
    
    init(_ count: Int, max: Int = 5) {
        self.count = count
        self.maxCount = max
    }
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<maxCount, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: 12))
                    .foregroundColor(.cinemaGold)
            }
        }
    }
}

// MARK: - Vintage Film Frame
struct VintageFilmFrame: View {
    let content: () -> AnyView
    
    var body: some View {
        VStack(spacing: 0) {
            // Top film strip
            FilmStripView(height: 16)
            
            // Content area
            ZStack {
                Rectangle()
                    .fill(Color.cinemaBlack)
                
                content()
                    .padding(4)
            }
            
            // Bottom film strip
            FilmStripView(height: 16)
        }
        .cornerRadius(4)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Theater Marquee Text
struct MarqueeText: View {
    let text: String
    let isAnimated: Bool
    
    @State private var offset: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Marquee background
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.cinemaDark)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.cinemaGold, Color.cinemaGoldDark],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 2
                            )
                    )
                
                // Scrolling text
                Text(text)
                    .font(.cinemaHeadline)
                    .foregroundColor(.cinemaIvory)
                    .offset(x: isAnimated ? offset : 0)
                    .animation(
                        isAnimated ?
                            Animation.linear(duration: Double(text.count) * 0.15)
                            .repeatForever(autoreverses: false) : nil,
                        value: offset
                    )
            }
        }
        .frame(height: 40)
        .onAppear {
            if isAnimated {
                offset = -200
            }
        }
    }
}

// MARK: - Decorative Divider
struct CinemaDivider: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.clear, Color.cinemaGold.opacity(0.5)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
            
            // Center ornament
            Image(systemName: "film")
                .font(.system(size: 12))
                .foregroundColor(.cinemaGold)
            
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.cinemaGold.opacity(0.5), Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Preview
#if DEBUG
struct CinemaDecorations_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            VStack(spacing: 30) {
                CinemaLensButton(size: 120, isRecording: false, isProcessing: false)
                
                CinemaDivider()
                    .padding(.horizontal, 40)
                
                HStack {
                    CinemaStars(4)
                    Text("Premium")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
#endif
