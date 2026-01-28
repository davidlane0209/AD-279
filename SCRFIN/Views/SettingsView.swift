//
//  SettingsView.swift
//  SCRFIN
//
//  Screen Recorder - Cinema Style Settings Screen
//

import SwiftUI
import Photos
import AVFoundation

struct SettingsView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var recorderManager = ScreenRecorderManager.shared
    
    @State private var showDebug = false
    @State private var microphonePermission: AVAudioSession.RecordPermission = .undetermined
    @State private var photosPermission: PHAuthorizationStatus = .notDetermined
    
    var body: some View {
        NavigationView {
            ZStack {
                // Cinema background
                cinemaBackground
                
                List {
                    // Recording Settings
                    recordingSettingsSection
                    
                    // Permissions
                    permissionsSection
                    
                    // Storage
                    storageSection
                    
                    // About
                    aboutSection
                    
                    // Debug
                    debugSection
                }
                .listStyle(InsetGroupedListStyle())
                .onAppear {
                    UITableView.appearance().backgroundColor = .clear
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaGold)
                }
            }
            .onAppear {
                checkPermissions()
            }
            .sheet(isPresented: $showDebug) {
                DebugView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Background
    
    private var cinemaBackground: some View {
        ZStack {
            Color.cinemaBlack.ignoresSafeArea()
            
            // Velvet texture at top
            LinearGradient(
                colors: [Color.velvetDeep.opacity(0.15), Color.cinemaBlack],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        }
    }
    
    // MARK: - Recording Settings Section
    
    private var recordingSettingsSection: some View {
        Section {
            // Quality Picker
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "film")
                        .foregroundColor(.cinemaGold)
                        .frame(width: 24)
                    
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
                .onChange(of: recorderManager.recordingQuality) { _ in
                    HapticManager.shared.selectionChanged()
                }
                
                Text(recorderManager.recordingQuality.description)
                    .font(.cinemaCaption)
                    .foregroundColor(.cinemaTextSecondary)
                    .italic()
                
                // Estimation badge
                HStack {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(recorderManager.recordingQuality.estimatedSizeText)
                }
                .font(.cinemaMono(11, weight: .medium))
                .foregroundColor(.cinemaGold)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.cinemaGold.opacity(0.1))
                .cornerRadius(4)
            }
            .padding(.vertical, 8)
            .listRowBackground(Color.cinemaSurface)
            
            // Microphone Toggle
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $recorderManager.isMicrophoneEnabled) {
                    HStack(spacing: 12) {
                        Image(systemName: "mic.fill")
                            .foregroundColor(.cinemaGold)
                            .frame(width: 24)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sound Recording")
                                .font(.cinemaBody)
                                .foregroundColor(.cinemaTextPrimary)
                            
                            Text("Capture voice with screen")
                                .font(.cinemaCaption)
                                .foregroundColor(.cinemaTextSecondary)
                                .italic()
                        }
                    }
                }
                .tint(.cinemaGold)
                .onChange(of: recorderManager.isMicrophoneEnabled) { _ in
                    HapticManager.shared.toggleChanged()
                }
                
                if recorderManager.isMicrophoneEnabled {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                        Text("Also enable microphone in iOS system dialog")
                            .font(.cinemaCaption)
                    }
                    .foregroundColor(.cinemaWarning)
                    .padding(8)
                    .background(Color.cinemaWarning.opacity(0.1))
                    .cornerRadius(6)
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
            // Auto-save Toggle
            Toggle(isOn: $recorderManager.autoSaveToPhotos) {
                HStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle")
                        .foregroundColor(.cinemaGold)
                        .frame(width: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-save to Gallery")
                            .font(.cinemaBody)
                            .foregroundColor(.cinemaTextPrimary)
                        
                        Text("Automatically archive to Photo Library")
                            .font(.cinemaCaption)
                            .foregroundColor(.cinemaTextSecondary)
                            .italic()
                    }
                }
            }
            .tint(.cinemaGold)
            .onChange(of: recorderManager.autoSaveToPhotos) { _ in
                HapticManager.shared.toggleChanged()
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "PRODUCTION", icon: "film.fill")
        }
    }
    
    // MARK: - Permissions Section
    
    private var permissionsSection: some View {
        Section {
            // Microphone Permission
            permissionRow(
                icon: "mic.fill",
                title: "Microphone",
                status: microphonePermissionText,
                isGranted: microphonePermission == .granted
            )
            
            // Photos Permission
            permissionRow(
                icon: "photo.fill",
                title: "Photo Library",
                status: photosPermissionText,
                isGranted: photosPermission == .authorized || photosPermission == .limited
            )
            
            // Open Settings Button
            Button(action: openSettings) {
                HStack(spacing: 12) {
                    Image(systemName: "gear")
                        .foregroundColor(.cinemaGold)
                        .frame(width: 24)
                    
                    Text("Open System Settings")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaGold)
                    
                    Spacer()
                    
                    Image(systemName: "arrow.up.right.square")
                        .font(.system(size: 14))
                        .foregroundColor(.cinemaGold.opacity(0.5))
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "PERMISSIONS", icon: "checkmark.shield.fill")
        }
    }
    
    // MARK: - Storage Section
    
    private var storageSection: some View {
        Section {
            HStack(spacing: 12) {
                // Film reel icon
                ZStack {
                    Circle()
                        .stroke(Color.cinemaGold, lineWidth: 1.5)
                        .frame(width: 28, height: 28)
                    Circle()
                        .fill(Color.cinemaGold.opacity(0.2))
                        .frame(width: 12, height: 12)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Film Archive")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaTextPrimary)
                    
                    Text("\(RecordingsManager.shared.recordings.count) reels in collection")
                        .font(.cinemaCaption)
                        .foregroundColor(.cinemaTextSecondary)
                        .italic()
                }
                
                Spacer()
                
                Text(RecordingsManager.shared.totalRecordingsSizeFormatted)
                    .font(.cinemaMono(13, weight: .semibold))
                    .foregroundColor(.cinemaGold)
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "ARCHIVE", icon: "film.stack.fill")
        }
    }
    
    // MARK: - About Section
    
    private var aboutSection: some View {
        Section {
            aboutRow(icon: "info.circle", title: "Version", value: appVersion)
            aboutRow(icon: "hammer", title: "Build", value: buildNumber)
            
        } header: {
            sectionHeader(title: "CREDITS", icon: "star.fill")
        }
    }
    
    // MARK: - Debug Section
    
    private var debugSection: some View {
        Section {
            Button(action: { showDebug = true }) {
                HStack(spacing: 12) {
                    Image(systemName: "film.stack")
                        .foregroundColor(.cinemaWarning)
                        .frame(width: 24)
                    
                    Text("Debug Console")
                        .font(.cinemaBody)
                        .foregroundColor(.cinemaTextPrimary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.cinemaTextSecondary)
                }
            }
            .listRowBackground(Color.cinemaSurface)
            
        } header: {
            sectionHeader(title: "BACKSTAGE", icon: "wrench.and.screwdriver.fill")
        }
    }
    
    // MARK: - Helper Views
    
    private func sectionHeader(title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "star.fill")
                .font(.system(size: 6))
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(title)
            Image(systemName: icon)
                .font(.system(size: 10))
            Image(systemName: "star.fill")
                .font(.system(size: 6))
        }
        .font(.cinemaMono(10, weight: .bold))
        .foregroundColor(.cinemaGold)
    }
    
    private func permissionRow(icon: String, title: String, status: String, isGranted: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.cinemaGold)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.cinemaBody)
                    .foregroundColor(.cinemaTextPrimary)
                
                Text(status)
                    .font(.cinemaCaption)
                    .foregroundColor(isGranted ? .cinemaSuccess : .cinemaTextSecondary)
            }
            
            Spacer()
            
            Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isGranted ? .cinemaSuccess : .cinemaError)
        }
        .listRowBackground(Color.cinemaSurface)
    }
    
    private func aboutRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.cinemaGold)
                .frame(width: 24)
            
            Text(title)
                .font(.cinemaBody)
                .foregroundColor(.cinemaTextPrimary)
            
            Spacer()
            
            Text(value)
                .font(.cinemaMono(13, weight: .regular))
                .foregroundColor(.cinemaTextSecondary)
        }
        .listRowBackground(Color.cinemaSurface)
    }
    
    // MARK: - Computed Properties
    
    private var microphonePermissionText: String {
        switch microphonePermission {
        case .granted: return "Access Granted"
        case .denied: return "Denied - Enable in Settings"
        case .undetermined: return "Not Requested"
        @unknown default: return "Unknown"
        }
    }
    
    private var photosPermissionText: String {
        switch photosPermission {
        case .authorized: return "Full Access"
        case .limited: return "Limited Access"
        case .denied: return "Denied - Enable in Settings"
        case .notDetermined: return "Not Requested"
        case .restricted: return "Restricted"
        @unknown default: return "Unknown"
        }
    }
    
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
    
    private func checkPermissions() {
        microphonePermission = AVAudioSession.sharedInstance().recordPermission
        photosPermission = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }
    
    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Preview

#if DEBUG
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .preferredColorScheme(.dark)
    }
}
#endif
