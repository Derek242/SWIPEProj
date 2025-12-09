import UIKit
import Photos
import SwiftUI

struct GalleryCard: View {
    let title: String
    let album: PHAssetCollection
    @ObservedObject var photoManager: PhotoLibraryManager

    private let size: CGFloat = 110

    var body: some View {
        let coverItem = photoManager.photos(in: album, limit: 1).first

        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(.systemGray6))

                if let asset = coverItem?.asset {
                    AlbumThumbnail(asset: asset, cornerRadius: 20)
                        .frame(width: size, height: size)
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: size, height: size)
            .clipShape(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
            )

            Text(title)
                .font(.body)
                .foregroundColor(.primary)
        }
        .frame(width: size)
    }
}



struct AlbumThumbnail: View {
    let asset: PHAsset
    let cornerRadius: CGFloat
    
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: cornerRadius,
                            style: .continuous
                        )
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.gray.opacity(0.1))
                ProgressView()
            }
        }
        .onAppear {
            loadImage()
        }
        .onChange(of: asset.localIdentifier) { _, _ in
            // cover asset changed → reload
            image = nil
            loadImage()
        }
    }
    
    private func loadImage() {
        let manager = PhotoLibraryManager.shared
        let targetSize = CGSize(width: 300, height: 300)
        
        manager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill
        ) { uiImage in
            self.image = uiImage
        }
    }
}
