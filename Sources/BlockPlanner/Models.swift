import Foundation
import SwiftUI

struct FinanceEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var amount: Double
    var isIncome: Bool
    var date: Date
    var category: String
}

struct GoalItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String
    var progress: Double
    var xp: Int
}

struct HabitItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var doneDates: [String] = []
}

// Which art fills the dashboard scene header. Automatic follows the
// time of day with the bundled scenes. My Own Art uses the header file
// from Pictures/BlockPlanner. Drawn Scene is the original code art.
enum HeaderArtChoice: String, Codable, CaseIterable, Identifiable {
    case automatic
    case dusk
    case sunrise
    case cave
    case day
    case drawn
    case own

    var id: String { rawValue }

    var label: String {
        switch self {
        case .automatic: return "Automatic by time of day"
        case .dusk: return "Dusk Cabin"
        case .sunrise: return "Sunrise Island"
        case .cave: return "Cave Base"
        case .day: return "Cherry Grove"
        case .drawn: return "Drawn Scene"
        case .own: return "My Own Art"
        }
    }

    var detail: String {
        switch self {
        case .automatic:
            return "Sunrise Island in the morning, Cherry Grove by day, Dusk Cabin in the evening, Cave Base at night."
        case .dusk:
            return "The dusk cabin scene, all day long."
        case .sunrise:
            return "The floating island at sunrise, all day long."
        case .cave:
            return "The torch lit cave base, all day long."
        case .day:
            return "The cherry grove village, all day long."
        case .drawn:
            return "The original scene drawn in code, with its own day and night cycle."
        case .own:
            return "Your header image from Pictures/BlockPlanner, with a dusk and night tint."
        }
    }

    // Bundled resource name for the fixed scene choices.
    var bundledFileName: String? {
        switch self {
        case .dusk: return "header-dusk"
        case .sunrise: return "header-sunrise"
        case .cave: return "header-cave"
        case .day: return "header-day"
        case .automatic, .drawn, .own: return nil
        }
    }
}

// App appearance. Auto follows the Mac setting, Light and Dark
// pin the planner regardless of the system.
enum AppearanceChoice: String, Codable, CaseIterable, Identifiable {
    case auto
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var detail: String {
        switch self {
        case .auto: return "Follows your Mac appearance setting."
        case .light: return "Bright panels with dark navy text, all day."
        case .dark: return "Deep navy panels with soft white text. Easy on the eyes at night."
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct PlannerData: Codable {
    var finances: [FinanceEntry] = []
    var goals: [GoalItem] = []
    var habits: [HabitItem] = []
    var savingsGoal: Double = 5000
    var locationName: String = "Westlake, FL"
    var latitude: Double = 26.71
    var longitude: Double = -80.28
    var soundOn: Bool = true
    var xpTotal: Int = 0
    var headerArt: HeaderArtChoice = .automatic
    // Projects board local cards and the repos chosen for GitHub sync.
    // The GitHub token itself lives in the Keychain, never here.
    var localCards: [BoardCard] = []
    var boardSeeded: Bool = false
    var githubRepos: [String] = BoardSeed.defaultRepos
    // Which Projects board is open, stored as a BoardSelection value
    // like all, local, repo:BlockPlanner, or project:BlockPlanner.
    var selectedBoard: String = "all"
    var appearance: AppearanceChoice = .auto
    // Boards hidden from the Projects selector and sidebar, stored
    // as BoardSelection values. Restore them in Settings.
    var hiddenBoards: [String] = []
    // Living dashboard: ambient creatures, rare surprises, and the
    // Easter eggs Scott has discovered so far.
    var ambientLife: Bool = true
    var rareSurprises: Bool = true
    var discoveredEggs: [String] = []

    init() {}

    // Tolerant decoding so older saved files keep loading when new
    // settings are added.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        finances = try box.decodeIfPresent([FinanceEntry].self, forKey: .finances) ?? []
        goals = try box.decodeIfPresent([GoalItem].self, forKey: .goals) ?? []
        habits = try box.decodeIfPresent([HabitItem].self, forKey: .habits) ?? []
        savingsGoal = try box.decodeIfPresent(Double.self, forKey: .savingsGoal) ?? 5000
        locationName = try box.decodeIfPresent(String.self, forKey: .locationName) ?? "Westlake, FL"
        latitude = try box.decodeIfPresent(Double.self, forKey: .latitude) ?? 26.71
        longitude = try box.decodeIfPresent(Double.self, forKey: .longitude) ?? -80.28
        soundOn = try box.decodeIfPresent(Bool.self, forKey: .soundOn) ?? true
        xpTotal = try box.decodeIfPresent(Int.self, forKey: .xpTotal) ?? 0
        headerArt = try box.decodeIfPresent(HeaderArtChoice.self, forKey: .headerArt) ?? .automatic
        localCards = try box.decodeIfPresent([BoardCard].self, forKey: .localCards) ?? []
        boardSeeded = try box.decodeIfPresent(Bool.self, forKey: .boardSeeded) ?? false
        githubRepos = try box.decodeIfPresent([String].self, forKey: .githubRepos) ?? BoardSeed.defaultRepos
        selectedBoard = try box.decodeIfPresent(String.self, forKey: .selectedBoard) ?? "all"
        appearance = try box.decodeIfPresent(AppearanceChoice.self, forKey: .appearance) ?? .auto
        hiddenBoards = try box.decodeIfPresent([String].self, forKey: .hiddenBoards) ?? []
        ambientLife = try box.decodeIfPresent(Bool.self, forKey: .ambientLife) ?? true
        rareSurprises = try box.decodeIfPresent(Bool.self, forKey: .rareSurprises) ?? true
        discoveredEggs = try box.decodeIfPresent([String].self, forKey: .discoveredEggs) ?? []
    }
}

@MainActor
final class PlannerStore: ObservableObject {
    @Published var data: PlannerData {
        didSet { save() }
    }
    let events = EventKitManager()
    let weather = WeatherManager()
    private var saveTask: Task<Void, Never>?

    init() {
        data = Self.load()
        if data.goals.isEmpty {
            data.goals = [
                GoalItem(title: "Move closer to Disney", detail: "Keep both college paths open", progress: 0.2, xp: 500),
                GoalItem(title: "Build the savings chest", detail: "Fill it one paycheck at a time", progress: 0.1, xp: 300)
            ]
        }
        if !data.boardSeeded {
            data.localCards = BoardSeed.localCards()
            data.boardSeeded = true
        }
        if data.habits.isEmpty {
            data.habits = [
                HabitItem(title: "Drink water"),
                HabitItem(title: "Walk outside"),
                HabitItem(title: "Plan tomorrow")
            ]
        }
    }

    private static var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("BlockPlanner", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("planner.json")
    }

    private static func load() -> PlannerData {
        guard let raw = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(PlannerData.self, from: raw) else {
            return PlannerData()
        }
        return decoded
    }

    private func save() {
        saveTask?.cancel()
        let snapshot = data
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            if let raw = try? JSONEncoder().encode(snapshot) {
                try? raw.write(to: Self.fileURL, options: .atomic)
            }
        }
    }

    func addXP(_ amount: Int) {
        data.xpTotal += amount
        SoundManager.shared.play(amount >= 25 ? .levelUp : .xp, enabled: data.soundOn)
    }

    var level: Int { 1 + data.xpTotal / 200 }
    var xpProgress: Double { Double(data.xpTotal % 200) / 200.0 }

    // First discovery of each Easter egg earns bonus XP. Repeat taps
    // still celebrate, they just do not farm XP.
    func discoverEgg(_ kind: EggKind) -> Bool {
        if data.discoveredEggs.contains(kind.rawValue) {
            SoundManager.shared.play(.pop, enabled: data.soundOn)
            return false
        }
        data.discoveredEggs.append(kind.rawValue)
        addXP(25)
        return true
    }

    func toggleHabit(_ habit: HabitItem) {
        let key = Self.dayKey(Date())
        guard let index = data.habits.firstIndex(where: { $0.id == habit.id }) else { return }
        if data.habits[index].doneDates.contains(key) {
            data.habits[index].doneDates.removeAll { $0 == key }
        } else {
            data.habits[index].doneDates.append(key)
            addXP(10)
        }
    }

    static func dayKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        return f.string(from: date)
    }
}
