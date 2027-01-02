import SwiftUI

struct FinancesView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var title = ""
    @State private var amount = ""
    @State private var category = "General"
    @State private var isIncome = false
    @State private var date = Date()

    private var monthEntries: [FinanceEntry] {
        store.data.finances.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
    }
    private var income: Double { monthEntries.filter(\.isIncome).reduce(0) { $0 + $1.amount } }
    private var expenses: Double { monthEntries.filter { !$0.isIncome }.reduce(0) { $0 + $1.amount } }
    private var saved: Double { store.data.finances.reduce(0) { $0 + ($1.isIncome ? $1.amount : -$1.amount) } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Finances").pixelTitle(28)
                HStack(spacing: 18) {
                    statCard(title: "Income this month", value: income, kind: .grass)
                    statCard(title: "Spent this month", value: expenses, kind: .dirt)
                    statCard(title: "Net this month", value: income - expenses, kind: .stone)
                }
                BlockPanel(kind: .obsidian, dark: true) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Savings chest").pixelTitle(20).foregroundStyle(.white)
                        Text("$\(saved, specifier: "%.2f") of $\(store.data.savingsGoal, specifier: "%.0f")")
                            .foregroundStyle(.white)
                        XPBar(progress: store.data.savingsGoal > 0 ? saved / store.data.savingsGoal : 0, level: store.level)
                        HStack {
                            Text("Goal").foregroundStyle(.white)
                            TextField("Goal", value: $store.data.savingsGoal, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 130)
                        }
                    }
                }
                BlockPanel(kind: .planks) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Add entry").pixelTitle(19)
                        TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                        HStack {
                            TextField("Amount", text: $amount).textFieldStyle(.roundedBorder)
                            TextField("Category", text: $category).textFieldStyle(.roundedBorder)
                        }
                        Toggle("This is income", isOn: $isIncome)
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                        PixelButton(title: "Add entry", icon: "plus") {
                            guard let value = Double(amount), value > 0,
                                  !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            store.data.finances.insert(
                                FinanceEntry(title: title, amount: value, isIncome: isIncome, date: date, category: category),
                                at: 0
                            )
                            title = ""
                            amount = ""
                            SoundManager.shared.play(.pop, enabled: store.data.soundOn)
                        }
                    }
                }
                ForEach(store.data.finances) { entry in
                    BlockPanel(kind: entry.isIncome ? .leaves : .sand) {
                        HStack {
                            Image(systemName: entry.isIncome ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                .foregroundStyle(entry.isIncome ? .green : .orange)
                            VStack(alignment: .leading) {
                                Text(entry.title).bold()
                                Text("\(entry.category)  •  \(entry.date.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(entry.isIncome ? "plus " : "out ")$\(entry.amount, specifier: "%.2f")")
                                .font(.system(.body, design: .rounded).weight(.bold))
                            Button(role: .destructive) {
                                store.data.finances.removeAll { $0.id == entry.id }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func statCard(title: String, value: Double, kind: BlockKind) -> some View {
        BlockPanel(kind: kind) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(.caption, design: .rounded).weight(.bold))
                Text("$\(value, specifier: "%.2f")").pixelTitle(22)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct GoalsView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var title = ""
    @State private var detail = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Goals").pixelTitle(28)
                BlockPanel(kind: .planks) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("New goal").pixelTitle(19)
                        TextField("Goal title", text: $title).textFieldStyle(.roundedBorder)
                        TextField("Why it matters", text: $detail).textFieldStyle(.roundedBorder)
                        PixelButton(title: "Add goal", icon: "flag.fill") {
                            guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            store.data.goals.append(GoalItem(title: title, detail: detail, progress: 0, xp: 200))
                            title = ""
                            detail = ""
                        }
                    }
                }
                ForEach(store.data.goals) { goal in
                    BlockPanel(kind: goal.progress >= 1 ? .grass : .stone) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(goal.title).pixelTitle(19)
                                Spacer()
                                Text("\(Int(goal.progress * 100))%").font(.system(.body, design: .rounded).weight(.bold))
                            }
                            if !goal.detail.isEmpty { Text(goal.detail) }
                            XPBar(progress: goal.progress, level: max(1, Int(goal.progress * 10)), onDark: false)
                            HStack {
                                PixelButton(title: "Minus 10%", icon: "minus") { adjust(goal, by: -0.1) }
                                PixelButton(title: "Plus 10%", icon: "plus") { adjust(goal, by: 0.1) }
                                Spacer()
                                Button(role: .destructive) {
                                    store.data.goals.removeAll { $0.id == goal.id }
                                } label: { Image(systemName: "trash") }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func adjust(_ goal: GoalItem, by amount: Double) {
        guard let index = store.data.goals.firstIndex(where: { $0.id == goal.id }) else { return }
        let old = store.data.goals[index].progress
        let new = min(1, max(0, old + amount))
        store.data.goals[index].progress = new
        if new > old { store.addXP(15) }
        if new >= 1 && old < 1 { store.addXP(goal.xp) }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var assets: UserAssetStore
    @EnvironmentObject var board: BoardStore
    @ObservedObject var events: EventKitManager
    @State private var tokenField = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Settings").pixelTitle(28)
                BlockPanel(kind: .caveStone) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Appearance").pixelTitle(19)
                        Picker("Appearance", selection: $store.data.appearance) {
                            ForEach(AppearanceChoice.allCases) { choice in
                                Text(choice.label).tag(choice)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        Text(store.data.appearance.detail)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
                BlockPanel(kind: .leaves) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Living dashboard").pixelTitle(19)
                        Toggle("Ambient creatures", isOn: $store.data.ambientLife)
                        Toggle("Rare surprises", isOn: $store.data.rareSurprises)
                            .disabled(!store.data.ambientLife)
                        Text("Birds cross the header, animals roam the meadow that fills empty dashboard space, and rare visitors pass through now and then. Tap a creature to discover its Easter egg. First discovery earns 25 XP.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                        Text("Easter eggs found: \(store.data.discoveredEggs.count) of \(EggKind.allCases.count)")
                            .font(.system(.body, design: .rounded).weight(.bold))
                        ForEach(EggKind.allCases, id: \.rawValue) { egg in
                            HStack(spacing: 10) {
                                Image(systemName: store.data.discoveredEggs.contains(egg.rawValue)
                                      ? "checkmark.circle.fill" : "questionmark.circle")
                                    .foregroundStyle(store.data.discoveredEggs.contains(egg.rawValue)
                                                     ? .green : .secondary)
                                Text(store.data.discoveredEggs.contains(egg.rawValue)
                                     ? egg.title : "Undiscovered")
                                    .foregroundStyle(store.data.discoveredEggs.contains(egg.rawValue)
                                                     ? .primary : .secondary)
                                Spacer()
                            }
                        }
                    }
                }
                BlockPanel(kind: .cherry) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Hidden boards").pixelTitle(19)
                        if store.data.hiddenBoards.isEmpty {
                            Text("No hidden boards. Right click a board chip in Projects, or a board in the sidebar, to hide or delete it. All Projects always stays.")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(.secondary)
                        } else {
                            Text("These boards are hidden from Projects and the sidebar. Nothing was deleted. Restore any of them here.")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(.secondary)
                            ForEach(store.data.hiddenBoards, id: \.self) { value in
                                HStack(spacing: 10) {
                                    Image(systemName: BoardSelection(storageValue: value).icon)
                                        .foregroundStyle(Palette.violet)
                                    Text(BoardSelection(storageValue: value).title)
                                        .font(.system(.body, design: .rounded).weight(.semibold))
                                    Spacer()
                                    PixelButton(title: "Restore", icon: "eye.fill", gold: false) {
                                        store.data.hiddenBoards.removeAll { $0 == value }
                                    }
                                }
                            }
                        }
                    }
                }
                BlockPanel(kind: .planks) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("World").pixelTitle(19)
                        TextField("Location name", text: $store.data.locationName).textFieldStyle(.roundedBorder)
                        HStack {
                            TextField("Latitude", value: $store.data.latitude, format: .number).textFieldStyle(.roundedBorder)
                            TextField("Longitude", value: $store.data.longitude, format: .number).textFieldStyle(.roundedBorder)
                        }
                        PixelButton(title: "Refresh weather", icon: "cloud.sun.fill") {
                            store.weather.refresh(latitude: store.data.latitude, longitude: store.data.longitude)
                        }
                        Text("Weather comes from Open Meteo. No account or key needed. Rain outside means rain in the planner.")
                    }
                }
                BlockPanel(kind: .stone) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Sound and sync").pixelTitle(19)
                        Toggle("Minecraft style sounds", isOn: $store.data.soundOn)
                        Text(events.statusMessage)
                        PixelButton(title: "Connect or refresh sync", icon: "arrow.triangle.2.circlepath") {
                            events.requestAccess()
                            events.refresh()
                        }
                        Text("Finances, goals, habits, XP, and settings save on this Mac in Application Support. Calendar and Reminders stay in Apple Calendar and Apple Reminders.")
                    }
                }
                BlockPanel(kind: .obsidian, dark: true) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("GitHub projects").pixelTitle(19).foregroundStyle(.white)
                        Text("The Projects board uses GitHub Issues as the shared source of truth, so Muse and this app work the same cards. Paste a personal access token with repo access. It saves in your Mac Keychain only, never in planner data.")
                            .foregroundStyle(.white.opacity(0.85))
                        if board.hasToken {
                            Text(board.username.isEmpty
                                 ? "Token saved in Keychain."
                                 : "Connected as \(board.username).")
                                .font(.system(.body, design: .rounded).weight(.semibold))
                                .foregroundStyle(.white)
                        }
                        SecureField("GitHub personal access token", text: $tokenField)
                            .textFieldStyle(.roundedBorder)
                        HStack(spacing: 12) {
                            PixelButton(title: "Save token", icon: "key.fill") {
                                let token = tokenField.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !token.isEmpty else { return }
                                KeychainStore.saveToken(token)
                                tokenField = ""
                                board.hasToken = true
                                Task {
                                    await board.testConnection()
                                    await board.refresh(store: store)
                                }
                            }
                            PixelButton(title: "Test connection", icon: "checkmark.circle", gold: false) {
                                Task { await board.testConnection() }
                            }
                            if board.hasToken {
                                Button("Remove token") {
                                    KeychainStore.deleteToken()
                                    board.hasToken = false
                                    board.username = ""
                                    Task { await board.refresh(store: store) }
                                }
                                .foregroundStyle(.white)
                            }
                        }
                        Text(board.statusMessage)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                        Text("Repos on the board")
                            .font(.system(.body, design: .rounded).weight(.bold))
                            .foregroundStyle(.white)
                        ForEach(BoardSeed.defaultRepos, id: \.self) { repo in
                            Toggle(repo, isOn: Binding(
                                get: { store.data.githubRepos.contains(repo) },
                                set: { on in
                                    if on {
                                        if !store.data.githubRepos.contains(repo) {
                                            store.data.githubRepos.append(repo)
                                        }
                                    } else {
                                        store.data.githubRepos.removeAll { $0 == repo }
                                    }
                                }))
                            .foregroundStyle(.white)
                        }
                        Text("No token yet? The board still works with local cards marked Local, saved on this Mac.")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                BlockPanel(kind: .grass) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Header art").pixelTitle(19)
                        Text("Four scenes ship with the planner. Automatic swaps them through the day. Headline, hearts, XP, and live weather stay on top of whichever art you pick.")
                        Picker("Header art", selection: $store.data.headerArt) {
                            ForEach(HeaderArtChoice.allCases) { choice in
                                Text(choice.label).tag(choice)
                            }
                        }
                        .pickerStyle(.radioGroup)
                        .labelsHidden()
                        Text(store.data.headerArt.detail)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 10) {
                            ForEach([HeaderArtChoice.sunrise, .day, .dusk, .cave]) { choice in
                                if let name = choice.bundledFileName,
                                   let image = BundledHeaderArt.image(named: name) {
                                    VStack(spacing: 5) {
                                        Image(nsImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 118, height: 44)
                                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                    .stroke(store.data.headerArt == choice
                                                            ? Palette.grassDeep
                                                            : Color.secondary.opacity(0.35),
                                                            lineWidth: store.data.headerArt == choice ? 3 : 1)
                                            )
                                        Text(choice.label)
                                            .font(.system(.caption2, design: .rounded).weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .onTapGesture { store.data.headerArt = choice }
                                }
                            }
                            Spacer()
                        }
                    }
                }
                BlockPanel(kind: .cherry) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Your own art").pixelTitle(19)
                        Text("Block Planner ships with original drawn art. If you want your own images in the planner, drop them in this folder and click Reload. Anything missing keeps the built in look.")
                        Text(assets.folderPathDisplay)
                            .font(.system(.body, design: .monospaced).weight(.semibold))
                            .textSelection(.enabled)
                        HStack(spacing: 12) {
                            PixelButton(title: "Open asset folder", icon: "folder.fill") {
                                assets.openFolderInFinder()
                            }
                            PixelButton(title: "Reload", icon: "arrow.clockwise", gold: false) {
                                assets.reload()
                            }
                        }
                        ForEach(UserAssetStore.slots) { slot in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: assets.foundFiles[slot.name] != nil
                                      ? "checkmark.circle.fill" : "circle.dashed")
                                    .foregroundStyle(assets.foundFiles[slot.name] != nil
                                                     ? Palette.grassDeep : Color.secondary)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(assets.foundFiles[slot.name].map { "\(slot.label): \($0)" }
                                         ?? "\(slot.label): not found, using \(slot.fileNames[0]) when you add it")
                                        .font(.system(.body, design: .rounded).weight(.semibold))
                                    Text(slot.purpose)
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
