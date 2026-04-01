import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var showAddPosterScreen = false
    @State private var showSearchResults = false

    // Remove-from-Active dialog
    @State private var showDeactivateDialog = false
    @State private var selectedPosterForDeactivate: Poster?

    // Device actions
    @State private var showEnterIPAlert = false
    @State private var manualIP: String = ""
    @State private var isTesting = false
    @State private var testResult: Bool?

    var body: some View {
        NavigationView {
            ScrollView {
                let recentInactive = viewModel.inactivePosters.prefix(10)

                VStack(alignment: .leading, spacing: 20) {

                    // MARK: Active Posters
                    Text("Active Posters")
                        .font(.headline)
                        .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(viewModel.activePosters) { poster in
                                DraggablePosterView(
                                    posters: $viewModel.activePosters,
                                    poster: poster,
                                    itemWidth: 140,
                                    onTap: {
                                        selectedPosterForDeactivate = poster
                                        showDeactivateDialog = true
                                    },
                                    onReorder: {
                                        viewModel.saveActiveOrder()
                                    }
                                )
                                .onDrag {
                                    NSItemProvider(object: poster.id.uuidString as NSString)
                                }
                            }

                            if viewModel.activePosters.count < 5 {
                                AddPosterButton()
                                    .onTapGesture { showAddPosterScreen = true }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .onDrop(of: [.text],
                            delegate: PosterDropDelegate(target: "active", viewModel: viewModel))

                    // MARK: Recently Inactive Posters
                    Divider().padding(.horizontal)
                    Text("Recently Inactive")
                        .font(.headline)
                        .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(recentInactive) { poster in
                                PosterThumbnailView(poster: poster)
                                    .onDrag {
                                        NSItemProvider(object: poster.id.uuidString as NSString)
                                    }
                            }

                            NavigationLink(destination: InactivePostersView(viewModel: viewModel)) {
                                VStack {
                                    Image(systemName: "ellipsis.circle")
                                        .font(.largeTitle)
                                        .foregroundColor(.gray)
                                    Text("See All")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                .frame(width: 100, height: 150)
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal)
                    }
                    .onDrop(of: [.text],
                            delegate: PosterDropDelegate(target: "inactive", viewModel: viewModel))

                    // MARK: Devices Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Poster Display")
                                .font(.headline)
                            Spacer()

                            // Test connection
                            Button {
                                Task {
                                    isTesting = true
                                    testResult = nil
                                    testResult = await viewModel.testPrimaryConnection()
                                    isTesting = false
                                }
                            } label: {
                                Image(systemName: "wave.3.right")
                            }
                            .disabled(viewModel.primaryDevice == nil || isTesting)

                            // Sync
                            Button {
                                Task { await viewModel.syncPostersToPi() }
                            } label: {
                                if viewModel.isSyncing {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                }
                            }
                            .disabled(viewModel.primaryDevice == nil || viewModel.isSyncing)
                        }

                        Group {
                            if let d = viewModel.primaryDevice {
                                HStack(alignment: .top, spacing: 12) {
                                    Circle()
                                        .fill(statusColor)
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(d.name).font(.subheadline).bold()
                                        Text(d.ipAddress)
                                            .font(.footnote)
                                            .foregroundColor(.secondary)
                                        if let last = d.lastSyncAt {
                                            Text("Synced \(relativeDate(last))")
                                                .font(.footnote)
                                                .foregroundColor(.secondary)
                                        } else {
                                            Text("Not synced yet")
                                                .font(.footnote)
                                                .foregroundColor(.secondary)
                                        }
                                        if isTesting {
                                            ProgressView().scaleEffect(0.8)
                                        } else if let ok = testResult {
                                            Text(ok ? "Online" : "Offline")
                                                .font(.footnote)
                                                .foregroundColor(ok ? .green : .red)
                                        }
                                    }
                                    Spacer()
                                }
                            } else {
                                Text("No poster display connected.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }

                        HStack(spacing: 12) {
                            Button {
                                viewModel.showScanner = true
                            } label: {
                                Label("Scan QR", systemImage: "qrcode.viewfinder")
                            }
                            .buttonStyle(.bordered)

                            Button {
                                showEnterIPAlert = true
                            } label: {
                                Label("Enter IP", systemImage: "plus")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    Spacer(minLength: 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Image(systemName: "film.fill")
                            .imageScale(.medium)
                        Text("Postr")
                            .font(.system(.title3, weight: .semibold))
                            .tracking(0.5)
                    }
                    .foregroundStyle(.primary)
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { viewModel.showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer, prompt: "Search movie posters")
            .onSubmit(of: .search) { performSearch() }

            // Remove-from-Active Confirmation
            .confirmationDialog(
                "Remove this poster from Active?",
                isPresented: $showDeactivateDialog,
                presenting: selectedPosterForDeactivate
            ) { poster in
                Button("Remove from Active", role: .destructive) { viewModel.deactivatePoster(poster) }
                Button("Cancel", role: .cancel) { }
            } message: { poster in
                Text(poster.title)
            }

            // Sheets
            .sheet(isPresented: $showAddPosterScreen) { InactivePostersView(viewModel: viewModel) }
            .sheet(isPresented: $viewModel.showSettings) { PosterSettingsView() }
            .sheet(isPresented: $showSearchResults) { TMDBSearchResultsView(viewModel: viewModel) }
            .sheet(isPresented: $viewModel.showScanner) { QRScannerView(viewModel: viewModel) }

            // Manual IP Entry Alert
            .alert("Add Poster Display", isPresented: $showEnterIPAlert) {
                TextField("192.168.0.10", text: $manualIP)
                Button("Add") {
                    guard !manualIP.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    viewModel.addDevice(ip: manualIP, name: nil, setPrimary: viewModel.primaryDevice == nil)
                    manualIP = ""
                }
                Button("Cancel", role: .cancel) { manualIP = "" }
            } message: {
                Text("Enter the IP address of your poster display.")
            }

            // Sync error alert
            .alert("Sync Failed", isPresented: Binding(
                get: { viewModel.syncError != nil },
                set: { if !$0 { viewModel.syncError = nil } }
            )) {
                Button("OK", role: .cancel) { viewModel.syncError = nil }
            } message: {
                Text(viewModel.syncError ?? "")
            }

            // Search error alert
            .alert("Search Failed", isPresented: Binding(
                get: { viewModel.searchError != nil },
                set: { if !$0 { viewModel.searchError = nil } }
            )) {
                Button("OK", role: .cancel) { viewModel.searchError = nil }
            } message: {
                Text(viewModel.searchError ?? "")
            }

            .sheet(isPresented: $viewModel.showPaywall) {
                PaywallView()
                    .environmentObject(viewModel)
            }
        }
    }

    // MARK: - Helpers

    private var statusColor: Color {
        if let ok = testResult { return ok ? .green : .red }
        return .gray
    }

    private func performSearch() {
        let q = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        viewModel.searchTMDb()
        showSearchResults = true
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - DraggablePosterView
struct DraggablePosterView: View {
    @Binding var posters: [Poster]
    let poster: Poster
    let itemWidth: CGFloat
    var onTap: (() -> Void)? = nil
    var onReorder: (() -> Void)? = nil

    @GestureState private var dragOffset: CGSize = .zero
    @State private var isDragging = false

    var body: some View {
        PosterThumbnailView(poster: poster)
            .scaleEffect(isDragging ? 1.05 : 1.0)
            .shadow(radius: isDragging ? 5 : 0)
            .opacity(isDragging ? 0.9 : 1.0)
            .offset(x: dragOffset.width, y: 0)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 5)
                    .updating($dragOffset) { value, state, _ in
                        state = value.translation
                    }
                    .onChanged { _ in
                        if !isDragging {
                            withAnimation(.easeInOut(duration: 0.12)) { isDragging = true }
                        }
                    }
                    .onEnded { value in
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                            isDragging = false
                            reorder(using: value)
                        }
                    }
            )
            .simultaneousGesture(
                TapGesture().onEnded {
                    if !isDragging { onTap?() }
                }
            )
    }

    private func reorder(using value: DragGesture.Value) {
        guard let fromIndex = posters.firstIndex(where: { $0.id == poster.id }) else { return }

        let movement = Int((value.translation.width / itemWidth).rounded())
        var toIndex = fromIndex + movement
        toIndex = max(0, min(posters.count - 1, toIndex))

        guard fromIndex != toIndex else { return }

        let moved = posters.remove(at: fromIndex)
        posters.insert(moved, at: toIndex)

        onReorder?()
    }
}

// MARK: - PosterDropDelegate
struct PosterDropDelegate: DropDelegate {
    let target: String // "active" or "inactive"
    @ObservedObject var viewModel: AppViewModel

    func performDrop(info: DropInfo) -> Bool {
        guard let item = info.itemProviders(for: [.text]).first else { return false }
        item.loadItem(forTypeIdentifier: UTType.text.identifier, options: nil) { data, _ in
            guard let data = data as? Data,
                  let idString = String(data: data, encoding: .utf8),
                  let uuid = UUID(uuidString: idString)
            else { return }

            DispatchQueue.main.async {
                if target == "active" {
                    self.movePosterToActive(uuid: uuid)
                } else {
                    self.movePosterToInactive(uuid: uuid)
                }
            }
        }
        return true
    }

    private func movePosterToActive(uuid: UUID) {
        guard let idx = viewModel.inactivePosters.firstIndex(where: { $0.id == uuid }) else { return }
        let poster = viewModel.inactivePosters.remove(at: idx)
        viewModel.activatePoster(poster)
    }

    private func movePosterToInactive(uuid: UUID) {
        guard let idx = viewModel.activePosters.firstIndex(where: { $0.id == uuid }) else { return }
        let poster = viewModel.activePosters.remove(at: idx)
        viewModel.deactivatePoster(poster)
    }
}
