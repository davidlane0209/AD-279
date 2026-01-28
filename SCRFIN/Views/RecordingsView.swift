//
//  RecordingsView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Film Archive Screen
//

import SwiftUI

struct RecordingsView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var recordingsManager = RecordingsManager.shared
    
    @State private var selectedRecording: Recording?
    @State private var recordingToRename: Recording?
    @State private var recordingToDelete: Recording?
    @State private var recordingToEdit: Recording?
    @State private var shareItem: ShareableURL?
    @State private var newName: String = ""
    @State private var showDeleteAlert = false
    @State private var showRenameAlert = false
    @State private var showSystemEditor = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Cinema background
                cinemaBackground
                
                if recordingsManager.isLoading {
                    loadingView
                } else if recordingsManager.recordings.isEmpty {
                    emptyView
                } else {
                    recordingsListView
                }
            }
            .navigationTitle("Film Reels")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaGold)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await recordingsManager.loadRecordings()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.cinemaGold)
                    }
                }
            }
            .sheet(item: $selectedRecording) { recording in
                VideoPlayerView(recording: recording)
            }
            .shareSheet(item: $shareItem)
            .alert("Delete Recording", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let recording = recordingToDelete {
                        deleteRecording(recording)
                    }
                }
            } message: {
                Text("Are you sure you want to delete this film reel? This action cannot be undone.")
            }
            .alert("Rename Recording", isPresented: $showRenameAlert) {
                TextField("New title", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Rename") {
                    if let recording = recordingToRename {
                        renameRecording(recording, to: newName)
                    }
                }
            } message: {
                Text("Enter a new title for this film")
            }
            .systemVideoEditor(
                isPresented: $showSystemEditor,
                videoURL: recordingToEdit?.url,
                onSave: handleEditedVideo
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Background
    
    private var cinemaBackground: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            // Velvet gradient
            LinearGradient(
                colors: [Color.velvetDeep.opacity(0.2), Color.cinemaBlack],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
            
            // Film strip decorations on sides
            HStack {
                FilmStripView(height: 16, isVertical: true)
                    .frame(width: 16)
                    .opacity(0.15)
                Spacer()
                FilmStripView(height: 16, isVertical: true)
                    .frame(width: 16)
                    .opacity(0.15)
            }
            .ignoresSafeArea()
        }
    }
    
    // MARK: - Handle Edited Video
    
    private func handleEditedVideo(_ editedURL: URL) {
        Task {
            do {
                try await saveEditedVideoToRecordings(from: editedURL)
                await recordingsManager.loadRecordings()
                HapticManager.shared.success()
            } catch {
                logError("Failed to save edited video: \(error.localizedDescription)")
            }
        }
    }
    
    private func saveEditedVideoToRecordings(from tempURL: URL) async throws {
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
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 24) {
            // Animated film reel
            ZStack {
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 3)
                    .frame(width: 80, height: 80)
                
                Circle()
                    .stroke(Color.cinemaGold, lineWidth: 3)
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(360))
                    .animation(.linear(duration: 2).repeatForever(autoreverses: false), value: UUID())
                
                Image(systemName: "film")
                    .font(.system(size: 30))
                    .foregroundColor(.cinemaGold)
            }
            
            Text("Loading your film collection...")
                .font(.cinemaBody)
                .foregroundColor(.cinemaTextSecondary)
                .italic()
        }
    }
    
    // MARK: - Empty View
    
    private var emptyView: some View {
        VStack(spacing: 32) {
            // Empty reel icon
            ZStack {
                // Outer reel
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 4)
                    .frame(width: 120, height: 120)
                
                // Spokes
                ForEach(0..<8, id: \.self) { i in
                    Rectangle()
                        .fill(Color.cinemaGold.opacity(0.2))
                        .frame(width: 2, height: 50)
                        .offset(y: -25)
                        .rotationEffect(.degrees(Double(i) * 45))
                }
                
                // Center hub
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.4), lineWidth: 2)
                    .frame(width: 40, height: 40)
                
                Circle()
                    .fill(Color.cinemaGold.opacity(0.1))
                    .frame(width: 20, height: 20)
            }
            
            VStack(spacing: 12) {
                Text("No Films Yet")
                    .font(.cinemaTitle)
                    .foregroundColor(.cinemaTextPrimary)
                
                Text("Start recording to build your collection")
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .multilineTextAlignment(.center)
            }
            
            // Decorative line
            CinemaDivider()
                .padding(.horizontal, 60)
        }
        .padding()
    }
    
    // MARK: - Recordings List
    
    private var recordingsListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Archive header
                storageInfoHeader
                
                ForEach(recordingsManager.recordings) { recording in
                    RecordingRowView(recording: recording)
                        .onTapGesture {
                            selectedRecording = recording
                            HapticManager.shared.lightImpact()
                        }
                        .contextMenu {
                            contextMenuItems(for: recording)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                recordingToDelete = recording
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                shareItem = ShareableURL(url: recording.url)
                            } label: {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                            .tint(.cinemaGold)
                        }
                }
            }
            .padding()
        }
    }
    
    // MARK: - Storage Info Header
    
    private var storageInfoHeader: some View {
        HStack {
            // Film archive icon
            ZStack {
                Circle()
                    .stroke(Color.cinemaGold, lineWidth: 1.5)
                    .frame(width: 28, height: 28)
                Circle()
                    .fill(Color.cinemaGold)
                    .frame(width: 8, height: 8)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("FILM ARCHIVE")
                    .font(.cinemaMono(10, weight: .bold))
                    .foregroundColor(.cinemaGold)
                
                Text("\(recordingsManager.recordings.count) reels")
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
            }
            
            Spacer()
            
            // Storage badge
            HStack(spacing: 4) {
                Image(systemName: "internaldrive")
                    .font(.system(size: 10))
                Text(recordingsManager.totalRecordingsSizeFormatted)
            }
            .font(.cinemaMono(11, weight: .medium))
            .foregroundColor(.cinemaGold)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.cinemaSurface)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 1)
            )
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
    }
    
    // MARK: - Context Menu
    
    @ViewBuilder
    private func contextMenuItems(for recording: Recording) -> some View {
        Button {
            selectedRecording = recording
        } label: {
            Label("Play", systemImage: "play.fill")
        }
        
        Button {
            recordingToEdit = recording
            showSystemEditor = true
        } label: {
            Label("Edit (Trim)", systemImage: "scissors")
        }
        
        Button {
            shareItem = ShareableURL(url: recording.url)
        } label: {
            Label("Share", systemImage: "square.and.arrow.up")
        }
        
        Button {
            saveToPhotos(recording)
        } label: {
            Label("Save to Photos", systemImage: "photo.on.rectangle")
        }
        
        Divider()
        
        Button {
            recordingToRename = recording
            newName = recording.displayName
            showRenameAlert = true
        } label: {
            Label("Rename", systemImage: "pencil")
        }
        
        Button {
            duplicateRecording(recording)
        } label: {
            Label("Duplicate", systemImage: "doc.on.doc")
        }
        
        Divider()
        
        Button(role: .destructive) {
            recordingToDelete = recording
            showDeleteAlert = true
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
    
    // MARK: - Actions
    
    private func deleteRecording(_ recording: Recording) {
        Task {
            do {
                try await recordingsManager.deleteRecording(recording)
            } catch {
                logError("Failed to delete: \(error.localizedDescription)")
            }
        }
    }
    
    private func renameRecording(_ recording: Recording, to newName: String) {
        Task {
            do {
                try await recordingsManager.renameRecording(recording, to: newName)
            } catch {
                logError("Failed to rename: \(error.localizedDescription)")
            }
        }
    }
    
    private func duplicateRecording(_ recording: Recording) {
        Task {
            do {
                try await recordingsManager.duplicateRecording(recording)
            } catch {
                logError("Failed to duplicate: \(error.localizedDescription)")
            }
        }
    }
    
    private func saveToPhotos(_ recording: Recording) {
        Task {
            do {
                try await recordingsManager.saveToPhotos(recording)
            } catch {
                logError("Failed to save to photos: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct RecordingsView_Previews: PreviewProvider {
    static var previews: some View {
        RecordingsView()
            .preferredColorScheme(.dark)
    }
}
#endif
