import SwiftUI
import Photos
import UIKit

import Photos

struct PhotoItem: Identifiable, Hashable {
    let id: String
    let asset: PHAsset
}


final class PhotoLibraryManager: NSObject, ObservableObject {
    static let shared = PhotoLibraryManager()

    // MARK: - Published state

    @Published var allPhotos: [PhotoItem] = []
    @Published var bin: [PhotoItem] = []

    // Keep track for where to sample for AI search
    private var aiSearchStartIndex: Int = 0
    
    @Published var userAlbums: [PHAssetCollection] = []
    @Published var smartAlbums: [PHAssetCollection] = []
    @Published var openedAlbums: [PHAssetCollection] = []

    
    // MARK: - Private

    private let imageManager = PHCachingImageManager()
    private var hasLoadedPhotos = false

    private override init() {
        super.init()
    }

    // MARK: - Permissions

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization { status in
                continuation.resume(
                    returning: status == .authorized || status == .limited
                )
            }
        }
    }

    // MARK: - Fetch photos

    func loadRecentPhotosIfNeeded(limit: Int = 0) {
        guard !hasLoadedPhotos else {
            print("Photos already loaded, skipping fetch.")
            return
        }
        hasLoadedPhotos = true

        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [
            NSSortDescriptor(key: "creationDate", ascending: false)
        ]

        
        if limit > 0 {
            fetchOptions.fetchLimit = limit
        }
        
        let result = PHAsset.fetchAssets(with: .image, options: fetchOptions)

        var items: [PhotoItem] = []
        result.enumerateObjects { asset, _, _ in
            items.append(PhotoItem(id: asset.localIdentifier, asset: asset))
        }

        DispatchQueue.main.async {
            self.allPhotos = items
            print("Loaded photos:", self.allPhotos.count)
        }
    }

    func shuffledPhotos() -> [PhotoItem] {
        // Only photos NOT in the bin
        var copy = allPhotos.filter { !binnedAssetIDs.contains($0.asset.localIdentifier) }
        copy.shuffle()
        return copy
    }


    // MARK: - Continue / opened albums

    func markAlbumOpened(_ collection: PHAssetCollection) {
        openedAlbums.removeAll { $0.localIdentifier == collection.localIdentifier }
        openedAlbums.insert(collection, at: 0)
    }

    func nextAICandidates(maxCount: Int) -> [PhotoItem] {
        guard !allPhotos.isEmpty else { return [] }

        let excluded = binnedAssetIDs
        let total = allPhotos.count
        var collected: [PhotoItem] = []
        var idx = aiSearchStartIndex

        // Safeguard: don't loop forever
        var attempts = 0
        let maxAttempts = min(total, maxCount * 3)

        while collected.count < maxCount && attempts < maxAttempts {
            let item = allPhotos[idx]
            if !excluded.contains(item.asset.localIdentifier) {
                collected.append(item)
            }
            idx = (idx + 1) % total
            attempts += 1
        }

        // Advance the start index for next time
        aiSearchStartIndex = idx

        return collected
    }
    // MARK: - Albums

    func randomPhotos(in collection: PHAssetCollection, maxCount: Int = 50) -> [PhotoItem] {
        // Get all photos in this album (no limit) and filter out binned ones
        let allInAlbum = photos(in: collection, limit: 0)

        var shuffled = allInAlbum
        shuffled.shuffle()

        if shuffled.count > maxCount {
            return Array(shuffled.prefix(maxCount))
        } else {
            return shuffled
        }
    }

    func loadAlbumsIfNeeded() {
        // Only fetch once
        guard userAlbums.isEmpty && smartAlbums.isEmpty else { return }

        // User-created albums
        let userCollections = PHAssetCollection.fetchAssetCollections(
            with: .album,
            subtype: .any,
            options: nil
        )

        var user: [PHAssetCollection] = []
        userCollections.enumerateObjects { collection, _, _ in
            user.append(collection)
        }
        self.userAlbums = user

        // Smart albums (Favorites, Videos, etc.)
        let smartCollections = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .any,
            options: nil
        )

        var smart: [PHAssetCollection] = []
        smartCollections.enumerateObjects { collection, _, _ in
            smart.append(collection)
        }
        self.smartAlbums = smart
    }

    // MARK: - Utility album helpers

    var favoritesAlbum: PHAssetCollection? {
        PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .smartAlbumFavorites,
            options: nil
        ).firstObject
    }

    var videosAlbum: PHAssetCollection? {
        PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .smartAlbumVideos,
            options: nil
        ).firstObject
    }

    var allPhotosAlbum: PHAssetCollection? {
        PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .smartAlbumUserLibrary,
            options: nil
        ).firstObject
    }

    // MARK: - Bin lookup

    var binnedAssetIDs: Set<String> {
        Set(bin.map { $0.asset.localIdentifier })
    }

    // MARK: - Album-specific photos

    func photos(in collection: PHAssetCollection, limit: Int = 200) -> [PhotoItem] {
        let options = PHFetchOptions()
        options.sortDescriptors = [
            NSSortDescriptor(key: "creationDate", ascending: false)
        ]
        
        // Fetch MORE than we might need so we can skip binned ones
        let fetchLimit = max(limit * 5, 50)
        options.fetchLimit = fetchLimit

        let result = PHAsset.fetchAssets(in: collection, options: options)

        var items: [PhotoItem] = []
        result.enumerateObjects { asset, _, _ in
            items.append(PhotoItem(id: asset.localIdentifier, asset: asset))
        }

        // Hide any that are currently in the bin
        let filtered = items.filter { !binnedAssetIDs.contains($0.asset.localIdentifier) }

        // Then apply the *requested* limit
        if limit > 0 {
            return Array(filtered.prefix(limit))
        } else {
            return filtered
        }
    }

    // MARK: - Bin / Restore / Delete

    func moveToBin(_ item: PhotoItem) {
        guard !bin.contains(item) else { return }
        bin.append(item)
        // SwipeView also removes it from its local array, so it disappears there too
    }

    func restoreFromBin(_ item: PhotoItem) {
        restoreFromBin([item])
    }

    func restoreFromBin(_ items: [PhotoItem]) {
        let idsToRestore = Set(items.map { $0.id })
        bin.removeAll { idsToRestore.contains($0.id) }
        // All photos still exist in allPhotos; existing behavior restored
    }

    func deleteFromBin(_ item: PhotoItem) {
        deleteFromBin([item])
    }

    func deleteFromBin(_ items: [PhotoItem]) {
        let idsToDelete = Set(items.map { $0.id })
        let assetsToDelete = items.map { $0.asset }

        let thumbSize = CGSize(width: 300, height: 300)
        imageManager.stopCachingImages(
            for: assetsToDelete,
            targetSize: thumbSize,
            contentMode: .aspectFill,
            options: nil
        )

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assetsToDelete as NSArray)
        }) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.bin.removeAll { idsToDelete.contains($0.id) }
                    self.allPhotos.removeAll { idsToDelete.contains($0.id) }
                } else if let error = error {
                    print("Error deleting assets: \(error)")
                } else {
                    print("Delete cancelled or failed with no error.")
                }
            }
        }
    }

    // MARK: - Image loading helper

    func requestImage(
        for asset: PHAsset,
        targetSize: CGSize,
        contentMode: PHImageContentMode = .aspectFill,
        completion: @escaping (UIImage?) -> Void
    ) {
        let options = PHImageRequestOptions()
        options.isSynchronous = false
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true

        imageManager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: contentMode,
            options: options
        ) { image, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }
}



extension PhotoLibraryManager {
    /// Load the *original* full-size image data for an asset.
    func requestImageData(for asset: PHAsset) async -> Data? {
        await withCheckedContinuation { continuation in
            let options = PHImageRequestOptions()
            options.isSynchronous = false
            options.deliveryMode = .highQualityFormat
            options.version = .original
            options.isNetworkAccessAllowed = true

            PHImageManager.default().requestImageDataAndOrientation(
                for: asset,
                options: options
            ) { data, _, _, _ in
                continuation.resume(returning: data)
            }
        }
    }

    /// Load a smaller thumbnail image and return it as JPEG data.
    func requestThumbnailData(
        for asset: PHAsset,
        targetSize: CGSize = CGSize(width: 512, height: 512)
    ) async -> Data? {
        await withCheckedContinuation { continuation in
            let options = PHImageRequestOptions()
            options.isSynchronous = false
            options.deliveryMode = .highQualityFormat
            options.resizeMode = .fast
            options.isNetworkAccessAllowed = true
            
            self.imageManager.requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                if let image = image,
                   let data = image.jpegData(compressionQuality: 0.7) {
                    continuation.resume(returning: data)
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
