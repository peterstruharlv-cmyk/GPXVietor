import CoreLocation
import Foundation
import SwiftUI

struct GPXTrackPoint: Identifiable, Hashable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let elevationMeters: Double?
    let timestamp: Date?
    var distanceFromStartMeters: Double = 0

    static func == (lhs: GPXTrackPoint, rhs: GPXTrackPoint) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct GPXRoute: Identifiable {
    let id = UUID()
    let name: String
    let points: [GPXTrackPoint]
    let totalDistanceMeters: Double

    var totalDistanceKm: Double {
        totalDistanceMeters / 1000.0
    }

    var elevationGainMeters: Double {
        guard points.count > 1 else { return 0 }
        var gain = 0.0
        for index in 1..<points.count {
            if let prev = points[index - 1].elevationMeters,
               let curr = points[index].elevationMeters,
               curr > prev {
                gain += (curr - prev)
            }
        }
        return gain
    }
}

enum WindRelativeType: String, CaseIterable, Identifiable {
    case headwind
    case crosswind
    case tailwind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .headwind: String(localized: "ÄŚelnĂ˝")
        case .crosswind: String(localized: "BoÄŤnĂ˝")
        case .tailwind: String(localized: "ZadnĂ˝")
        }
    }

    var color: Color {
        switch self {
        case .headwind: .red
        case .crosswind: .yellow
        case .tailwind: .green
        }
    }
}

struct RouteSegmentWeather: Identifiable {
    let windSpeedKmh: Double
    let windGustsKmh: Double
    let windFromDegrees: Double
    let precipitationProbabilityPercent: Int
    let precipitationMm: Double
    let forecastTime: Date
    let relativeType: WindRelativeType

    var id: Date { forecastTime }
}

struct RouteSegment: Identifiable {
    let id: Int
    let index: Int
    let startDistanceMeters: Double
    let endDistanceMeters: Double
    let midCoordinate: CLLocationCoordinate2D
    let coordinates: [CLLocationCoordinate2D]
    let bearingDegrees: Double
    let estimatedArrival: Date
    var weather: RouteSegmentWeather?

    var startKm: Double { startDistanceMeters / 1000.0 }
    var endKm: Double { endDistanceMeters / 1000.0 }
    var midKm: Double { (startDistanceMeters + endDistanceMeters) / 2000.0 }

    var label: String {
        String(format: "%.1f â€“ %.1f km", startKm, endKm)
    }
}

struct ElevationSample: Identifiable {
    let id = UUID()
    let distanceKm: Double
    let elevationMeters: Double
    let windSpeedKmh: Double?
    let rainProbabilityPercent: Int?
    let precipitationMm: Double?
}

struct RouteWeatherSummary {
    let averageWindSpeedKmh: Double
    let headwindSharePercent: Double
    let crosswindSharePercent: Double
    let tailwindSharePercent: Double
    let maxRainProbabilityPercent: Int
    let maxRainSegmentLabel: String?
    let maxRainAmountMm: Double
    let isOfflineCachedData: Bool
}