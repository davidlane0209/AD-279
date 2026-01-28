//
//  ShareSheet.swift
//  SCRFIN
//
//  Screen Recorder - Share Sheet UIViewControllerRepresentable
//

import SwiftUI
import UIKit

/// Wrapper for identifiable URL for sheet(item:)
struct ShareableURL: Identifiable {
    let id = UUID()
    let url: URL
}

/// UIActivityViewController wrapper for SwiftUI
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let excludedActivityTypes: [UIActivity.ActivityType]?
    var completion: ((Bool) -> Void)?
    
    init(
        items: [Any],
        excludedActivityTypes: [UIActivity.ActivityType]? = nil,
        completion: ((Bool) -> Void)? = nil
    ) {
        self.items = items
        self.excludedActivityTypes = excludedActivityTypes
        self.completion = completion
    }
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
        
        controller.excludedActivityTypes = excludedActivityTypes
        
        controller.completionWithItemsHandler = { _, completed, _, _ in
            completion?(completed)
        }
        
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No update needed
    }
}

// MARK: - Share Sheet Modifier

struct ShareSheetModifier: ViewModifier {
    @Binding var shareItem: ShareableURL?
    var completion: ((Bool) -> Void)?
    
    func body(content: Content) -> some View {
        content
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url], completion: completion)
            }
    }
}

extension View {
    func shareSheet(item: Binding<ShareableURL?>, completion: ((Bool) -> Void)? = nil) -> some View {
        modifier(ShareSheetModifier(shareItem: item, completion: completion))
    }
}
