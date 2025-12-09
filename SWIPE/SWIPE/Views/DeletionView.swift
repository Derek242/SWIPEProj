import SwiftUI

struct DeletionView: View {
    @ObservedObject private var photoManager = PhotoLibraryManager.shared
    @State private var selectedIDs = Set<PhotoItem.ID>()

    private var deletedItems: [PhotoItem] { photoManager.bin }

    private var selectedCount: Int { selectedIDs.count }
    private var hasSelection: Bool { !selectedIDs.isEmpty }
    private var allSelected: Bool {
        !deletedItems.isEmpty && selectedIDs.count == deletedItems.count
    }

    // 3 columns
    private let columns: [GridItem] = Array(
        repeating: GridItem(.flexible(), spacing: 12),
        count: 3
    )

    private let boxSize: CGFloat = 125

    var body: some View {
        VStack(spacing: 0) {
            // TOP BAR 
            ZStack {
                // Centered title
                Text("Bin")
                    .font(.title2.bold())

                // Trailing button
                HStack {
                    Spacer()
                    Button(action: toggleSelectAll) {
                        Text(allSelected ? "Clear" : "Select All")
                            .font(.headline)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)


            // GRID
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(deletedItems) { item in
                        let isSelected = selectedIDs.contains(item.id)

                        BinPhotoCell(
                            photoItem: item,
                            isSelected: isSelected,
                            size: boxSize
                        ) {
                            toggleSelection(for: item)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 160)
            }

            // BOTTOM ACTION BAR
            HStack(spacing: 12) {
                Button(action: restoreSelected) {
                    Text("Restore")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(hasSelection ? Color.green.opacity(0.15) : Color.gray.opacity(0.08))
                        .foregroundColor(hasSelection ? .green : .gray)
                        .cornerRadius(12)
                }
                .disabled(!hasSelection)

                Button(action: deleteSelected) {
                    Text("Delete")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(hasSelection ? Color.red.opacity(0.15) : Color.gray.opacity(0.08))
                        .foregroundColor(hasSelection ? .red : .gray)
                        .cornerRadius(12)
                }
                .disabled(!hasSelection)
            }
            .padding(.horizontal, 24)
            .padding(.top, 4)
            .padding(.bottom, 8)

            Spacer(minLength: 32)

            BottomNavBar(selected: .bin)
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Selection helpers

    private func toggleSelectAll() {
        if allSelected {
            selectedIDs.removeAll()
        } else {
            selectedIDs = Set(deletedItems.map { $0.id })
        }
    }

    private func toggleSelection(for item: PhotoItem) {
        if selectedIDs.contains(item.id) {
            selectedIDs.remove(item.id)
        } else {
            selectedIDs.insert(item.id)
        }
    }

    // MARK: - Actions

    private func restoreSelected() {
        let items = deletedItems.filter { selectedIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        photoManager.restoreFromBin(items)
        selectedIDs.removeAll()
    }

    private func deleteSelected() {
        let items = deletedItems.filter { selectedIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        photoManager.deleteFromBin(items)
        selectedIDs.removeAll()
    }
}
