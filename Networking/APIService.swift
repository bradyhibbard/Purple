//
//  APIService.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation
import UniformTypeIdentifiers

enum APIError: Error, LocalizedError {
    case badURL
    case httpStatus(Int)
    case noResponse

    var errorDescription: String? {
        switch self {
        case .badURL: return "Invalid device URL."
        case .httpStatus(let code): return "Server returned status \(code)."
        case .noResponse: return "No response from device."
        }
    }
}

struct APIService {
    private static let port = 5000

    // MARK: - Commands

    static func sendCommand(_ command: PosterCommand, to ip: String) async {
        let urlString = "http://\(ip):\(port)/\(command.rawValue)"
        guard let url = URL(string: urlString) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5
        _ = try? await URLSession.shared.data(for: request)
    }

    // MARK: - Health check

    static func testConnection(to ip: String) async -> Bool {
        guard let url = URL(string: "http://\(ip):\(port)/health") else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 3
        guard let (_, response) = try? await URLSession.shared.data(for: req) else { return false }
        return (response as? HTTPURLResponse)?.statusCode == 200
    }

    // MARK: - Sync posters (multipart upload to /sync, with retry)

    /// Uploads poster image files and a JSON manifest to the Pi's /sync endpoint.
    /// Retries up to `maxRetries` times with exponential backoff (2 s, 4 s, …).
    static func syncPosters(
        to ip: String,
        files: [URL],
        manifestJSON: String?,
        maxRetries: Int = 2
    ) async throws {
        var lastError: Error = APIError.noResponse
        for attempt in 0...maxRetries {
            if attempt > 0 {
                let delay = UInt64(pow(2.0, Double(attempt - 1))) * 2_000_000_000
                try await Task.sleep(nanoseconds: delay)
            }
            do {
                try await syncPostersOnce(to: ip, files: files, manifestJSON: manifestJSON)
                return
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private static func syncPostersOnce(to ip: String, files: [URL], manifestJSON: String?) async throws {
        guard let url = URL(string: "http://\(ip):\(port)/sync") else { throw APIError.badURL }

        let boundary = "Boundary-\(UUID().uuidString)"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 90
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        func append(_ s: String) { body.append(Data(s.utf8)) }

        for fileURL in files {
            let filename = fileURL.lastPathComponent
            let mime = mimeType(for: fileURL)
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"files\"; filename=\"\(filename)\"\r\n")
            append("Content-Type: \(mime)\r\n\r\n")
            if let data = try? Data(contentsOf: fileURL) {
                body.append(data)
            } else {
                print("syncPosters: could not read file at \(fileURL.path)")
            }
            append("\r\n")
        }

        if let manifestJSON {
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"manifest\"\r\n\r\n")
            append(manifestJSON)
            append("\r\n")
        }

        append("--\(boundary)--\r\n")
        req.httpBody = body

        let (_, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw APIError.noResponse }
        guard (200..<300).contains(http.statusCode) else { throw APIError.httpStatus(http.statusCode) }
    }

    // MARK: - Helpers

    private static func mimeType(for url: URL) -> String {
        if #available(iOS 14.0, *),
           let utType = UTType(filenameExtension: url.pathExtension),
           let mime = utType.preferredMIMEType {
            return mime
        }
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "png":         return "image/png"
        default:            return "application/octet-stream"
        }
    }
}
