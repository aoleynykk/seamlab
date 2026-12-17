import SwiftUI
import SeamUI

@main
struct SeamLabDemo: App {
    var body: some Scene {
        WindowGroup { InspectorScreen() }
    }
}

private struct InspectorScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> InspectorDemoViewController {
        InspectorDemoViewController()
    }

    func updateUIViewController(_ controller: InspectorDemoViewController, context: Context) {}
}
