//
//  RecordingRowView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Ticket Style Recording Card
//

import SwiftUI

struct RecordingRowView: View {
    let recording: Recording
    
    var body: some View {
        HStack(spacing: 0) {
            // Left stub (tear-off section)
            leftStub
            
            // Perforation line
            perforationLine
            
            // Main ticket body
            mainTicketBody
        }
        .frame(height: 100)
        .background(ticketBackground)
        .clipShape(TicketShape())
        .overlay(
            TicketShape()
                .stroke(
                    LinearGradient(
                        colors: [Color.cinemaGold.opacity(0.5), Color.cinemaGold.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.3), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Left Stub
    
    private var leftStub: some View {
        VStack(spacing: 4) {
            // Film reel icon
            ZStack {
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.6), lineWidth: 1.5)
                    .frame(width: 36, height: 36)
                
                Circle()
                    .fill(Color.cinemaGold.opacity(0.1))
                    .frame(width: 24, height: 24)
                
                Image(systemName: "play.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.cinemaGold)
            }
            
            // Duration
            Text(recording.durationText)
                .font(.cinemaMono(10, weight: .bold))
                .foregroundColor(.cinemaGold)
        }
        .frame(width: 60)
        .padding(.vertical, 8)
    }
    
    // MARK: - Perforation Line
    
    private var perforationLine: some View {
        VStack(spacing: 6) {
            ForEach(0..<8, id: \.self) { _ in
                Circle()
                    .fill(Color.cinemaBlack.opacity(0.5))
                    .frame(width: 4, height: 4)
            }
        }
        .padding(.horizontal, 4)
    }
    
    // MARK: - Main Ticket Body
    
    private var mainTicketBody: some View {
        HStack(spacing: 12) {
            // Thumbnail - styled as film frame
            thumbnailView
            
            // Info
            VStack(alignment: .leading, spacing: 6) {
                // Title - like movie name
                Text(recording.displayName)
                    .font(.cinemaHeadline)
                    .foregroundColor(.cinemaTextPrimary)
                    .lineLimit(1)
                
                // Technical specs
                HStack(spacing: 12) {
                    // Size badge
                    HStack(spacing: 4) {
                        Image(systemName: "film")
                            .font(.system(size: 10))
                        Text(recording.fileSizeText)
                    }
                    .font(.cinemaMono(10, weight: .medium))
                    .foregroundColor(.cinemaTextSecondary)
                    
                    // Duration badge
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10))
                        Text(recording.durationText)
                    }
                    .font(.cinemaMono(10, weight: .medium))
                    .foregroundColor(.cinemaTextSecondary)
                }
                
                // Date - styled as premiere date
                HStack(spacing: 4) {
                    Text("PREMIERED")
                        .font(.cinemaMono(8, weight: .bold))
                        .foregroundColor(.cinemaGold.opacity(0.6))
                    Text(recording.relativeDateText)
                        .font(.cinemaMono(10, weight: .regular))
                        .foregroundColor(.cinemaGold)
                }
            }
            
            Spacer()
            
            // Arrow/chevron - styled as ticket arrow
            VStack {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.cinemaGold.opacity(0.5))
            }
            .frame(width: 24)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
    
    // MARK: - Thumbnail View
    
    @ViewBuilder
    private var thumbnailView: some View {
        ZStack {
            if let thumbnail = recording.thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 70, height: 52)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color.cinemaSurfaceLight)
                    .frame(width: 70, height: 52)
                    .overlay(
                        Image(systemName: "film")
                            .font(.system(size: 20))
                            .foregroundColor(.cinemaGold.opacity(0.3))
                    )
            }
            
            // Film frame overlay
            Rectangle()
                .stroke(Color.cinemaGold.opacity(0.4), lineWidth: 1)
                .frame(width: 70, height: 52)
            
            // Film sprocket holes top
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.cinemaBlack.opacity(0.6))
                        .frame(width: 6, height: 3)
                }
            }
            .offset(y: -22)
            
            // Film sprocket holes bottom
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.cinemaBlack.opacity(0.6))
                        .frame(width: 6, height: 3)
                }
            }
            .offset(y: 22)
        }
        .frame(width: 70, height: 52)
    }
    
    // MARK: - Ticket Background
    
    private var ticketBackground: some View {
        LinearGradient(
            colors: [
                Color.cinemaSurface,
                Color.cinemaSurfaceLight.opacity(0.8),
                Color.cinemaSurface
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Compact Row View (Cinema Poster Style)

struct RecordingCompactRowView: View {
    let recording: Recording
    
    var body: some View {
        HStack(spacing: 12) {
            // Mini poster thumbnail
            ZStack {
                if let thumbnail = recording.thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 50, height: 38)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.cinemaSurfaceLight)
                        .frame(width: 50, height: 38)
                        .overlay(
                            Image(systemName: "film")
                                .font(.system(size: 14))
                                .foregroundColor(.cinemaGold.opacity(0.4))
                        )
                }
            }
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
            )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(recording.displayName)
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaTextPrimary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(recording.durationText)
                    Text("•")
                    Text(recording.fileSizeText)
                }
                .font(.cinemaCaption)
                .foregroundColor(.cinemaTextSecondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Film Reel Card Style (Alternative)

struct FilmReelCardView: View {
    let recording: Recording
    
    var body: some View {
        VStack(spacing: 0) {
            // Top film strip
            filmStripSection
            
            // Main content area (like projection screen)
            ZStack {
                // Background
                Rectangle()
                    .fill(Color.cinemaSurface)
                
                HStack(spacing: 16) {
                    // Thumbnail
                    if let thumbnail = recording.thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 100, height: 75)
                            .clipped()
                            .cornerRadius(4)
                    } else {
                        Rectangle()
                            .fill(Color.cinemaSurfaceLight)
                            .frame(width: 100, height: 75)
                            .cornerRadius(4)
                            .overlay(
                                Image(systemName: "film")
                                    .font(.system(size: 30))
                                    .foregroundColor(.cinemaGold.opacity(0.3))
                            )
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(recording.displayName)
                            .font(.cinemaHeadline)
                            .foregroundColor(.cinemaTextPrimary)
                            .lineLimit(2)
                        
                        HStack(spacing: 16) {
                            Label(recording.durationText, systemImage: "clock")
                            Label(recording.fileSizeText, systemImage: "doc")
                        }
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                        
                        Text(recording.relativeDateText)
                            .font(.cinemaCaption)
                            .foregroundColor(.cinemaGold)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(.cinemaGold.opacity(0.5))
                }
                .padding(16)
            }
            
            // Bottom film strip
            filmStripSection
        }
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var filmStripSection: some View {
        HStack(spacing: 0) {
            ForEach(0..<20, id: \.self) { i in
                Rectangle()
                    .fill(i % 2 == 0 ? Color.filmStrip : Color.filmSprocket)
                    .frame(width: 20, height: 12)
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct RecordingRowView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            VStack(spacing: 16) {
                RecordingRowView(recording: Recording(
                    url: URL(fileURLWithPath: "/test/ScreenRec_2025-01-16.mp4"),
                    fileName: "ScreenRec_2025-01-16_14-30-45.mp4",
                    createdAt: Date().addingTimeInterval(-3600),
                    duration: 125,
                    fileSize: 15_000_000
                ))
                
                RecordingCompactRowView(recording: Recording(
                    url: URL(fileURLWithPath: "/test/ScreenRec_2025-01-16.mp4"),
                    fileName: "Another_Recording.mp4",
                    createdAt: Date().addingTimeInterval(-86400),
                    duration: 65,
                    fileSize: 8_500_000
                ))
                
                FilmReelCardView(recording: Recording(
                    url: URL(fileURLWithPath: "/test/ScreenRec_2025-01-16.mp4"),
                    fileName: "Epic_Movie.mp4",
                    createdAt: Date().addingTimeInterval(-172800),
                    duration: 300,
                    fileSize: 50_000_000
                ))
            }
            .padding()
        }
        .preferredColorScheme(.dark)
    }
}
#endif
