import Foundation

struct OpenMeteoForecastResponse: Codable {
    let latitude: Double
    let longitude: Double
    let hourly: HourlyWeatherPayload
}

struct HourlyWeatherPayload: Codable {
    let time: [String]
    let windSpeed10m: [Double]
    let windDirection10m: [Double]
    let windGusts10m: [Double]
    let precipitationProbability: [Int]
    let precipitation: [Double]

    enum CodingKeys: String, CodingKey {
        case time
        case windSpeed10m = "wind_speed_10m"
        case windDirection10m = "wind_direction_10m"
        case windGusts10m = "wind_gusts_10m"
        case precipitationProbability = "precipitation_probability"
        case precipitation
    }
}

struct HourlyWeatherSnapshot: Codable {
    let date: Date
    let windSpeedKmh: Double
    let windDirectionDegrees: Double
    let windGustsKmh: Double
    let precipitationProbabilityPercent: Int
    let precipitationMm: Double
}

struct CachedWeatherEntry: Codable {
    let fetchedAt: Date
    let snapshots: [HourlyWeatherSnapshot]
}