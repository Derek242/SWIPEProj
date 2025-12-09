import SwiftUI
import UIKit

// UIKit UIActivityViewController wrapped for SwiftUI.

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {
        // nothing to update dynamically
    }
}
