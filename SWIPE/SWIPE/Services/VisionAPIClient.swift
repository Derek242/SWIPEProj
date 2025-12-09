import Foundation

//send Node backend
struct VisionPhotoPayload: Encodable {
    let id: String           // PHAsset.localIdentifier
    let imageBase64: String  // "data:image/jpeg;base64,...."
}

struct VisionSearchRequest: Encodable {
    let query: String        // user-controlled parameter
    let photos: [VisionPhotoPayload]
}

//return back
struct VisionSearchResult: Decodable, Identifiable {
    let id: String
    let score: Double
    let labels: [String]
}

struct VisionSearchResponse: Decodable {
    let results: [VisionSearchResult]
}


enum VisionAPIError: Error {
    case badStatus(Int)
    case decodingFailed
}

final class VisionAPIClient {
    static let shared = VisionAPIClient()

    // Change this to your real backend URL when deployed
    private let baseURL = URL(string: "http://localhost:4000")!

    private init() {}

    func search(
        query: String,
        photos: [VisionPhotoPayload]
    ) async throws -> [VisionSearchResult] {
        // 1. Build URL
        let url = baseURL.appendingPathComponent("vision/search")

        // 2. Build URLRequest
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // 3. Encode body as JSON
        let body = VisionSearchRequest(query: query, photos: photos)
        request.httpBody = try JSONEncoder().encode(body)

        // 4. Call with URLSession
        let (data, response) = try await URLSession.shared.data(for: request)

        // 5. Check status
        if let http = response as? HTTPURLResponse,
           !(200..<300).contains(http.statusCode) {
            throw VisionAPIError.badStatus(http.statusCode)
        }

        // 6. Decode JSON with JSONDecoder
        let decoded = try JSONDecoder().decode(VisionSearchResponse.self, from: data)
        return decoded.results
    }
}
