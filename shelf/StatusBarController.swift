//
//  StatusBarController.swift
//  shelf
//
//  Created by KOMURCU on 10.02.2026.
//

import AppKit
import SwiftUI
import Combine

class StatusBarController: NSObject, ObservableObject, NSPopoverDelegate {

    // MARK: - Status Items
    private var toggleItem: NSStatusItem!
    private var popover: NSPopover!

    // MARK: - State
    @Published var autoHideEnabled: Bool {
        didSet { UserDefaults.standard.set(autoHideEnabled, forKey: "shelf_autoHide") }
    }

    // İkon Yöneticisi
    @Published var iconManager = IconManager()

    // MARK: - Init
    override init() {
        autoHideEnabled = UserDefaults.standard.object(forKey: "shelf_autoHide") as? Bool ?? false

        super.init()

        setupToggle()
        setupPopover()
    }

    // MARK: - Setup
    private func setupToggle() {
        toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        toggleItem.autosaveName = "ShelfToggle"

        if let button = toggleItem.button {
            button.image = NSImage(
                systemSymbolName: "square.grid.2x2",
                accessibilityDescription: "Shelf"
            )?.withSymbolConfiguration(.init(pointSize: 14, weight: .medium))

            button.action = #selector(toggleClicked(_:))
            button.target = self
        }
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 300, height: 0)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        let view = MenuBarView(controller: self)
        let hostingController = NSHostingController(rootView: view)
        hostingController.view.setFrameSize(NSSize(width: 300, height: 1))
        popover.contentViewController = hostingController
    }

    // MARK: - Actions
    @objc private func toggleClicked(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            // Her açılışta tara
            iconManager.refreshIcons()
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    // MARK: - NSPopoverDelegate
    func popoverDidClose(_ notification: Notification) {
        // Popover kapandığında bir şey yapmaya gerek yok
    }
}
