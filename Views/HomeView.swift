import SwiftUI

struct HomeView: View {
    @StateObject var viewModel = AppViewModel()
    @State var showAddPosterScreen: Bool = false

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 20) {
                
                // MARK: Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("Search for movie posters...", text: $viewModel.searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                }
                .padding(10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal)

                // MARK: Active Posters Scroll View
                Text("Your Active Posters")
                    .font(.headline)
                    .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(viewModel.activePosters) { poster in
                            PosterThumbnailView(poster: poster)
                        }

                        if viewModel.activePosters.count < 5 {
                            AddPosterButton()
                                .onTapGesture {
                                    showAddPosterScreen = true
                                }
                        }
                    }
                    .padding(.horizontal)
                }

                // MARK: Control Buttons
                HStack {
                    Button(action: {
                        viewModel.syncPostersToPi()
                    }) {
                        Label("Sync to Pi", systemImage: "arrow.down.circle")
                    }
                    .buttonStyle(.borderedProminent)

                    Spacer()

                    Button(action: {
                        viewModel.showSettings = true
                    }) {
                        Label("Poster Settings", systemImage: "gearshape")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Postr")
            .sheet(isPresented: $showAddPosterScreen) {
                InactivePostersView(viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showSettings) {
                PosterSettingsView()
            }
        }
    }
}
