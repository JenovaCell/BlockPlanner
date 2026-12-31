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

    // Name shown in card forms. Review reads Awaiting Review there,
    // like Jira, and still maps to the Review column.
    var displayName: String {
        self == .review ? "Awaiting Review" : rawValue
    }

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
        case .inProgress: return Palette.gold
        case .review: return Palette.cherry
        case .done: return Palette.grass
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
        case .medium: return Palette.gold
        case .low: return Palette.sky
        case .none: return Color.secondary
        }
    }
}

enum CardType: String, Codable, CaseIterable, Identifiable {
    case task = "Task"
    case bug = "Bug"
    case story = "Story"
    case epic = "Epic"
    case chore = "Chore"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .task: return "checkmark.square.fill"
        case .bug: return "ladybug.fill"
        case .story: return "bookmark.fill"
        case .epic: return "bolt.fill"
        case .chore: return "wrench.and.screwdriver.fill"
        }
    }

    var color: Color {
        switch self {
        case .task: return Palette.sky
        case .bug: return Color(red: 0.92, green: 0.32, blue: 0.30)
        case .story: return Palette.grassDeep
        case .epic: return Palette.violet
        case .chore: return Palette.goldDeep
        }
    }

    // GitHub label that carries this type, like type:bug.
    var typeLabel: String { "type:\(rawValue.lowercased())" }

    static func fromLabels(_ labels: [String]) -> CardType {
        for type in CardType.allCases where labels.contains(type.typeLabel) {
            return type
        }
        return .task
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
    // Jira style fields from the create card sheet. On GitHub cards
    // these ride on labels and structured body sections. See
    // BOARD.md for the exact mapping.
    var cardType: CardType = .task
    var requirements: String = ""
    var links: [String] = []
    // Local file paths picked in the attachment area. GitHub has no
    // issue attachment upload in this API flow, so GitHub cards list
    // the names in the issue body instead.
    var attachments: [String] = []
    var components: [String] = []
    var featureClass: String = ""
    var shiproomed: Bool = false
    var securityReview: Bool = false
    var roadmapTheme: String = ""
    // Parent epic reference, like BlockPlanner#12 Epic title.
    var parentRef: String = ""

    init(id: UUID = UUID(), title: String, body: String = "", project: String,
         status: CardStatus = .backlog, priority: CardPriority = .none,
         labels: [String] = [], assignee: String = "", milestone: String = "",
         dueDate: Date? = nil, commentsCount: Int = 0, linkedPR: String = "",
         isLocal: Bool = true, issueNumber: Int? = nil, htmlURL: String = "",
         comments: [BoardComment] = [], cardType: CardType = .task,
         requirements: String = "", links: [String] = [],
         attachments: [String] = [], components: [String] = [],
         featureClass: String = "", shiproomed: Bool = false,
         securityReview: Bool = false, roadmapTheme: String = "",
         parentRef: String = "") {
        self.id = id
        self.title = title
        self.body = body
        self.project = project
        self.status = status
        self.priority = priority
        self.labels = labels
        self.assignee = assignee
        self.milestone = milestone
        self.dueDate = dueDate
        self.commentsCount = commentsCount
        self.linkedPR = linkedPR
        self.isLocal = isLocal
        self.issueNumber = issueNumber
        self.htmlURL = htmlURL
        self.comments = comments
        self.cardType = cardType
        self.requirements = requirements
        self.links = links
        self.attachments = attachments
        self.components = components
        self.featureClass = featureClass
        self.shiproomed = shiproomed
        self.securityReview = securityReview
        self.roadmapTheme = roadmapTheme
        self.parentRef = parentRef
    }

    // Tolerant decoding so local cards saved by older versions,
    // before the Jira style fields existed, keep loading.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try box.decodeIfPresent(String.self, forKey: .title) ?? "Untitled"
        body = try box.decodeIfPresent(String.self, forKey: .body) ?? ""
        project = try box.decodeIfPresent(String.self, forKey: .project) ?? "BlockPlanner"
        status = try box.decodeIfPresent(CardStatus.self, forKey: .status) ?? .backlog
        priority = try box.decodeIfPresent(CardPriority.self, forKey: .priority) ?? .none
        labels = try box.decodeIfPresent([String].self, forKey: .labels) ?? []
        assignee = try box.decodeIfPresent(String.self, forKey: .assignee) ?? ""
        milestone = try box.decodeIfPresent(String.self, forKey: .milestone) ?? ""
        dueDate = try box.decodeIfPresent(Date.self, forKey: .dueDate)
        commentsCount = try box.decodeIfPresent(Int.self, forKey: .commentsCount) ?? 0
        linkedPR = try box.decodeIfPresent(String.self, forKey: .linkedPR) ?? ""
        isLocal = try box.decodeIfPresent(Bool.self, forKey: .isLocal) ?? true
        issueNumber = try box.decodeIfPresent(Int.self, forKey: .issueNumber)
        htmlURL = try box.decodeIfPresent(String.self, forKey: .htmlURL) ?? ""
        comments = try box.decodeIfPresent([BoardComment].self, forKey: .comments) ?? []
        cardType = try box.decodeIfPresent(CardType.self, forKey: .cardType) ?? .task
        requirements = try box.decodeIfPresent(String.self, forKey: .requirements) ?? ""
        links = try box.decodeIfPresent([String].self, forKey: .links) ?? []
        attachments = try box.decodeIfPresent([String].self, forKey: .attachments) ?? []
        components = try box.decodeIfPresent([String].self, forKey: .components) ?? []
        featureClass = try box.decodeIfPresent(String.self, forKey: .featureClass) ?? ""
        shiproomed = try box.decodeIfPresent(Bool.self, forKey: .shiproomed) ?? false
        securityReview = try box.decodeIfPresent(Bool.self, forKey: .securityReview) ?? false
        roadmapTheme = try box.decodeIfPresent(String.self, forKey: .roadmapTheme) ?? ""
        parentRef = try box.decodeIfPresent(String.self, forKey: .parentRef) ?? ""
    }

    var key: String {
        if let issueNumber { return "\(project)#\(issueNumber)" }
        return id.uuidString
    }

    // Labels shown on the card face. Status, priority, due, and the
    // Jira style field labels are plumbing, so they stay hidden.
    var displayLabels: [String] {
        labels.filter { label in
            !label.hasPrefix("status:") && !label.hasPrefix("priority:")
                && !label.hasPrefix("due:") && !label.hasPrefix("type:")
                && !label.hasPrefix("component:") && !label.hasPrefix("feature:")
                && !label.hasPrefix("roadmap:")
                && label != "shiproomed" && label != "security-review"
                && label != "parent-epic"
        }
    }

    // Label safe slug for component, feature, and roadmap values.
    static func slug(_ value: String) -> String {
        let lowered = value.lowercased()
        let allowed = CharacterSet.alphanumerics
        var out = ""
        var lastWasDash = false
        for scalar in lowered.unicodeScalars {
            if allowed.contains(scalar) {
                out.unicodeScalars.append(scalar)
                lastWasDash = false
            } else if !lastWasDash && !out.isEmpty {
                out.append("-")
                lastWasDash = true
            }
        }
        while out.hasSuffix("-") { out.removeLast() }
        return out
    }

    // Body sent to GitHub: the description plus structured sections
    // for the fields GitHub Issues has no home for.
    var composedBody: String {
        var parts: [String] = []
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { parts.append(text) }
        let req = requirements.trimmingCharacters(in: .whitespacesAndNewlines)
        if !req.isEmpty { parts.append("## Software Requirements\n\n\(req)") }
        if !links.isEmpty {
            parts.append("## Links\n\n" + links.map { "* \($0)" }.joined(separator: "\n"))
        }
        if !attachments.isEmpty {
            let names = attachments.map { ($0 as NSString).lastPathComponent }
            parts.append("## Attachments\n\n"
                + names.map { "* \($0)" }.joined(separator: "\n")
                + "\n\nAttachment files live on Scott Mac. GitHub issue attachment upload is not available in this flow, so only the names are listed here.")
        }
        if !parentRef.isEmpty {
            parts.append("## Parent Epic\n\n\(parentRef)")
        }
        return parts.joined(separator: "\n\n")
    }

    // Pull the structured sections back out of a GitHub issue body
    // into card fields, leaving the plain description in body.
    mutating func parseComposedBody() {
        let headings = ["## Software Requirements", "## Links",
                        "## Attachments", "## Parent Epic"]
        var description: [String] = []
        var section = ""
        var buckets: [String: [String]] = [:]
        for line in body.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if headings.contains(trimmed) {
                section = trimmed
                continue
            }
            if section.isEmpty {
                description.append(line)
            } else {
                buckets[section, default: []].append(line)
            }
        }
        if buckets.isEmpty { return }
        body = description.joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let rows = buckets["## Software Requirements"] {
            requirements = rows.joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let rows = buckets["## Links"] {
            links = rows.map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { $0.hasPrefix("* ") }
                .map { String($0.dropFirst(2)) }
        }
        if let rows = buckets["## Attachments"] {
            attachments = rows.map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { $0.hasPrefix("* ") }
                .map { String($0.dropFirst(2)) }
        }
        if let rows = buckets["## Parent Epic"] {
            parentRef = rows.joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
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

    // All Projects always stays. Every other board can hide.
    var canHide: Bool { self != .all }

    // Local can hide but never delete. All Projects can do neither.
    var canDelete: Bool {
        switch self {
        case .all, .local: return false
        case .repo, .project: return true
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
            var card = BoardCard(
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
                htmlURL: issue["html_url"] as? String ?? "",
                cardType: CardType.fromLabels(labelNames),
                components: labelNames.filter { $0.hasPrefix("component:") }
                    .map { String($0.dropFirst("component:".count)) },
                featureClass: labelNames.first { $0.hasPrefix("feature:") }
                    .map { String($0.dropFirst("feature:".count)) } ?? "",
                shiproomed: labelNames.contains("shiproomed"),
                securityReview: labelNames.contains("security-review"),
                roadmapTheme: labelNames.first { $0.hasPrefix("roadmap:") }
                    .map { String($0.dropFirst("roadmap:".count)) } ?? "")
            card.parseComposedBody()
            cards.append(card)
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
        labels.append(card.cardType.typeLabel)
        for component in card.components {
            let slug = BoardCard.slug(component)
            if !slug.isEmpty { labels.append("component:\(slug)") }
        }
        let feature = BoardCard.slug(card.featureClass)
        if !feature.isEmpty { labels.append("feature:\(feature)") }
        let roadmap = BoardCard.slug(card.roadmapTheme)
        if !roadmap.isEmpty { labels.append("roadmap:\(roadmap)") }
        if card.shiproomed { labels.append("shiproomed") }
        if card.securityReview { labels.append("security-review") }
        if !card.parentRef.isEmpty { labels.append("parent-epic") }
        return labels
    }

    func create(card: BoardCard) async throws -> BoardCard {
        var body: [String: Any] = [
            "title": card.title,
            "body": card.composedBody,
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
            "body": card.composedBody,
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

    // Hide a board from the selector and sidebar. Nothing is
    // deleted. Settings lists hidden boards for restore.
    func hideBoard(_ selection: BoardSelection, store: PlannerStore) {
        guard selection.canHide else { return }
        if !store.data.hiddenBoards.contains(selection.storageValue) {
            store.data.hiddenBoards.append(selection.storageValue)
        }
        if store.data.selectedBoard == selection.storageValue {
            store.data.selectedBoard = BoardSelection.all.storageValue
        }
        statusMessage = "Hid the \(selection.title) board. Restore it in Settings under Hidden boards."
    }

    // Delete a board. A local project board deletes its local cards.
    // A repo board only hides and leaves the enabled repo checklist.
    // It never deletes the GitHub repo or any GitHub issue.
    func deleteBoard(_ selection: BoardSelection, store: PlannerStore) {
        guard selection.canDelete else { return }
        switch selection {
        case .project(let name):
            cards.removeAll { $0.isLocal && $0.project == name }
            saveLocal(store: store)
            statusMessage = "Deleted the \(name) board and its local cards."
        case .repo(let name):
            store.data.githubRepos.removeAll { $0 == name }
            cards.removeAll { !$0.isLocal && $0.project == name }
            milestonesByRepo[name] = nil
            statusMessage = "Removed the \(name) board. The GitHub repo and its issues were not deleted."
        case .all, .local:
            return
        }
        store.data.hiddenBoards.removeAll { $0 == selection.storageValue }
        if store.data.selectedBoard == selection.storageValue {
            store.data.selectedBoard = BoardSelection.all.storageValue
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
