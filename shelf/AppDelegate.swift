//
//  AppDelegate.swift
//  shelf
//
//  Created by KOMURCU on 10.02.2026.
//

import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarController: StatusBarController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Dock ikonunu gizle — uygulama sadece menü bar'da yaşayacak
        NSApp.setActivationPolicy(.accessory)

        // StatusBarController oluştur
        statusBarController = StatusBarController()
    }
}
