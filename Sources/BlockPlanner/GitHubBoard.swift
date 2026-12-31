import Foundation
import Security
import SwiftUI

// Projects board. GitHub Issues are the shared source of truth when a
// token is saved. Muse reads and writes the same issues through its
// GitHub connection, using the label convention in BOARD.md. Without a
// token the board runs fully local and cards save in planner.json.

enum CardStatus: String, Codable, CaseIterable, Identifiable {
    case backlog = "Backlog"
    case todo = "To Do"
    case inProgress = "In Progress"
    case review = "Review"
    case done = "Done"

    var id: String { rawValue }

    // GitHub label that carries this status. Done is a closed issue,
    // so it needs no label.
    var statusLabel: String? {
        switch self {
        case .backlog: return "status:backlog"
        case .todo: return "status:todo"
        case .inProgress: return "status:in-progress"
        case .review: return "status:review"
        case .done: return nil
        }
    }

    static func fromLabels(_ labels: [String], closed: Bool) -> CardStatus {
        if closed { return .done }
        for status in CardStatus.allCases {
            if let label = status.statusLabel, labels.contains(label) { return status }
        }
        return .backlog
    }

    var color: Color {
        switch self {
        case .backlog: return Color(red: 0.55, green: 0.58, blue: 0.72)
        case .todo: return Palette.sky
        case .inProgress: return Palette.goldDeep
        case .review: return Palette.violet
        case .done: return Palette.grassDeep
        }
    }

    var icon: String {
        switch self {
        case .backlog: return "tray.fill"
        case .todo: return "list.bullet"
        case .inProgress: return "hammer.fill"
        case .review: return "eye.fill"
        case .done: return "checkmark.seal.fill"
        }
    }
}

enum CardPriority: String, Codable, CaseIterable, Identifiable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    case none = "None"

    var id: String { rawValue }

    var priorityLabel: String? {
        switch self {
        case .high: return "priority:high"
        case .medium: return "priority:medium"
        case .low: return "priority:low"
        case .none: return nil
        }
    }

    static func fromLabels(_ labels: [String]) -> CardPriority {
        for priority in CardPriority.allCases {
            if let label = priority.priorityLabel, labels.contains(label) { return priority }
        }
        return .none
    }

    var color: Color {
        switch self {
        case .high: return Color(red: 0.92, green: 0.32, blue: 0.30)
        case .medium: return Palette.goldDeep
        case .low: return Palette.sky
        case .none: return Color.secondary
        }
    }
}

struct BoardComment: Identifiable, Codable, Equatable {
    var id = UUID()
    var author: String
    var body: String
    var date: Date
}

struct BoardCard: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var body: String = ""
    // Repo name for GitHub cards, project name for local cards.
    var project: String
    var status: CardStatus = .backlog
    var priority: CardPriority = .none
    var labels: [String] = []
    var assignee: String = ""
    var milestone: String = ""
    var dueDate: Date? = nil
    var commentsCount: Int = 0
    var linkedPR: String = ""
    var isLocal: Bool = true
    var issueNumber: Int? = nil
    var htmlURL: String = ""
    var comments: [BoardComment] = []

    var key: String {
        if let issueNumber { return "\(project)#\(issueNumber)" }
        return id.uuidString
    }

    // Labels shown on the card face. Status, priority, and due labels
    // are plumbing, so they stay hidden.
    var displayLabels: [String] {
        labels.filter {
            !$0.hasPrefix("status:") && !$0.hasPrefix("priority:") && !$0.hasPrefix("due:")
        }
    }
}

enum BoardSeed {
    static let defaultRepos = [
        "BlockPlanner", "ESP32-KVM-Touchscreen", "FreeDisplay", "Safari_Rewind",
        "Tesla", "zero-rax", "Claud", "Smoll", "KVM_3MF", "zfold8Uultragrip",
        "HBPi3Display"
    ]
    static let owner = "JenovaCell"

    static func localCards() -> [BoardCard] {
        var cards: [BoardCard] = [
            BoardCard(title: "Compile test on Hylian",
                      body: "Run build.sh on Hylian and fix any compile errors. This is the first real build test.",
                      project: "BlockPlanner", status: .todo, priority: .high,
                      labels: ["build"], assignee: "Scott"),
            BoardCard(title: "Calendar permission check",
                      body: "Launch the app bundle and allow Calendar, Reminders, and notifications. Confirm real events show on the dashboard.",
                      project: "BlockPlanner", status: .backlog, priority: .high,
                      labels: ["sync"], assignee: "Scott"),
            BoardCard(title: "Kanban GitHub sync",
                      body: "Add a GitHub token in Settings and confirm cards load from issues and drag moves update status labels.",
                      project: "BlockPlanner", status: .inProgress, priority: .medium,
                      labels: ["projects"], assignee: "Muse"),
            BoardCard(title: "Moon wallpaper polish",
                      body: "Check the subtle moon phase in the header art at dusk and night. Tune haze if it reads as an overlay.",
                      project: "BlockPlanner", status: .review, priority: .low,
                      labels: ["art"], assignee: "Muse")
        ]
        for repo in defaultRepos.dropFirst() {
            cards.append(BoardCard(
                title: "Plan next steps for \(repo)",
                body: "Placeholder card. Add a GitHub token in Settings to load real issues for this repo, or edit this card into a real task.",
                project: repo, status: .backlog, priority: .none,
                labels: ["placeholder"]))
        }
        return cards
    }
}

// Which board is open in Projects. All Projects is the combined
// view. A repo board shows only that repo GitHub issues, so each
// repo stays its own entity. A project board does the same for
// local cards grouped by project name. Local shows every local card.
enum BoardSelection: Equatable {
    case all
    case local
    case repo(String)
    case project(String)

    var storageValue: String {
        switch self {
        case .all: return "all"
        case .local: return "local"
        case .repo(let name): return "repo:\(name)"
        case .project(let name): return "project:\(name)"
        }
    }

    init(storageValue: String) {
        if storageValue == "local" {
            self = .local
        } else if storageValue.hasPrefix("repo:") {
            self = .repo(String(storageValue.dropFirst(5)))
        } else if storageValue.hasPrefix("project:") {
            self = .project(String(storageValue.dropFirst(8)))
        } else {
            self = .all
        }
    }

    var title: String {
        switch self {
        case .all: return "All Projects"
        case .local: return "Local"
        case .repo(let name), .project(let name): return name
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .local: return "internaldrive.fill"
        case .repo: return "folder.fill"
        case .project: return "folder.fill"
        }
    }

    // Map a saved board to what exists right now. A repo board
    // becomes that project board when the token goes away, and the
    // other way around. A repo that is no longer enabled falls
    // back to All Projects.
    func normalized(synced: Bool, enabledRepos: [String]) -> BoardSelection {
        switch self {
        case .all, .local:
            return self
        case .repo(let name):
            if synced {
                return enabledRepos.contains(name) ? self : .all
            }
            return .project(name)
        case .project(let name):
            if synced {
                return enabledRepos.contains(name) ? .repo(name) : .local
            }
            return self
        }
    }

    // Local cards never leak into a repo board or the combined
    // GitHub view, and GitHub cards never leak into Local.
    func includes(_ card: BoardCard, synced: Bool) -> Bool {
        switch self {
        case .all: return synced ? !card.isLocal : true
        case .local: return card.isLocal
        case .repo(let name): return !card.isLocal && card.project == name
        case .project(let name): return card.isLocal && card.project == name
        }
    }
}

// MARK: - Keychain

enum KeychainStore {
    private static let service = "com.scottcolvin.blockplanner.github"
    private static let account = "github-token"

    static func saveToken(_ token: String) {
        deleteToken()
        guard let data = token.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func loadToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let token = String(data: data, encoding: .utf8),
              !token.isEmpty else { return nil }
        return token
    }

    static func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - GitHub API

struct GitHubError: LocalizedError {
    var message: String
    var errorDescription: String? { message }
}

struct GitHubClient {
    var token: String
    var owner: String = BoardSeed.owner

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> Data {
        guard let url = URL(string: "https://api.github.com\(path)") else {
            throw GitHubError(message: "Bad GitHub address.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubError(message: "No answer from GitHub.")
        }
        guard (200..<300).contains(http.statusCode) else {
            var detail = ""
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = json["message"] as? String {
                detail = " \(message)"
            }
            throw GitHubError(message: "GitHub said \(http.statusCode).\(detail)")
        }
        return data
    }

    private func jsonArray(_ path: String) async throws -> [[String: Any]] {
        let data = try await request(path)
        return (try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]) ?? []
    }

    private func jsonObject(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> [String: Any] {
        let data = try await request(path, method: method, body: body)
        if data.isEmpty { return [:] }
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    func currentUser() async throws -> String {
        let user = try await jsonObject("/user")
        return user["login"] as? String ?? ""
    }

    // Issues for one repo, all states, pull requests excluded. Pull
    // requests are fetched separately and linked by issue number
    // mentions in their title or body.
    func cards(repo: String) async throws -> [BoardCard] {
        var issues: [[String: Any]] = []
        for page in 1...5 {
            let batch = try await jsonArray(
                "/repos/\(owner)/\(repo)/issues?state=all&per_page=100&page=\(page)")
            issues += batch
            if batch.count < 100 { break }
        }
        let pulls = (try? await jsonArray(
            "/repos/\(owner)/\(repo)/pulls?state=all&per_page=100")) ?? []

        func linkedPR(for number: Int) -> String {
            for pull in pulls {
                let title = pull["title"] as? String ?? ""
                let body = pull["body"] as? String ?? ""
                if title.contains("#\(number)") || body.contains("#\(number)") {
                    let pullNumber = pull["number"] as? Int ?? 0
                    let state = pull["state"] as? String ?? ""
                    return "PR #\(pullNumber) \(state)"
                }
            }
            return ""
        }

        var cards: [BoardCard] = []
        for issue in issues {
            if issue["pull_request"] != nil { continue }
            let number = issue["number"] as? Int ?? 0
            let labelNames = (issue["labels"] as? [[String: Any]] ?? [])
                .compactMap { $0["name"] as? String }
            let closed = (issue["state"] as? String) == "closed"
            let assignee = (issue["assignee"] as? [String: Any])?["login"] as? String ?? ""
            let milestone = (issue["milestone"] as? [String: Any])?["title"] as? String ?? ""
            var due: Date? = nil
            if let dueLabel = labelNames.first(where: { $0.hasPrefix("due:") }) {
                let text = String(dueLabel.dropFirst(4))
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                due = formatter.date(from: text)
            }
            cards.append(BoardCard(
                title: issue["title"] as? String ?? "Untitled",
                body: issue["body"] as? String ?? "",
                project: repo,
                status: CardStatus.fromLabels(labelNames, closed: closed),
                priority: CardPriority.fromLabels(labelNames),
                labels: labelNames,
                assignee: assignee,
                milestone: milestone,
                dueDate: due,
                commentsCount: issue["comments"] as? Int ?? 0,
                linkedPR: linkedPR(for: number),
                isLocal: false,
                issueNumber: number,
                htmlURL: issue["html_url"] as? String ?? ""))
        }
        return cards
    }

    func milestones(repo: String) async throws -> [String] {
        let rows = try await jsonArray("/repos/\(owner)/\(repo)/milestones?state=all&per_page=100")
        return rows.compactMap { $0["title"] as? String }
    }

    func comments(repo: String, number: Int) async throws -> [BoardComment] {
        let rows = try await jsonArray("/repos/\(owner)/\(repo)/issues/\(number)/comments?per_page=100")
        let formatter = ISO8601DateFormatter()
        return rows.map { row in
            BoardComment(
                author: (row["user"] as? [String: Any])?["login"] as? String ?? "someone",
                body: row["body"] as? String ?? "",
                date: formatter.date(from: row["created_at"] as? String ?? "") ?? Date())
        }
    }

    private func labelPayload(for card: BoardCard) -> [String] {
        var labels = card.displayLabels
        if let status = card.status.statusLabel { labels.append(status) }
        if let priority = card.priority.priorityLabel { labels.append(priority) }
        if let due = card.dueDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            labels.append("due:\(formatter.string(from: due))")
        }
        return labels
    }

    func create(card: BoardCard) async throws -> BoardCard {
        var body: [String: Any] = [
            "title": card.title,
            "body": card.body,
            "labels": labelPayload(for: card)
        ]
        if !card.assignee.isEmpty { body["assignees"] = [card.assignee] }
        let issue = try await jsonObject("/repos/\(owner)/\(card.project)/issues",
                                         method: "POST", body: body)
        var made = card
        made.isLocal = false
        made.issueNumber = issue["number"] as? Int
        made.htmlURL = issue["html_url"] as? String ?? ""
        if card.status == .done, let number = made.issueNumber {
            _ = try await jsonObject("/repos/\(owner)/\(card.project)/issues/\(number)",
                                     method: "PATCH", body: ["state": "closed"])
        }
        return made
    }

    // Full edit: title, body, assignee, state, and the whole label set
    // in one PATCH. Milestone is set by number, resolved by title.
    func update(card: BoardCard) async throws {
        guard let number = card.issueNumber else { return }
        var body: [String: Any] = [
            "title": card.title,
            "body": card.body,
            "state": card.status == .done ? "closed" : "open",
            "labels": labelPayload(for: card),
            "assignees": card.assignee.isEmpty ? [String]() : [card.assignee]
        ]
        if card.milestone.isEmpty {
            body["milestone"] = NSNull()
        } else {
            let rows = try await jsonArray(
                "/repos/\(owner)/\(card.project)/milestones?state=all&per_page=100")
            if let match = rows.first(where: { ($0["title"] as? String) == card.milestone }),
               let milestoneNumber = match["number"] as? Int {
                body["milestone"] = milestoneNumber
            }
        }
        _ = try await jsonObject("/repos/\(owner)/\(card.project)/issues/\(number)",
                                 method: "PATCH", body: body)
    }

    // Drag move: swap the status label, and close or reopen to match
    // the Done column.
    func move(card: BoardCard, from old: CardStatus, to new: CardStatus) async throws {
        guard let number = card.issueNumber else { return }
        let base = "/repos/\(owner)/\(card.project)/issues/\(number)"
        if let oldLabel = old.statusLabel {
            let encoded = oldLabel.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? oldLabel
            _ = try? await request("\(base)/labels/\(encoded)", method: "DELETE")
        }
        if let newLabel = new.statusLabel {
            _ = try await jsonObject("\(base)/labels", method: "POST",
                                     body: ["labels": [newLabel]])
        }
        if new == .done && old != .done {
            _ = try await jsonObject(base, method: "PATCH", body: ["state": "closed"])
        } else if old == .done && new != .done {
            _ = try await jsonObject(base, method: "PATCH", body: ["state": "open"])
        }
    }

    func addComment(repo: String, number: Int, body: String) async throws {
        _ = try await jsonObject("/repos/\(owner)/\(repo)/issues/\(number)/comments",
                                 method: "POST", body: ["body": body])
    }
}

// MARK: - Board store

@MainActor
final class BoardStore: ObservableObject {
    @Published var cards: [BoardCard] = []
    @Published var isLoading = false
    @Published var statusMessage = "Local board. Add a GitHub token in Settings to sync issues."
    @Published var username = ""
    @Published var hasToken = KeychainStore.loadToken() != nil
    @Published var milestones: [String] = []
    // Sprint names kept per repo so a repo board only offers its
    // own milestones in the filter.
    @Published var milestonesByRepo: [String: [String]] = [:]

    private var client: GitHubClient? {
        guard let token = KeychainStore.loadToken() else { return nil }
        return GitHubClient(token: token)
    }

    var isSynced: Bool { hasToken }

    // Load local cards, or fetch GitHub issues for the chosen repos.
    // Local cards stay saved either way and come back if the token is
    // removed.
    func refresh(store: PlannerStore) async {
        guard let client else {
            cards = store.data.localCards
            statusMessage = "Local board. Add a GitHub token in Settings to sync issues."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            username = try await client.currentUser()
            var loaded: [BoardCard] = []
            var milestoneSet = Set<String>()
            var byRepo: [String: [String]] = [:]
            for repo in store.data.githubRepos {
                loaded += try await client.cards(repo: repo)
                if let names = try? await client.milestones(repo: repo) {
                    milestoneSet.formUnion(names)
                    byRepo[repo] = names.sorted()
                }
            }
            // Local cards ride along so the Local board works while
            // synced. BoardSelection keeps them out of repo boards
            // and out of the combined GitHub view.
            cards = loaded + store.data.localCards
            milestones = milestoneSet.sorted()
            milestonesByRepo = byRepo
            statusMessage = "Synced with GitHub as \(username). \(loaded.count) cards across \(store.data.githubRepos.count) repos."
        } catch {
            cards = store.data.localCards
            statusMessage = "GitHub sync failed, showing local board. \(error.localizedDescription)"
        }
    }

    func testConnection() async {
        guard let client else {
            statusMessage = "No token saved yet."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            username = try await client.currentUser()
            statusMessage = "Connected to GitHub as \(username)."
        } catch {
            statusMessage = "Connection failed. \(error.localizedDescription)"
        }
    }

    private func saveLocal(store: PlannerStore) {
        store.data.localCards = cards.filter(\.isLocal)
    }

    func move(card: BoardCard, to newStatus: CardStatus, store: PlannerStore) async {
        guard card.status != newStatus,
              let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
        let old = cards[index].status
        cards[index].status = newStatus
        SoundManager.shared.play(newStatus == .done ? .xp : .pop, enabled: store.data.soundOn)
        if newStatus == .done { store.addXP(20) }
        if cards[index].isLocal {
            saveLocal(store: store)
            return
        }
        guard let client else { return }
        do {
            try await client.move(card: cards[index], from: old, to: newStatus)
        } catch {
            cards[index].status = old
            statusMessage = "Move failed and was rolled back. \(error.localizedDescription)"
        }
    }

    func create(card: BoardCard, store: PlannerStore) async {
        if card.isLocal || client == nil {
            var local = card
            local.isLocal = true
            cards.insert(local, at: 0)
            saveLocal(store: store)
            return
        }
        guard let client else { return }
        do {
            let made = try await client.create(card: card)
            cards.insert(made, at: 0)
            statusMessage = "Created \(made.key) on GitHub."
        } catch {
            statusMessage = "Create failed. \(error.localizedDescription)"
        }
    }

    func update(card: BoardCard, store: PlannerStore) async {
        guard let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[index] = card
        if card.isLocal {
            saveLocal(store: store)
            return
        }
        guard let client else { return }
        do {
            try await client.update(card: card)
            statusMessage = "Saved \(card.key) to GitHub."
        } catch {
            statusMessage = "Save failed. \(error.localizedDescription)"
        }
    }

    func loadComments(for card: BoardCard) async -> [BoardComment] {
        if card.isLocal { return card.comments }
        guard let client, let number = card.issueNumber else { return [] }
        return (try? await client.comments(repo: card.project, number: number)) ?? []
    }

    func addComment(to card: BoardCard, body: String, store: PlannerStore) async {
        guard !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if card.isLocal {
            guard let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
            cards[index].comments.append(
                BoardComment(author: "Scott", body: body, date: Date()))
            cards[index].commentsCount = cards[index].comments.count
            saveLocal(store: store)
            return
        }
        guard let client, let number = card.issueNumber else { return }
        do {
            try await client.addComment(repo: card.project, number: number, body: body)
            if let index = cards.firstIndex(where: { $0.id == card.id }) {
                cards[index].commentsCount += 1
            }
        } catch {
            statusMessage = "Comment failed. \(error.localizedDescription)"
        }
    }
}
