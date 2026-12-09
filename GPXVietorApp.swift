import SwiftUI

@main
struct GPXVietorApp: App {
    @State private var viewModel = RouteWeatherViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .onOpenURL { url in
                    Task {
                        await viewModel.handleIncomingFile(url: url)
                    }
                }
        }
    }
}