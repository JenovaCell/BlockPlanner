import SwiftUI

// Jira like Projects boards. A board selector at the top picks
// All Projects, one board per enabled repo, or the Local board, so
// each repo stays its own entity. Without a GitHub token the boards
// are local projects grouped by project name. Columns are card
// statuses, cards drag between them, and every card also has a
// move menu as a fallback.

struct ProjectsView: View {
    @Environment(\.colorScheme) var scheme
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var board: BoardStore
    @State private var search = ""
    @State private var labelFilter = "All labels"
    @State private var assigneeFilter = "Anyone"
    @State private var priorityFilter = "Any priority"
    @State private var milestoneFilter = "All sprints"
    @State private var sprintView = false
    @State private var selected: BoardCard? = nil
    @State private var creating = false

    // The open board, mapped to what exists right now. A repo
    // board saved while synced becomes that project board when the
    // token goes away, and the other way around. A board for a repo
    // that is no longer enabled falls back to All Projects.
    private var selection: BoardSelection {
        BoardSelection(storageValue: store.data.selectedBoard)
            .normalized(synced: board.isSynced, enabledRepos: store.data.githubRepos)
    }

    // Boards offered in the selector: All Projects, one per enabled
    // repo while synced or one per local project while offline,
    // then Local.
    private var boards: [BoardSelection] {
        var list: [BoardSelection] = [.all]
        if board.isSynced {
            list += store.data.githubRepos.map { .repo($0) }
        } else {
            let names = Set(board.cards.filter(\.isLocal).map(\.project))
                .union(BoardSeed.defaultRepos)
            list += names.sorted().map { .project($0) }
        }
        list.append(.local)
        return list
    }

    private func cards(on boardSelection: BoardSelection) -> [BoardCard] {
        board.cards.filter { boardSelection.includes($0, synced: board.isSynced) }
    }

    private func openCount(on boardSelection: BoardSelection) -> Int {
        cards(on: boardSelection).filter { $0.status != .done }.count
    }

    // Cards on the open board before the filter bar narrows them.
    // Every filter option below is scoped to this set.
    private var boardCards: [BoardCard] { cards(on: selection) }

    private var filtered: [BoardCard] {
        boardCards.filter { card in
            if labelFilter != "All labels" && !card.displayLabels.contains(labelFilter) { return false }
            if assigneeFilter != "Anyone" && card.assignee != assigneeFilter { return false }
            if priorityFilter != "Any priority" && card.priority.rawValue != priorityFilter { return false }
            if milestoneFilter != "All sprints" && card.milestone != milestoneFilter { return false }
            if !search.isEmpty {
                let hay = "\(card.title) \(card.body) \(card.project) \(card.assignee)".lowercased()
                if !hay.contains(search.lowercased()) { return false }
            }
            return true
        }
    }

    private var allLabels: [String] {
        Array(Set(boardCards.flatMap(\.displayLabels))).sorted()
    }
    private var assignees: [String] {
        Array(Set(boardCards.map(\.assignee).filter { !$0.isEmpty })).sorted()
    }
    private var sprints: [String] {
        let fromCards = Set(boardCards.map(\.milestone).filter { !$0.isEmpty })
        switch selection {
        case .repo(let name):
            return Array(fromCards.union(board.milestonesByRepo[name] ?? [])).sorted()
        case .all:
            return Array(fromCards.union(board.milestones)).sorted()
        case .local, .project:
            return fromCards.sorted()
        }
    }

    // New cards land on the open board: that repo while synced, a
    // local card on Local and project boards.
    private var createDefaultProject: String {
        switch selection {
        case .repo(let name), .project(let name):
            return name
        case .all:
            return board.isSynced
                ? (store.data.githubRepos.first ?? "BlockPlanner")
                : "BlockPlanner"
        case .local:
            return "BlockPlanner"
        }
    }
    private var createIsLocal: Bool {
        switch selection {
        case .local, .project: return true
        case .all, .repo: return !board.isSynced
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            boardSelector
            filterBar
            if sprintView {
                sprintBoard
            } else {
                kanban(cards: filtered)
            }
        }
        .padding(20)
        .task { await board.refresh(store: store) }
        .onChange(of: store.data.selectedBoard) { _, _ in
            // Filters are scoped per board, so start clean on switch.
            labelFilter = "All labels"
            assigneeFilter = "Anyone"
            priorityFilter = "Any priority"
            milestoneFilter = "All sprints"
        }
        .sheet(item: $selected) { card in
            CardDetailView(card: card)
                .environmentObject(store)
                .environmentObject(board)
        }
        .sheet(isPresented: $creating) {
            CreateCardView(defaultProject: createDefaultProject,
                           forceLocal: createIsLocal)
                .environmentObject(store)
                .environmentObject(board)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(selection.title).pixelTitle(28)
                Text(boardSubtitle)
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(scheme == .dark ? Palette.cherry : Palette.violet)
                Text(board.statusMessage)
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            if board.isLoading { ProgressView().controlSize(.small) }
            Toggle("Sprint view", isOn: $sprintView)
                .toggleStyle(.switch)
            PixelButton(title: "Refresh", icon: "arrow.clockwise", gold: false) {
                Task { await board.refresh(store: store) }
            }
            PixelButton(title: "New card", icon: "plus") { creating = true }
        }
    }

    private var boardSubtitle: String {
        let open = openCount(on: selection)
        let done = boardCards.filter { $0.status == .done }.count
        switch selection {
        case .all:
            return board.isSynced
                ? "Every enabled repo on one board. \(open) open, \(done) done."
                : "Every local project on one board. \(open) open, \(done) done."
        case .local:
            return "Cards saved on this Mac only. \(open) open, \(done) done."
        case .repo(let name):
            return "\(BoardSeed.owner)/\(name) board. \(open) open, \(done) done."
        case .project(let name):
            return "\(name) local board. \(open) open, \(done) done."
        }
    }

    private var boardSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(boards, id: \.storageValue) { option in
                    boardChip(option)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func boardChip(_ option: BoardSelection) -> some View {
        let isOpen = option == selection
        return Button {
            store.data.selectedBoard = option.storageValue
            SoundManager.shared.play(.click, enabled: store.data.soundOn)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: option.icon)
                Text(option.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .lineLimit(1)
                Text("\(openCount(on: option))")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(isOpen
                        ? Color.white.opacity(0.28)
                        : (scheme == .dark ? Color.white.opacity(0.16)
                                           : Palette.violet.opacity(0.14))))
            }
            .foregroundStyle(isOpen ? .white : Palette.ink(scheme))
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(isOpen
                    ? AnyShapeStyle(LinearGradient(colors: [Palette.grass, Palette.grassDeep],
                                                   startPoint: .top, endPoint: .bottom))
                    : AnyShapeStyle(scheme == .dark
                        ? Color(red: 0.13, green: 0.15, blue: 0.34).opacity(0.95)
                        : Color.white.opacity(0.75)))
            )
            .overlay(
                Capsule().stroke(isOpen ? Color.white.opacity(0.4)
                                        : (scheme == .dark ? Color.white.opacity(0.22)
                                                           : Palette.violet.opacity(0.25)), lineWidth: 1)
            )
            .shadow(color: isOpen ? Palette.grassDeep.opacity(0.45) : .clear,
                    radius: 7, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .help("Open the \(option.title) board")
    }

    private var filterBar: some View {
        HStack(spacing: 10) {
            TextField("Search cards", text: $search)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 170)
            filterPicker("Label", selection: $labelFilter,
                         options: ["All labels"] + allLabels)
            filterPicker("Assignee", selection: $assigneeFilter,
                         options: ["Anyone"] + assignees)
            filterPicker("Priority", selection: $priorityFilter,
                         options: ["Any priority"] + CardPriority.allCases.map(\.rawValue))
            filterPicker("Sprint", selection: $milestoneFilter,
                         options: ["All sprints"] + sprints)
        }
    }

    private func filterPicker(_ title: String, selection: Binding<String>, options: [String]) -> some View {
        Picker(title, selection: selection) {
            ForEach(options, id: \.self) { Text($0).tag($0) }
        }
        .labelsHidden()
        .frame(maxWidth: 170)
    }

    private func kanban(cards: [BoardCard]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(CardStatus.allCases) { status in
                    column(status: status, cards: cards.filter { $0.status == status })
                }
            }
            .padding(.bottom, 6)
        }
    }

    private var sprintBoard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                let grouped = Dictionary(grouping: filtered) {
                    $0.milestone.isEmpty ? "No sprint" : $0.milestone
                }
                ForEach(grouped.keys.sorted(), id: \.self) { sprint in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "flag.checkered")
                                .foregroundStyle(scheme == .dark ? Palette.cherry : Palette.violet)
                            Text(sprint).pixelTitle(19)
                            Text("\(grouped[sprint]?.count ?? 0) cards")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        kanban(cards: grouped[sprint] ?? [])
                    }
                }
                if grouped.isEmpty {
                    Text("No cards match the filters.")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func column(status: CardStatus, cards: [BoardCard]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: status.icon).foregroundStyle(status.color)
                Text(status.rawValue)
                    .font(.system(.body, design: .rounded).weight(.bold))
                Spacer()
                Text("\(cards.count)")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(status.color.opacity(0.18)))
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(cards) { card in
                        CardFace(card: card, showProject: selection == .all || selection == .local) { selected = card }
                    }
                    if cards.isEmpty {
                        Text("Drop cards here")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 22)
                    }
                }
                .padding(2)
            }
        }
        .padding(12)
        .frame(width: 282)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.columnFill(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(status.color.opacity(0.35), lineWidth: 1.5)
        )
        .dropDestination(for: String.self) { ids, _ in
            var moved = false
            for id in ids {
                if let card = board.cards.first(where: { $0.id.uuidString == id }) {
                    Task { await board.move(card: card, to: status, store: store) }
                    moved = true
                }
            }
            return moved
        }
    }
}

struct CardFace: View {
    @Environment(\.colorScheme) var scheme
    var card: BoardCard
    var showProject: Bool = true
    var onOpen: () -> Void
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var board: BoardStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Text(card.title)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .lineLimit(3)
                Spacer()
                Menu {
                    ForEach(CardStatus.allCases) { status in
                        Button {
                            Task { await board.move(card: card, to: status, store: store) }
                        } label: {
                            Label("Move to \(status.rawValue)", systemImage: status.icon)
                        }
                        .disabled(status == card.status)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .frame(width: 24)
            }
            HStack(spacing: 6) {
                if showProject { chip(card.project, color: Palette.violet) }
                if card.isLocal { chip("Local", color: Palette.goldDeep) }
                if card.priority != .none {
                    chip(card.priority.rawValue, color: card.priority.color)
                }
            }
            if !card.displayLabels.isEmpty {
                HStack(spacing: 6) {
                    ForEach(card.displayLabels.prefix(3), id: \.self) { label in
                        chip(label, color: Palette.sky)
                    }
                }
            }
            HStack(spacing: 10) {
                if !card.assignee.isEmpty {
                    Label(card.assignee, systemImage: "person.fill")
                }
                if !card.milestone.isEmpty {
                    Label(card.milestone, systemImage: "flag.fill")
                }
                if let due = card.dueDate {
                    Label(due.formatted(date: .abbreviated, time: .omitted),
                          systemImage: "calendar")
                        .foregroundStyle(due < Date() && card.status != .done ? .red : .secondary)
                }
                Spacer()
                if card.commentsCount > 0 {
                    Label("\(card.commentsCount)", systemImage: "bubble.left.fill")
                }
                if !card.linkedPR.isEmpty {
                    Label(card.linkedPR, systemImage: "arrow.triangle.pull")
                }
            }
            .font(.system(.caption2, design: .rounded).weight(.semibold))
            .foregroundStyle(.secondary)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.cardFill(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(scheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.8), lineWidth: 1)
        )
        .shadow(color: Palette.navyDeep.opacity(scheme == .dark ? 0.45 : 0.12), radius: 8, x: 0, y: 4)
        .onTapGesture { onOpen() }
        .draggable(card.id.uuidString)
    }

    private func chip(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(.caption2, design: .rounded).weight(.bold))
            .foregroundStyle(scheme == .dark ? Color.white : color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(scheme == .dark ? 0.42 : 0.14)))
            .lineLimit(1)
    }
}

struct CardDetailView: View {
    @Environment(\.colorScheme) var scheme
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var board: BoardStore
    @Environment(\.dismiss) var dismiss
    @State var card: BoardCard
    @State private var labelsText: String
    @State private var hasDue: Bool
    @State private var due: Date
    @State private var comments: [BoardComment] = []
    @State private var newComment = ""

    init(card: BoardCard) {
        _card = State(initialValue: card)
        _labelsText = State(initialValue: card.displayLabels.joined(separator: ", "))
        _hasDue = State(initialValue: card.dueDate != nil)
        _due = State(initialValue: card.dueDate ?? Date())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(card.key).pixelTitle(20)
                    if card.isLocal {
                        Text("Local")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(scheme == .dark ? Palette.gold : Palette.goldDeep)
                    }
                    Spacer()
                    if !card.htmlURL.isEmpty, let url = URL(string: card.htmlURL) {
                        Link("Open in GitHub", destination: url)
                    }
                    Button("Close") { dismiss() }
                }
                TextField("Title", text: $card.title).textFieldStyle(.roundedBorder)
                Text("Description").font(.system(.caption, design: .rounded).weight(.bold))
                TextEditor(text: $card.body)
                    .frame(minHeight: 110)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3)))
                HStack(spacing: 12) {
                    Picker("Status", selection: $card.status) {
                        ForEach(CardStatus.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Priority", selection: $card.priority) {
                        ForEach(CardPriority.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
                HStack(spacing: 12) {
                    TextField("Assignee", text: $card.assignee).textFieldStyle(.roundedBorder)
                    TextField("Sprint or milestone", text: $card.milestone).textFieldStyle(.roundedBorder)
                }
                TextField("Labels, separated by commas", text: $labelsText)
                    .textFieldStyle(.roundedBorder)
                HStack(spacing: 12) {
                    Toggle("Due date", isOn: $hasDue)
                    if hasDue {
                        DatePicker("", selection: $due, displayedComponents: .date)
                            .labelsHidden()
                    }
                    if !card.linkedPR.isEmpty {
                        Label(card.linkedPR, systemImage: "arrow.triangle.pull")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 12) {
                    PixelButton(title: "Save card", icon: "checkmark") {
                        card.labels = labelsText
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }
                        card.dueDate = hasDue ? due : nil
                        let snapshot = card
                        Task { await board.update(card: snapshot, store: store) }
                        dismiss()
                    }
                    PixelButton(title: card.status == .done ? "Reopen" : "Close card",
                                icon: card.status == .done ? "arrow.uturn.backward" : "checkmark.seal",
                                gold: false) {
                        card.status = card.status == .done ? .todo : .done
                        let snapshot = card
                        Task { await board.update(card: snapshot, store: store) }
                        dismiss()
                    }
                }
                Divider()
                Text("Comments").pixelTitle(17)
                ForEach(comments) { comment in
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(comment.author)  •  \(comment.date.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(comment.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Palette.cardFill(scheme)))
                }
                if comments.isEmpty {
                    Text("No comments yet.").foregroundStyle(.secondary)
                }
                HStack(spacing: 10) {
                    TextField("Add a comment", text: $newComment).textFieldStyle(.roundedBorder)
                    PixelButton(title: "Comment", icon: "bubble.left.fill", gold: false) {
                        let body = newComment
                        newComment = ""
                        Task {
                            await board.addComment(to: card, body: body, store: store)
                            comments = await board.loadComments(for: card)
                        }
                    }
                }
            }
            .padding(20)
        }
        .frame(width: 640, height: 720)
        .task { comments = await board.loadComments(for: card) }
    }
}

struct CreateCardView: View {
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var board: BoardStore
    @Environment(\.dismiss) var dismiss
    @State private var title = ""
    @State private var cardBody = ""
    var forceLocal: Bool = false
    @State private var project: String

    init(defaultProject: String = "BlockPlanner", forceLocal: Bool = false) {
        self.forceLocal = forceLocal
        _project = State(initialValue: defaultProject)
    }
    @State private var status: CardStatus = .backlog
    @State private var priority: CardPriority = .none
    @State private var assignee = ""
    @State private var milestone = ""
    @State private var labelsText = ""
    @State private var hasDue = false
    @State private var due = Date()

    private var makesLocalCard: Bool { forceLocal || !board.isSynced }

    private var projectOptions: [String] {
        if makesLocalCard {
            let names = Set(board.cards.filter(\.isLocal).map(\.project))
                .union(BoardSeed.defaultRepos).union([project])
            return names.sorted()
        }
        return store.data.githubRepos.contains(project)
            ? store.data.githubRepos
            : store.data.githubRepos + [project]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New card").pixelTitle(22)
            Text(makesLocalCard
                 ? "This card stays local on this Mac, on the \(project) board."
                 : "This creates a real GitHub issue in \(project).")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(.secondary)
            TextField("Title", text: $title).textFieldStyle(.roundedBorder)
            TextEditor(text: $cardBody)
                .frame(minHeight: 100)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3)))
            HStack(spacing: 12) {
                Picker("Project", selection: $project) {
                    ForEach(projectOptions, id: \.self) { Text($0).tag($0) }
                }
                Picker("Status", selection: $status) {
                    ForEach(CardStatus.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Priority", selection: $priority) {
                    ForEach(CardPriority.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            HStack(spacing: 12) {
                TextField("Assignee", text: $assignee).textFieldStyle(.roundedBorder)
                TextField("Sprint or milestone", text: $milestone).textFieldStyle(.roundedBorder)
            }
            TextField("Labels, separated by commas", text: $labelsText)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12) {
                Toggle("Due date", isOn: $hasDue)
                if hasDue {
                    DatePicker("", selection: $due, displayedComponents: .date).labelsHidden()
                }
            }
            HStack(spacing: 12) {
                PixelButton(title: "Create card", icon: "plus") {
                    guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    let card = BoardCard(
                        title: title, body: cardBody, project: project,
                        status: status, priority: priority,
                        labels: labelsText.split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty },
                        assignee: assignee, milestone: milestone,
                        dueDate: hasDue ? due : nil,
                        isLocal: makesLocalCard)
                    Task { await board.create(card: card, store: store) }
                    dismiss()
                }
                Button("Cancel") { dismiss() }
            }
            Spacer()
        }
        .padding(20)
        .frame(width: 620, height: 560)
    }
}
