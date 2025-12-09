import SwiftUI

struct AIGalleryPopup: View {
    @ObservedObject var photoManager = PhotoLibraryManager.shared
    
    @Binding var isPresented: Bool
    @State private var backendStatus: String?
    @State private var query: String = ""
    @State private var isSearching = false
    @State private var results: [PhotoItem] = []
    @State private var errorMessage: String?
    @State private var showAPIErrorAlert = false
    
    init(isPresented: Binding<Bool> = .constant(true)) {
        self._isPresented = isPresented
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // HEADER
            HStack {
                Text("AI Search")
                    .font(.headline)
                
                Spacer()
                
                Button {
                    withAnimation {
                        isPresented = false
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
            }
            
            Text("Type something like “dog”, “cat”, or “food” and we’ll try to find matching photos.")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if let status = backendStatus {
                Text(status)
                    .swipeInfoBadge(color: .green)
            }

            // QUERY FIELD
            TextField("e.g. dog", text: $query)
                .textFieldStyle(.roundedBorder)
                .autocapitalization(.none)
            
            // SEARCH BUTTON
            Button {
                Task { await runSearch() }
            } label: {
                HStack {
                    if isSearching {
                        ProgressView()
                    } else {
                        Image(systemName: "sparkles")
                        Text("Search")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty || isSearching)
            
            if let msg = errorMessage {
                Text(msg)
                    .swipeInfoBadge(color: .red)
            }

            // RESULTS → SwipeView
            if !results.isEmpty {
                Text("Found \(results.count) photos")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
                
                NavigationLink {
                    SwipeView(photos: results, title: "Results for “\(query)”")
                } label: {
                    Text("Swipe these photos")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: 360, maxHeight: 380)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(radius: 20)
        .task {
            await checkBackendHealth()
        }
        // 👇 Global alert that auto-dismisses back to Home
        .alert("Oh, an issue occurred with the API, try again later",
               isPresented: $showAPIErrorAlert) {
            Button("OK") {
                isPresented = false   // back to HomeView
            }
        }
    }
    
    
    // MARK: - APIs
    
    struct VisionSearchRequestPhoto: Codable {
        let id: String
        let imageBase64: String
    }
    struct PingResponse: Codable {
        let message: String
    }

    struct VisionSearchResponse: Codable {
        struct Result: Codable {
            let id: String
            let score: Double
            let labels: [String]
        }
        let results: [Result]
    }
    
    
    
    // MARK: - Calling on Backend
    private func checkBackendHealth() async {
        guard let url = URL(string: "http://192.168.1.221:4000/ping") else {
            return
        }

        // short timeout
        var request = URLRequest(url: url)
        request.timeoutInterval = 4   // seconds

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse,
               !(200..<300).contains(http.statusCode) {
                await MainActor.run {
                    backendStatus = "Server error \(http.statusCode)"
                    errorMessage = "Oh, an issue occurred with the API, try again later"
                    showAPIErrorAlert = true   // triggers alert → closes popup
                }
                return
            }

            let decoded = try JSONDecoder().decode(PingResponse.self, from: data)

            await MainActor.run {
                backendStatus = decoded.message   // "SWIPE backend is alive"
            }
        } catch {
            await MainActor.run {
                backendStatus = "Server offline"
                errorMessage = "Oh, an issue occurred with the API, try again later"
                showAPIErrorAlert = true    // triggers alert → closes popup
            }
        }
    }

    
    private func runSearch() async {
        errorMessage = nil
        isSearching = true
        results = []
        
        let trimmedQuery = query
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedQuery.isEmpty else {
            await MainActor.run {
                isSearching = false
            }
            return
        }
        
        // Pick candidates out of all photos
        let maxPhotosToSend = 20
        let candidates = photoManager.nextAICandidates(maxCount: maxPhotosToSend)

        var requestPhotos: [VisionSearchRequestPhoto] = []
        
        for item in candidates {
            if let data = await photoManager.requestThumbnailData(for: item.asset) {
                let base64 = data.base64EncodedString()
                let dataUrl = "data:image/jpeg;base64,\(base64)"
                requestPhotos.append(
                    VisionSearchRequestPhoto(id: item.id, imageBase64: dataUrl)
                )
            }
        }
            
        guard !requestPhotos.isEmpty else {
            await MainActor.run {
                errorMessage = "Couldn't load any photo data."
                isSearching = false
            }
            return
        }
        
        guard let url = URL(string: "http://192.168.1.221:4000/vision/search") else {
            await MainActor.run {
                errorMessage = "Invalid server URL."
                isSearching = false
            }
            return
        }
        
        struct Payload: Codable {
            let query: String
            let photos: [VisionSearchRequestPhoto]
        }
        
        let payload = Payload(query: trimmedQuery, photos: requestPhotos)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            let encoder = JSONEncoder()
            let bodyData = try encoder.encode(payload)
            request.httpBody = bodyData
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                let msg = String(data: data, encoding: .utf8) ?? "Unknown error"
                await MainActor.run {
                    errorMessage = "Server error \(http.statusCode): \(msg)"
                    isSearching = false
                }
                return
            }
            
            let decoder = JSONDecoder()
            let apiResponse = try decoder.decode(VisionSearchResponse.self, from: data)
            
            let idToPhoto = Dictionary(
                uniqueKeysWithValues: photoManager.allPhotos.map { ($0.id, $0) }
            )
            
            let matchedItems: [PhotoItem] = apiResponse.results.compactMap { result in
                idToPhoto[result.id]
            }
            
            await MainActor.run {
                self.results = matchedItems
                self.isSearching = false
                if matchedItems.isEmpty {
                    self.errorMessage = "No matches found for “\(self.query)”"
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = "Search failed: \(error.localizedDescription)"
                isSearching = false
            }
        }
    }
}
