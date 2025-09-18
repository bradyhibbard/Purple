//
//  AppViewModel.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation
import SwiftUI

class AppViewModel: ObservableObject {
    @Published var piIPAddress: String = ""
    @Published var showScanner: Bool = false
    @Published var showSettings: Bool = false


    @Published var searchText: String = ""
    
    // These are the posters user selected to show on the Pi
    @Published var activePosters: [Poster] = []
    @Published var allPosters: [Poster] = []


    func updateIPAddress(from qrContent: String) {
        self.piIPAddress = qrContent.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func sendPosterCommand(_ command: PosterCommand) {
        guard !piIPAddress.isEmpty else {
            print("No IP address set.")
            return
        }
        APIService.sendCommand(command, to: piIPAddress)
    }

    func syncPostersToPi() {
        // Placeholder – You can add actual sync logic later
        print("Syncing \(activePosters.count) posters to Pi at \(piIPAddress)")
    }
    
    var inactivePosters: [Poster] {
        allPosters.filter { poster in
            !activePosters.contains(where: { $0.id == poster.id })
        }
    }

}

