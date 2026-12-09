import Charts
import SwiftUI

struct ElevationProfileView: View {
    let samples: [ElevationSample]

    enum OverlayMode: String, CaseIterable, Identifiable {
        case rainProbability = "PravdepodobnosĹĄ daĹľÄŹa (%)"
        case windSpeed = "RĂ˝chlosĹĄ vetra (km/h)"

        var id: String { rawValue }
    }

    @State private var overlayMode: OverlayMode = .rainProbability

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("VĂ˝ĹˇkovĂ˝ profil")
                    .font(.title3.bold())
                Spacer()
                Picker("Prekrytie", selection: $overlayMode) {
                    ForEach(OverlayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 260)
            }
            .padding(.horizontal)
            .padding(.top)

            if samples.isEmpty {
                ContentUnavailableView(
                    "ChĂ˝bajĂş vĂ˝ĹˇkovĂ© dĂˇta",
                    systemImage: "mountain.2",
                    description: Text("GPX sĂşbor neobsahuje hodnoty <ele>.")
                )
            } else {
                Chart(samples) { item in
                    AreaMark(
                        x: .value("VzdialenosĹĄ (km)", item.distanceKm),
                        y: .value("NadmorskĂˇ vĂ˝Ĺˇka (m)", item.elevationMeters)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue.opacity(0.35), .blue.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("VzdialenosĹĄ (km)", item.distanceKm),
                        y: .value("NadmorskĂˇ vĂ˝Ĺˇka (m)", item.elevationMeters)
                    )
                    .foregroundStyle(.blue)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))

                    switch overlayMode {
                    case .rainProbability:
                        if let rain = item.rainProbabilityPercent {
                            BarMark(
                                x: .value("VzdialenosĹĄ (km)", item.distanceKm),
                                y: .value("DĂˇĹľÄŹ (%)", Double(rain))
                            )
                            .foregroundStyle(.cyan.opacity(0.45))
                        }
                    case .windSpeed:
                        if let wind = item.windSpeedKmh {
                            LineMark(
                                x: .value("VzdialenosĹĄ (km)", item.distanceKm),
                                y: .value("Vietor (km/h)", wind),
                                series: .value("SĂ©ria", "Vietor")
                            )
                            .foregroundStyle(.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 3]))
                        }
                    }
                }
                .chartXAxisLabel("VzdialenosĹĄ (km)")
                .chartYAxisLabel("m n. m. / % / km/h")
                .padding(.horizontal)
            }

            overlayLegend
                .padding(.horizontal)
                .padding(.bottom)
        }
    }

    private var overlayLegend: some View {
        HStack(spacing: 16) {
            Label("NadmorskĂˇ vĂ˝Ĺˇka (m)", systemImage: "mountain.2.fill")
                .foregroundStyle(.blue)

            if overlayMode == .rainProbability {
                Label("PravdepodobnosĹĄ daĹľÄŹa (%)", systemImage: "cloud.rain.fill")
                    .foregroundStyle(.cyan)
            } else {
                Label("RĂ˝chlosĹĄ vetra (km/h)", systemImage: "wind")
                    .foregroundStyle(.orange)
            }
        }
        .font(.caption.weight(.semibold))
    }
}