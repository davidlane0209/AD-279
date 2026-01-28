//
//  SystemVideoEditor.swift
//  SCRFIN
//
//  iOS System Video Editor wrapper (UIVideoEditorController)
//  Provides the same editing experience as the Photos app
//

import SwiftUI
import UIKit
import MobileCoreServices

/// SwiftUI wrapper for iOS system video editor (UIVideoEditorController)
struct SystemVideoEditor: UIViewControllerRepresentable {
    let videoURL: URL
    let onSave: (URL) -> Void
    let onCancel: () -> Void
    
    func makeUIViewController(context: Context) -> UIViewController {
        // Check if video can be edited
        guard UIVideoEditorController.canEditVideo(atPath: videoURL.path) else {
            logError("Video cannot be edited: \(videoURL.path)")
            // Return a placeholder that will dismiss
            let alert = UIAlertController(
                title: "Cannot Edit",
                message: "This video format is not supported for editing.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                onCancel()
            })
            return alert
        }
        
        let editor = UIVideoEditorController()
        editor.videoPath = videoURL.path
        editor.videoMaximumDuration = 600 // 10 minutes max
        editor.videoQuality = .typeHigh
        editor.delegate = context.coordinator
        
        return editor
    }
    
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onSave: onSave, onCancel: onCancel)
    }
    
    class Coordinator: NSObject, UIVideoEditorControllerDelegate, UINavigationControllerDelegate {
        let onSave: (URL) -> Void
        let onCancel: () -> Void
        
        init(onSave: @escaping (URL) -> Void, onCancel: @escaping () -> Void) {
            self.onSave = onSave
            self.onCancel = onCancel
        }
        
        func videoEditorController(_ editor: UIVideoEditorController, didSaveEditedVideoToPath editedVideoPath: String) {
            logSuccess("Video edited and saved to: \(editedVideoPath)")
            let editedURL = URL(fileURLWithPath: editedVideoPath)
            onSave(editedURL)
        }
        
        func videoEditorControllerDidCancel(_ editor: UIVideoEditorController) {
            logInfo("Video editing cancelled")
            onCancel()
        }
        
        func videoEditorController(_ editor: UIVideoEditorController, didFailWithError error: Error) {
            logError("Video editing failed: \(error.localizedDescription)")
            onCancel()
        }
    }
}

/// View modifier to present system video editor
struct SystemVideoEditorModifier: ViewModifier {
    @Binding var isPresented: Bool
    let videoURL: URL?
    let onSave: (URL) -> Void
    
    func body(content: Content) -> some View {
        content
            .fullScreenCover(isPresented: $isPresented) {
                if let url = videoURL {
                    SystemVideoEditor(
                        videoURL: url,
                        onSave: { editedURL in
                            isPresented = false
                            onSave(editedURL)
                        },
                        onCancel: {
                            isPresented = false
                        }
                    )
                    .ignoresSafeArea()
                }
            }
    }
}

extension View {
    func systemVideoEditor(
        isPresented: Binding<Bool>,
        videoURL: URL?,
        onSave: @escaping (URL) -> Void
    ) -> some View {
        modifier(SystemVideoEditorModifier(
            isPresented: isPresented,
            videoURL: videoURL,
            onSave: onSave
        ))
    }
}

// MARK: - Check if editing is available

extension URL {
    var canBeEditedWithSystemEditor: Bool {
        UIVideoEditorController.canEditVideo(atPath: self.path)
    }
}
