import AppKit
import SwiftUI

/// Manages the menu bar status item and popover with sunlight stats.
final class MenuBarController: NSObject, NSWindowDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private let sunlightService = SunlightService()
    private var resignActiveObserver: NSObjectProtocol?

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let statusItem = statusItem, let button = statusItem.button else { return }

        button.image = NSImage(systemSymbolName: "sun.max.fill", accessibilityDescription: "Sunlight Tracker")
        button.image?.isTemplate = true
        button.target = self
        button.action = #selector(togglePopover)

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit Sunlight Tracker", action: #selector(quit), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        button.menu = menu

        resignActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: NSApp,
            queue: .main
        ) { [weak self] _ in
            self?.closePopover()
        }
    }

    deinit {
        if let observer = resignActiveObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    @objc private func togglePopover() {
        if popover?.isShown == true {
            closePopover()
        } else {
            showPopover()
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showPopover() {
        guard let button = statusItem?.button else { return }

        sunlightService.refresh()

        let contentView = StatsView(service: sunlightService)
            .environment(\.colorScheme, .dark)

        let hosting = NSHostingView(rootView: contentView)
        hosting.frame = NSRect(x: 0, y: 0, width: 280, height: 340)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor

        if popover == nil {
            let pop = NSPopover()
            pop.contentSize = NSSize(width: 280, height: 340)
            pop.behavior = .transient
            pop.animates = true
            pop.contentViewController = NSViewController()
            pop.contentViewController?.view = hosting
            pop.contentViewController?.view.wantsLayer = true
            pop.delegate = self
            popover = pop
        } else {
            popover?.contentViewController?.view = hosting
        }

        popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        if let window = popover?.contentViewController?.view.window {
            window.isOpaque = false
            window.backgroundColor = .clear
        }
    }

    private func closePopover() {
        popover?.performClose(nil)
    }
}

extension MenuBarController: NSPopoverDelegate {
    func popoverDidShow(_ notification: Notification) {
        if let window = popover?.contentViewController?.view.window {
            window.isOpaque = false
            window.backgroundColor = .clear
        }
        // Activate the app so we receive didResignActive when user clicks outside (desktop, other app).
        NSApp.activate(ignoringOtherApps: true)
    }
}
