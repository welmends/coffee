import SwiftUI

@main
struct CoffeeApp: App {
    @State private var caffeine = Caffeine()

    var body: some Scene {
        MenuBarExtra {
            Button(caffeine.isActive ? "Deactivate" : "Activate") {
                caffeine.toggle()
            }
            Divider()
            Button("Quit") {
                caffeine.stop()
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(nsImage: caffeine.isActive ? MenuIcon.active : MenuIcon.inactive)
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
    private var process: Process?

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
                self.process = nil
                self.isActive = false
            }
        }
        do {
            try p.run()
            process = p
            isActive = true
        } catch {
            NSLog("Coffee: failed to start caffeinate: \(error)")
        }
    }

    func stop() {
        process?.terminate()
        process = nil
        isActive = false
    }
}
