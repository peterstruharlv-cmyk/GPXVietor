import CoreLocation
import Foundation
import Observation

@MainActor
@Observable
final class RouteWeatherViewModel {
    var route: GPXRoute?
    var segments: [RouteSegment] = []
    var startDate: Date = Date()
    var averageSpeedKmh: Double = 24.0
    var segmentLengthKm: Double = 3.0

    var isLoadingWeather = false
    var usedOfflineCache = false
    var errorMessage: String?
    var isFileImporterPresented = false
    var isSettingsSheetPresented = false

    private let parserService = GPXParserService()
    private let weatherService = WeatherService()

    init() {
        Task {
            await loadSampleRoute()
        }
    }

    var elevationSamples: [ElevationSample] {
        guard let route else { return [] }
        return route.points.compactMap { point in
            guard let ele = point.elevationMeters else { return nil }
            let distKm = point.distanceFromStartMeters / 1000.0
            let matchingSegment = segments.first {
                point.distanceFromStartMeters >= $0.startDistanceMeters &&
                point.distanceFromStartMeters <= $0.endDistanceMeters
            } ?? segments.last

            return ElevationSample(
                distanceKm: distKm,
                elevationMeters: ele,
                windSpeedKmh: matchingSegment?.weather?.windSpeedKmh,
                rainProbabilityPercent: matchingSegment?.weather?.precipitationProbabilityPercent,
                precipitationMm: matchingSegment?.weather?.precipitationMm
            )
        }
    }

    var summary: RouteWeatherSummary? {
        let weatherItems = segments.compactMap(\.weather)
        guard !weatherItems.isEmpty else { return nil }

        let avgWind = weatherItems.map(\.windSpeedKmh).reduce(0, +) / Double(weatherItems.count)
        let totalCount = Double(weatherItems.count)

        let headCount = Double(weatherItems.filter { $0.relativeType == .headwind }.count)
        let crossCount = Double(weatherItems.filter { $0.relativeType == .crosswind }.count)
        let tailCount = Double(weatherItems.filter { $0.relativeType == .tailwind }.count)

        let maxRainSegment = segments.max { a, b in
            (a.weather?.precipitationProbabilityPercent ?? -1) < (b.weather?.precipitationProbabilityPercent ?? -1)
        }
        let maxRainProb = maxRainSegment?.weather?.precipitationProbabilityPercent ?? 0
        let maxRainMm = weatherItems.map(\.precipitationMm).max() ?? 0.0

        return RouteWeatherSummary(
            averageWindSpeedKmh: avgWind,
            headwindSharePercent: (headCount / totalCount) * 100.0,
            crosswindSharePercent: (crossCount / totalCount) * 100.0,
            tailwindSharePercent: (tailCount / totalCount) * 100.0,
            maxRainProbabilityPercent: maxRainProb,
            maxRainSegmentLabel: maxRainSegment?.label,
            maxRainAmountMm: maxRainMm,
            isOfflineCachedData: usedOfflineCache
        )
    }

    func loadSampleRoute() async {
        await loadGPXData(SampleGPXProvider.sampleGPXData(), fallbackTitle: "UkĂˇĹľkovĂ˝ okruh")
    }

    func handleIncomingFile(url: URL) async {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            let baseName = url.deletingPathExtension().lastPathComponent
            await loadGPXData(data, fallbackTitle: baseName)
        } catch {
            errorMessage = "Nepodarilo sa naÄŤĂ­taĹĄ vybranĂ˝ sĂşbor: \(error.localizedDescription)"
        }
    }

    func loadGPXData(_ data: Data, fallbackTitle: String?) async {
        errorMessage = nil
        do {
            let parsedRoute = try parserService.parse(data: data, fallbackTitle: fallbackTitle)
            if let firstTimestamp = parsedRoute.points.compactMap(\.timestamp).first {
                startDate = firstTimestamp
            }
            self.route = parsedRoute
            await rebuildSegmentsAndFetchWeather()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func rebuildSegmentsAndFetchWeather() async {
        guard let route else { return }
        segments = parserService.buildSegments(
            for: route,
            segmentLengthKm: segmentLengthKm,
            startDate: startDate,
            averageSpeedKmh: averageSpeedKmh
        )
        await refreshWeather()
    }

    func refreshWeather() async {
        guard !segments.isEmpty else { return }
        isLoadingWeather = true
        defer { isLoadingWeather = false }

        do {
            let batch = try await weatherService.fetchWeather(for: segments)
            usedOfflineCache = batch.usedOfflineCache

            for i in segments.indices {
                let seg = segments[i]
                if let snap = batch.snapshotsBySegmentID[seg.id] {
                    let relType = GeoMathService.classifyWind(
                        bearingDegrees: seg.bearingDegrees,
                        windFromDegrees: snap.windDirectionDegrees
                    )
                    segments[i].weather = RouteSegmentWeather(
                        windSpeedKmh: snap.windSpeedKmh,
                        windGustsKmh: snap.windGustsKmh,
                        windFromDegrees: snap.windDirectionDegrees,
                        precipitationProbabilityPercent: snap.precipitationProbabilityPercent,
                        precipitationMm: snap.precipitationMm,
                        forecastTime: snap.date,
                        relativeType: relType
                    )
                }
            }
            errorMessage = nil
        } catch {
            errorMessage = "PoÄŤasie sa nepodarilo naÄŤĂ­taĹĄ: \(error.localizedDescription)"
        }
    }
}