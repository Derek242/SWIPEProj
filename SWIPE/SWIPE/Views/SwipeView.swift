import SwiftUI
import Photos
import UIKit   // needed for UIImage

// MARK: - SwipeView

struct SwipeView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var photoManager = PhotoLibraryManager.shared

    // If nil → we fetch from album or allPhotos.
    private let incomingPhotos: [PhotoItem]?
    let title: String
    let album: PHAssetCollection?    // which album this view is for

    @State private var photos: [PhotoItem] = []
    @State private var currentIndex: Int = 0
    @State private var dragOffset: CGSize = .zero
    @State private var showAIPopup = false
    @State private var shareImage: UIImage? = nil
    @State private var isShareSheetPresented: Bool = false
    
    // One-time instructions overlay (Req 10: AppStorage)
    @AppStorage("hasSeenSwipeInstructions") private var hasSeenSwipeInstructions: Bool = false
    @State private var showInstructions: Bool = false

    private let swipeThreshold: CGFloat = 40

    init(
        photos: [PhotoItem]? = nil,
        title: String = "Swipe",
        album: PHAssetCollection? = nil
    ) {
        self.incomingPhotos = photos
        self.title = title
        self.album = album
    }

    var body: some View {
        ZStack {
            mainContent

            // Swipe instructions overlay
            if showInstructions {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .transition(.opacity)

                VStack(spacing: 16) {
                    Text("How SWIPE works")
                        .font(.title3.bold())

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Swipe LEFT to send a photo to the Bin", systemImage: "arrow.left")
                        Label("Swipe RIGHT to keep the photo", systemImage: "arrow.right")
                        Label("Go to the Bin tab to restore or permanently delete", systemImage: "trash")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        withAnimation(.spring()) {
                            hasSeenSwipeInstructions = true
                            showInstructions = false
                        }
                    } label: {
                        Text("Got it")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.9))
                            .foregroundColor(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.top, 4)
                }
                .padding(24)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(radius: 20)
                .padding(.horizontal, 32)
                .transition(.scale.combined(with: .opacity))
            }

            // AI popup overlay
            if showAIPopup {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation {
                            showAIPopup = false
                        }
                    }

                AIGalleryPopup(isPresented: $showAIPopup)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        shareCurrent()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }

                    Button {
                        withAnimation {
                            showAIPopup = true
                        }
                    } label: {
                        Image(systemName: "wand.and.stars")
                    }
                }
            }
        }
        .onAppear {
            if photos.isEmpty {
                if let provided = incomingPhotos, !provided.isEmpty {
                    photos = provided
                } else if let album {
                    photoManager.markAlbumOpened(album)

                    // ⬅️ 50 random photos from this album
                    photos = photoManager.randomPhotos(in: album, maxCount: 50)
                } else {
                    // Optionally: also limit the global swipe feed
                    let shuffled = photoManager.shuffledPhotos()
                    photos = Array(shuffled.prefix(50))
                }
                currentIndex = 0
            }

            if !hasSeenSwipeInstructions {
                withAnimation(.spring()) {
                    showInstructions = true
                }
            }
        }


        .sheet(isPresented: $isShareSheetPresented) {
            if let imageToShare = shareImage {
                ShareSheet(items: [imageToShare])
            } else {
                Text("Nothing to share")
            }
        }
    }

    // MARK: - Main content

    private var mainContent: some View {
        VStack {
            Spacer()

            if !photos.isEmpty && currentIndex < photos.count {
                Text("\(currentIndex + 1) / \(photos.count)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 8)

                let item = photos[currentIndex]

                SwipeCard(photoItem: item, dragOffset: $dragOffset)
                    .id(item.id)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                handleSwipe(translation: value.translation)
                            }
                    )
                    .padding(.bottom, 12)

            } else if photos.isEmpty {
                Text("No photos to show")
                    .foregroundColor(.secondary)
            } else {
                VStack(spacing: 16) {
                    Text("You're all caught up!")
                        .font(.title2.bold())
                    Button("Back to Home") {
                        dismiss()
                    }
                }
            }

            Spacer()
        }
    }

    // MARK: - Swipe logic

    private func handleSwipe(translation: CGSize) {
        let horizontal = translation.width
        print("Horizontal drag:", horizontal)

        if horizontal > swipeThreshold {
            print("KEEP")
            keepCurrent()
        } else if horizontal < -swipeThreshold {
            print("BIN")
            binCurrent()
        } else {
            print("SNAP BACK")
            withAnimation(.spring()) {
                dragOffset = .zero
            }
        }
    }
    
    private func shareCurrent() {
        guard !photos.isEmpty,
              currentIndex < photos.count else { return }

        let item = photos[currentIndex]
        let asset = item.asset

        let manager = PhotoLibraryManager.shared
        let targetSize = CGSize(width: 1200, height: 1200)

        manager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFit
        ) { uiImage in
            guard let uiImage = uiImage else { return }
            // Set image and present sheet
            self.shareImage = uiImage
            self.isShareSheetPresented = true
        }
    }

    
    private func keepCurrent() {
        guard !photos.isEmpty else { return }
        goToNext(removedCurrent: false)
    }

    private func binCurrent() {
        guard !photos.isEmpty, currentIndex < photos.count else { return }

        let item = photos[currentIndex]
        photoManager.moveToBin(item)
        photos.removeAll { $0.id == item.id }

        print("Bin count:", photoManager.bin.count)
        goToNext(removedCurrent: true)
    }

    private func goToNext(removedCurrent: Bool) {
        withAnimation(.spring()) {
            dragOffset = .zero
        }

        if removedCurrent {
            if currentIndex >= photos.count {
                print("Reached end after removal")
            }
        } else {
            currentIndex += 1
        }
    }
}

// MARK: - SwipeCard

struct SwipeCard: View {
    let photoItem: PhotoItem
    @Binding var dragOffset: CGSize

    @State private var image: UIImage?

    private let cornerRadius: CGFloat = 24
    private let cardHeight: CGFloat = 420

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(.systemBackground))
                .frame(height: cardHeight)
            
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(height: cardHeight)
                    .clipShape(
                        RoundedRectangle(cornerRadius: cornerRadius,
                                         style: .continuous)
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.gray.opacity(0.15))
                    .frame(height: cardHeight)
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .shadow(radius: 10)
        .offset(dragOffset)
        .rotationEffect(.degrees(Double(dragOffset.width / 20)))
        .onAppear {
            loadImage()
        }
    }

    private func loadImage() {
        image = nil

        let manager = PhotoLibraryManager.shared
        let targetSize = CGSize(width: 1200, height: 1200)

        manager.requestImage(
            for: photoItem.asset,
            targetSize: targetSize,
            contentMode: .aspectFit
        ) { uiImage in
            self.image = uiImage
        }
    }
}
