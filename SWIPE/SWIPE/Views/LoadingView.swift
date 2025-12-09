import SwiftUI

struct LoadingView: View {
    @State private var dotCount = 0

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 1.0, green: 0.35, blue: 0.6),
                    Color(red: 1.0, green: 0.55, blue: 0.2)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {

                Image("SwipeLogoGlyph")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 333, height: 333)   
                    .shadow(radius: 12)

                Text("SWIPE")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)

                Text("Loading" + String(repeating: ".", count: dotCount))
                    .font(.title3.bold())
                    .foregroundColor(.white.opacity(0.9))
            }
        }
        .onAppear {
            animateDots()
        }
    }

    private func animateDots() {
        Task {
            while true {
                try? await Task.sleep(nanoseconds: 400_000_000) // 0.4s
                withAnimation(.easeInOut(duration: 0.35)) {
                    dotCount = (dotCount + 1) % 4   //...
                }
            }
        }
    }
}
