//
//  AppViewModel.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation
import SwiftUI
import StoreKit
import Combine

@MainActor
class AppViewModel: ObservableObject {
    // MARK: - Subscription

    enum SubscriptionLevel {
        case free
        case pro
        case studio
    }

    @Published var subscriptionLevel: SubscriptionLevel = .free

    var isProUser: Bool { subscriptionLevel == .pro || subscriptionLevel == .studio }
    var isFreeUser: Bool { subscriptionLevel == .free }
    private let freePosterLimit = 3
    var isFreeCapped: Bool { isFreeUser && activePosters.count >= freePosterLimit }

    private let purchaseManager = PurchaseManager.shared
    private var cancellables = Set<AnyCancellable>()

    // MARK: - UI state
    @Published var showScanner: Bool = false
    @Published var showSettings: Bool = false
    @Published var showPaywall: Bool = false


    // MARK: - Search
    @Published var searchText: String = ""
    @Published var searchResults: [TMDBMovie] = []

    // MARK: - Posters
    @Published var activePosters: [Poster] = []
    @Published var inactivePosters: [Poster] = []
    @Published var allPosters: [Poster] = []   // derived: active + inactive (deduped)

    // MARK: - Devices
    @Published var devices: [PosterDevice] = []

    private var primaryIP: String? { primaryDevice?.ipAddress }
    var primaryDevice: PosterDevice? { devices.first(where: { $0.isPrimary }) ?? devices.first }

    // MARK: - Storage
    private var libraryURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("posterLibrary.json")
    }

    private struct PosterLibrary: Codable {
        var active: [Poster]
        var inactive: [Poster]
        var devices: [PosterDevice]
    }

    // MARK: - Init
    init() {
        loadLibrary()
        observeEntitlements()
    }

    // MARK: - Subscription Management

    func initializeSubscriptions() async {
        await purchaseManager.configure()
        await refreshEntitlements()
    }

    private func observeEntitlements() {
        purchaseManager.$isProEntitled
            .receive(on: RunLoop.main)
            .sink { [weak self] entitled in
                guard let self else { return }
                self.subscriptionLevel = entitled ? .pro : .free
            }
            .store(in: &cancellables)
    }

    func refreshEntitlements() async {
        await purchaseManager.restorePurchases()
    }

    // MARK: - Persistence
    private func refreshAllPosters() {
        // Merge & dedupe by id, keeping "active" flags correct
        var dict: [UUID: Poster] = [:]
        for p in inactivePosters { dict[p.id] = p }
        for p in activePosters { dict[p.id] = p } // active wins
        allPosters = Array(dict.values)
    }

    func saveLibrary() {
        do {
            let lib = PosterLibrary(active: activePosters, inactive: inactivePosters, devices: devices)
            let data = try JSONEncoder().encode(lib)
            try data.write(to: libraryURL, options: .atomic)
        } catch {
            print("saveLibrary error:", error)
        }
    }

    func loadLibrary() {
        do {
            let data = try Data(contentsOf: libraryURL)
            var lib = try JSONDecoder().decode(PosterLibrary.self, from: data)

            // Normalize any legacy absolute paths to filenames for stability
            lib.active = lib.active.map { normalizePosterPath($0) }
            lib.inactive = lib.inactive.map { normalizePosterPath($0) }

            self.activePosters = lib.active
            self.inactivePosters = lib.inactive
            self.devices = lib.devices
            refreshAllPosters()

            saveLibrary()
        } catch {
            self.activePosters = []
            self.inactivePosters = []
            self.devices = []
            refreshAllPosters()
        }
    }

    private func normalizePosterPath(_ poster: Poster) -> Poster {
        let path = poster.imagePath
        if path.hasPrefix("/") {
            let filename = URL(fileURLWithPath: path).lastPathComponent
            return Poster(id: poster.id, title: poster.title, imagePath: filename, isActive: poster.isActive)
        } else if path.hasPrefix("file://"), let url = URL(string: path) {
            return Poster(id: poster.id, title: poster.title, imagePath: url.lastPathComponent, isActive: poster.isActive)
        } else {
            return poster
        }
    }

    // MARK: - TMDB Search
    func searchTMDb() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { searchResults = []; return }

        TMDBService.searchMovies(query: query) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .success(let movies):
                    self.searchResults = movies
                case .failure:
                    self.searchResults = []
                }
            }
        }
    }

    // MARK: - Poster helpers
    func addInactivePoster(_ poster: Poster) {
        if !inactivePosters.contains(where: { $0.id == poster.id }) {
            inactivePosters.append(poster)
        }
        refreshAllPosters()
        saveLibrary()
    }

    func activatePoster(_ poster: Poster) {
        guard !isFreeCapped else {
            print("Free tier limit reached (\(freePosterLimit) active posters). Show upgrade prompt.")
            self.showPaywall = true

            return
        }

        if let idx = inactivePosters.firstIndex(where: { $0.id == poster.id }) {
            inactivePosters.remove(at: idx)
        }

        var p = poster
        p.isActive = true

        if !activePosters.contains(where: { $0.id == p.id }) {
            activePosters.append(p)
        } else if let i = activePosters.firstIndex(where: { $0.id == p.id }) {
            activePosters[i] = p
        }

        refreshAllPosters()
        saveLibrary()
    }

    func deactivatePoster(_ poster: Poster) {
        if let idx = activePosters.firstIndex(where: { $0.id == poster.id }) {
            activePosters.remove(at: idx)
        }

        var p = poster
        p.isActive = false

        if !inactivePosters.contains(where: { $0.id == p.id }) {
            inactivePosters.append(p)
        } else if let i = inactivePosters.firstIndex(where: { $0.id == p.id }) {
            inactivePosters[i] = p
        }

        refreshAllPosters()
        saveLibrary()
    }

    // MARK: - Poster ordering
    func saveActiveOrder() {
        for i in 0..<activePosters.count {
            activePosters[i].isActive = true
        }
        for i in 0..<inactivePosters.count {
            inactivePosters[i].isActive = false
        }

        refreshAllPosters()
        saveLibrary()

        print("Active poster order saved (\(activePosters.count) posters).")
    }

    func deletePosterFromLibrary(_ poster: Poster) {
        let url = fileURL(for: poster.imagePath)
        if FileManager.default.fileExists(atPath: url.path) {
            do { try FileManager.default.removeItem(at: url) }
            catch { print("deletePosterFromLibrary: file remove error:", error) }
        }
        activePosters.removeAll { $0.id == poster.id }
        inactivePosters.removeAll { $0.id == poster.id }
        refreshAllPosters()
        saveLibrary()
    }

    private func fileURL(for imagePath: String) -> URL {
        if imagePath.hasPrefix("/") { return URL(fileURLWithPath: imagePath) }
        if imagePath.hasPrefix("file://"), let url = URL(string: imagePath) { return url }
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(imagePath)
    }

    // MARK: - Devices
    func addDevice(ip: String, name: String? = nil, setPrimary: Bool = false) {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "https://", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        var device = PosterDevice(name: name ?? "Poster Display \(devices.count + 1)",
                                  ipAddress: trimmed,
                                  isPrimary: setPrimary)
        if devices.isEmpty { device.isPrimary = true }
        devices.append(device)
        saveLibrary()
    }

    func setPrimaryDevice(_ device: PosterDevice) {
        devices = devices.map {
            PosterDevice(id: $0.id,
                         name: $0.name,
                         ipAddress: $0.ipAddress,
                         isPrimary: $0.id == device.id,
                         lastSyncAt: $0.lastSyncAt)
        }
        saveLibrary()
    }

    func removeDevice(_ device: PosterDevice) {
        devices.removeAll { $0.id == device.id }
        if devices.first(where: { $0.isPrimary }) == nil, let first = devices.first {
            setPrimaryDevice(first)
        } else {
            saveLibrary()
        }
    }

    func testPrimaryConnection(completion: @escaping (Bool) -> Void) {
        guard let ip = primaryIP else { completion(false); return }
        APIService.testConnection(to: ip, completion: completion)
    }

    // MARK: - Sync to Pi
    struct ManifestPoster: Codable { let title: String; let filename: String }
    struct Manifest: Codable { let posters: [ManifestPoster] }

    func syncPostersToPi() {
        guard let ip = primaryIP, var primary = primaryDevice else {
            print("No primary device set."); return
        }

        let fileURLs = activePosters.map { fileURL(for: $0.imagePath) }

        let manifestItems = activePosters.map { ManifestPoster(title: $0.title, filename: $0.imagePath) }
        let manifestData = try? JSONEncoder().encode(Manifest(posters: manifestItems))
        let manifestJSON = manifestData.flatMap { String(data: $0, encoding: .utf8) }

        APIService.syncPosters(to: ip, files: fileURLs, manifestJSON: manifestJSON) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                primary.lastSyncAt = Date()
                if let idx = self.devices.firstIndex(where: { $0.id == primary.id }) {
                    self.devices[idx] = primary
                }
                self.saveLibrary()
                print("Sync complete")
            case .failure(let error):
                print("Sync failed:", error.localizedDescription)
            }
        }
    }

    // MARK: - QR back-compat
    func updateIPAddress(from qrContent: String) {
        addDevice(ip: qrContent, name: nil, setPrimary: devices.isEmpty)
    }

    // MARK: - Purchase helpers
    func availableProducts() -> [Product] {
        purchaseManager.products
    }

    func purchase(_ product: Product) async {
        do {
            try await purchaseManager.purchase(product)
        } catch {
            print("Purchase failed:", error.localizedDescription)
        }
    }

    func restorePurchases() async {
        await purchaseManager.restorePurchases()
    }
}
