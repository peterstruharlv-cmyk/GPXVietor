import CoreLocation
import Foundation

enum GPXParserError: LocalizedError {
    case unreadableFile
    case invalidXML
    case noTrackPoints
    case routeTooShort

    var errorDescription: String? {
        switch self {
        case .unreadableFile:
            "GPX sĂşbor sa nepodarilo preÄŤĂ­taĹĄ."
        case .invalidXML:
            "SĂşbor nemĂˇ platnĂş XML/GPX ĹˇtruktĂşru."
        case .noTrackPoints:
            "GPX sĂşbor neobsahuje Ĺľiadne trackpointy (<trkpt>)."
        case .routeTooShort:
            "Trasa je prĂ­liĹˇ krĂˇtka na analĂ˝zu Ăşsekov."
        }
    }
}

final class GPXParserService: NSObject, XMLParserDelegate {
    private var routeName: String = "NahranĂˇ trasa"
    private var points: [GPXTrackPoint] = []

    private var currentElement = ""
    private var currentText = ""
    private var insideTrack = false
    private var insideTrackPoint = false
    private var currentLat: Double?
    private var currentLon: Double?
    private var currentEle: Double?
    private var currentTime: Date?
    private var parseError: Error?

    private lazy var isoFormatterWithFraction: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private lazy var isoFormatterBasic: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    func parse(data: Data, fallbackTitle: String? = nil) throws -> GPXRoute {
        points = []
        routeName = fallbackTitle?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? fallbackTitle!
            : "NahranĂˇ trasa"
        parseError = nil
        insideTrack = false
        insideTrackPoint = false

        let parser = XMLParser(data: data)
        parser.delegate = self
        let success = parser.parse()

        if let parseError {
            throw parseError
        }
        guard success else {
            throw GPXParserError.invalidXML
        }
        guard points.count >= 2 else {
            throw GPXParserError.noTrackPoints
        }

        var cumulativeMeters = 0.0
        for index in points.indices {
            if index > 0 {
                cumulativeMeters += GeoMathService.distanceMeters(
                    from: points[index - 1].coordinate,
                    to: points[index].coordinate
                )
            }
            points[index].distanceFromStartMeters = cumulativeMeters
        }

        guard cumulativeMeters >= 200 else {
            throw GPXParserError.routeTooShort
        }

        return GPXRoute(
            name: routeName,
            points: points,
            totalDistanceMeters: cumulativeMeters
        )
    }

    func buildSegments(
        for route: GPXRoute,
        segmentLengthKm: Double,
        startDate: Date,
        averageSpeedKmh: Double
    ) -> [RouteSegment] {
        let clampedKm = min(max(segmentLengthKm, 2.0), 5.0)
        let segmentLengthMeters = clampedKm * 1000.0
        let speedMetersPerSecond = max(averageSpeedKmh, 5.0) * 1000.0 / 3600.0

        var segments: [RouteSegment] = []
        var currentStartMeters = 0.0
        var segmentIndex = 0

        while currentStartMeters < route.totalDistanceMeters {
            let currentEndMeters = min(currentStartMeters + segmentLengthMeters, route.totalDistanceMeters)
            let segPoints = extractSubPoints(
                from: route.points,
                startMeters: currentStartMeters,
                endMeters: currentEndMeters
            )

            let coordinates = segPoints.map(\.coordinate)
            let firstCoord = coordinates.first ?? route.points.first!.coordinate
            let lastCoord = coordinates.last ?? route.points.last!.coordinate
            let midMeters = (currentStartMeters + currentEndMeters) / 2.0
            let midCoord = interpolateCoordinate(atDistanceMeters: midMeters, in: route.points)
            let bearing = GeoMathService.bearingDegrees(from: firstCoord, to: lastCoord)

            let elapsedSeconds = midMeters / speedMetersPerSecond
            let arrivalDate = startDate.addingTimeInterval(elapsedSeconds)

            segments.append(
                RouteSegment(
                    id: segmentIndex,
                    index: segmentIndex,
                    startDistanceMeters: currentStartMeters,
                    endDistanceMeters: currentEndMeters,
                    midCoordinate: midCoord,
                    coordinates: coordinates.isEmpty ? [midCoord] : coordinates,
                    bearingDegrees: bearing,
                    estimatedArrival: arrivalDate,
                    weather: nil
                )
            )

            currentStartMeters = currentEndMeters
            segmentIndex += 1
        }

        return segments
    }

    private func extractSubPoints(
        from allPoints: [GPXTrackPoint],
        startMeters: Double,
        endMeters: Double
    ) -> [GPXTrackPoint] {
        let filtered = allPoints.filter {
            $0.distanceFromStartMeters >= startMeters && $0.distanceFromStartMeters <= endMeters
        }
        if filtered.count >= 2 {
            return filtered
        }
        let startCoord = interpolateCoordinate(atDistanceMeters: startMeters, in: allPoints)
        let endCoord = interpolateCoordinate(atDistanceMeters: endMeters, in: allPoints)
        return [
            GPXTrackPoint(coordinate: startCoord, elevationMeters: nil, timestamp: nil, distanceFromStartMeters: startMeters),
            GPXTrackPoint(coordinate: endCoord, elevationMeters: nil, timestamp: nil, distanceFromStartMeters: endMeters)
        ]
    }

    private func interpolateCoordinate(atDistanceMeters target: Double, in points: [GPXTrackPoint]) -> CLLocationCoordinate2D {
        guard let first = points.first, let last = points.last else {
            return CLLocationCoordinate2D(latitude: 48.215, longitude: 18.641)
        }
        if target <= first.distanceFromStartMeters { return first.coordinate }
        if target >= last.distanceFromStartMeters { return last.coordinate }

        for i in 1..<points.count {
            let prev = points[i - 1]
            let curr = points[i]
            if curr.distanceFromStartMeters >= target {
                let span = max(curr.distanceFromStartMeters - prev.distanceFromStartMeters, 0.001)
                let ratio = (target - prev.distanceFromStartMeters) / span
                let lat = prev.coordinate.latitude + (curr.coordinate.latitude - prev.coordinate.latitude) * ratio
                let lon = prev.coordinate.longitude + (curr.coordinate.longitude - prev.coordinate.longitude) * ratio
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
        }
        return last.coordinate
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        currentElement = elementName
        currentText = ""

        switch elementName {
        case "trk":
            insideTrack = true
        case "trkpt":
            insideTrackPoint = true
            currentLat = Double(attributeDict["lat"] ?? "")
            currentLon = Double(attributeDict["lon"] ?? "")
            currentEle = nil
            currentTime = nil
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        switch elementName {
        case "name":
            if insideTrack && !insideTrackPoint && !trimmed.isEmpty {
                routeName = trimmed
            }
        case "ele":
            if insideTrackPoint, let val = Double(trimmed) {
                currentEle = val
            }
        case "time":
            if insideTrackPoint, !trimmed.isEmpty {
                currentTime = isoFormatterWithFraction.date(from: trimmed) ?? isoFormatterBasic.date(from: trimmed)
            }
        case "trkpt":
            if insideTrackPoint, let lat = currentLat, let lon = currentLon,
               (-90.0...90.0).contains(lat), (-180.0...180.0).contains(lon) {
                points.append(
                    GPXTrackPoint(
                        coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                        elevationMeters: currentEle,
                        timestamp: currentTime
                    )
                )
            }
            insideTrackPoint = false
        case "trk":
            insideTrack = false
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        self.parseError = parseError
    }
}