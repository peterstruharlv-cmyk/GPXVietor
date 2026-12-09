import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var viewModel: RouteWeatherViewModel
    @State private var selectedTab: TabSelection = .map

    enum TabSelection: Hashable {
        case map
        case chart
        case summary
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                quickTripBar

                if viewModel.usedOfflineCache {
                    offlineBanner
                }

                if let errorMessage = viewModel.errorMessage {
                    errorBanner(message: errorMessage)
                }

                TabView(selection: $selectedTab) {
                    RouteMapView(segments: viewModel.segments)
                        .tabItem {
                            Label("Mapa", systemImage: "map.fill")
                        }
                        .tag(TabSelection.map)

                    ElevationProfileView(samples: viewModel.elevationSamples)
                        .tabItem {
                            Label("Graf", systemImage: "chart.xyaxis.line")
                        }
                        .tag(TabSelection.chart)

                    RouteSummaryView(
                        route: viewModel.route,
                        segments: viewModel.segments,
                        summary: viewModel.summary
                    )
                    .tabItem {
                        Label("SĂşhrn", systemImage: "list.bullet.rectangle.portrait.fill")
                    }
                    .tag(TabSelection.summary)
                }
            }
            .navigationTitle(viewModel.route?.name ?? "GPX Vietor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        viewModel.isFileImporterPresented = true
                    } label: {
                        Label("NaÄŤĂ­taĹĄ GPX", systemImage: "doc.badge.plus")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            viewModel.isSettingsSheetPresented = true
                        } label: {
                            Label("Ĺ tart a rĂ˝chlosĹĄ", systemImage: "clock.badge.checkmark")
                        }

                        Button {
                            Task { await viewModel.refreshWeather() }
                        } label: {
                            Label("ObnoviĹĄ poÄŤasie", systemImage: "arrow.clockwise")
                        }

                        Button {
                            Task { await viewModel.loadSampleRoute() }
                        } label: {
                            Label("UkĂˇĹľkovĂˇ trasa", systemImage: "bicycle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .fileImporter(
                isPresented: $viewModel.isFileImporterPresented,
                allowedContentTypes: [
                    UTType(filenameExtension: "gpx") ?? .xml,
                    .xml
                ],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        Task { await viewModel.handleIncomingFile(url: url) }
                    }
                case .failure(let error):
                    viewModel.errorMessage = error.localizedDescription
                }
            }
            .sheet(isPresented: $viewModel.isSettingsSheetPresented) {
                TripSettingsSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .overlay {
                if viewModel.isLoadingWeather {
                    ProgressView("NaÄŤĂ­tavam predpoveÄŹâ€¦")
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private var quickTripBar: some View {
        Button {
            viewModel.isSettingsSheetPresented = true
        } label: {
            HStack(spacing: 12) {
                Label(
                    viewModel.startDate.formatted(date: .omitted, time: .shortened),
                    systemImage: "clock"
                )
                .font(.subheadline.weight(.semibold))

                Text("â€˘")
                    .foregroundStyle(.secondary)

                Text(String(format: "%.0f km/h", viewModel.averageSpeedKmh))
                    .font(.subheadline.weight(.semibold))

                Text("â€˘")
                    .foregroundStyle(.secondary)

                Text(String(format: "Ăšseky %.0f km", viewModel.segmentLengthKm))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(.tint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
        }
        .buttonStyle(.plain)
    }

    private var offlineBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
            Text("ZobrazujĂş sa uloĹľenĂ© dĂˇta z cache (offline reĹľim).")
                .font(.caption.weight(.medium))
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.2))
    }

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.caption.weight(.medium))
            Spacer()
            Button("OK") {
                viewModel.errorMessage = nil
            }
            .font(.caption.bold())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.red.opacity(0.15))
    }
}