import SwiftUI
import UniformTypeIdentifiers

// Jira style card form shared by the create card sheet and the card
// detail sheet. Summary tab holds project, type, summary,
// description with a markdown toolbar, status, attachments,
// software requirements, and priority. Details tab holds labels,
// links, assignee, parent epic, components, feature class,
// shiproomed, security review, roadmap theme, sprint, and due date.

struct CardEditorFields: View {
    @Environment(\.colorScheme) var scheme
    @Binding var card: BoardCard
    var projectOptions: [String]
    var makesLocal: Bool
    var epics: [BoardCard]
    var showProjectPicker: Bool = true

    @State private var tab = "Summary"
    @State private var newLabel = ""
    @State private var newLink = ""
    @State private var componentsText = ""
    @State private var importingFiles = false
    @State private var hasDue = false
    @State private var due = Date()

    private let featureClasses = ["", "Feature", "Enhancement", "Tech Debt",
                                  "Infrastructure", "Research", "Maintenance"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerRow
            tabBar
            if tab == "Summary" {
                summaryTab
            } else {
                detailsTab
            }
        }
        .onAppear { syncLocalState() }
        .onChange(of: card.id) { _, _ in syncLocalState() }
        .fileImporter(isPresented: $importingFiles,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                for url in urls where !card.attachments.contains(url.path) {
                    card.attachments.append(url.path)
                }
            }
        }
    }

    private func syncLocalState() {
        componentsText = card.components.joined(separator: ", ")
        hasDue = card.dueDate != nil
        due = card.dueDate ?? Date()
        newLabel = ""
        newLink = ""
    }

    // Project initials chip, project picker, and type picker, like
    // the top row of the Jira create screen.
    private var headerRow: some View {
        HStack(spacing: 12) {
            Text(projectInitials)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.cherry, Palette.violet],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))
            if showProjectPicker {
                Picker("Project", selection: $card.project) {
                    ForEach(projectOptions, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .frame(maxWidth: 220)
            } else {
                Text(card.project)
                    .font(.system(.body, design: .rounded).weight(.bold))
            }
            Divider().frame(height: 22)
            Picker("Type", selection: $card.cardType) {
                ForEach(CardType.allCases) { type in
                    Label(type.rawValue, systemImage: type.icon).tag(type)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 170)
            Spacer()
            if makesLocal {
                Text("Local card")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(scheme == .dark ? Palette.gold : Palette.goldDeep)
            }
        }
    }

    private var projectInitials: String {
        let letters = card.project.filter { $0.isLetter }
        return String(letters.prefix(2)).uppercased()
    }

    private var tabBar: some View {
        HStack(spacing: 22) {
            ForEach(["Summary", "Details"], id: \.self) { name in
                Button {
                    tab = name
                } label: {
                    VStack(spacing: 5) {
                        Text(name)
                            .font(.system(.body, design: .rounded).weight(.semibold))
                            .foregroundStyle(tab == name ? Palette.sky : .secondary)
                        Rectangle()
                            .fill(tab == name ? Palette.sky : Color.clear)
                            .frame(height: 2.5)
                    }
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.secondary.opacity(0.25)).frame(height: 1)
        }
    }

    // MARK: Summary tab

    private var summaryTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("Add work item summary", text: $card.title)
                .font(.system(size: 21, weight: .semibold, design: .rounded))
                .textFieldStyle(.plain)
                .padding(.vertical, 4)
            descriptionEditor
            fieldLabel("Status")
            Picker("Status", selection: $card.status) {
                ForEach(CardStatus.allCases) { status in
                    Label(status.displayName, systemImage: status.icon).tag(status)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 260)
            attachmentArea
            fieldLabel("Software Requirements")
            TextEditor(text: $card.requirements)
                .frame(minHeight: 64)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(editorBackground)
            fieldLabel("Priority")
            Picker("Priority", selection: $card.priority) {
                ForEach(CardPriority.allCases) { priority in
                    Text(priority == .none ? "Choose a Priority" : priority.rawValue)
                        .tag(priority)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 260)
        }
    }

    private var descriptionEditor: some View {
        VStack(alignment: .leading, spacing: 0) {
            markdownToolbar
            Divider()
            ZStack(alignment: .topLeading) {
                if card.body.isEmpty {
                    Text("Add a description. Markdown works here.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 10)
                        .padding(.leading, 12)
                }
                TextEditor(text: $card.body)
                    .frame(minHeight: 150)
                    .scrollContentBackground(.hidden)
                    .padding(6)
            }
        }
        .background(editorBackground)
    }

    private var editorBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Palette.cardFill(scheme))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.secondary.opacity(0.35), lineWidth: 1))
    }

    private var markdownToolbar: some View {
        HStack(spacing: 4) {
            toolbarButton("bold", help: "Bold") { appendMarkdown("**bold text**") }
            toolbarButton("italic", help: "Italic") { appendMarkdown("*italic text*") }
            toolbarButton("textformat.size", help: "Heading") { appendMarkdown("\n## Heading\n") }
            toolbarButton("list.bullet", help: "List") { appendMarkdown("\n* List item") }
            toolbarButton("checklist", help: "Checklist") { appendMarkdown("\n* [ ] Checklist item") }
            toolbarButton("chevron.left.forwardslash.chevron.right", help: "Code") {
                appendMarkdown("\n```\ncode\n```\n")
            }
            toolbarButton("link", help: "Link") { appendMarkdown("[link text](https://example.com)") }
            toolbarButton("quote.opening", help: "Quote") { appendMarkdown("\n> Quote") }
            Spacer()
            Text("Markdown")
                .font(.system(.caption2, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func toolbarButton(_ icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 30, height: 26)
                .background(RoundedRectangle(cornerRadius: 7)
                    .fill(Color.secondary.opacity(0.12)))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func appendMarkdown(_ snippet: String) {
        if !card.body.isEmpty && !card.body.hasSuffix("\n") && !snippet.hasPrefix("\n") {
            card.body += " "
        }
        card.body += snippet
    }

    private var attachmentArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("Attachment")
            Button {
                importingFiles = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "paperclip")
                    Text(card.attachments.isEmpty ? "Add attachment" : "Add another attachment")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Palette.cardFill(scheme).opacity(0.6)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(style: StrokeStyle(lineWidth: 1.2, dash: [6, 5]))
                    .foregroundStyle(Color.secondary.opacity(0.55)))
            }
            .buttonStyle(.plain)
            ForEach(card.attachments, id: \.self) { path in
                HStack(spacing: 8) {
                    Image(systemName: "doc.fill").foregroundStyle(Palette.sky)
                    VStack(alignment: .leading, spacing: 1) {
                        Text((path as NSString).lastPathComponent)
                            .font(.system(.body, design: .rounded).weight(.semibold))
                            .lineLimit(1)
                        Text(path)
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        card.attachments.removeAll { $0 == path }
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Remove attachment")
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 10).fill(Palette.cardFill(scheme)))
            }
            if !makesLocal {
                Text("GitHub issue attachment upload is not available in this flow. Attachment names are listed in the issue body, and the files stay on this Mac.")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Details tab

    private var detailsTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            labelsEditor
            sectionHeading("Links")
            linksEditor
            sectionHeading("Assign issue")
            fieldLabel("Assignee")
            Picker("Assignee", selection: $card.assignee) {
                Label("Automatic", systemImage: "person.crop.circle").tag("")
                Text("Scott").tag("Scott")
                Text("Muse").tag("Muse")
                if !card.assignee.isEmpty && card.assignee != "Scott" && card.assignee != "Muse" {
                    Text(card.assignee).tag(card.assignee)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 300)
            fieldLabel("Parent epic")
            Picker("Parent epic", selection: $card.parentRef) {
                Text("Select Parent").tag("")
                ForEach(epics.filter { $0.id != card.id }) { epic in
                    Text(epicReference(epic)).tag(epicReference(epic))
                }
                if !card.parentRef.isEmpty
                    && !epics.contains(where: { epicReference($0) == card.parentRef }) {
                    Text(card.parentRef).tag(card.parentRef)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 420)
            fieldLabel("Components")
            TextField("Add components, separated by commas", text: $componentsText)
                .textFieldStyle(.roundedBorder)
                .onChange(of: componentsText) { _, value in
                    card.components = value.split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespaces) }
                        .filter { !$0.isEmpty }
                }
            fieldLabel("Feature Class")
            Picker("Feature Class", selection: $card.featureClass) {
                ForEach(featureOptions, id: \.self) { option in
                    Text(option.isEmpty ? "Select Feature Class" : option).tag(option)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 300)
            Toggle("Shiproomed", isOn: $card.shiproomed)
            fieldLabel("Require Security Review")
            Toggle("Yes", isOn: $card.securityReview)
            fieldLabel("Roadmap Theme")
            TextField("Add Roadmap Theme", text: $card.roadmapTheme)
                .textFieldStyle(.roundedBorder)
            fieldLabel("Sprint or milestone")
            TextField("Sprint or milestone", text: $card.milestone)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12) {
                Toggle("Due date", isOn: $hasDue)
                    .onChange(of: hasDue) { _, on in
                        card.dueDate = on ? due : nil
                    }
                if hasDue {
                    DatePicker("", selection: $due, displayedComponents: .date)
                        .labelsHidden()
                        .onChange(of: due) { _, value in card.dueDate = value }
                }
            }
        }
    }

    private var featureOptions: [String] {
        featureClasses.contains(card.featureClass)
            ? featureClasses
            : featureClasses + [card.featureClass]
    }

    private func epicReference(_ epic: BoardCard) -> String {
        epic.issueNumber == nil ? epic.title : "\(epic.key) \(epic.title)"
    }

    private var labelsEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("Labels")
            if !card.displayLabels.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)],
                          alignment: .leading, spacing: 7) {
                    ForEach(card.displayLabels, id: \.self) { label in
                        HStack(spacing: 6) {
                            Image(systemName: "tag.fill").font(.system(size: 10))
                            Text(label).lineLimit(1)
                            Button {
                                card.labels.removeAll { $0 == label }
                            } label: {
                                Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                            }
                            .buttonStyle(.plain)
                            .help("Remove label")
                        }
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(scheme == .dark ? Color.white : Palette.sky)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Palette.sky.opacity(scheme == .dark ? 0.4 : 0.14)))
                    }
                }
            }
            HStack(spacing: 9) {
                TextField("Add Labels", text: $newLabel)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addLabel() }
                Button("Add") { addLabel() }
                    .disabled(newLabel.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func addLabel() {
        let label = newLabel.trimmingCharacters(in: .whitespaces)
        guard !label.isEmpty else { return }
        if !card.labels.contains(label) { card.labels.append(label) }
        newLabel = ""
    }

    private var linksEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(card.links, id: \.self) { link in
                HStack(spacing: 8) {
                    Image(systemName: "link").foregroundStyle(Palette.sky)
                    Text(link).lineLimit(1)
                    Spacer()
                    Button {
                        card.links.removeAll { $0 == link }
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Remove link")
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 10).fill(Palette.cardFill(scheme)))
            }
            HStack(spacing: 9) {
                TextField("Add issue links, like #12 or a web address", text: $newLink)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addLink() }
                Button("Add") { addLink() }
                    .disabled(newLink.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func addLink() {
        let link = newLink.trimmingCharacters(in: .whitespaces)
        guard !link.isEmpty else { return }
        if !card.links.contains(link) { card.links.append(link) }
        newLink = ""
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private func sectionHeading(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(.caption, design: .rounded).weight(.bold))
            .foregroundStyle(Palette.ink(scheme))
            .padding(.top, 4)
    }
}
