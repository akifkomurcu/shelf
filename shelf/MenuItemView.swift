//
//  MenuItemView.swift
//  shelf
//
//  Created by KOMURCU on 10.02.2026.
//

import SwiftUI

struct MenuItemView: View {
    let icon: String
    let title: String
    var shortcut: String? = nil
    var action: () -> Void = {}

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.primary)

                Spacer()

                if let shortcut = shortcut {
                    Text(shortcut)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovering ? Color.accentColor.opacity(0.15) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
    }
}

#Preview {
    VStack(spacing: 2) {
        MenuItemView(icon: "doc.text", title: "New File", shortcut: "⌘N")
        MenuItemView(icon: "folder", title: "Open Folder", shortcut: "⌘O")
        MenuItemView(icon: "gear", title: "Settings")
    }
    .padding(8)
    .frame(width: 260)
}
