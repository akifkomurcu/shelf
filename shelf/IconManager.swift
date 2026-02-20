//
//  IconManager.swift
//  shelf
//
//  Created by KOMURCU on 11.02.2026.
//
//  Mantık: Menü çubuğunu periyodik tara.
//  Bir uygulama menü çubuğundan kaybolursa (⌘+Sürükle ile kaldırılmış)
//  otomatik olarak Shelf paneline ekle.
//  Kullanıcı panelden geri koyarsa veya uygulama kendi geri gelirse, panelden çıkar.

import AppKit
import Combine

struct ShelfItem: Identifiable {
    var id: String { bundleID }
    let bundleID: String
    let appName: String
    let icon: NSImage?
}

class IconManager: ObservableObject {
    @Published var shelfItems: [ShelfItem] = []
    
    // Persistence Keys
    private let knownAppsKey  = "shelf_known_v3"   // [bundleID: appName] — menü çubuğunda gördüklerimiz
    private let shelfAppsKey  = "shelf_items_v3"   // [bundleID: appName] — panelde gösterilecekler
    
    private var scanTimer: Timer?
    
    // Bunları taramadan hariç tut (sistem işlemleri)
    private let excludedBundleIDs: Set<String> = [
        "com.apple.controlcenter",
        "com.apple.systemuiserver",
        "com.apple.Spotlight",
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.loginwindow",
        "com.apple.notificationcenterui",
        "com.apple.WindowManager",
        "com.apple.Safari.SandboxBroker"
    ]
    
    private let excludedOwnerNames: Set<String> = [
        "Window Server", "Dock", "Finder", "Spotlight",
        "loginwindow", "Notification Center", "Wallpaper"
    ]
    
    init() {
        loadShelfItems()
        startScanning()
    }
    
    deinit {
        scanTimer?.invalidate()
    }
    
    // MARK: - Alias (StatusBarController uyumluluğu)
    func refreshIcons() { scan() }
    
    // MARK: - Persistence Helpers
    
    private func getKnownApps() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: knownAppsKey) as? [String: String] ?? [:]
    }
    private func saveKnownApps(_ apps: [String: String]) {
        UserDefaults.standard.set(apps, forKey: knownAppsKey)
    }
    private func getShelfApps() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: shelfAppsKey) as? [String: String] ?? [:]
    }
    private func saveShelfApps(_ apps: [String: String]) {
        UserDefaults.standard.set(apps, forKey: shelfAppsKey)
    }
    
    private func loadShelfItems() {
        let shelf = getShelfApps()
        var items: [ShelfItem] = []
        for (bundleID, name) in shelf {
            let icon = appIcon(for: bundleID)
            items.append(ShelfItem(bundleID: bundleID, appName: name, icon: icon))
        }
        items.sort { $0.appName.localizedCaseInsensitiveCompare($1.appName) == .orderedAscending }
        DispatchQueue.main.async {
            self.shelfItems = items
        }
    }
    
    private func appIcon(for bundleID: String) -> NSImage? {
        // Önce çalışan uygulamadan dene
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            return app.icon
        }
        // Yoksa yüklü uygulamadan al
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return nil
    }
    
    // MARK: - Scanning Logic
    
    private func startScanning() {
        // Her 5 saniyede bir tara
        scanTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.scan()
        }
        // İlk taramayı 2 saniye sonra yap (uygulama yerleşsin)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.scan()
        }
    }
    
    func scan() {
        let currentMenuBarApps = detectMenuBarApps() // [bundleID: appName]
        var knownApps = getKnownApps()
        var shelf = getShelfApps()
        var changed = false
        
        // 1. KAYIP TESPİTİ: Daha önce menü çubuğundaydı, şimdi yok = kaldırılmış!
        for (bundleID, name) in knownApps {
            // Uygulama hala çalışıyor mu kontrol et
            let isRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
            
            if isRunning
                && !currentMenuBarApps.keys.contains(bundleID)
                && !shelf.keys.contains(bundleID) {
                // Uygulama çalışıyor AMA menü çubuğunda ikonu yok → Kaldırılmış!
                shelf[bundleID] = name
                changed = true
            }
        }
        
        // 2. GERİ DÖNÜŞ TESPİTİ: Paneldeydi ama menü çubuğuna geri gelmiş
        for bundleID in Array(shelf.keys) {
            if currentMenuBarApps.keys.contains(bundleID) {
                shelf.removeValue(forKey: bundleID)
                changed = true
            }
        }
        
        // 3. BASELİNE GÜNCELLE: Yeni gelen uygulamaları kaydet
        for (bundleID, name) in currentMenuBarApps {
            if knownApps[bundleID] == nil {
                knownApps[bundleID] = name
            }
        }
        
        saveKnownApps(knownApps)
        
        if changed {
            saveShelfApps(shelf)
            loadShelfItems()
        }
    }
    
    private func detectMenuBarApps() -> [String: String] {
        guard let windowList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else { return [:] }
        
        let myPID = NSRunningApplication.current.processIdentifier
        var result: [String: String] = [:]
        
        for window in windowList {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let y = (bounds["Y"] as? NSNumber)?.doubleValue,
                  let h = (bounds["Height"] as? NSNumber)?.doubleValue else { continue }
            
            // Sadece menü çubuğu alanı (Y ~ 0, Height küçük)
            guard y <= 5, h > 0, h <= 50 else { continue }
            
            let pid = (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
            let ownerName = window[kCGWindowOwnerName as String] as? String ?? ""
            
            guard pid > 0, pid != myPID, !excludedOwnerNames.contains(ownerName) else { continue }
            
            guard let app = NSRunningApplication(processIdentifier: pid),
                  let bundleID = app.bundleIdentifier else { continue }
            
            guard !excludedBundleIDs.contains(bundleID) else { continue }
            guard bundleID != Bundle.main.bundleIdentifier else { continue }
            
            let name = app.localizedName ?? ownerName
            result[bundleID] = name
        }
        
        return result
    }
    
    // MARK: - Kullanıcı Aksiyonları
    
    /// Panelden kaldır (ve baseline'dan da sil ki tekrar otomatik eklemesin)
    func removeFromShelf(bundleID: String) {
        var shelf = getShelfApps()
        shelf.removeValue(forKey: bundleID)
        saveShelfApps(shelf)
        
        var known = getKnownApps()
        known.removeValue(forKey: bundleID)
        saveKnownApps(known)
        
        loadShelfItems()
    }
    
    /// Uygulamayı aktifleştir (panelden tıklanınca)
    func activateApp(bundleID: String) {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            app.activate()
        } else {
            // Uygulama çalışmıyorsa aç
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
                NSWorkspace.shared.openApplication(at: url, configuration: .init())
            }
        }
    }
}
