import SwiftUI

@main
struct CoffeeApp: App {
    @State private var caffeine = Caffeine()
    /// Shows the live counter and the last session time. Saved between launches.
    @AppStorage("showTimers") private var showTimers = true

    var body: some Scene {
        MenuBarExtra {
            Button(caffeine.isActive ? "Deactivate" : "Activate") {
                caffeine.toggle()
            }
            if showTimers, !caffeine.isActive, let duration = caffeine.lastDuration {
                Text("Last session: \(Caffeine.format(duration))")
            }
            Divider()
            Toggle("Show Timers", isOn: $showTimers)
            Divider()
            Button("Quit") {
                caffeine.stop()
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            HStack(spacing: 4) {
                Image(nsImage: caffeine.isActive ? MenuIcon.active : MenuIcon.inactive)
                if showTimers, caffeine.isActive {
                    // Minutes only, so the menu bar doesn't tick every second.
                    Text(Caffeine.format(caffeine.elapsed, seconds: false))
                        .monospacedDigit()
                }
            }
        }
    }
}

/// Menu bar icon: the same cup and saucer in both states, same canvas size.
/// Inactive is the outline cup; active is the filled cup with steam on top.
enum MenuIcon {
    static let inactive = make(active: false)
    static let active = make(active: true)

    private static func make(active: Bool) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        let cup = NSImage(systemSymbolName: active ? "cup.and.saucer.fill" : "cup.and.saucer",
                          accessibilityDescription: nil)!.withSymbolConfiguration(config)!
        let steamHeight: CGFloat = 4
        let size = NSSize(width: cup.size.width, height: cup.size.height + steamHeight * 2) // equal space below keeps the cup centered

        let image = NSImage(size: size, flipped: false) { _ in
            cup.draw(in: NSRect(origin: NSPoint(x: 0, y: steamHeight), size: cup.size))
            if active {
                NSColor.black.setStroke()
                for x: CGFloat in [0.36, 0.48, 0.60] {
                    let cx = cup.size.width * x
                    let y0 = steamHeight + cup.size.height - 1
                    let wisp = NSBezierPath()
                    wisp.lineWidth = 1.1
                    wisp.lineCapStyle = .round
                    wisp.move(to: NSPoint(x: cx, y: y0))
                    wisp.curve(to: NSPoint(x: cx, y: y0 + steamHeight),
                               controlPoint1: NSPoint(x: cx - 1.2, y: y0 + steamHeight * 0.35),
                               controlPoint2: NSPoint(x: cx + 1.2, y: y0 + steamHeight * 0.65))
                    wisp.stroke()
                }
            }
            return true
        }
        image.isTemplate = true // adapts to light/dark menu bar
        return image
    }
}

@MainActor
@Observable
final class Caffeine {
    private(set) var isActive = false
    /// How long the last session stayed on (wall-clock time, sleep included).
    private(set) var lastDuration: TimeInterval?
    /// Time on in the current session, refreshed every second while active.
    private(set) var elapsed: TimeInterval = 0
    private var process: Process?
    private var startedAt: Date?
    private var timer: Timer?

    func toggle() {
        isActive ? stop() : start()
    }

    func start() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        // -w: caffeinate also exits if this app dies, so it never stays orphaned.
        p.arguments = ["-d", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        p.terminationHandler = { [weak self] ended in
            Task { @MainActor in
                guard let self, self.process === ended else { return }
                self.finish()
            }
        }
        do {
            try p.run()
            process = p
            startedAt = Date()
            elapsed = 0
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tick() }
            }
            isActive = true
        } catch {
            NSLog("Coffee: failed to start caffeinate: \(error)")
        }
    }

    func stop() {
        process?.terminate()
        finish()
    }

    private func tick() {
        if let startedAt {
            elapsed = Date().timeIntervalSince(startedAt)
        }
    }

    private func finish() {
        timer?.invalidate()
        timer = nil
        if let startedAt {
            lastDuration = Date().timeIntervalSince(startedAt)
        }
        startedAt = nil
        process = nil
        isActive = false
    }

    /// e.g. "45s", "12m 5s", "1h 23m"; without seconds: "0m", "12m", "1h 23m"
    static func format(_ duration: TimeInterval, seconds: Bool = true) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = seconds ? [.hour, .minute, .second] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: duration) ?? ""
    }
}
