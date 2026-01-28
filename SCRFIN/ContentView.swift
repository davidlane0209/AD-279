//
//  ContentView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Theater Navigation
//

import SwiftUI
import AVFoundation
import Photos

struct ContentView: View {
    @State private var selectedTab: Tab = .main
    
    enum Tab: String {
        case main = "Main"
        case recordings = "Recordings"
        case settings = "Settings"
    }
    
    var body: some View {
        ZStack {
            // Custom tab view with cinema styling
            TabView(selection: $selectedTab) {
                // Main Recording Tab
                MainView()
                    .tabItem {
                        Label("Record", systemImage: "video.circle.fill")
                    }
                    .tag(Tab.main)
                
                // Recordings List Tab
                RecordingsListTab()
                    .tabItem {
                        Label("Reels", systemImage: "film.stack")
                    }
                    .tag(Tab.recordings)
                
                // Settings Tab
                SettingsTab()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .tag(Tab.settings)
            }
            .accentColor(.cinemaGold)
        }
        .onAppear {
            // Request permissions on first launch
            requestPermissions()
            
            // Configure tab bar appearance
            configureTabBarAppearance()
        }
    }
    
    private func requestPermissions() {
        AVAudioSession.sharedInstance().requestRecordPermission { _ in }
        Task {
            await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
    }
    
    private func configureTabBarAppearance() {
        // Cinema-style tab bar
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color.cinemaDark)
        
        // Gold selected items
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(Color.cinemaGold)
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: UIColor(Color.cinemaGold),
            .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .medium)
        ]
        
        // Muted unselected items
        appearance.stackedLayoutAppearance.normal.iconColor = UIColor(Color.cinemaTextSecondary)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: UIColor(Color.cinemaTextSecondary),
            .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .regular)
        ]
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

// MARK: - Recordings List Tab (Cinema Reels)

struct RecordingsListTab: View {
    @StateObject private var recordingsManager = RecordingsManager.shared
    
    @State private var selectedRecording: Recording?
    @State private var recordingToRename: Recording?
    @State private var recordingToDelete: Recording?
    @State private var shareItem: ShareableURL?
    @State private var newName: String = ""
    @State private var showDeleteAlert = false
    @State private var showRenameAlert = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Theater background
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
                Text("Are you sure you want to delete this film reel?")
            }
            .alert("Rename Recording", isPresented: $showRenameAlert) {
                TextField("New title", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Rename") {
                    if let recording = recordingToRename {
                        renameRecording(recording, to: newName)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private var cinemaBackground: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            // Subtle velvet gradient
            LinearGradient(
                colors: [Color.velvetDeep.opacity(0.2), Color.cinemaBlack],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            // Vintage projector animation
            Image(systemName: "film")
                .font(.system(size: 48))
                .foregroundColor(.cinemaGold)
                .rotationEffect(.degrees(360))
                .animation(.linear(duration: 2).repeatForever(autoreverses: false), value: UUID())
            
            Text("Loading your film collection...")
                .font(.cinemaBody)
                .foregroundColor(.cinemaTextSecondary)
                .italic()
        }
    }
    
    private var emptyView: some View {
        VStack(spacing: 24) {
            // Empty film reel
            ZStack {
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.3), lineWidth: 3)
                    .frame(width: 100, height: 100)
                
                Circle()
                    .stroke(Color.cinemaGold.opacity(0.2), lineWidth: 2)
                    .frame(width: 60, height: 60)
                
                Circle()
                    .fill(Color.cinemaGold.opacity(0.1))
                    .frame(width: 30, height: 30)
                
                Image(systemName: "film")
                    .font(.system(size: 20))
                    .foregroundColor(.cinemaGold.opacity(0.5))
            }
            
            VStack(spacing: 8) {
                Text("No Films Yet")
                    .font(.cinemaTitle)
                    .foregroundColor(.cinemaTextPrimary)
                
                Text("Start recording to build your collection")
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
    }
    
    private var recordingsListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Collection header - like a film archive banner
                collectionHeader
                
                ForEach(recordingsManager.recordings) { recording in
                    RecordingRowView(recording: recording)
                        .onTapGesture {
                            selectedRecording = recording
                            HapticManager.shared.lightImpact()
                        }
                        .contextMenu {
                            Button { selectedRecording = recording } label: {
                                Label("Play", systemImage: "play.fill")
                            }
                            Button { shareItem = ShareableURL(url: recording.url) } label: {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                            Button { saveToPhotos(recording) } label: {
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
                            Button { duplicateRecording(recording) } label: {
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
                }
            }
            .padding()
        }
    }
    
    private var collectionHeader: some View {
        HStack {
            // Film reel icon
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
            
            // Total size badge
            Text(recordingsManager.totalRecordingsSizeFormatted)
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
    
    private func deleteRecording(_ recording: Recording) {
        Task { try? await recordingsManager.deleteRecording(recording) }
    }
    
    private func renameRecording(_ recording: Recording, to newName: String) {
        Task { try? await recordingsManager.renameRecording(recording, to: newName) }
    }
    
    private func duplicateRecording(_ recording: Recording) {
        Task { try? await recordingsManager.duplicateRecording(recording) }
    }
    
    private func saveToPhotos(_ recording: Recording) {
        Task { try? await recordingsManager.saveToPhotos(recording) }
    }
}

// MARK: - Settings Tab (Cinema Style)

struct SettingsTab: View {
    @StateObject private var recorderManager = ScreenRecorderManager.shared
    @State private var showDebug = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Cinema background
                Color.cinemaBlack.ignoresSafeArea()
                
                List {
                    // Recording Settings
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "film")
                                    .foregroundColor(.cinemaGold)
                                Text("Film Quality")
                                    .font(.cinemaBody)
                                    .foregroundColor(.cinemaTextPrimary)
                            }
                            
                            Picker("Quality", selection: $recorderManager.recordingQuality) {
                                ForEach(RecordingQuality.allCases) { quality in
                                    Text(quality.displayName).tag(quality)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            
                            Text(recorderManager.recordingQuality.estimatedSizeText)
                                .font(.cinemaCaption)
                                .foregroundColor(.cinemaGold)
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(Color.cinemaSurface)
                        
                        Toggle(isOn: $recorderManager.isMicrophoneEnabled) {
                            HStack {
                                Image(systemName: "mic.fill")
                                    .foregroundColor(.cinemaGold)
                                VStack(alignment: .leading) {
                                    Text("Sound Recording")
                                        .font(.cinemaBody)
                                        .foregroundColor(.cinemaTextPrimary)
                                }
                            }
                        }
                        .tint(.cinemaGold)
                        .listRowBackground(Color.cinemaSurface)
                        
                        Toggle(isOn: $recorderManager.autoSaveToPhotos) {
                            HStack {
                                Image(systemName: "photo.on.rectangle")
                                    .foregroundColor(.cinemaGold)
                                Text("Auto-save to Gallery")
                                    .font(.cinemaBody)
                                    .foregroundColor(.cinemaTextPrimary)
                            }
                        }
                        .tint(.cinemaGold)
                        .listRowBackground(Color.cinemaSurface)
                        
                    } header: {
                        HStack(spacing: 8) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                            Text("PRODUCTION")
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                        }
                        .font(.cinemaMono(11, weight: .bold))
                        .foregroundColor(.cinemaGold)
                    }
                    
                    // About
                    Section {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.cinemaGold)
                            Text("Version")
                                .font(.cinemaBody)
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                .font(.cinemaCaption)
                                .foregroundColor(.cinemaTextSecondary)
                        }
                        .listRowBackground(Color.cinemaSurface)
                    } header: {
                        HStack(spacing: 8) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                            Text("CREDITS")
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                        }
                        .font(.cinemaMono(11, weight: .bold))
                        .foregroundColor(.cinemaGold)
                    }
                    
                    // Debug
                    Section {
                        Button(action: { showDebug = true }) {
                            HStack {
                                Image(systemName: "film.stack")
                                    .foregroundColor(.cinemaWarning)
                                Text("Debug Console")
                                    .font(.cinemaBody)
                                    .foregroundColor(.cinemaTextPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.cinemaTextSecondary)
                            }
                        }
                        .listRowBackground(Color.cinemaSurface)
                    } header: {
                        HStack(spacing: 8) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                            Text("BACKSTAGE")
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                        }
                        .font(.cinemaMono(11, weight: .bold))
                        .foregroundColor(.cinemaGold)
                    }
                }
                .listStyle(InsetGroupedListStyle())
                .onAppear {
                    UITableView.appearance().backgroundColor = .clear
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showDebug) {
                DebugView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Preview

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .preferredColorScheme(.dark)
    }
}
#endif
