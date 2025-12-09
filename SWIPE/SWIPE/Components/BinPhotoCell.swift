import SwiftUI
import Photos
import UIKit

struct BinPhotoCell: View {
    let photoItem: PhotoItem
    let isSelected: Bool
    let size: CGFloat        
    let onTap: () -> Void

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            // BACKGROUND IMAGE / PLACEHOLDER
            Group {
                if let img = image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)  // fill the square
                        .clipped()
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.gray.opacity(0.15))
                        .frame(width: size, height: size)
                    ProgressView()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            // SELECTION / ICON OVERLAY
            if isSelected {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black.opacity(0.35))
                    .frame(width: size, height: size)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            } else {
                Image(systemName: "trash")
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .frame(width: size, height: size) //outer frame also exactly size×size
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture { onTap() }
        .onAppear { loadImage() }
    }

    private func loadImage() {
        image = nil

        let manager = PhotoLibraryManager.shared
        let targetSize = CGSize(width: 300, height: 300)

        manager.requestImage(
            for: photoItem.asset,
            targetSize: targetSize,
            contentMode: .aspectFill
        ) { uiImage in
            self.image = uiImage
        }
    }
}
