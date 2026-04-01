//
//  PaywallView.swift
//  Postr
//
//  Created by Brady Hibbard on 10/26/25.
//

import SwiftUI
import StoreKit

// TODO: Replace these with your live URLs before App Store submission.
private let privacyPolicyURL = URL(string: "https://yourwebsite.com/privacy")!
private let termsOfUseURL    = URL(string: "https://yourwebsite.com/terms")!

struct PaywallView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) var dismiss

    @State private var isPurchasing = false
    @State private var purchaseError: String?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 28) {

                    // MARK: Header
                    VStack(spacing: 12) {
                        Image(systemName: "film")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 64, height: 64)
                            .foregroundColor(.accentColor)

                        Text("Upgrade to Postr Pro")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)

                        Text("Unlock the full cinematic experience — unlimited posters, automatic TMDB updates, and remote sync with your Raspberry Pi display.")
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    }

                    Divider().padding(.horizontal)

                    // MARK: Benefits
                    VStack(alignment: .leading, spacing: 12) {
                        FeatureRow(icon: "infinity",                    text: "Unlimited active posters")
                        FeatureRow(icon: "cloud.fill",                  text: "Cloud sync & remote control")
                        FeatureRow(icon: "arrow.triangle.2.circlepath", text: "Automatic TMDB updates")
                        FeatureRow(icon: "wand.and.stars",              text: "Cinematic transitions & custom slideshows")
                        FeatureRow(icon: "lock.open.display",           text: "No watermark, premium themes")
                    }
                    .padding(.horizontal)

                    // MARK: Purchase buttons
                    VStack(spacing: 16) {
                        if viewModel.availableProducts().isEmpty {
                            ProgressView("Loading pricing...")
                        } else {
                            ForEach(viewModel.availableProducts(), id: \.id) { product in
                                Button {
                                    Task { await buy(product) }
                                } label: {
                                    if isPurchasing {
                                        ProgressView()
                                            .tint(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                    } else {
                                        Text("Get \(product.displayName) – \(product.displayPrice)")
                                            .fontWeight(.semibold)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                    }
                                }
                                .background(Color.accentColor)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                                .disabled(isPurchasing)
                            }
                        }

                        Button("Restore Purchases") {
                            Task { await viewModel.restorePurchases() }
                        }
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal)

                    if let error = purchaseError {
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // MARK: Subscription disclosure (required by App Store guideline 3.1.2)
                    VStack(spacing: 8) {
                        Text("Subscriptions automatically renew unless cancelled at least 24 hours before the end of the billing period. You can manage or cancel your subscription in your Apple ID Account Settings.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)

                        HStack(spacing: 16) {
                            Link("Privacy Policy", destination: privacyPolicyURL)
                            Text("·").foregroundColor(.secondary)
                            Link("Terms of Use", destination: termsOfUseURL)
                        }
                        .font(.caption)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)

                    Spacer()
                }
                .padding(.vertical, 32)
            }
            .navigationTitle("Postr Pro")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    // MARK: - Purchase

    private func buy(_ product: Product) async {
        isPurchasing = true
        purchaseError = nil
        defer { isPurchasing = false }

        do {
            let granted = try await viewModel.purchase(product)
            if granted { dismiss() }
        } catch {
            purchaseError = error.localizedDescription
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        Label {
            Text(text).font(.body)
        } icon: {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundColor(.accentColor)
        }
    }
}
