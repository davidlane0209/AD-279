//
//  Extensions.swift
//  SCRFIN
//
//  Screen Recorder - Cinema & Art Deco Theater Theme
//

import SwiftUI
import AVFoundation

// MARK: - Color Extensions (Cinema / Art Deco Theme)
extension Color {
    // Primary Colors - Golden Age Cinema
    static let cinemaGold = Color(red: 0.831, green: 0.686, blue: 0.216)        // #D4AF37 - Античное золото
    static let cinemaGoldLight = Color(red: 0.898, green: 0.784, blue: 0.408)   // #E5C868 - Светлое золото
    static let cinemaGoldDark = Color(red: 0.647, green: 0.529, blue: 0.165)    // #A5872A - Тёмное золото
    
    // Velvet Reds - Theater Curtains
    static let velvetMaroon = Color(red: 0.447, green: 0.184, blue: 0.216)      // #722F37 - Бордовый марсала
    static let velvetDeep = Color(red: 0.357, green: 0.122, blue: 0.149)        // #5B1F26 - Глубокий бордовый
    static let velvetBright = Color(red: 0.557, green: 0.208, blue: 0.235)      // #8E353C - Яркий бордовый
    
    // Backgrounds - Theater Interior
    static let cinemaBlack = Color(red: 0.051, green: 0.051, blue: 0.051)       // #0D0D0D - Глубокий чёрный
    static let cinemaDark = Color(red: 0.078, green: 0.067, blue: 0.059)        // #141110 - Тёмный орех
    static let cinemaSurface = Color(red: 0.118, green: 0.098, blue: 0.086)     // #1E1916 - Поверхность
    static let cinemaSurfaceLight = Color(red: 0.157, green: 0.133, blue: 0.118)// #28221E - Светлая поверхность
    
    // Accent Colors
    static let cinemaIvory = Color(red: 1.0, green: 0.973, blue: 0.906)         // #FFF8E7 - Кремовый
    static let cinemaCream = Color(red: 0.961, green: 0.929, blue: 0.863)       // #F5EDDC - Тёплый крем
    
    // Text Colors
    static let cinemaTextPrimary = Color(red: 1.0, green: 0.973, blue: 0.906)   // Ivory для основного текста
    static let cinemaTextSecondary = Color(red: 0.698, green: 0.647, blue: 0.569)// #B2A591 - Приглушённый
    static let cinemaTextGold = Color(red: 0.831, green: 0.686, blue: 0.216)    // Золотой текст
    
    // Status Colors
    static let cinemaRecording = Color(red: 0.863, green: 0.196, blue: 0.184)   // #DC322F - Красный записи
    static let cinemaSuccess = Color(red: 0.522, green: 0.745, blue: 0.329)     // #85BE54 - Успех (винтажный зелёный)
    static let cinemaWarning = Color(red: 0.886, green: 0.635, blue: 0.212)     // #E2A236 - Предупреждение
    static let cinemaError = Color(red: 0.753, green: 0.224, blue: 0.169)       // #C0392B - Ошибка
    
    // Film Strip Colors
    static let filmStrip = Color(red: 0.2, green: 0.18, blue: 0.16)             // Цвет плёнки
    static let filmSprocket = Color(red: 0.12, green: 0.1, blue: 0.08)          // Перфорация
}

// MARK: - Font Extensions (Cinema Typography)
extension Font {
    // Elegant Serif for titles (using Georgia as fallback for Playfair Display style)
    static func cinemaSerif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    
    // Monospaced for data/technical info
    static func cinemaMono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
    
    // Predefined Cinema Sizes - Titles
    static let cinemaLargeTitle = cinemaSerif(36, weight: .bold)
    static let cinemaTitle = cinemaSerif(28, weight: .semibold)
    static let cinemaHeadline = cinemaSerif(20, weight: .semibold)
    static let cinemaSubheadline = cinemaSerif(17, weight: .medium)
    
    // Predefined Cinema Sizes - Body
    static let cinemaBody = cinemaSerif(15, weight: .regular)
    static let cinemaCaption = cinemaMono(12, weight: .regular)
    static let cinemaTimer = cinemaMono(52, weight: .bold)
    static let cinemaSmall = cinemaMono(10, weight: .regular)
    
    // Legacy support (map old names to new)
    static func sfMono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        cinemaMono(size, weight: weight)
    }
    static let sfMonoLargeTitle = cinemaLargeTitle
    static let sfMonoTitle = cinemaTitle
    static let sfMonoHeadline = cinemaHeadline
    static let sfMonoBody = cinemaBody
    static let sfMonoCaption = cinemaCaption
    static let sfMonoTimer = cinemaTimer
}

// MARK: - View Extensions
extension View {
    /// Applies golden glow effect (like theater lights)
    func goldenGlow(radius: CGFloat = 10) -> some View {
        self
            .shadow(color: Color.cinemaGold.opacity(0.6), radius: radius / 2)
            .shadow(color: Color.cinemaGold.opacity(0.3), radius: radius)
            .shadow(color: Color.cinemaGold.opacity(0.15), radius: radius * 1.5)
    }
    
    /// Applies spotlight effect
    func spotlightGlow(color: Color = .cinemaGold, radius: CGFloat = 15) -> some View {
        self
            .shadow(color: color.opacity(0.8), radius: radius / 3)
            .shadow(color: color.opacity(0.4), radius: radius)
    }
    
    /// Applies art deco card style with golden border
    func artDecoCard(borderWidth: CGFloat = 2) -> some View {
        self
            .background(Color.cinemaSurface)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(
                        LinearGradient(
                            colors: [Color.cinemaGold, Color.cinemaGoldDark, Color.cinemaGold],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: borderWidth
                    )
            )
    }
    
    /// Applies cinema ticket style
    func ticketStyle() -> some View {
        self
            .background(Color.cinemaSurface)
            .clipShape(TicketShape())
            .overlay(
                TicketShape()
                    .stroke(Color.cinemaGold.opacity(0.5), lineWidth: 1)
            )
    }
    
    /// Legacy neon glow (mapped to golden glow)
    func neonGlow(color: Color = .cinemaGold, radius: CGFloat = 10) -> some View {
        self.spotlightGlow(color: color, radius: radius)
    }
    
    /// Legacy cyberpunk card (mapped to art deco)
    func cyberpunkCard() -> some View {
        self.artDecoCard()
    }
    
    /// Applies pulsing animation
    func pulsingAnimation(isActive: Bool) -> some View {
        self.modifier(PulsingModifier(isActive: isActive))
    }
    
    /// Curtain reveal animation modifier
    func curtainReveal(isRevealed: Bool) -> some View {
        self.modifier(CurtainRevealModifier(isRevealed: isRevealed))
    }
}

// MARK: - Ticket Shape (with perforations)
struct TicketShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let notchRadius: CGFloat = 8
        let cornerRadius: CGFloat = 4
        
        // Start from top-left
        path.move(to: CGPoint(x: cornerRadius, y: 0))
        
        // Top edge
        path.addLine(to: CGPoint(x: rect.width - cornerRadius, y: 0))
        path.addArc(center: CGPoint(x: rect.width - cornerRadius, y: cornerRadius),
                    radius: cornerRadius, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        
        // Right edge with notch
        path.addLine(to: CGPoint(x: rect.width, y: rect.height / 2 - notchRadius))
        path.addArc(center: CGPoint(x: rect.width, y: rect.height / 2),
                    radius: notchRadius, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.width, y: rect.height - cornerRadius))
        
        // Bottom-right corner
        path.addArc(center: CGPoint(x: rect.width - cornerRadius, y: rect.height - cornerRadius),
                    radius: cornerRadius, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        
        // Bottom edge
        path.addLine(to: CGPoint(x: cornerRadius, y: rect.height))
        path.addArc(center: CGPoint(x: cornerRadius, y: rect.height - cornerRadius),
                    radius: cornerRadius, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        
        // Left edge with notch
        path.addLine(to: CGPoint(x: 0, y: rect.height / 2 + notchRadius))
        path.addArc(center: CGPoint(x: 0, y: rect.height / 2),
                    radius: notchRadius, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        path.addLine(to: CGPoint(x: 0, y: cornerRadius))
        
        // Top-left corner
        path.addArc(center: CGPoint(x: cornerRadius, y: cornerRadius),
                    radius: cornerRadius, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        
        return path
    }
}

// MARK: - Pulsing Animation Modifier
struct PulsingModifier: ViewModifier {
    let isActive: Bool
    @State private var isPulsing = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isActive && isPulsing ? 1.03 : 1.0)
            .opacity(isActive && isPulsing ? 0.85 : 1.0)
            .animation(
                isActive ?
                    Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true) :
                    .default,
                value: isPulsing
            )
            .onAppear {
                if isActive {
                    isPulsing = true
                }
            }
            .onChange(of: isActive) { _ in
                isPulsing = isActive
            }
    }
}

// MARK: - Curtain Reveal Modifier
struct CurtainRevealModifier: ViewModifier {
    let isRevealed: Bool
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isRevealed ? 1.0 : 0.9)
            .opacity(isRevealed ? 1.0 : 0.0)
            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: isRevealed)
    }
}

// MARK: - Art Deco Decorative Elements
struct ArtDecoCorner: View {
    let rotation: Double
    let size: CGFloat
    
    init(rotation: Double = 0, size: CGFloat = 30) {
        self.rotation = rotation
        self.size = size
    }
    
    var body: some View {
        ZStack {
            // Main corner piece
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: size, y: 0))
                path.addLine(to: CGPoint(x: size, y: size * 0.3))
                path.addLine(to: CGPoint(x: size * 0.3, y: size * 0.3))
                path.addLine(to: CGPoint(x: size * 0.3, y: size))
                path.addLine(to: CGPoint(x: 0, y: size))
                path.closeSubpath()
            }
            .fill(Color.cinemaGold)
            
            // Inner detail
            Path { path in
                path.move(to: CGPoint(x: size * 0.15, y: size * 0.15))
                path.addLine(to: CGPoint(x: size * 0.7, y: size * 0.15))
                path.addLine(to: CGPoint(x: size * 0.15, y: size * 0.15))
                path.addLine(to: CGPoint(x: size * 0.15, y: size * 0.7))
            }
            .stroke(Color.cinemaGoldDark, lineWidth: 1)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(rotation))
    }
}

// MARK: - Film Strip Decoration
struct FilmStripView: View {
    let height: CGFloat
    let isVertical: Bool
    
    init(height: CGFloat = 24, isVertical: Bool = false) {
        self.height = height
        self.isVertical = isVertical
    }
    
    var body: some View {
        GeometryReader { geometry in
            let sprocketSize: CGFloat = height * 0.25
            let sprocketSpacing: CGFloat = height * 0.6
            let count = Int((isVertical ? geometry.size.height : geometry.size.width) / sprocketSpacing)
            
            ZStack {
                // Film base
                Rectangle()
                    .fill(Color.filmStrip)
                
                // Sprocket holes
                if isVertical {
                    VStack(spacing: sprocketSpacing - sprocketSize) {
                        ForEach(0..<count, id: \.self) { _ in
                            HStack {
                                sprocketHole(size: sprocketSize)
                                Spacer()
                                sprocketHole(size: sprocketSize)
                            }
                            .padding(.horizontal, sprocketSize * 0.3)
                        }
                    }
                } else {
                    HStack(spacing: sprocketSpacing - sprocketSize) {
                        ForEach(0..<count, id: \.self) { _ in
                            VStack {
                                sprocketHole(size: sprocketSize)
                                Spacer()
                                sprocketHole(size: sprocketSize)
                            }
                            .padding(.vertical, sprocketSize * 0.3)
                        }
                    }
                }
            }
        }
        .frame(height: isVertical ? nil : height)
        .frame(width: isVertical ? height : nil)
    }
    
    private func sprocketHole(size: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: size * 0.2)
            .fill(Color.filmSprocket)
            .frame(width: size, height: size * 0.7)
    }
}

// MARK: - Spotlight Effect View
struct SpotlightView: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // Spotlight cone
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.cinemaGold.opacity(0.3),
                            Color.cinemaGold.opacity(0.1),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .opacity(isAnimating ? 0.8 : 1.0)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }
}

// MARK: - Date Extensions
extension Date {
    var fileNameFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: self)
    }
    
    var displayFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }
    
    var relativeFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: self, relativeTo: Date())
    }
    
    // Cinema-style date: "January 19, 1926"
    var cinemaStyleFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: self)
    }
}

// MARK: - TimeInterval Extensions
extension TimeInterval {
    var durationFormatted: String {
        let hours = Int(self) / 3600
        let minutes = Int(self) / 60 % 60
        let seconds = Int(self) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Int64 Extensions (File Size)
extension Int64 {
    var fileSizeFormatted: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: self)
    }
}

// MARK: - URL Extensions
extension URL {
    var fileSize: Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let size = attributes[.size] as? Int64 else {
            return nil
        }
        return size
    }
    
    var creationDate: Date? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let date = attributes[.creationDate] as? Date else {
            return nil
        }
        return date
    }
}

// MARK: - AVAsset Extensions
extension AVAsset {
    var videoDuration: TimeInterval {
        return CMTimeGetSeconds(duration)
    }
    
    func generateThumbnail(at time: CMTime = .zero) async -> UIImage? {
        let generator = AVAssetImageGenerator(asset: self)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 200, height: 200)
        
        do {
            let cgImage = try generator.copyCGImage(at: time, actualTime: nil)
            return UIImage(cgImage: cgImage)
        } catch {
            return nil
        }
    }
}

// MARK: - Legacy Color Mappings (for compatibility)
extension Color {
    static let cyberpunkCyan = cinemaGold
    static let cyberpunkMagenta = velvetMaroon
    static let cyberpunkOrange = cinemaWarning
    static let cyberpunkRed = cinemaError
    static let cyberpunkYellow = cinemaGoldLight
    static let cyberpunkBackground = cinemaBlack
    static let cyberpunkSurface = cinemaSurface
    static let cyberpunkSurfaceLight = cinemaSurfaceLight
    static let cyberpunkTextPrimary = cinemaTextPrimary
    static let cyberpunkTextSecondary = cinemaTextSecondary
    static let recordingRed = cinemaRecording
    static let successGreen = cinemaSuccess
}
