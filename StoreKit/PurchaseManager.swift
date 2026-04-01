//
//  PurchaseManager.swift
//  Postr
//
//  Created by Brady Hibbard on 10/26/25.
//

import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    // MARK: - Product IDs
    // Keep these in one place so you can reuse them everywhere
    enum ProductID: String, CaseIterable {
        case postrProMonthly = "postr_pro_monthly"
        case postrProAnnual  = "postr_pro_annual"
    }

    // MARK: - Published state
    @Published private(set) var products: [Product] = []
    @Published private(set) var isProEntitled: Bool = false
    @Published private(set) var currentTransactionID: String?

    // StoreKit updates stream task
    private var updatesTask: Task<Void, Never>?

    private init() { }

    // MARK: - Public API

    /// Call once on app launch
    func configure() async {
        await fetchProducts()
        await refreshEntitlements()
        listenForTransactions()
    }

    /// Returns `true` if the purchase succeeded and entitlement was granted.
    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await handle(transaction: transaction)
            await transaction.finish()
            await refreshEntitlements()
            return isProEntitled
        case .userCancelled:
            return false
        case .pending:
            // Ask-to-Buy or similar — entitlement arrives later via Transaction.updates
            return false
        @unknown default:
            return false
        }
    }

    func restorePurchases() async {
        // StoreKit 2: iterate through current entitlements and “finish” if needed
        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result) {
                await handle(transaction: transaction)
            }
        }
    }

    /// Convenience to get a specific product by ID
    func product(for id: ProductID) -> Product? {
        products.first(where: { $0.id == id.rawValue })
    }

    // MARK: - Internal

    private func fetchProducts() async {
        do {
            products = try await Product.products(for: ProductID.allCases.map { $0.rawValue })
                .sorted(by: { $0.displayPrice < $1.displayPrice })
        } catch {
            print("StoreKit: fetchProducts error:", error.localizedDescription)
            products = []
        }
    }

    /// Re-evaluate entitlement by scanning current transactions
    private func refreshEntitlements() async {
        var isPro = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            if transaction.productID == ProductID.postrProMonthly.rawValue ||
               transaction.productID == ProductID.postrProAnnual.rawValue {
                isPro = true
                currentTransactionID = String(transaction.id)
            }
        }
        self.isProEntitled = isPro
    }

    private func listenForTransactions() {
        // Only set up once
        if updatesTask != nil { return }

        updatesTask = Task { [weak self] in
            guard let self else { return }
            for await update in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(update)
                    await self.handle(transaction: transaction)
                    await transaction.finish()
                } catch {
                    print("StoreKit: transaction verification failed:", error.localizedDescription)
                }
                // Always re-scan current entitlements after any transaction event
                // (handles renewals, expirations, refunds, Family Sharing changes)
                await self.refreshEntitlements()
            }
        }
    }

    private func handle(transaction: Transaction) async {
        let isOurProduct = transaction.productID == ProductID.postrProMonthly.rawValue
                        || transaction.productID == ProductID.postrProAnnual.rawValue
        guard isOurProduct else { return }

        if transaction.revocationDate != nil {
            // Explicit revocation (refund granted, Family Sharing removed) — revoke immediately
            self.isProEntitled = false
            self.currentTransactionID = nil
        } else {
            self.isProEntitled = true
            self.currentTransactionID = String(transaction.id)
        }
    }

    // MARK: - Verification

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw NSError(domain: "StoreKit", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unverified transaction"])
        case .verified(let safe):
            return safe
        }
    }
}

