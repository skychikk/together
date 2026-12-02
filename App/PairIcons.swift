import SwiftUI
import UIKit

struct PairIcons: View {
    private struct Icon: Identifiable {
        let label: String
        let systemImage: String
        let name: String?
        var id: String { name ?? "original" }
    }

    private let icons = [
        Icon(label: "Оригинальные сердца", systemImage: "heart.fill", name: nil),
        Icon(label: "Мятные сердца", systemImage: "heart.circle.fill", name: "MintHearts"),
        Icon(label: "Малиновые послания", systemImage: "bubble.left.and.bubble.right.fill", name: "BerryLetters")
    ]

    @Environment(\.dismiss) private var dismiss
    @State private var activeIcon = UIApplication.shared.alternateIconName
    @State private var changing = false
    @State private var problem = false

    var body: some View {
        NavigationStack {
            List {
                if UIApplication.shared.supportsAlternateIcons {
                    ForEach(icons) { icon in
                        Button { change(to: icon) } label: {
                            HStack {
                                Label(icon.label, systemImage: icon.systemImage)
                                Spacer()
                                if activeIcon == icon.name {
                                    Image(systemName: "checkmark").accessibilityLabel("Выбрано")
                                }
                            }
                        }
                        .disabled(changing || activeIcon == icon.name)
                    }
                } else {
                    Text("В этой установке iOS не разрешает менять иконку.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Иконка приложения")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .alert("Не удалось поменять иконку", isPresented: $problem) { Button("OK") {} }
        }
    }

    private func change(to icon: Icon) {
        changing = true
        Task { @MainActor in
            defer { changing = false }
            do {
                try await UIApplication.shared.setAlternateIconName(icon.name)
                activeIcon = UIApplication.shared.alternateIconName
            } catch { problem = true }
        }
    }
}
