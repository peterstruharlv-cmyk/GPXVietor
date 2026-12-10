import SwiftUI

struct RouteSummaryView: View {
    let route: GPXRoute?
    let segments: [RouteSegment]
    let summary: RouteWeatherSummary?

    var body: some View {
        List {
            if let summary {
                Section("Klucove ukazovatele trasy") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: String(localized: "Priemerny vietor"),
                            value: String(format: "%.1f km/h", summary.averageWindSpeedKmh),
                            subtitle: "\(route?.totalDistanceKm.formatted(.number.precision(.fractionLength(1))) ?? "0.0") km | +\(Int(route?.elevationGainMeters ?? 0)) m",
                            tint: .primary
                        )

                        StatCard(
                            title: String(localized: "Max. pravdepodobnost dazda"),
                            value: "\(summary.maxRainProbabilityPercent) %",
                            subtitle: [
                                summary.maxRainSegmentLabel.map { "Usek \($0)" },
                                String(format: "%.1f mm", summary.maxRainAmountMm)
                            ].compactMap { $0 }.joined(separator: " | "),
                            tint: .cyan
                        )

                        StatCard(
                            title: String(localized: "Protivietor"),
                            value: String(format: "%.0f %%", summary.headwindSharePercent),
                            subtitle: "Celny odpor",
                            tint: .red
                        )

                        StatCard(
                            title: String(localized: "Zadny vietor"),
                            value: String(format: "%.0f %%", summary.tailwindSharePercent),
                            subtitle: String(format: "Bocny: %.0f %%", summary.crosswindSharePercent),
                            tint: .green
                        )
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                }
            }

            Section("Pocasie po usekoch") {
                ForEach(segments) { segment in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Usek \(segment.index + 1)")
                            .font(.headline)
                        Text(String(format: "%.1f km/h", segment.windSpeedKmh))
                            .font(.subheadline)
                    }
                }
            }
        }
    }
}
