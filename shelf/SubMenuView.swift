//
//  SubMenuView.swift
//  shelf
//
//  Created by KOMURCU on 10.02.2026.
//

import SwiftUI

struct SubMenuView<Content: View>: View {
    let icon: String
    let title: String
    @ViewBuilder var content: () -> Content

    @State private var isExpanded = false
    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header — tıklayınca açılır/kapanır
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 20)

                    Text(title)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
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

            // Alt menü öğeleri
            if isExpanded {
                VStack(alignment: .leading, spacing: 2) {
                    content()
                }
                .padding(.leading, 20)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

#Preview {
    SubMenuView(icon: "folder", title: "Recent Projects") {
        MenuItemView(icon: "doc", title: "Project Alpha")
        MenuItemView(icon: "doc", title: "Project Beta")
        MenuItemView(icon: "doc", title: "Project Gamma")
    }
    .padding(8)
    .frame(width: 260)
}
