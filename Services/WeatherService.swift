import CoreLocation
import Foundation

enum WeatherServiceError: LocalizedError {
    case invalidURL
    case badResponse
    case noForecastForTargetTime

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "NeplatnĂˇ adresa poĹľiadavky na poÄŤasie."
        case .badResponse:
            "Server Open-Meteo vrĂˇtil neplatnĂş odpoveÄŹ."
        case .noForecastForTargetTime:
            "Pre zvolenĂ˝ ÄŤas odchodu nie je k dispozĂ­cii hodinovĂˇ predpoveÄŹ."
        }
    }
}

struct WeatherBatchResult {
    let snapshotsBySegmentID: [Int: HourlyWeatherSnapshot]
    let usedOfflineCache: Bool
}

actor WeatherService {
    private let session: URLSession
    private let cacheDirectory: URL
    private let cacheTTLSeconds: TimeInterval = 30 * 60

    init(session: URLSession = .shared) {
        self.session = session
        let baseDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.cacheDirectory = baseDir.appendingPathComponent("OpenMeteoRouteCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    func fetchWeather(for segments: [RouteSegment]) async throws -> WeatherBatchResult {
        guard !segments.isEmpty else {
            return WeatherBatchResult(snapshotsBySegmentID: [:], usedOfflineCache: false)
        }

        var resultMap: [Int: HourlyWeatherSnapshot] = [:]
        var usedOfflineCache = false

        for segment in segments {
            let entry = try await loadEntry(for: segment.midCoordinate)
            if entry.isStaleFallback {
                usedOfflineCache = true
            }
            if let snapshot = closestSnapshot(in: entry.snapshots, to: segment.estimatedArrival) {
                resultMap[segment.id] = snapshot
            }
        }

        if resultMap.isEmpty {
            throw WeatherServiceError.noForecastForTargetTime
        }

        return WeatherBatchResult(snapshotsBySegmentID: resultMap, usedOfflineCache: usedOfflineCache)
    }

    private struct LoadedEntry {
        let snapshots: [HourlyWeatherSnapshot]
        let isStaleFallback: Bool
    }

    private func loadEntry(for coordinate: CLLocationCoordinate2D) async throws -> LoadedEntry {
        let key = cacheKey(for: coordinate)
        let cached = readCache(key: key)

        if let cached, Date().timeIntervalSince(cached.fetchedAt) < cacheTTLSeconds, !cached.snapshots.isEmpty {
            return LoadedEntry(snapshots: cached.snapshots, isStaleFallback: false)
        }

        do {
            let freshSnapshots = try await requestOpenMeteo(coordinate: coordinate)
            writeCache(key: key, entry: CachedWeatherEntry(fetchedAt: Date(), snapshots: freshSnapshots))
            return LoadedEntry(snapshots: freshSnapshots, isStaleFallback: false)
        } catch {
            if let cached, !cached.snapshots.isEmpty {
                return LoadedEntry(snapshots: cached.snapshots, isStaleFallback: true)
            }
            throw error
        }
    }

    private func requestOpenMeteo(coordinate: CLLocationCoordinate2D) async throws -> [HourlyWeatherSnapshot] {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", coordinate.longitude)),
            URLQueryItem(
                name: "hourly",
                value: "wind_speed_10m,wind_direction_10m,wind_gusts_10m,precipitation_probability,precipitation"
            ),
            URLQueryItem(name: "timezone", value: "auto")
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw WeatherServiceError.badResponse
        }

        let decoded = try JSONDecoder().decode(OpenMeteoForecastResponse.self, from: data)
        return mapSnapshots(from: decoded.hourly)
    }

    private func mapSnapshots(from hourly: HourlyWeatherPayload) -> [HourlyWeatherSnapshot] {
        let localFormatter = DateFormatter()
        localFormatter.locale = Locale(identifier: "en_US_POSIX")
        localFormatter.timeZone = .current
        localFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let isoFormatter = ISO8601DateFormatter()

        let count = min(
            hourly.time.count,
            hourly.windSpeed10m.count,
            hourly.windDirection10m.count,
            hourly.windGusts10m.count,
            hourly.precipitationProbability.count,
            hourly.precipitation.count
        )

        var snapshots: [HourlyWeatherSnapshot] = []
        snapshots.reserveCapacity(count)

        for i in 0..<count {
            let rawTime = hourly.time[i]
            let parsedDate = localFormatter.date(from: rawTime) ?? isoFormatter.date(from: rawTime)
            guard let date = parsedDate else { continue }

            snapshots.append(
                HourlyWeatherSnapshot(
                    date: date,
                    windSpeedKmh: hourly.windSpeed10m[i],
                    windDirectionDegrees: hourly.windDirection10m[i],
                    windGustsKmh: hourly.windGusts10m[i],
                    precipitationProbabilityPercent: hourly.precipitationProbability[i],
                    precipitationMm: hourly.precipitation[i]
                )
            )
        }

        return snapshots
    }

    private func closestSnapshot(in snapshots: [HourlyWeatherSnapshot], to targetDate: Date) -> HourlyWeatherSnapshot? {
        snapshots.min { a, b in
            abs(a.date.timeIntervalSince(targetDate)) < abs(b.date.timeIntervalSince(targetDate))
        }
    }

    private func cacheKey(for coordinate: CLLocationCoordinate2D) -> String {
        let latGrid = (coordinate.latitude * 20).rounded() / 20
        let lonGrid = (coordinate.longitude * 20).rounded() / 20
        return String(format: "weather_%.2f_%.2f.json", latGrid, lonGrid)
    }

    private func cacheFileURL(for key: String) -> URL {
        cacheDirectory.appendingPathComponent(key)
    }

    private func readCache(key: String) -> CachedWeatherEntry? {
        let url = cacheFileURL(for: key)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CachedWeatherEntry.self, from: data)
    }

    private func writeCache(key: String, entry: CachedWeatherEntry) {
        let url = cacheFileURL(for: key)
        guard let data = try? JSONEncoder().encode(entry) else { return }
        try? data.write(to: url, options: .atomic)
    }
}