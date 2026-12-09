import CoreLocation
import Foundation

enum GeoMathService {
    private static let earthRadiusMeters = 6_371_000.0

    static func distanceMeters(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let lat1 = from.latitude * .pi / 180.0
        let lat2 = to.latitude * .pi / 180.0
        let dLat = (to.latitude - from.latitude) * .pi / 180.0
        let dLon = (to.longitude - from.longitude) * .pi / 180.0

        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return earthRadiusMeters * c
    }

    static func bearingDegrees(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let lat1 = from.latitude * .pi / 180.0
        let lat2 = to.latitude * .pi / 180.0
        let dLon = (to.longitude - from.longitude) * .pi / 180.0

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let deg = atan2(y, x) * 180.0 / .pi
        return normalizeDegrees(deg)
    }

    static func classifyWind(bearingDegrees: Double, windFromDegrees: Double) -> WindRelativeType {
        let normalizedBearing = normalizeDegrees(bearingDegrees)
        let normalizedWindFrom = normalizeDegrees(windFromDegrees)

        var diff = abs(normalizedWindFrom - normalizedBearing)
        if diff > 180.0 {
            diff = 360.0 - diff
        }

        if diff <= 45.0 {
            return .headwind
        } else if diff >= 135.0 {
            return .tailwind
        } else {
            return .crosswind
        }
    }

    static func normalizeDegrees(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod >= 0 ? mod : mod + 360.0
    }
}