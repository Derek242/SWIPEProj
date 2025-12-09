import SwiftUI

enum BottomNavSelection {
    case albums
    case gallery
    case bin
}

struct BottomTab: View {
    let icon: String
    let label: String
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))

            Text(label)
                .font(.caption)
        }
        .padding(10)
        .background(
            Group {
                if isSelected {
                    Circle()
                        .fill(Color.purple.opacity(0.2))
                }
            }
        )
    }
}


struct BottomNavBar: View {
    let selected: BottomNavSelection

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 1.0, green: 0.35, blue: 0.6),
                    Color(red: 1.0, green: 0.55, blue: 0.2)
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
            .ignoresSafeArea(edges: .bottom)

            HStack {
                // Albums
                NavigationLink {
                    HomeView()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 32, weight: .semibold))
                        Text("Albums")
                            .font(.caption2)
                    }
                    .foregroundColor(.white.opacity(selected == .albums ? 1.0 : 0.65))
                }

                Spacer(minLength: 8)

                // AI Gallery
                NavigationLink {
                    AIGalleryPopup()
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(red: 1.0, green: 0.45, blue: 0.7),
                                            Color(red: 0.9, green: 0.3, blue: 0.9)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 102, height: 102)
                                .shadow(radius: 12)

                            Image(systemName: "camera.aperture")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(.white)

                            Image(systemName: "sparkles")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white.opacity(0.9))
                                .offset(x: 20, y: -22)
                        }

                        Text("AI Gallery")
                            .font(.footnote)
                            .foregroundColor(.white)
                    }
                    .offset(y: -4)
                }

                Spacer(minLength: 8)

                // Bin
                NavigationLink {
                    DeletionView()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 32, weight: .semibold))
                        Text("Bin")
                            .font(.caption2)
                    }
                    .foregroundColor(.white.opacity(selected == .bin ? 1.0 : 0.65))
                }
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 6)
        }
        .frame(height: 100, alignment: .bottom)
    }
}
