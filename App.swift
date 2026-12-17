import SwiftUI
import AppKit
import ServiceManagement

func fetch() -> Limits? {
    let home = NSHomeDirectory()
    let paths = ["\(home)/.hermes/hermes-agent/.hermes/bin", "\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
    guard let dir = paths.first(where: { FileManager.default.isExecutableFile(atPath: $0 + "/hermes") }) else { return nil }
    let task = Process()
    task.executableURL = URL(fileURLWithPath: dir + "/hermes")
    task.environment = ProcessInfo.processInfo.environment.merging(["PATH": paths.joined(separator: ":")]) { _, new in new }
    task.currentDirectoryURL = URL(fileURLWithPath: home)
    task.arguments = ["usage", "--json"]
    guard let data = runBounded(task, timeout: 25) else { return nil }
    return try? Limits(data)
}

@MainActor final class Monitor: ObservableObject {
    @Published var limits: Limits?
    @Published var busy = false
    @Published var failed = false
    @Published var updated: Date?
    @Published var compact = UserDefaults.standard.bool(forKey: "compact") {
        didSet { UserDefaults.standard.set(compact, forKey: "compact") }
    }
    var title: String {
        guard let q = limits else { return failed ? "ϟ — !" : "ϟ …" }
        let warning = failed ? "! " : min(q.session.left,q.week.left) <= 10 ? "↓ " : ""
        return warning + (compact ? "ϟ \(q.session.left)%" : q.title)
    }
    private var timer: Timer?
    init() {
        timer = Timer.scheduledTimer(withTimeInterval: 180, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
        refresh()
    }
    @objc private func woke(_ notification: Notification) { refresh() }
    func refresh() {
        guard !busy else { return }
        busy = true
        Task {
            let result = await Task.detached(priority: .utility) { fetch() }.value
            if let result { limits = result; updated = Date() }
            failed = result == nil
            busy = false
            if CommandLine.arguments.contains("--check") {
                FileHandle.standardOutput.write(Data((title + "\n").utf8))
            }
        }
    }
}

struct Meter: View {
    let name: String
    let value: Window
    let accent: Color
    var color: Color { value.left <= 5 ? .red : value.left <= 20 ? .orange : accent }
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(name).font(.headline)
                Spacer()
                Text("\(value.left)%").font(.system(size: 21, weight: .bold, design: .rounded)).foregroundStyle(color)
            }
            GeometryReader { geo in
                Capsule().fill(.white.opacity(0.1)).overlay(alignment: .leading) {
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(value.left) / 100)
                }
            }.frame(height: 6)
            if let reset = value.reset {
                TimelineView(.periodic(from: .now, by: 30)) { tick in
                    let m = max(0, Int(ceil(reset.timeIntervalSince(tick.date)/60)))
                    let days = m >= 1440 ? "\(m/1440)д " : ""
                    HStack {
                        Text(m == 0 ? "Ждём обновления" : "Через \(days)\(m/60%24)ч \(m%60)м")
                        Spacer()
                        Text(reset.formatted(.dateTime.day().month().hour().minute()))
                    }.font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct Panel: View {
    @ObservedObject var monitor: Monitor
    @State var login = SMAppService.mainApp.status == .enabled
    @State var loginError = false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("CODEX  /  ОСТАТОК").tracking(1.3).font(.caption.bold()).foregroundStyle(.cyan)
                Spacer()
                Text(monitor.limits?.plan ?? "—").font(.caption.bold()).padding(.horizontal, 9).padding(.vertical, 4).background(.white.opacity(0.1), in: Capsule())
            }
            if monitor.failed {
                Text("Нет свежих данных. Проверьте hermes usage --json").foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            if let q = monitor.limits {
                Meter(name: "ϟ  Сессия · 5 ч", value: q.session, accent: .cyan)
                Meter(name: "◇  Неделя", value: q.week, accent: .yellow)
            }
            Divider()
            Toggle("Только сессия в строке меню", isOn: $monitor.compact)
            Toggle("Запускать при входе", isOn: Binding(get: { login }, set: { enabled in
                do {
                    if enabled { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                    loginError = false
                } catch { loginError = true }
                login = SMAppService.mainApp.status == .enabled
                if login != enabled { loginError = true }
            }))
            if loginError { Button("Проверить объекты входа") { SMAppService.openSystemSettingsLoginItems() } }
            HStack {
                Button { monitor.refresh() } label: { Image(systemName: "arrow.clockwise") }.disabled(monitor.busy).help("Обновить")
                Text(monitor.busy ? "Обновление…" : monitor.updated.map { "Данные на " + $0.formatted(date: .omitted, time: .standard) } ?? "Нет данных").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Выйти") { NSApp.terminate(nil) }
            }
        }.toggleStyle(.switch).controlSize(.small).padding(19).frame(width: 318)
        .background(Color(red: 0.045, green: 0.055, blue: 0.1)).environment(\.colorScheme, .dark)
        .onAppear { login = SMAppService.mainApp.status == .enabled }
    }
}

@main struct UsageApp: App {
    @StateObject var monitor = Monitor()

    var body: some Scene {
        MenuBarExtra {
            Panel(monitor: monitor)
        } label: {
            Text(monitor.title).monospacedDigit()

        }.menuBarExtraStyle(.window)
    }
}
