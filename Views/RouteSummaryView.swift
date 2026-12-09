import SwiftUI

struct RouteSummaryView: View {
    let route: GPXRoute?
    let segments: [RouteSegment]
    let summary: RouteWeatherSummary?

    var body: some View {
        List {
            if let summary {
                Section("KÄľĂşÄŤovĂ© ukazovatele trasy") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: String(localized: "PriemernĂ˝ vietor"),
                            value: String(format: "%.1f km/h", summary.averageWindSpeedKmh),
                            subtitle: route?.totalDistanceKm.formatted(.number.precision(.fractionLength(1)))
                                .map { "\($0) km â€˘ â†‘\(Int(route?.elevationGainMeters ?? 0)) m" } ?? "",
                            tint: .primary
                        )

                        StatCard(
                            title: String(localized: "Max. pravdepodobnosĹĄ daĹľÄŹa"),
                            value: "\(summary.maxRainProbabilityPercent) %",
                            subtitle: [
                                summary.maxRainSegmentLabel.map { "Ăšsek \($0)" },
                                String(format: "%.1f mm", summary.maxRainAmountMm)
                            ].compactMap { $0 }.joined(separator: " â€˘ "),
                            tint: .cyan
                        )

                        StatCard(
                            title: String(localized: "ÄŚelnĂ˝ vietor"),
                            value: String(format: "%.0f %%", summary.headwindSharePercent),
                            subtitle: "Ĺ¤aĹľĹˇĂ­ odpor",
                            tint: .red
                        )

                        StatCard(
                            title: String(localized: "ZadnĂ˝ vietor"),
                            value: String(format: "%.0f %%", summary.tailwindSharePercent),
                            subtitle: String(format: "BoÄŤnĂ˝: %.0f %%", summary.crosswindSharePercent),
                            tint: .green
                        )
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                }
            }

            Section("PoÄŤasie po Ăşsekoch") {
                ForEach(segments) { segment in
                    SegmentWeatherRow(segment: segment)
                }
            }
        }
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)

            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct SegmentWeatherRow: View {
    let segment: RouteSegment

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(segment.weather?.relativeType.color ?? .gray)
                .frame(width: 14, height: 14)

            VStack(alignment: .leading, spacing: 3) {
                Text(segment.label)
                    .font(.headline.monospacedDigit())

                Text("PrĂ­chod: \(segment.estimatedArrival.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let weather = segment.weather {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(String(format: "%.0f km/h (nĂˇrazy %.0f)", weather.windSpeedKmh, weather.windGustsKmh))
                        .font(.subheadline.weight(.semibold).monospacedDigit())

                    Text(
                        String(
                            format: "%@ â€˘ DĂˇĹľÄŹ %d%% (%.1f mm)",
                            weather.relativeType.title,
                            weather.precipitationProbabilityPercent,
                            weather.precipitationMm
                        )
                    )
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            } else {
                Text("Bez dĂˇt")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}