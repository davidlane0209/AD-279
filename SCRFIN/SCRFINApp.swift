//
//  SCRFINApp.swift
//  SCRFIN
//
//  Screen Recorder - Main App Entry Point
//

import SwiftUI
import AVFoundation

@main
struct SCRFINApp: App {
    
    init() {
        configureAudioSession()
        configureAppearance()
        DebugLogger.shared.system("🚀 App launched")
        DebugLogger.shared.logAppGroupStatus()
    }
    
    // MARK: - Audio Session Configuration
    
    private func configureAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            // Use .playback category to ensure audio plays through speakers
            // even when silent mode switch is on
            try audioSession.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try audioSession.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
    
    // MARK: - UIAppearance Configuration (iOS 15 compatible)
    
    private func configureAppearance() {
        // Navigation Bar Appearance
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor.black
        navBarAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.monospacedSystemFont(ofSize: 17, weight: .semibold)
        ]
        navBarAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.monospacedSystemFont(ofSize: 34, weight: .bold)
        ]
        
        // Navigation Bar Button Appearance
        let buttonAppearance = UIBarButtonItemAppearance()
        buttonAppearance.normal.titleTextAttributes = [
            .foregroundColor: UIColor(Color.cyberpunkCyan)
        ]
        navBarAppearance.buttonAppearance = buttonAppearance
        navBarAppearance.doneButtonAppearance = buttonAppearance
        
        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance
        UINavigationBar.appearance().tintColor = UIColor(Color.cyberpunkCyan)
        
        // Tab Bar Appearance
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor.black
        
        // Tab Bar Item Colors
        let tabItemAppearance = UITabBarItemAppearance()
        tabItemAppearance.normal.iconColor = UIColor.gray
        tabItemAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.gray]
        tabItemAppearance.selected.iconColor = UIColor(Color.cyberpunkCyan)
        tabItemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(Color.cyberpunkCyan)]
        
        tabBarAppearance.stackedLayoutAppearance = tabItemAppearance
        tabBarAppearance.inlineLayoutAppearance = tabItemAppearance
        tabBarAppearance.compactInlineLayoutAppearance = tabItemAppearance
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        }
        
        // Table View / List Appearance
        UITableView.appearance().backgroundColor = .black
        UITableViewCell.appearance().backgroundColor = .clear
        
        // Segmented Control Appearance
        UISegmentedControl.appearance().selectedSegmentTintColor = UIColor(Color.cyberpunkCyan)
        UISegmentedControl.appearance().setTitleTextAttributes([
            .foregroundColor: UIColor.black
        ], for: .selected)
        UISegmentedControl.appearance().setTitleTextAttributes([
            .foregroundColor: UIColor.white
        ], for: .normal)
        
        // Switch Appearance
        UISwitch.appearance().onTintColor = UIColor(Color.cyberpunkCyan)
        
        // Slider Appearance
        UISlider.appearance().minimumTrackTintColor = UIColor(Color.cyberpunkCyan)
        UISlider.appearance().maximumTrackTintColor = UIColor.darkGray
    }
}
