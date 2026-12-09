import SwiftUI

struct TripSettingsSheet: View {
    @Bindable var viewModel: RouteWeatherViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("ÄŚas odchodu") {
                    DatePicker(
                        "Ĺ tart jazdy",
                        selection: $viewModel.startDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section("PriemernĂˇ rĂ˝chlosĹĄ (km/h)") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(format: "%.1f km/h", viewModel.averageSpeedKmh))
                            .font(.title2.bold().monospacedDigit())
                        Slider(value: $viewModel.averageSpeedKmh, in: 10...45, step: 0.5)
                    }
                }

                Section("DÄşĹľka Ăşseku trasy (2 â€“ 5 km)") {
                    Picker("DÄşĹľka Ăşseku", selection: $viewModel.segmentLengthKm) {
                        Text("2 km").tag(2.0)
                        Text("3 km").tag(3.0)
                        Text("4 km").tag(4.0)
                        Text("5 km").tag(5.0)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Nastavenie trasy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("PouĹľiĹĄ") {
                        dismiss()
                        Task {
                            await viewModel.rebuildSegmentsAndFetchWeather()
                        }
                    }
                }
            }
        }
    }
}