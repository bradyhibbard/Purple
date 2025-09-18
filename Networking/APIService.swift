//
//  APIService.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation

struct APIService {
    static func sendCommand(_ command: PosterCommand, to ip: String) {
        let urlString = "http://\(ip):5000/\(command.rawValue)"
        guard let url = URL(string: urlString) else {
            print("Invalid URL: \(urlString)")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                print("Error sending command: \(error.localizedDescription)")
            } else {
                print("Command '\(command.rawValue)' sent successfully.")
            }
        }.resume()
    }
}

