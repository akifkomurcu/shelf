//
//  MenuBarMonitor.swift
//  shelf
//
//  ⌘+Drag ile menü çubuğundan kaldırılan ikonları gerçek zamanlı algılar.
//  AXUIElementCopyElementAtPosition ile tıklanan ikonu tanır,
//  mouseUp pozisyonuna bakarak sürükleme mi tıklama mı ayırt eder.
//

import AppKit
import ApplicationServices

class MenuBarMonitor {
    
    /// İkon menü çubuğundan kaldırıldığında çağrılır: (bundleID, displayName)
    var onItemCaptured: ((String, String) -> Void)?
    
    private var mouseDownMonitor: Any?
    private var mouseUpMonitor: Any?
    private var pendingCapture: (bundleID: String, name: String)?
    private var dragStartPosition: NSPoint?
    
    func start() {
        guard AXIsProcessTrusted() else {
            print("[Shelf Monitor] ⚠️ Erişilebilirlik izni yok")
            // İzin iste
            let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true] as CFDictionary
            AXIsProcessTrustedWithOptions(options)
            return
        }
        
        mouseDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            if event.modifierFlags.contains(.command) {
                self?.handleCommandMouseDown()
            }
        }
        
        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            self?.handleMouseUp()
        }
        
        print("[Shelf Monitor] ✅ ⌘+Drag izleme başladı")
    }
    
    func stop() {
        if let m = mouseDownMonitor { NSEvent.removeMonitor(m) }
        if let m = mouseUpMonitor { NSEvent.removeMonitor(m) }
        mouseDownMonitor = nil
        mouseUpMonitor = nil
    }
    
    // MARK: - Event Handling
    
    private func handleCommandMouseDown() {
        let mouseLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.main else { return }
        
        // Tıklama menü çubuğu alanında mı? (Ekranın en üst ~35px)
        guard mouseLocation.y >= screen.frame.maxY - 35 else { return }
        
        // Başlangıç pozisyonunu kaydet
        dragStartPosition = mouseLocation
        
        // AX ile tıklanan ikonu tanı
        let axX = Float(mouseLocation.x)
        let axY = Float(screen.frame.maxY - mouseLocation.y) // AX: sol-üst orijin
        
        let systemWide = AXUIElementCreateSystemWide()
        var elementRef: AXUIElement?
        
        guard AXUIElementCopyElementAtPosition(systemWide, axX, axY, &elementRef) == .success,
              let element = elementRef else {
            return
        }
        
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        
        guard pid > 0,
              let app = NSRunningApplication(processIdentifier: pid),
              let bundleID = app.bundleIdentifier,
              bundleID != Bundle.main.bundleIdentifier else { return }
        
        // İsim: AX Description > Title > App Name
        let desc = axString(element, kAXDescriptionAttribute as CFString) ?? ""
        let title = axString(element, kAXTitleAttribute as CFString) ?? ""
        let name = !desc.isEmpty ? desc : (!title.isEmpty ? title : (app.localizedName ?? "Unknown"))
        
        pendingCapture = (bundleID: bundleID, name: name)
        print("[Shelf Monitor] ⌘+Click: \(name) (\(bundleID))")
    }
    
    private func handleMouseUp() {
        guard let captured = pendingCapture,
              let startPos = dragStartPosition else {
            pendingCapture = nil
            dragStartPosition = nil
            return
        }
        
        let endPos = NSEvent.mouseLocation
        guard let screen = NSScreen.main else {
            pendingCapture = nil
            dragStartPosition = nil
            return
        }
        
        // Sürükleme kontrolü:
        // 1. Mouse menü çubuğunun altına indi mi? (en az 40px aşağısı)
        // 2. Mouse en az 20px aşağı hareket etti mi?
        let menuBarBottom = screen.frame.maxY - 45
        let draggedDownAmount = startPos.y - endPos.y
        
        if endPos.y < menuBarBottom && draggedDownAmount > 20 {
            // ✅ İkon menü çubuğundan aşağı sürüklendi = kaldırılmak istendi!
            print("[Shelf Monitor] ✅ SÜRÜKLEME ALGILANDI: \(captured.name) → Shelf'e ekleniyor")
            onItemCaptured?(captured.bundleID, captured.name)
        } else {
            // Sadece tıklama veya menü çubuğu içinde taşıma
            print("[Shelf Monitor] — \(captured.name): tıklama (drag=\(Int(draggedDownAmount))px)")
        }
        
        pendingCapture = nil
        dragStartPosition = nil
    }
    
    // MARK: - AX Helper
    
    private func axString(_ element: AXUIElement, _ attr: CFString) -> String? {
        var ref: AnyObject?
        AXUIElementCopyAttributeValue(element, attr, &ref)
        return ref as? String
    }
}
