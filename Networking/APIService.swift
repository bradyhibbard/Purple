//
//  APIService.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation
import UniformTypeIdentifiers

enum APIError: Error {
    case badURL
    case httpStatus(Int)
    case noResponse
}

struct APIService {

    // MARK: - Commands

    static func sendCommand(_ command: PosterCommand, to ip: String) {
        let urlString = "http://\(ip):5000/\(command.rawValue)"
        guard let url = URL(string: urlString) else {
            print("Invalid URL: \(urlString)")
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                print("Error sending command: \(error.localizedDescription)")
                return
            }
            if let code = (response as? HTTPURLResponse)?.statusCode, !(200..<300).contains(code) {
                print("Command '\(command.rawValue)' failed with status \(code)")
            } else {
                print("Command '\(command.rawValue)' sent successfully.")
            }
        }.resume()
    }

    // MARK: - Health check

    static func testConnection(to ip: String, completion: @escaping (Bool) -> Void) {
        guard let url = URL(string: "http://\(ip):5000/health") else {
            completion(false); return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 3

        URLSession.shared.dataTask(with: req) { _, response, _ in
            let ok = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async { completion(ok) }
        }.resume()
    }

    // MARK: - Sync posters (multipart upload to /sync)

    /// Uploads multiple poster image files (and an optional JSON manifest) to the Pi's /sync endpoint.
    /// - Parameters:
    ///   - ip: Pi IP address (no scheme, e.g. "10.0.0.224")
    ///   - files: Local file URLs to the poster images
    ///   - manifestJSON: Optional JSON string (e.g., {"posters":[{"title":"Inception","filename":"xxx.jpg"}]})
    ///   - completion: Result callback (success on 2xx)
    static func syncPosters(
        to ip: String,
        files: [URL],
        manifestJSON: String?,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let url = URL(string: "http://\(ip):5000/sync") else {
            completion(.failure(APIError.badURL)); return
        }

        let boundary = "Boundary-\(UUID().uuidString)"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 90
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        func append(_ s: String) { body.append(Data(s.utf8)) }

        // files[]
        for fileURL in files {
            let filename = fileURL.lastPathComponent
            let mime = mimeType(for: fileURL)

            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"files\"; filename=\"\(filename)\"\r\n")
            append("Content-Type: \(mime)\r\n\r\n")

            if let data = try? Data(contentsOf: fileURL) {
                body.append(data)
            } else {
                // If a file is missing/unreadable, keep going but log it
                print("syncPosters: could not read file at \(fileURL.path)")
            }
            append("\r\n")
        }

        // manifest (optional)
        if let manifestJSON {
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"manifest\"\r\n\r\n")
            append(manifestJSON)
            append("\r\n")
        }

        append("--\(boundary)--\r\n")
        req.httpBody = body

        URLSession.shared.dataTask(with: req) { _, response, error in
            if let error = error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }
            guard let http = response as? HTTPURLResponse else {
                DispatchQueue.main.async { completion(.failure(APIError.noResponse)) }
                return
            }
            guard (200..<300).contains(http.statusCode) else {
                DispatchQueue.main.async { completion(.failure(APIError.httpStatus(http.statusCode))) }
                return
            }
            DispatchQueue.main.async { completion(.success(())) }
        }.resume()
    }

    // MARK: - Helpers

    private static func mimeType(for url: URL) -> String {
        // Best-effort MIME detection
        if #available(iOS 14.0, *),
           let utType = UTType(filenameExtension: url.pathExtension),
           let mime = utType.preferredMIMEType {
            return mime
        }
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        default: return "application/octet-stream"
        }
    }
}
