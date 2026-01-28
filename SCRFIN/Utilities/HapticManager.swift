//
//  HapticManager.swift
//  SCRFIN
//
//  Screen Recorder - Haptic Feedback Manager
//

import UIKit

final class HapticManager {
    static let shared = HapticManager()
    
    private let impactLight: UIImpactFeedbackGenerator
    private let impactMedium: UIImpactFeedbackGenerator
    private let impactHeavy: UIImpactFeedbackGenerator
    private let selection: UISelectionFeedbackGenerator
    private let notification: UINotificationFeedbackGenerator
    
    private init() {
        impactLight = UIImpactFeedbackGenerator(style: .light)
        impactMedium = UIImpactFeedbackGenerator(style: .medium)
        impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
        selection = UISelectionFeedbackGenerator()
        notification = UINotificationFeedbackGenerator()
        
        // Prepare generators for better responsiveness
        prepareAll()
    }
    
    // MARK: - Preparation
    
    func prepareAll() {
        impactLight.prepare()
        impactMedium.prepare()
        impactHeavy.prepare()
        selection.prepare()
        notification.prepare()
    }
    
    // MARK: - Impact Feedback
    
    func lightImpact() {
        impactLight.impactOccurred()
        impactLight.prepare()
    }
    
    func mediumImpact() {
        impactMedium.impactOccurred()
        impactMedium.prepare()
    }
    
    func heavyImpact() {
        impactHeavy.impactOccurred()
        impactHeavy.prepare()
    }
    
    // MARK: - Selection Feedback
    
    func selectionChanged() {
        selection.selectionChanged()
        selection.prepare()
    }
    
    // MARK: - Notification Feedback
    
    func success() {
        notification.notificationOccurred(.success)
        notification.prepare()
    }
    
    func warning() {
        notification.notificationOccurred(.warning)
        notification.prepare()
    }
    
    func error() {
        notification.notificationOccurred(.error)
        notification.prepare()
    }
    
    // MARK: - Custom Patterns
    
    /// Recording started - strong double tap
    func recordingStarted() {
        heavyImpact()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.heavyImpact()
        }
    }
    
    /// Recording stopped - success notification
    func recordingStopped() {
        success()
    }
    
    /// Button tap - light impact
    func buttonTap() {
        lightImpact()
    }
    
    /// Toggle switched - selection feedback
    func toggleChanged() {
        selectionChanged()
    }
    
    /// Delete action - warning
    func deleteAction() {
        warning()
    }
    
    /// Error occurred - error notification
    func errorOccurred() {
        error()
    }
}
