//
//
//  PostrApp.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

@main
struct PostrApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(viewModel)
                .task {
                    await viewModel.initializeSubscriptions()
                }

        }
    }
}
