import MapKit
import SwiftUI

struct RouteMapView: View {
    let segments: [RouteSegment]
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $cameraPosition) {
                ForEach(segments) { segment in
                    let color = segment.weather?.relativeType.color ?? .blue
                    MapPolyline(coordinates: segment.coordinates)
                        .stroke(color, lineWidth: 6)

                    if let weather = segment.weather {
                        Annotation(segment.label, coordinate: segment.midCoordinate) {
                            WindAnnotationBadge(
                                windSpeedKmh: weather.windSpeedKmh,
                                windFromDegrees: weather.windFromDegrees,
                                relativeType: weather.relativeType
                            )
                        }
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))

            legendBar
                .padding()
        }
    }

    private var legendBar: some View {
        HStack(spacing: 16) {
            legendItem(color: .red, text: String(localized: "ÄŚelnĂ˝"))
            legendItem(color: .yellow, text: String(localized: "BoÄŤnĂ˝"))
            legendItem(color: .green, text: String(localized: "ZadnĂ˝"))
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .shadow(radius: 4)
    }

    private func legendItem(color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(text)
        }
    }
}

private struct WindAnnotationBadge: View {
    let windSpeedKmh: Double
    let windFromDegrees: Double
    let relativeType: WindRelativeType

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: "location.north.fill")
                .font(.caption.bold())
                .rotationEffect(.degrees(windFromDegrees + 180.0))
                .foregroundStyle(relativeType.color)

            Text(String(format: "%.0f km/h", windSpeedKmh))
                .font(.caption2.weight(.bold))
                .monospacedDigit()
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(relativeType.color.opacity(0.8), lineWidth: 1.5)
        )
    }
}