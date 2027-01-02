import SwiftUI

enum Section: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case calendar = "Calendar"
    case todo = "To Do"
    case reminders = "Reminders"
    case finances = "Finances"
    case goals = "Goals"
    case projects = "Projects"
    case settings = "Settings"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .dashboard: return "house.fill"
        case .calendar: return "calendar"
        case .todo: return "checklist"
        case .reminders: return "bell.fill"
        case .finances: return "dollarsign.circle.fill"
        case .goals: return "flag.fill"
        case .projects: return "rectangle.split.3x1.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

@main
struct BlockPlannerApp: App {
    @StateObject private var store = PlannerStore()
    @StateObject private var assets = UserAssetStore()
    @StateObject private var board = BoardStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(assets)
                .environmentObject(board)
                .frame(minWidth: 980, minHeight: 680)
                .preferredColorScheme(store.data.appearance.colorScheme)
                .onAppear {
                    store.events.refresh()
                    store.weather.refresh(latitude: store.data.latitude, longitude: store.data.longitude)
                }
        }
        .windowStyle(.titleBar)

        MenuBarExtra {
            VStack(alignment: .leading, spacing: 10) {
                Text("Block Planner").font(.headline)
                Text("Next: \(store.events.nextToday)")
                Text("Level \(store.level)  •  \(store.data.xpTotal) XP")
                Divider()
                Button("Refresh sync") { store.events.refresh() }
                Button("Quit Block Planner") { NSApplication.shared.terminate(nil) }
            }
            .padding(12)
            .frame(width: 300)
            .preferredColorScheme(store.data.appearance.colorScheme)
        } label: {
            Label("Block Planner", systemImage: "cube.fill")
        }
        .menuBarExtraStyle(.window)
    }
}

struct ContentView: View {
    @Environment(\.colorScheme) var scheme
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var assets: UserAssetStore
    @EnvironmentObject var board: BoardStore
    @State private var section: Section = .dashboard
    @State private var boardToDelete: BoardSelection? = nil

    var body: some View {
        NavigationSplitView {
            ZStack {
                LinearGradient(colors: [Palette.navy, Palette.navyDeep],
                               startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        if let logo = assets.image(named: "logo") {
                            Image(nsImage: logo)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: 96, maxHeight: 46)
                                .shadow(color: .black.opacity(0.35), radius: 5, x: 0, y: 3)
                        } else {
                            VoxelCube(size: 42)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Block Planner")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Create. Explore. Plan.")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.65))
                            Text("Version 0.6.0")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                    }
                    .padding(.bottom, 12)
                    ForEach(Section.allCases) { item in
                        Button {
                            section = item
                            SoundManager.shared.play(.click, enabled: store.data.soundOn)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.icon).frame(width: 22)
                                Text(item.rawValue).font(.system(.body, design: .rounded).weight(.semibold))
                                Spacer()
                            }
                            .foregroundStyle(section == item ? .white : .white.opacity(0.78))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(section == item
                                          ? AnyShapeStyle(LinearGradient(colors: [Palette.grass, Palette.grassDeep],
                                                                         startPoint: .top, endPoint: .bottom))
                                          : AnyShapeStyle(Color.white.opacity(0.05)))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(section == item ? Color.white.opacity(0.35) : Color.white.opacity(0.07),
                                            lineWidth: 1)
                            )
                            .shadow(color: section == item ? Palette.grassDeep.opacity(0.55) : .clear,
                                    radius: 10, x: 0, y: 5)
                        }
                        .buttonStyle(.plain)
                        if item == .projects && section == .projects {
                            sidebarBoards
                        }
                    }
                    Spacer()
                    XPBar(progress: store.xpProgress, level: store.level)
                    Toggle("Sound", isOn: $store.data.soundOn)
                        .foregroundStyle(.white)
                }
                .padding(16)
            }
            .navigationSplitViewColumnWidth(min: 210, ideal: 230, max: 260)
        } detail: {
            ZStack {
                LinearGradient(colors: Palette.windowColors(scheme),
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Group {
                    switch section {
                    case .dashboard:
                        DashboardView(events: store.events)
                    case .calendar:
                        CalendarView(events: store.events)
                    case .todo:
                        TasksView(events: store.events, remindersOnly: false)
                    case .reminders:
                        TasksView(events: store.events, remindersOnly: true)
                    case .finances:
                        FinancesView()
                    case .goals:
                        GoalsView()
                    case .projects:
                        ProjectsView()
                    case .settings:
                        SettingsView(events: store.events)
                    }
                }
            }
        }
        .confirmationDialog(
            boardToDelete.map { "Delete the \($0.title) board?" } ?? "Delete board?",
            isPresented: Binding(get: { boardToDelete != nil },
                                 set: { if !$0 { boardToDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let target = boardToDelete {
                Button("Delete board", role: .destructive) {
                    board.deleteBoard(target, store: store)
                    boardToDelete = nil
                }
            }
            Button("Cancel", role: .cancel) { boardToDelete = nil }
        } message: {
            switch boardToDelete {
            case .repo(let name):
                Text("This removes the \(name) board here and unchecks \(name) in Settings. It never deletes the GitHub repo or any GitHub issue.")
            case .project(let name):
                Text("This deletes the \(name) board and every local card on it. This cannot be undone.")
            default:
                Text("")
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 900_000_000_000)
                store.weather.refresh(latitude: store.data.latitude, longitude: store.data.longitude)
                store.events.refresh()
            }
        }
    }

    // Board list under Projects in the sidebar, mirroring the
    // selector at the top of the Projects view. Counts are open
    // cards. Picking one opens that board.
    private var sidebarBoardOptions: [BoardSelection] {
        var list: [BoardSelection] = [.all]
        if board.isSynced {
            list += store.data.githubRepos.map { .repo($0) }
        } else {
            let names = Set(store.data.localCards.map(\.project))
                .union(BoardSeed.defaultRepos)
            list += names.sorted().map { .project($0) }
        }
        list.append(.local)
        return list.filter {
            $0 == .all || !store.data.hiddenBoards.contains($0.storageValue)
        }
    }

    private func sidebarOpenCount(_ option: BoardSelection) -> Int {
        let source = board.cards.isEmpty ? store.data.localCards : board.cards
        return source.filter {
            option.includes($0, synced: board.isSynced) && $0.status != .done
        }.count
    }

    private var sidebarBoards: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(sidebarBoardOptions, id: \.storageValue) { option in
                    let isOpen = BoardSelection(storageValue: store.data.selectedBoard)
                        .normalized(synced: board.isSynced,
                                    enabledRepos: store.data.githubRepos) == option
                    Button {
                        store.data.selectedBoard = option.storageValue
                        section = .projects
                        SoundManager.shared.play(.click, enabled: store.data.soundOn)
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: option.icon)
                                .font(.system(size: 11))
                                .frame(width: 16)
                            Text(option.title)
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .lineLimit(1)
                            Spacer()
                            Text("\(sidebarOpenCount(option))")
                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.white.opacity(isOpen ? 0.3 : 0.14)))
                        }
                        .foregroundStyle(isOpen ? .white : .white.opacity(0.72))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(isOpen ? Color.white.opacity(0.2) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Open the \(option.title) board. Right click to hide or delete it.")
                    .contextMenu {
                        if option.canHide {
                            Button {
                                board.hideBoard(option, store: store)
                            } label: {
                                Label("Hide board", systemImage: "eye.slash.fill")
                            }
                        }
                        if option.canDelete {
                            Button(role: .destructive) {
                                boardToDelete = option
                            } label: {
                                Label("Delete board", systemImage: "trash.fill")
                            }
                        }
                        if !option.canHide && !option.canDelete {
                            Text("All Projects always stays")
                        }
                    }
                }
            }
            .padding(.leading, 14)
            .padding(.vertical, 2)
        }
        .frame(maxHeight: 240)
    }
}
