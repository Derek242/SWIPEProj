import SwiftUI
import Photos

struct GalleryItem: Identifiable {
    let id: String              // album’s localIdentifier
    let title: String
    let collection: PHAssetCollection?
    
    init(collection: PHAssetCollection) {
        self.id = collection.localIdentifier
        self.title = collection.localizedTitle ?? "Untitled"
        self.collection = collection
    }
    
    // For any “virtual” galleries if you ever want them
    init(id: String = UUID().uuidString, title: String) {
        self.id = id
        self.title = title
        self.collection = nil
    }
}

struct HomeView: View {
    @ObservedObject private var photoManager = PhotoLibraryManager.shared

    // 🔹 Continue: albums the user actually opened (starts empty)
    private var continueGalleries: [GalleryItem] {
        photoManager.openedAlbums.map { GalleryItem(collection: $0) }
    }

    // 🔹 Recents: user-created albums
    private var recentGalleries: [GalleryItem] {
        photoManager.userAlbums.prefix(10).map { GalleryItem(collection: $0) }
    }

    // 🔹 Utilities: Favorites, Videos, Recents (smart albums)
    private var utilityGalleries: [GalleryItem] {
        var items: [GalleryItem] = []

        if let favorites = photoManager.favoritesAlbum {
            items.append(GalleryItem(collection: favorites))
        }
        if let videos = photoManager.videosAlbum {
            items.append(GalleryItem(collection: videos))
        }
        if let all = photoManager.allPhotosAlbum {
            items.append(GalleryItem(collection: all))
        }
        return items
    }

    var body: some View {
        VStack(spacing: 0) {
            // TOP BAR
            HStack {
                Text("SWIPE")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            // MAIN CONTENT
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {

                    // ⬇️ Continue only shows once user has opened something
                    if !continueGalleries.isEmpty {
                        HomeSection(
                            title: "Continue",
                            items: continueGalleries,
                            photoManager: photoManager
                        )
                    }

                    if !recentGalleries.isEmpty {
                        HomeSection(
                            title: "Recents",
                            items: recentGalleries,
                            photoManager: photoManager
                        )
                    }

                    if !utilityGalleries.isEmpty {
                        HomeSection(
                            title: "Utilities",
                            items: utilityGalleries,
                            photoManager: photoManager
                        )
                    }
//                    if let lastBinned = photoManager.bin.last {
//                        RecentlyBinnedSection(
//                            item: lastBinned,
//                            photoManager: photoManager
//                        )
//                    }

                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 90)
            }

            BottomNavBar(selected: .albums)
        }
        .background(Color(UIColor.systemBackground))
        .navigationBarBackButtonHidden(true)
        .task {
            let granted = await photoManager.requestAuthorization()
            if granted {
                photoManager.loadRecentPhotosIfNeeded(limit: 0)  //  no limit
                photoManager.loadAlbumsIfNeeded()
            } else {
                print("Photo access not granted")
            }
        }
    }
}

// MARK: - Reusable section view

struct HomeSection: View {
    let title: String
    let items: [GalleryItem]
    @ObservedObject var photoManager: PhotoLibraryManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(items) { item in
                        if let collection = item.collection {
                            NavigationLink {
                                SwipeView(
                                    title: item.title,
                                    album: collection
                                )
                            } label: {
                                GalleryCard(
                                    title: item.title,
                                    album: collection,
                                    photoManager: photoManager
                                )
                            }
                            .buttonStyle(.plain)  //style card
                        } else {
                            EmptyView()
                        }
                    }
                }
            }
        }
    }
}



struct RecentlyBinnedSection: View {
    let item: PhotoItem
    @ObservedObject var photoManager: PhotoLibraryManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Recently Binned")
                .font(.headline)

            HStack {
                BinnedThumbnailView(item: item, photoManager: photoManager)
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Spacer()
            }
        }
    }
}

struct BinnedThumbnailView: View {
    let item: PhotoItem
    @ObservedObject var photoManager: PhotoLibraryManager
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.gray.opacity(0.15)
                ProgressView()
            }
        }
        .onAppear {
            photoManager.requestImage(
                for: item.asset,
                targetSize: CGSize(width: 300, height: 300),
                contentMode: .aspectFill
            ) { img in
                self.image = img
            }
        }
    }
}
