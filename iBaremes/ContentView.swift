import SwiftUI

enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case home, bareme, average, target, scan, teacher, history, settings
    var id: Self { self }

    var title: String {
        switch self {
        case .home: return "Home"
        case .bareme: return "Grade table"
        case .average: return "Average"
        case .target: return "Target"
        case .scan: return "Scan"
        case .teacher: return "Class tools"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }

    func title(_ settings: AppSettings) -> String {
        settings.t(title)
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .bareme: return "tablecells"
        case .average: return "equal"
        case .target: return "target"
        case .scan: return "doc.viewfinder"
        case .teacher: return "person.3"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape"
        }
    }

    static func visible(for role: AppRole) -> [AppSection] {
        var sections: [AppSection] = [.home, .bareme, .average, .target, .scan]
        if role == .teacher { sections.append(.teacher) }
        sections.append(contentsOf: [.history, .settings])
        return sections
    }

    static func tabs(for role: AppRole) -> [AppSection] {
        [.home, .bareme, .average, .target, .settings]
    }
}

struct ContentView: View {
    @StateObject private var settings = AppSettings()
    @StateObject private var calculator = CalculatorViewModel()
    @StateObject private var history = HistoryStore()

    @State private var selection: AppSection? = .home
    @State private var sheetSection: AppSection?
    @State private var pendingTarget: TargetSnapshot?
    @State private var restoreID = UUID()
    @State private var startupProblem: String?
    @AppStorage("iBaremes.completedSetup") private var completedSetup = false
    @State private var reveal: CGFloat = 1
    /// Sidebar on a big canvas, tabs on a phone or a narrow window. Width alone is
    /// not enough: a phone in landscape is wide but far too short for a sidebar.
    @State private var isWide = UIDevice.current.userInterfaceIdiom == .pad
    /// Duo open: a phone on a wide, short canvas. iPad is wide and tall, a phone
    /// in landscape is too short to count as wide at all.
    @State private var isDuo = false

    var body: some View {
        ZStack {
            Group {
                if isWide {
                    splitLayout
                } else {
                    tabLayout
                }
            }
            .modifier(AssemblyReveal(progress: completedSetup ? reveal : 0))
            .allowsHitTesting(completedSetup)

            if completedSetup && reveal < 1 {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(Brand.accent)
                        .frame(height: 1.5)
                        .offset(y: max(proxy.size.height * reveal - 1.5, 0))
                }
                .opacity(reveal > 0.02 ? 0.55 : 0)
                .allowsHitTesting(false)
                .ignoresSafeArea()
                .zIndex(0.5)
            }

            if !completedSetup {
                OnboardingView(settings: settings, onFinish: finishOnboarding)
                    .transition(.asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .scale(scale: 1.04))
                    ))
                    .zIndex(1)
            }
        }
        .preferredColorScheme(settings.values.theme.colorScheme)
        .environment(\.locale, settings.locale)
        .environment(\.isWideLayout, isWide)
        .environment(\.isDuoLayout, isDuo)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            let wide = size.width >= 700 && size.height >= 560
            if wide != isWide { isWide = wide }
            let duo = UIDevice.current.userInterfaceIdiom == .phone && wide && size.width > size.height
            if duo != isDuo { isDuo = duo }
        }
        .tint(Brand.accent)
        .onAppear(perform: handleLaunch)
        .alert(settings.t("History problem"), isPresented: Binding(
            get: { startupProblem != nil || history.errorMessage != nil },
            set: { if !$0 { startupProblem = nil; history.errorMessage = nil } }
        )) {
            Button(settings.t("OK"), role: .cancel) { startupProblem = nil; history.errorMessage = nil }
        } message: {
            Text(settings.localizedIssue(startupProblem ?? history.errorMessage))
        }
    }

    private func finishOnboarding() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        reveal = 0
        withAnimation(.easeIn(duration: 0.26)) {
            completedSetup = true
        }
        withAnimation(.timingCurve(0.25, 0.9, 0.2, 1, duration: 0.58).delay(0.30)) {
            reveal = 1
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        startTourNavigation()
    }

    private func startTourNavigation() {
        #if DEBUG
        guard ProcessInfo.processInfo.environment["IBAREMES_TOUR"] == "1" else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            selection = .average
            try? await Task.sleep(nanoseconds: 5_500_000_000)
            selection = .target
            try? await Task.sleep(nanoseconds: 5_500_000_000)
            selection = .home
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            selection = .settings
        }
        #endif
    }

    private func handleLaunch() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["IBAREMES_TOUR"] == "1" {
            seedDemoRows()
        }
        if ProcessInfo.processInfo.environment["IBAREMES_ONBOARDING"] == "1" {
            completedSetup = false
        }
        if let raw = ProcessInfo.processInfo.environment["IBAREMES_START"],
           let section = AppSection(rawValue: raw) {
            if ProcessInfo.processInfo.environment["IBAREMES_ROLE"] == "teacher" {
                settings.values.role = .teacher
            }
            if let language = ProcessInfo.processInfo.environment["IBAREMES_LANGUAGE"],
               let parsed = AppLanguage(rawValue: language) {
                settings.values.language = parsed
            }
            if ProcessInfo.processInfo.environment["IBAREMES_DEMO"] == "1" {
                seedDemoRows()
            }
            completedSetup = true
            selection = section
            return
        }
        #endif
    }

    #if DEBUG
    private func seedDemoRows() {
        guard calculator.rows.count == 1, calculator.rows[0].grade.isEmpty else { return }
        let kinds = Array(settings.values.assessments.prefix(3))
        let grades = ["6", "5.5", "5"]
        guard kinds.count == grades.count else { return }
        var rows: [GradeRow] = []
        for (index, kind) in kinds.enumerated() {
            rows.append(GradeRow(assessmentID: kind.id, grade: grades[index], coefficient: settings.inputString(kind.coefficient)))
        }
        calculator.rows = rows
    }
    #endif

    private var tabLayout: some View {
        TabView(selection: Binding(
            get: { selection ?? .home },
            set: { selection = $0 }
        )) {
            ForEach(AppSection.tabs(for: settings.values.role)) { section in
                NavigationStack {
                    detail(for: section)
                }
                .tabItem { Label(section.title(settings), systemImage: section.systemImage) }
                .tag(section)
            }
        }
        .sheet(item: $sheetSection) { section in
            NavigationStack {
                detail(for: section)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(settings.t("Done")) { sheetSection = nil }
                        }
                    }
            }
        }
    }

    private var splitLayout: some View {
        NavigationSplitView {
            Group {
                if isDuo {
                    SidebarView(settings: settings, selection: $selection, historyCount: history.records.count)
                        .navigationSplitViewColumnWidth(min: 88, ideal: 96, max: 108)
                } else {
                    SidebarView(settings: settings, selection: $selection, historyCount: history.records.count)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        } detail: {
            NavigationStack {
                detail(for: selection ?? .home)
            }
        }
    }

    @ViewBuilder
    private func detail(for section: AppSection) -> some View {
        switch section {
        case .home:
            HomeView(settings: settings, calculator: calculator, onNavigate: navigate)
        case .bareme:
            GradeTableView(settings: settings)
        case .average:
            AverageCalculatorView(
                model: calculator,
                settings: settings,
                onScan: { navigate(to: .scan) },
                onSave: saveAverage
            )
        case .target:
            TargetCalculatorView(settings: settings, restore: $pendingTarget, onSave: saveTarget)
                .id(restoreID)
        case .scan:
            OCRImportView(settings: settings, onImport: importScanned)
        case .teacher:
            TeacherToolsView(settings: settings)
        case .history:
            HistoryView(
                store: history,
                settings: settings,
                dateStyle: historyDateStyle,
                locale: settings.locale,
                onOpen: open
            )
        case .settings:
            SettingsView(
                settings: settings,
                onClearHistory: { history.clear() },
                onResetAll: resetAll
            )
        }
    }

    private var historyDateStyle: DateFormatter.Style {
        switch settings.values.date {
        case .system: return .medium
        case .short: return .short
        case .long: return .long
        }
    }

    private func navigate(to section: AppSection) {
        if !isWide, section == .scan || section == .teacher {
            sheetSection = section
        } else {
            selection = section
        }
    }

    private func saveAverage(_ snapshot: AverageSnapshot, summary: String) {
        guard let data = try? JSONEncoder().encode(snapshot) else {
            startupProblem = "This calculation could not be prepared for saving."
            return
        }
        history.save(HistoryRecord(title: settings.t("Average"), kind: "average", payload: data, summary: summary))
    }

    private func saveTarget(_ snapshot: TargetSnapshot, summary: String) {
        guard let data = try? JSONEncoder().encode(snapshot) else {
            startupProblem = "This target plan could not be prepared for saving."
            return
        }
        history.save(HistoryRecord(title: settings.t("Target plan"), kind: "target", payload: data, summary: summary))
    }

    private func open(_ record: HistoryRecord) {
        switch record.kind {
        case "target":
            guard let snapshot = try? JSONDecoder().decode(TargetSnapshot.self, from: record.payload) else {
                startupProblem = "This saved target plan could not be opened."
                return
            }
            pendingTarget = snapshot
            restoreID = UUID()
            sheetSection = nil
            selection = .target
        default:
            guard let snapshot = try? JSONDecoder().decode(AverageSnapshot.self, from: record.payload) else {
                startupProblem = "This saved calculation could not be opened."
                return
            }
            if snapshot.preferences.isValid { settings.values = snapshot.preferences }
            calculator.rows = snapshot.rows.isEmpty ? [GradeRow()] : snapshot.rows
            sheetSection = nil
            selection = .average
        }
    }

    private func importScanned(_ scanned: [ScannedGrade]) {
        calculator.rows.removeAll {
            $0.grade.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.assessmentID == nil
        }
        for item in scanned {
            let kind = settings.values.assessments.first {
                $0.name.compare(item.typeName, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            }
            calculator.rows.append(GradeRow(assessmentID: kind?.id, grade: item.gradeText, coefficient: item.coefficientText))
        }
        if calculator.rows.isEmpty { calculator.rows = [GradeRow()] }
        sheetSection = nil
        selection = .average
    }

    private func resetAll() {
        settings.values = AppPreferences()
        history.clear()
        calculator.reset()
        selection = .home
        reveal = 0
        withAnimation(.easeInOut(duration: 0.32)) {
            completedSetup = false
        }
    }
}

/// Paints the app downward from the top edge so it looks assembled rather than faded in.
private struct AssemblyReveal: ViewModifier {
    var progress: CGFloat

    func body(content: Content) -> some View {
        content
            .offset(y: (1 - progress) * 14)
            .mask(alignment: .top) {
                Rectangle()
                    .scaleEffect(y: max(progress, 0.0001), anchor: .top)
            }
    }
}
