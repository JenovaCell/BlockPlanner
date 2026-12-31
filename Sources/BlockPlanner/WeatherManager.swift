import Foundation

enum SkyKind: String {
    case clear, clouds, rain, snow, storm, fog
}

@MainActor
final class WeatherManager: ObservableObject {
    @Published var temperature: Double?
    @Published var sky: SkyKind = .clear
    @Published var isDayFromWeather: Bool?
    @Published var summary = "Weather loading"

    private struct Response: Decodable {
        struct Current: Decodable {
            var temperature_2m: Double
            var weather_code: Int
            var is_day: Int
        }
        var current: Current
    }

    func refresh(latitude: Double, longitude: Double) {
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(latitude)&longitude=\(longitude)&current=temperature_2m,weather_code,is_day&temperature_unit=fahrenheit"
        guard let url = URL(string: urlString) else { return }
        Task {
            do {
                let (raw, _) = try await URLSession.shared.data(from: url)
                let decoded = try JSONDecoder().decode(Response.self, from: raw)
                temperature = decoded.current.temperature_2m
                isDayFromWeather = decoded.current.is_day == 1
                sky = Self.kind(for: decoded.current.weather_code)
                summary = "\(Int(decoded.current.temperature_2m.rounded()))°F and \(sky.rawValue)"
            } catch {
                summary = "Weather unavailable. The sky is guessing."
            }
        }
    }

    private static func kind(for code: Int) -> SkyKind {
        switch code {
        case 0, 1: return .clear
        case 2, 3: return .clouds
        case 45, 48: return .fog
        case 51, 53, 55, 61, 63, 65, 80, 81, 82: return .rain
        case 71, 73, 75, 77, 85, 86: return .snow
        case 95, 96, 99: return .storm
        default: return .clouds
        }
    }
}
