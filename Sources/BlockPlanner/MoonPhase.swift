import SwiftUI

// Real moon phase calculation for the scene wallpaper. Phase comes
// from the Moon and Sun ecliptic longitudes (low precision Meeus
// formulas, good to a fraction of a percent of illumination). Waxing
// means the right side is lit, waning means the left side is lit.
// There is no moon label or panel anywhere in the interface.

struct MoonInfo {
    var date: Date
    var elongation: Double        // degrees, 0 new, 180 full
    var illumination: Double      // 0 to 1
    var ageDays: Double           // days since the last new moon
    var isWaxing: Bool
    var phaseName: String
    var nextFull: Date
    var nextNew: Date
    var isFullMoonDay: Bool
    var isNewMoonDay: Bool
    var fullMoonName: String      // traditional name of the next full moon
    var tonightName: String?      // set only on the full moon date itself

    var percentLit: Int { Int((illumination * 100).rounded()) }
    var litSideText: String { isWaxing ? "right side lit" : "left side lit" }
}

enum MoonPhase {
    static let synodicMonth = 29.530588853

    // Elongation of the Moon from the Sun in degrees, 0 to 360.
    static func elongation(at date: Date) -> Double {
        let jd = date.timeIntervalSince1970 / 86400 + 2440587.5
        let t = (jd - 2451545.0) / 36525.0
        func norm(_ x: Double) -> Double {
            let r = x.truncatingRemainder(dividingBy: 360)
            return r < 0 ? r + 360 : r
        }
        func rad(_ deg: Double) -> Double { deg * Double.pi / 180 }
        // Moon mean longitude and mean anomaly.
        let moonMeanLon = norm(218.3164477 + 481267.88123421 * t)
        let moonAnomaly = norm(134.9633964 + 477198.8675055 * t)
        let moonLon = moonMeanLon + 6.289 * sin(rad(moonAnomaly))
        // Sun true longitude.
        let sunMeanLon = norm(280.46646 + 36000.76983 * t)
        let sunAnomaly = norm(357.5291092 + 35900.0502909 * t)
        let center = (1.914602 - 0.004817 * t) * sin(rad(sunAnomaly))
            + 0.019993 * sin(rad(2 * sunAnomaly))
        let sunLon = sunMeanLon + center
        return norm(moonLon - sunLon)
    }

    // Signed smallest difference from a target elongation, in degrees.
    private static func delta(at date: Date, target: Double) -> Double {
        var d = elongation(at: date) - target
        while d > 180 { d -= 360 }
        while d < -180 { d += 360 }
        return d
    }

    // Instant when elongation crosses the target, searching forward or
    // backward from a start date. Step scan, then bisection.
    static func crossing(target: Double, from start: Date, forward: Bool) -> Date {
        let step: TimeInterval = 6 * 3600 * (forward ? 1 : -1)
        var prev = start
        var prevDelta = delta(at: prev, target: target)
        for _ in 0..<220 {
            let next = prev.addingTimeInterval(step)
            let nextDelta = delta(at: next, target: target)
            // A crossing is a sign change in the direction of travel.
            let crossed = forward
                ? (prevDelta < 0 && nextDelta >= 0)
                : (prevDelta > 0 && nextDelta <= 0)
            if crossed {
                var lo = min(prev, next)
                var hi = max(prev, next)
                for _ in 0..<48 {
                    let mid = lo.addingTimeInterval(hi.timeIntervalSince(lo) / 2)
                    if delta(at: mid, target: target) < 0 { lo = mid } else { hi = mid }
                }
                return lo.addingTimeInterval(hi.timeIntervalSince(lo) / 2)
            }
            prev = next
            prevDelta = nextDelta
        }
        return start
    }

    static func phaseName(elongation: Double) -> String {
        let f = elongation / 360
        switch f {
        case ..<0.033, 0.967...: return "New Moon"
        case ..<0.217: return "Waxing Crescent"
        case ..<0.283: return "First Quarter"
        case ..<0.467: return "Waxing Gibbous"
        case ..<0.533: return "Full Moon"
        case ..<0.717: return "Waning Gibbous"
        case ..<0.783: return "Last Quarter"
        default: return "Waning Crescent"
        }
    }

    // Traditional name for a full moon instant. Harvest is the full
    // moon nearest the autumn equinox, so September can be Corn and
    // October can be Harvest in some years.
    static func traditionalName(fullMoon date: Date) -> String {
        let month = Calendar.current.component(.month, from: date)
        switch month {
        case 1: return "Wolf Moon"
        case 2: return "Snow Moon"
        case 3: return "Worm Moon"
        case 4: return "Pink Moon"
        case 5: return "Flower Moon"
        case 6: return "Strawberry Moon"
        case 7: return "Buck Moon"
        case 8: return "Sturgeon Moon"
        case 9, 10:
            let cal = Calendar.current
            let year = cal.component(.year, from: date)
            let equinox = cal.date(from: DateComponents(year: year, month: 9, day: 22)) ?? date
            let other = month == 9
                ? crossing(target: 180, from: date.addingTimeInterval(86400), forward: true)
                : crossing(target: 180, from: date.addingTimeInterval(-86400), forward: false)
            let mine = abs(date.timeIntervalSince(equinox))
            let theirs = abs(other.timeIntervalSince(equinox))
            if mine <= theirs { return "Harvest Moon" }
            return month == 9 ? "Corn Moon" : "Hunter Moon"
        case 11: return "Beaver Moon"
        default: return "Cold Moon"
        }
    }


    static func info(at date: Date = Date()) -> MoonInfo {
        let elong = elongation(at: date)
        let illum = (1 - cos(elong * Double.pi / 180)) / 2
        let nextFull = crossing(target: 180, from: date, forward: true)
        let nextNew = crossing(target: 0, from: date, forward: true)
        let lastNew = crossing(target: 0, from: date, forward: false)
        let lastFull = crossing(target: 180, from: date, forward: false)
        let cal = Calendar.current
        let fullDay = cal.isDate(nextFull, inSameDayAs: date)
            || cal.isDate(lastFull, inSameDayAs: date)
        let newDay = cal.isDate(nextNew, inSameDayAs: date)
            || cal.isDate(lastNew, inSameDayAs: date)
        let fullInstant = cal.isDate(lastFull, inSameDayAs: date) ? lastFull : nextFull
        return MoonInfo(
            date: date,
            elongation: elong,
            illumination: illum,
            ageDays: date.timeIntervalSince(lastNew) / 86400,
            isWaxing: elong < 180,
            phaseName: phaseName(elongation: elong),
            nextFull: nextFull,
            nextNew: nextNew,
            isFullMoonDay: fullDay,
            isNewMoonDay: newDay,
            fullMoonName: traditionalName(fullMoon: nextFull),
            tonightName: fullDay ? traditionalName(fullMoon: fullInstant) : nil
        )
    }

}
