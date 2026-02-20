//
//  MenuBarView.swift
//  shelf
//
//  v4.1: AX tıklama + düzeltilmiş geri koy
//

import SwiftUI

struct MenuBarView: View {
    @ObservedObject var controller: StatusBarController
    @ObservedObject var iconManager: IconManager
    @State private var isAdding = false

    init(controller: StatusBarController) {
        self.controller = controller
        self.iconManager = controller.iconManager
    }

    let columns = [
        GridItem(.adaptive(minimum: 52, maximum: 64), spacing: 8)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(colors: [.blue, .purple],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text("Shelf").font(.system(size: 15, weight: .bold))
                    Text(isAdding ? "Düzenle" :
                         (iconManager.shelfItems.isEmpty ? "⌘+Sürükle ile ikon ekle" : "\(iconManager.shelfItems.count) ikon"))
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    if !isAdding { iconManager.loadAvailableApps() }
                    isAdding.toggle()
                } label: {
                    Image(systemName: isAdding ? "checkmark.circle.fill" : "plus.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(isAdding ? .green : .blue)
                }.buttonStyle(.plain)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)

            Divider()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Shelf Items
                    if !iconManager.shelfItems.isEmpty {
                        if isAdding {
                            Text("Paneldekiler").font(.caption2).fontWeight(.bold)
                                .foregroundStyle(.secondary).padding(.horizontal, 4)
                        }
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(iconManager.shelfItems) { item in
                                shelfButton(item: item)
                            }
                        }
                    }

                    // "+" Mode
                    if isAdding {
                        Divider()
                        Text("Menü Çubuğundakiler").font(.caption2).fontWeight(.bold)
                            .foregroundStyle(.secondary).padding(.horizontal, 4)

                        if iconManager.availableApps.isEmpty {
                            Text("Tüm uygulamalar zaten panelde.")
                                .font(.caption).foregroundStyle(.tertiary).padding(8)
                        } else {
                            ForEach(iconManager.availableApps) { item in
                                Button {
                                    iconManager.addToShelf(bundleID: item.bundleID, name: item.appName)
                                } label: {
                                    HStack(spacing: 10) {
                                        if let icon = item.icon {
                                            Image(nsImage: icon).resizable().frame(width: 24, height: 24)
                                        } else {
                                            Image(systemName: "app.dashed").frame(width: 24, height: 24)
                                        }
                                        Text(item.appName).font(.system(size: 13))
                                        Spacer()
                                        Image(systemName: "plus.circle.fill").foregroundStyle(.green).font(.system(size: 16))
                                    }
                                    .padding(.horizontal, 8).padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.05)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Empty State
                    if !isAdding && iconManager.shelfItems.isEmpty {
                        emptyState
                    }
                }
                .padding(12)
            }
            .frame(height: isAdding ? 400 : (iconManager.shelfItems.isEmpty ? 220 : min(CGFloat((iconManager.shelfItems.count / 4 + 1)) * 72, 350)))

            Divider()

            HStack {
                Text("v4.1").font(.system(size: 10)).foregroundStyle(.tertiary)
                Spacer()
                Button { NSApp.terminate(nil) } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "power").font(.system(size: 10, weight: .semibold))
                        Text("Çıkış").font(.system(size: 12, weight: .medium))
                    }.foregroundStyle(.red.opacity(0.8))
                }.buttonStyle(.plain)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
        }
        .frame(width: 300)
    }

    // MARK: - Shelf Button
    private func shelfButton(item: ShelfItem) -> some View {
        Button {
            if isAdding {
                // Düzenleme modunda: kaldır
                iconManager.removeFromShelf(key: item.key)
            } else {
                // Normal modda: paneli kapat, sonra menü çubuğu tıklaması
                controller.closePopover()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    iconManager.performMenuBarClick(bundleID: item.bundleID)
                }
            }
        } label: {
            VStack(spacing: 4) {
                if let icon = item.icon {
                    Image(nsImage: icon).resizable().aspectRatio(contentMode: .fit)
                        .frame(width: 32, height: 32)
                } else {
                    Image(systemName: "app.dashed").font(.system(size: 24)).foregroundStyle(.secondary)
                }
                Text(item.appName).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(width: 56, height: 56)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.08)))
            .overlay(
                Group {
                    if isAdding {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                            .font(.system(size: 14)).offset(x: 20, y: -20)
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                iconManager.performMenuBarClick(bundleID: item.bundleID)
            } label: { Label("Menüyü Aç", systemImage: "cursorarrow.click") }
            
            Divider()
            
            Button(role: .destructive) {
                iconManager.removeFromShelf(key: item.key)
            } label: { Label("Panelden Kaldır", systemImage: "trash") }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 36)).foregroundStyle(.secondary.opacity(0.3))
            Text("Panel Boş").font(.system(size: 14, weight: .semibold))
            VStack(alignment: .leading, spacing: 6) {
                Label("Menü çubuğundaki ikonu", systemImage: "1.circle.fill").font(.caption)
                Label("⌘ + Sürükle ile aşağı çek", systemImage: "2.circle.fill").font(.caption).fontWeight(.bold)
                Label("Otomatik olarak burada görünür!", systemImage: "3.circle.fill").font(.caption)
            }
            .foregroundStyle(.secondary)
            Divider().padding(.vertical, 4)
            Text("veya ⊕ butonuyla manuel ekle").font(.caption2).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }
}
