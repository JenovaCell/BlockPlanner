import SwiftUI

private func timeText(_ date: Date) -> String {
    let f = DateFormatter()
    f.timeStyle = .short
    return f.string(from: date)
}

private func dayText(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "EEE MMM d"
    return f.string(from: date)
}

struct DashboardView: View {
    @EnvironmentObject var store: PlannerStore
    @ObservedObject var events: EventKitManager
    @State private var eggToast: String?
    @State private var burstKind: EggKind?
    @State private var toastTask: Task<Void, Never>?

    private func handleEgg(_ kind: EggKind) {
        let first = store.discoverEgg(kind)
        burstKind = kind
        eggToast = first
            ? "\(kind.title) discovered. +25 XP. \(kind.message)"
            : kind.message
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            if Task.isCancelled { return }
            eggToast = nil
            burstKind = nil
        }
    }

    var body: some View {
        GeometryReader { viewport in
            // The scene grows into quiet space. A light day or a tall
            // window gives the header and meadow more room to breathe,
            // while a packed day keeps the dashboard compact.
            let todayCount = events.events.filter {
                Calendar.current.isDateInToday($0.start)
            }.count
            let quietBonus = todayCount <= 2 ? 70.0 : (todayCount <= 5 ? 30.0 : 0.0)
            let headerHeight = min(520, max(300, viewport.size.height * 0.42 + quietBonus))
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ZStack(alignment: .bottom) {
                        SceneHeader(height: headerHeight, onEgg: handleEgg)
                        if let eggToast {
                            HStack(spacing: 10) {
                                if let burstKind { EggBurst(kind: burstKind).frame(width: 54, height: 54) }
                                Text(eggToast)
                                    .font(.system(.body, design: .rounded).weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(store.data.discoveredEggs.count) of \(EggKind.allCases.count) eggs")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.black.opacity(0.42)))
                            .padding(16)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: eggToast)
                    if !events.calendarGranted || !events.remindersGranted {
                        BlockPanel(kind: .stone, dark: true) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Connect your world").pixelTitle(20).foregroundStyle(.white)
                                Text(events.statusMessage).foregroundStyle(.white)
                                PixelButton(title: "Connect Calendar and Reminders", icon: "link") {
                                    events.requestAccess()
                                }
                            }
                        }
                    }
                    HStack(alignment: .top, spacing: 18) {
                        BlockPanel(kind: .planks) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Today quests").pixelTitle(20)
                                let today = events.events.filter { Calendar.current.isDateInToday($0.start) }
                                if today.isEmpty { Text("No events today. A rare peaceful biome.") }
                                ForEach(today.prefix(6)) { event in
                                    HStack {
                                        Image(systemName: "map.fill").foregroundStyle(.green)
                                        VStack(alignment: .leading) {
                                            Text(event.title).bold()
                                            Text(event.isAllDay ? "All day" : timeText(event.start))
                                                .font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                                Divider()
                                Text("Next up").pixelTitle(16)
                                Text(events.nextToday)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        BlockPanel(kind: .leaves) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Habits").pixelTitle(20)
                                ForEach(store.data.habits) { habit in
                                    let done = habit.doneDates.contains(PlannerStore.dayKey(Date()))
                                    Button {
                                        store.toggleHabit(habit)
                                    } label: {
                                        HStack {
                                            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(done ? .green : .primary)
                                            Text(habit.title).strikethrough(done)
                                            Spacer()
                                            Text("+10 XP").font(.system(.caption, design: .rounded).weight(.semibold)).foregroundStyle(.green)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                                Divider()
                                Text("Open tasks: \(events.reminders.filter { !$0.isCompleted }.count)")
                                Text("Goals in progress: \(store.data.goals.filter { $0.progress < 1 }.count)")
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if store.data.ambientLife {
                        Spacer(minLength: 0)
                        AmbientMeadow(isNight: Calendar.current.component(.hour, from: Date()) >= 19
                                      || Calendar.current.component(.hour, from: Date()) < 6,
                                      onEgg: handleEgg)
                            .frame(maxHeight: .infinity)
                    }
                }
                .padding(20)
                .frame(minHeight: max(0, viewport.size.height - 2))
            }
        }
    }
}

struct CalendarView: View {
    @Environment(\.colorScheme) var scheme
    @EnvironmentObject var store: PlannerStore
    @ObservedObject var events: EventKitManager
    @State private var month = Date()
    @State private var selected = Date()
    @State private var newTitle = ""
    @State private var newDate = Date()

    private var days: [Date] {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month
        let firstWeekday = cal.component(.weekday, from: start)
        let gridStart = cal.date(byAdding: .day, value: -(firstWeekday - 1), to: start) ?? start
        return (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: gridStart) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(month.formatted(.dateTime.month(.wide).year())).pixelTitle(26)
                    Spacer()
                    PixelButton(title: "Prev", icon: "chevron.left") { shiftMonth(-1) }
                    PixelButton(title: "Today", icon: "sun.max.fill") { month = Date(); selected = Date() }
                    PixelButton(title: "Next", icon: "chevron.right") { shiftMonth(1) }
                }
                BlockPanel(kind: .stone) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], id: \.self) {
                            Text($0).font(.system(.caption, design: .rounded).weight(.bold))
                        }
                        ForEach(days, id: \.self) { day in
                            let count = events.events.filter { Calendar.current.isDate($0.start, inSameDayAs: day) }.count
                            Button { selected = day } label: {
                                VStack(spacing: 3) {
                                    Text("\(Calendar.current.component(.day, from: day))")
                                        .font(.system(.body, design: .rounded).weight(.bold))
                                    HStack(spacing: 3) {
                                        ForEach(0..<min(count, 4), id: \.self) { _ in
                                            Circle().fill(scheme == .dark ? Palette.grass : Palette.grassDeep).frame(width: 7, height: 7)
                                        }
                                    }
                                    .frame(height: 14)
                                }
                                .foregroundStyle(Calendar.current.isDate(day, inSameDayAs: selected)
                                                 ? .white
                                                 : (Calendar.current.isDate(day, equalTo: month, toGranularity: .month)
                                                    ? Palette.ink(scheme)
                                                    : Palette.ink(scheme).opacity(0.45)))
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Calendar.current.isDate(day, inSameDayAs: selected)
                                              ? AnyShapeStyle(LinearGradient(colors: [Palette.grass, Palette.grassDeep],
                                                                             startPoint: .top, endPoint: .bottom))
                                              : AnyShapeStyle(scheme == .dark
                                                  ? Color.white.opacity(Calendar.current.isDate(day, equalTo: month, toGranularity: .month) ? 0.10 : 0.04)
                                                  : Color.white.opacity(Calendar.current.isDate(day, equalTo: month, toGranularity: .month) ? 0.75 : 0.30)))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(scheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.65), lineWidth: 1)
                                )
                                .shadow(color: Calendar.current.isDate(day, inSameDayAs: selected)
                                        ? Palette.grassDeep.opacity(0.45) : .clear,
                                        radius: 8, x: 0, y: 4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                HStack(alignment: .top, spacing: 18) {
                    BlockPanel(kind: .planks) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Agenda for \(dayText(selected))").pixelTitle(19)
                            let agenda = events.events.filter { Calendar.current.isDate($0.start, inSameDayAs: selected) }
                            if agenda.isEmpty { Text("Nothing scheduled. Build something fun.") }
                            ForEach(agenda) { event in
                                HStack(alignment: .top) {
                                    TorchView()
                                    VStack(alignment: .leading) {
                                        Text(event.title).bold()
                                        Text(event.isAllDay ? "All day" : "\(timeText(event.start)) to \(timeText(event.end))")
                                            .font(.caption).foregroundStyle(.secondary)
                                        Text(event.calendarName).font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    BlockPanel(kind: .wood) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Add event").pixelTitle(19)
                            TextField("Quest title", text: $newTitle).textFieldStyle(.roundedBorder)
                            DatePicker("Starts", selection: $newDate)
                            PixelButton(title: "Add to Apple Calendar", icon: "plus") {
                                guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                                events.addEvent(title: newTitle, start: newDate, end: newDate.addingTimeInterval(3600))
                                newTitle = ""
                            }
                            if !events.calendarGranted {
                                Text("Connect Calendar first. Sample quests stay read only.").foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(20)
        }
    }

    private func shiftMonth(_ value: Int) {
        month = Calendar.current.date(byAdding: .month, value: value, to: month) ?? month
    }
}

struct TasksView: View {
    @EnvironmentObject var store: PlannerStore
    @ObservedObject var events: EventKitManager
    var remindersOnly: Bool
    @State private var newTitle = ""
    @State private var useDue = true
    @State private var due = Date().addingTimeInterval(3600)

    private var items: [ReminderItem] {
        let open = events.reminders.filter { !$0.isCompleted }
        if remindersOnly {
            return open.filter { $0.due != nil }.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
        }
        return open
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(remindersOnly ? "Reminders" : "To Do").pixelTitle(28)
                BlockPanel(kind: .planks) {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField(remindersOnly ? "New reminder" : "New task", text: $newTitle)
                            .textFieldStyle(.roundedBorder)
                        Toggle("Give it a due time", isOn: $useDue)
                        if useDue { DatePicker("Due", selection: $due) }
                        PixelButton(title: "Add to Apple Reminders", icon: "plus") {
                            guard !newTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            events.addReminder(title: newTitle, due: useDue ? due : nil)
                            newTitle = ""
                            SoundManager.shared.play(.pop, enabled: store.data.soundOn)
                        }
                        if !events.remindersGranted {
                            Text("Connect Reminders first. Sample tasks stay read only.")
                        }
                    }
                }
                if items.isEmpty {
                    BlockPanel(kind: .grass) {
                        Text("All clear. The chest is empty and the sun is shining.").bold()
                    }
                }
                ForEach(items) { item in
                    BlockPanel(kind: .sand) {
                        HStack(spacing: 14) {
                            Button {
                                events.completeReminder(id: item.id)
                                store.addXP(25)
                            } label: {
                                Image(systemName: "circle")
                                    .font(.title2)
                                    .foregroundStyle(Palette.grassDeep)
                            }
                            .buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).bold()
                                if let due = item.due {
                                    Text("Due \(dayText(due)) at \(timeText(due))")
                                        .font(.caption)
                                        .foregroundStyle(due < Date() ? .red : .secondary)
                                }
                                Text(item.listName).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("+25 XP").font(.system(.caption, design: .rounded).weight(.bold)).foregroundStyle(.green)
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
