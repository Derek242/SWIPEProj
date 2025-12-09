import SwiftUI

@main
struct SWIPEApp: App {
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                NavigationStack {
                    HomeView()
                }

                if showSplash {
                    LoadingView()
                        .transition(
                            .opacity.combined(with: .scale(scale: 1.1))
                        )
                        .zIndex(1)
                }
            }
            .task {
                // keep splash for ~1.3 seconds, then fade out
                try? await Task.sleep(nanoseconds: 2_800_000_000)

                withAnimation(.easeOut(duration: 0.5)) {
                    showSplash = false
                }
            }
        }
    }
}
