//
//  shelfApp.swift
//  shelf
//
//  Created by KOMURCU on 10.02.2026.
//

import SwiftUI

@main
struct shelfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Pencere yok — uygulama sadece menü çubuğunda yaşar
        Settings {
            EmptyView()
        }
    }
}
