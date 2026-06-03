import AppKit

private enum AppConfig {
    static let appName = "浮笺"
    static let currentFileName = "current.txt"
    static let legacyNotesFileName = "notes.txt"
    static let notesDirectoryName = "FloatNote"
    static let historyDirectoryName = "history"
    static let frameDefaultsKey = "FloatingNotePanelFrame"
    static let languageDefaultsKey = "FloatingNoteLanguage"
}

struct HistoryEntry {
    let url: URL
    let date: Date
    let title: String
}

enum AppLanguage: String {
    case english = "en"
    case chinese = "zh"

    static var current: AppLanguage {
        let rawValue = UserDefaults.standard.string(forKey: AppConfig.languageDefaultsKey)
        return AppLanguage(rawValue: rawValue ?? "") ?? .english
    }

    func save() {
        UserDefaults.standard.set(rawValue, forKey: AppConfig.languageDefaultsKey)
    }
}

struct LocalizedText {
    let showNote: String
    let quit: String
    let language: String
    let english: String
    let chinese: String
    let current: String
    let history: String
    let save: String
    let loadToCurrent: String
    let delete: String
    let deleteHistoryTitle: String
    let deleteHistoryDetails: String
    let deleteConfirm: String
    let cancel: String
    let saveErrorTitle: String
    let deleteErrorTitle: String
    let searchPlaceholder: String

    static func forLanguage(_ language: AppLanguage) -> LocalizedText {
        switch language {
        case .english:
            return LocalizedText(
                showNote: "Show Note",
                quit: "Quit",
                language: "Language",
                english: "English",
                chinese: "中文",
                current: "Current",
                history: "History",
                save: "Save",
                loadToCurrent: "Load to Current",
                delete: "Delete",
                deleteHistoryTitle: "Delete this history note?",
                deleteHistoryDetails: "This removes the selected local text file.",
                deleteConfirm: "Delete",
                cancel: "Cancel",
                saveErrorTitle: "Could not save this note.",
                deleteErrorTitle: "Could not delete this history note.",
                searchPlaceholder: "Search history"
            )
        case .chinese:
            return LocalizedText(
                showNote: "显示浮笺",
                quit: "退出",
                language: "语言",
                english: "English",
                chinese: "中文",
                current: "当前",
                history: "历史",
                save: "保存",
                loadToCurrent: "载入当前",
                delete: "删除",
                deleteHistoryTitle: "删除这条历史记录？",
                deleteHistoryDetails: "这会移除选中的本地文本文件。",
                deleteConfirm: "删除",
                cancel: "取消",
                saveErrorTitle: "无法保存这条记录。",
                deleteErrorTitle: "无法删除这条历史记录。",
                searchPlaceholder: "搜索历史"
            )
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var noteController: NotePanelController!
    private var language = AppLanguage.current
    private var showNoteMenuItem: NSMenuItem!
    private var quitMenuItem: NSMenuItem!
    private var languageMenuItem: NSMenuItem!
    private var englishMenuItem: NSMenuItem!
    private var chineseMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureMainMenu()

        noteController = NotePanelController(language: language)
        configureStatusItem()
    }

    private func configureMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem(title: AppConfig.appName, action: nil, keyEquivalent: "")
        let appMenu = NSMenu()
        let quitItem = NSMenuItem(title: LocalizedText.forLanguage(language).quit, action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        editMenuItem.submenu = standardEditMenu()
        mainMenu.addItem(editMenuItem)

        NSApp.mainMenu = mainMenu
    }

    private func standardEditMenu() -> NSMenu {
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Delete", action: #selector(NSText.delete(_:)), keyEquivalent: ""))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        return editMenu
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "note.text",
                accessibilityDescription: AppConfig.appName
            ) ?? NSImage(systemSymbolName: "square.and.pencil", accessibilityDescription: AppConfig.appName)
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        let text = LocalizedText.forLanguage(language)

        showNoteMenuItem = NSMenuItem(
            title: text.showNote,
            action: #selector(showNote),
            keyEquivalent: ""
        )
        menu.addItem(showNoteMenuItem)

        languageMenuItem = NSMenuItem(title: text.language, action: nil, keyEquivalent: "")
        let languageMenu = NSMenu()
        englishMenuItem = NSMenuItem(title: text.english, action: #selector(setLanguage(_:)), keyEquivalent: "")
        englishMenuItem.representedObject = AppLanguage.english.rawValue
        chineseMenuItem = NSMenuItem(title: text.chinese, action: #selector(setLanguage(_:)), keyEquivalent: "")
        chineseMenuItem.representedObject = AppLanguage.chinese.rawValue
        languageMenu.addItem(englishMenuItem)
        languageMenu.addItem(chineseMenuItem)
        languageMenu.items.forEach { $0.target = self }
        languageMenuItem.submenu = languageMenu
        menu.addItem(languageMenuItem)

        menu.addItem(.separator())
        quitMenuItem = NSMenuItem(
            title: text.quit,
            action: #selector(quit),
            keyEquivalent: "q"
        )
        menu.addItem(quitMenuItem)
        menu.items.forEach { $0.target = self }
        statusItem.menu = menu
        updateLanguageMenuState()
    }

    @objc private func showNote() {
        noteController.show()
    }

    @objc private func quit() {
        noteController.saveCurrent()
        NSApp.terminate(nil)
    }

    @objc private func setLanguage(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let selectedLanguage = AppLanguage(rawValue: rawValue)
        else {
            return
        }

        language = selectedLanguage
        language.save()
        applyLanguage()
    }

    private func applyLanguage() {
        let text = LocalizedText.forLanguage(language)
        showNoteMenuItem?.title = text.showNote
        quitMenuItem?.title = text.quit
        languageMenuItem?.title = text.language
        englishMenuItem?.title = text.english
        chineseMenuItem?.title = text.chinese
        updateLanguageMenuState()
        noteController.applyLanguage(language)
    }

    private func updateLanguageMenuState() {
        englishMenuItem?.state = language == .english ? .on : .off
        chineseMenuItem?.state = language == .chinese ? .on : .off
    }
}

final class NoteStore {
    private let baseURL: URL
    private let currentURL: URL
    private let legacyURL: URL
    private let historyURL: URL
    private let fileManager = FileManager.default

    init() {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        baseURL = documents.appendingPathComponent(AppConfig.notesDirectoryName, isDirectory: true)
        currentURL = baseURL.appendingPathComponent(AppConfig.currentFileName)
        legacyURL = baseURL.appendingPathComponent(AppConfig.legacyNotesFileName)
        historyURL = baseURL.appendingPathComponent(AppConfig.historyDirectoryName, isDirectory: true)
        do {
            try prepareStorage()
        } catch {
            NSLog("Failed to prepare note storage: \(error.localizedDescription)")
        }
    }

    func loadCurrent() -> String {
        (try? String(contentsOf: currentURL, encoding: .utf8)) ?? ""
    }

    func saveCurrent(_ text: String) {
        do {
            try prepareStorage()
            try text.write(to: currentURL, atomically: true, encoding: .utf8)
        } catch {
            NSLog("Failed to save current note: \(error.localizedDescription)")
        }
    }

    @discardableResult
    func archive(_ text: String) throws -> URL {
        try prepareStorage()
        let fileURL = historyURL.appendingPathComponent(uniqueHistoryFileName())
        try text.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    func historyEntries() -> [HistoryEntry] {
        let urls = (try? fileManager.contentsOfDirectory(
            at: historyURL,
            includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        return urls
            .filter { $0.pathExtension.lowercased() == "txt" }
            .compactMap { url in
                guard let date = date(for: url) else { return nil }
                return HistoryEntry(url: url, date: date, title: title(for: url, date: date))
            }
            .sorted { $0.date > $1.date }
    }

    func loadHistory(_ entry: HistoryEntry) -> String {
        (try? String(contentsOf: entry.url, encoding: .utf8)) ?? ""
    }

    func deleteHistory(_ entry: HistoryEntry) throws {
        try fileManager.removeItem(at: entry.url)
    }

    private func prepareStorage() throws {
        try fileManager.createDirectory(at: baseURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: historyURL, withIntermediateDirectories: true)
        migrateLegacyNotesIfNeeded()
    }

    private func migrateLegacyNotesIfNeeded() {
        guard !fileManager.fileExists(atPath: currentURL.path),
              fileManager.fileExists(atPath: legacyURL.path),
              let legacyText = try? String(contentsOf: legacyURL, encoding: .utf8)
        else {
            return
        }

        try? legacyText.write(to: currentURL, atomically: true, encoding: .utf8)
    }

    private func uniqueHistoryFileName() -> String {
        let baseName = Self.fileDateFormatter.string(from: Date())
        var fileName = "\(baseName).txt"
        var candidate = historyURL.appendingPathComponent(fileName)
        var suffix = 1

        while fileManager.fileExists(atPath: candidate.path) {
            fileName = "\(baseName)-\(suffix).txt"
            candidate = historyURL.appendingPathComponent(fileName)
            suffix += 1
        }

        return fileName
    }

    private func date(for url: URL) -> Date? {
        if let values = try? url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey]) {
            return values.creationDate ?? values.contentModificationDate
        }

        let name = url.deletingPathExtension().lastPathComponent
        return Self.fileDateFormatter.date(from: name.components(separatedBy: "-").first ?? name)
    }

    private func title(for url: URL, date: Date) -> String {
        let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        let firstLine = text
            .components(separatedBy: .newlines)
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let snippet = firstLine.map { Self.truncated($0, limit: 38) } ?? "Untitled"
        return "\(Self.displayDateFormatter.string(from: date))  \(snippet)"
    }

    private static func truncated(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        let end = text.index(text.startIndex, offsetBy: limit)
        return "\(text[..<end])..."
    }

    private static let fileDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter
    }()

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter
    }()
}

final class NotePanelController: NSObject, NSWindowDelegate, NSTextViewDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    private let store = NoteStore()
    private let currentTextView = NSTextView(frame: .zero)
    private let previewTextView = NSTextView(frame: .zero)
    private let contentContainer = NSView()
    private let currentView = NSView()
    private let historyView = NSView()
    private let historySplitView = NSSplitView()
    private let searchField = NSSearchField(frame: .zero)
    private let tableView = NSTableView()
    private let saveButton = NSButton(title: "", target: nil, action: nil)
    private let loadButton = NSButton(title: "", target: nil, action: nil)
    private let deleteButton = NSButton(title: "", target: nil, action: nil)
    private var language: AppLanguage
    private lazy var modeControl = NSSegmentedControl(
        labels: ["", ""],
        trackingMode: .selectOne,
        target: self,
        action: #selector(modeChanged)
    )

    private var allHistoryEntries: [HistoryEntry] = []
    private var historyEntries: [HistoryEntry] = []
    private var didLoadCurrent = false
    private var didSetInitialHistorySplit = false

    init(language: AppLanguage) {
        self.language = language
        super.init()
    }

    private lazy var panel: FloatingPanel = {
        let panel = FloatingPanel(
            contentRect: restoredFrame() ?? defaultFrame(),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        panel.title = AppConfig.appName
        panel.level = .statusBar
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary
        ]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.delegate = self
        panel.minSize = NSSize(width: 460, height: 420)
        panel.contentView = makeRootView()
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        applyLanguage(language)
        return panel
    }()

    func applyLanguage(_ language: AppLanguage) {
        self.language = language
        let text = LocalizedText.forLanguage(language)
        modeControl.setLabel(text.current, forSegment: 0)
        modeControl.setLabel(text.history, forSegment: 1)
        saveButton.title = text.save
        loadButton.title = text.loadToCurrent
        deleteButton.title = text.delete
        searchField.placeholderString = text.searchPlaceholder
    }

    func show() {
        _ = panel
        loadCurrentIfNeeded()
        reloadHistory(selectFirst: false)
        showCurrentMode()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        currentTextView.window?.makeFirstResponder(currentTextView)
    }

    func saveCurrent() {
        store.saveCurrent(currentTextView.string)
    }

    func textDidChange(_ notification: Notification) {
        guard notification.object as? NSTextView === currentTextView else { return }
        saveCurrent()
        updateSaveButton()
    }

    func numberOfRows(in tableView: NSTableView) -> Int {
        historyEntries.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("HistoryCell")
        let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView ?? NSTableCellView()
        cell.identifier = identifier

        let label: NSTextField
        if let existing = cell.textField {
            label = existing
        } else {
            label = NSTextField(labelWithString: "")
            label.translatesAutoresizingMaskIntoConstraints = false
            label.lineBreakMode = .byTruncatingTail
            label.maximumNumberOfLines = 2
            label.font = .systemFont(ofSize: 12)
            label.textColor = .labelColor
            cell.textField = label
            cell.addSubview(label)
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 8),
                label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
                label.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
            ])
        }

        label.stringValue = historyEntries[row].title
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        updateSelectedHistoryPreview()
    }

    func controlTextDidChange(_ obj: Notification) {
        guard obj.object as? NSSearchField === searchField else { return }
        applyHistoryFilter(selectFirst: true)
    }

    @objc private func searchChanged() {
        applyHistoryFilter(selectFirst: true)
    }

    func windowDidMove(_ notification: Notification) {
        saveFrame()
    }

    func windowDidResize(_ notification: Notification) {
        saveFrame()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        saveCurrent()
        sender.orderOut(nil)
        return false
    }

    @objc private func modeChanged() {
        if modeControl.selectedSegment == 0 {
            showCurrentMode()
        } else {
            showHistoryMode(selectFirst: true)
        }
    }

    @objc private func archiveCurrentNote() {
        let text = currentTextView.string
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        do {
            try store.archive(text)
            currentTextView.string = ""
            saveCurrent()
            updateSaveButton()
            reloadHistory(selectFirst: false)
            currentTextView.window?.makeFirstResponder(currentTextView)
        } catch {
            showError(LocalizedText.forLanguage(language).saveErrorTitle, details: error.localizedDescription)
        }
    }

    @objc private func loadSelectedHistoryToCurrent() {
        guard let entry = selectedHistoryEntry() else { return }
        currentTextView.string = store.loadHistory(entry)
        saveCurrent()
        updateSaveButton()
        showCurrentMode()
        currentTextView.window?.makeFirstResponder(currentTextView)
    }

    @objc private func deleteSelectedHistory() {
        guard let entry = selectedHistoryEntry() else { return }

        let alert = NSAlert()
        let text = LocalizedText.forLanguage(language)
        alert.messageText = text.deleteHistoryTitle
        alert.informativeText = text.deleteHistoryDetails
        alert.addButton(withTitle: text.deleteConfirm)
        alert.addButton(withTitle: text.cancel)
        alert.alertStyle = .warning

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try store.deleteHistory(entry)
            reloadHistory(selectFirst: true)
        } catch {
            showError(LocalizedText.forLanguage(language).deleteErrorTitle, details: error.localizedDescription)
        }
    }

    private func makeRootView() -> NSView {
        let root = NSVisualEffectView()
        root.material = .contentBackground
        root.blendingMode = .behindWindow
        root.state = .active

        let toolbar = makeToolbar()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(toolbar)

        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(contentContainer)

        currentView.translatesAutoresizingMaskIntoConstraints = false
        historyView.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(currentView)
        contentContainer.addSubview(historyView)

        installCurrentView()
        installHistoryView()
        showCurrentMode()

        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: root.topAnchor, constant: 11),
            toolbar.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            toolbar.leadingAnchor.constraint(greaterThanOrEqualTo: root.leadingAnchor, constant: 132),
            toolbar.heightAnchor.constraint(equalToConstant: 28),

            contentContainer.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            contentContainer.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            contentContainer.topAnchor.constraint(equalTo: root.topAnchor, constant: 56),
            contentContainer.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -18),

            currentView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            currentView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            currentView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            currentView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
            historyView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            historyView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            historyView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            historyView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])

        return root
    }

    private func makeToolbar() -> NSView {
        let toolbar = NSStackView()
        toolbar.orientation = .horizontal
        toolbar.alignment = .centerY
        toolbar.spacing = 8

        modeControl.selectedSegment = 0
        toolbar.addArrangedSubview(modeControl)

        saveButton.target = self
        saveButton.action = #selector(archiveCurrentNote)
        saveButton.bezelStyle = .rounded
        toolbar.addArrangedSubview(saveButton)

        loadButton.target = self
        loadButton.action = #selector(loadSelectedHistoryToCurrent)
        loadButton.bezelStyle = .rounded
        toolbar.addArrangedSubview(loadButton)

        deleteButton.target = self
        deleteButton.action = #selector(deleteSelectedHistory)
        deleteButton.bezelStyle = .rounded
        toolbar.addArrangedSubview(deleteButton)

        return toolbar
    }

    private func installCurrentView() {
        let scrollView = configuredScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        configureTextView(currentTextView, editable: true)
        currentTextView.delegate = self
        scrollView.documentView = currentTextView
        currentView.addSubview(scrollView)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: currentView.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: currentView.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: currentView.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: currentView.bottomAnchor)
        ])
    }

    private func installHistoryView() {
        historySplitView.translatesAutoresizingMaskIntoConstraints = false
        historySplitView.isVertical = false
        historySplitView.dividerStyle = .paneSplitter
        historyView.addSubview(historySplitView)

        let listModule = PanelSectionView(fillColor: .controlBackgroundColor)
        let previewModule = PanelSectionView(fillColor: .textBackgroundColor)

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.delegate = self
        searchField.target = self
        searchField.action = #selector(searchChanged)
        searchField.sendsSearchStringImmediately = true

        let listScrollView = configuredScrollView()
        listScrollView.translatesAutoresizingMaskIntoConstraints = false
        listScrollView.documentView = tableView
        listModule.addSubview(searchField)
        listModule.addSubview(listScrollView)

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("record"))
        column.resizingMask = .autoresizingMask
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.rowHeight = 42
        tableView.delegate = self
        tableView.dataSource = self
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.allowsMultipleSelection = false
        tableView.backgroundColor = .clear

        let previewScrollView = configuredScrollView()
        previewScrollView.translatesAutoresizingMaskIntoConstraints = false
        configureTextView(previewTextView, editable: false)
        previewScrollView.documentView = previewTextView
        previewModule.addSubview(previewScrollView)

        historySplitView.addArrangedSubview(listModule)
        historySplitView.addArrangedSubview(previewModule)

        NSLayoutConstraint.activate([
            historySplitView.leadingAnchor.constraint(equalTo: historyView.leadingAnchor),
            historySplitView.trailingAnchor.constraint(equalTo: historyView.trailingAnchor),
            historySplitView.topAnchor.constraint(equalTo: historyView.topAnchor),
            historySplitView.bottomAnchor.constraint(equalTo: historyView.bottomAnchor),

            searchField.leadingAnchor.constraint(equalTo: listModule.leadingAnchor, constant: 12),
            searchField.trailingAnchor.constraint(equalTo: listModule.trailingAnchor, constant: -12),
            searchField.topAnchor.constraint(equalTo: listModule.topAnchor, constant: 12),
            searchField.heightAnchor.constraint(equalToConstant: 30),

            listScrollView.leadingAnchor.constraint(equalTo: listModule.leadingAnchor, constant: 8),
            listScrollView.trailingAnchor.constraint(equalTo: listModule.trailingAnchor, constant: -8),
            listScrollView.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 8),
            listScrollView.bottomAnchor.constraint(equalTo: listModule.bottomAnchor, constant: -8),

            previewScrollView.leadingAnchor.constraint(equalTo: previewModule.leadingAnchor, constant: 8),
            previewScrollView.trailingAnchor.constraint(equalTo: previewModule.trailingAnchor, constant: -8),
            previewScrollView.topAnchor.constraint(equalTo: previewModule.topAnchor, constant: 8),
            previewScrollView.bottomAnchor.constraint(equalTo: previewModule.bottomAnchor, constant: -8),

            listModule.heightAnchor.constraint(greaterThanOrEqualToConstant: 132),
            previewModule.heightAnchor.constraint(greaterThanOrEqualToConstant: 120)
        ])
    }

    private func configuredScrollView() -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false
        return scrollView
    }

    private func configureTextView(_ textView: NSTextView, editable: Bool) {
        textView.isEditable = editable
        textView.isSelectable = true
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.allowsUndo = editable
        textView.drawsBackground = true
        textView.backgroundColor = .textBackgroundColor
        textView.textColor = .labelColor
        textView.insertionPointColor = .controlAccentColor
        textView.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
        textView.textContainerInset = NSSize(width: 18, height: 18)
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
    }

    private func showCurrentMode() {
        modeControl.selectedSegment = 0
        currentView.isHidden = false
        historyView.isHidden = true
        saveButton.isHidden = false
        loadButton.isHidden = true
        deleteButton.isHidden = true
        updateSaveButton()
    }

    private func showHistoryMode(selectFirst: Bool) {
        modeControl.selectedSegment = 1
        reloadHistory(selectFirst: selectFirst)
        currentView.isHidden = true
        historyView.isHidden = false
        saveButton.isHidden = true
        loadButton.isHidden = false
        deleteButton.isHidden = false
        updateSelectedHistoryPreview()
        setInitialHistorySplitIfNeeded()
    }

    private func reloadHistory(selectFirst: Bool) {
        allHistoryEntries = store.historyEntries()
        applyHistoryFilter(selectFirst: selectFirst)
    }

    private func applyHistoryFilter(selectFirst: Bool) {
        let query = searchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            historyEntries = allHistoryEntries
        } else {
            historyEntries = allHistoryEntries.filter { entry in
                entry.title.localizedCaseInsensitiveContains(query)
                    || store.loadHistory(entry).localizedCaseInsensitiveContains(query)
            }
        }

        tableView.reloadData()

        if selectFirst, !historyEntries.isEmpty {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        } else if historyEntries.isEmpty {
            previewTextView.string = ""
            loadButton.isEnabled = false
            deleteButton.isEnabled = false
        } else if tableView.selectedRow >= historyEntries.count {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        }
    }

    private func updateSelectedHistoryPreview() {
        guard let entry = selectedHistoryEntry() else {
            previewTextView.string = ""
            loadButton.isEnabled = false
            deleteButton.isEnabled = false
            return
        }

        previewTextView.string = store.loadHistory(entry)
        loadButton.isEnabled = true
        deleteButton.isEnabled = true
    }

    private func setInitialHistorySplitIfNeeded() {
        guard !didSetInitialHistorySplit else { return }
        didSetInitialHistorySplit = true

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let availableHeight = self.historySplitView.bounds.height
            guard availableHeight > 260 else { return }

            let listHeight = min(max(availableHeight * 0.36, 130), availableHeight - 150)
            self.historySplitView.setPosition(listHeight, ofDividerAt: 0)
        }
    }

    private func selectedHistoryEntry() -> HistoryEntry? {
        let row = tableView.selectedRow
        guard row >= 0, row < historyEntries.count else { return nil }
        return historyEntries[row]
    }

    private func updateSaveButton() {
        saveButton.isEnabled = !currentTextView.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func loadCurrentIfNeeded() {
        guard !didLoadCurrent else { return }
        didLoadCurrent = true
        currentTextView.string = store.loadCurrent()
        updateSaveButton()
    }

    private func defaultFrame() -> NSRect {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width: CGFloat = 460
        let height = min(screenFrame.height - 80, 700)
        return NSRect(
            x: screenFrame.maxX - width - 18,
            y: screenFrame.midY - height / 2,
            width: width,
            height: height
        )
    }

    private func restoredFrame() -> NSRect? {
        guard let frameString = UserDefaults.standard.string(forKey: AppConfig.frameDefaultsKey) else {
            return nil
        }
        let frame = NSRectFromString(frameString)
        guard frame.width > 100 && frame.height > 100 else { return nil }

        return NSRect(
            x: frame.origin.x,
            y: frame.origin.y,
            width: max(frame.width, 460),
            height: max(frame.height, 420)
        )
    }

    private func saveFrame() {
        UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: AppConfig.frameDefaultsKey)
    }

    private func showError(_ message: String, details: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = details
        alert.alertStyle = .warning
        alert.runModal()
    }
}

final class PanelSectionView: NSView {
    private let fillColor: NSColor

    init(fillColor: NSColor) {
        self.fillColor = fillColor
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.masksToBounds = true
        updateColors()
    }

    required init?(coder: NSCoder) {
        fillColor = .controlBackgroundColor
        super.init(coder: coder)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.masksToBounds = true
        updateColors()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColors()
    }

    private func updateColors() {
        layer?.backgroundColor = fillColor.cgColor
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.borderWidth = 1
    }
}

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command),
              let key = event.charactersIgnoringModifiers?.lowercased()
        else {
            return super.performKeyEquivalent(with: event)
        }

        let selector: Selector?
        switch key {
        case "a":
            selector = #selector(NSText.selectAll(_:))
        case "c":
            selector = #selector(NSText.copy(_:))
        case "v":
            selector = #selector(NSText.paste(_:))
        case "x":
            selector = #selector(NSText.cut(_:))
        case "z":
            selector = flags.contains(.shift) ? Selector(("redo:")) : Selector(("undo:"))
        default:
            selector = nil
        }

        if let selector, NSApp.sendAction(selector, to: nil, from: self) {
            return true
        }

        return super.performKeyEquivalent(with: event)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
