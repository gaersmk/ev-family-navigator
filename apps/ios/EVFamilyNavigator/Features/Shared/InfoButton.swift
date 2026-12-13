import SwiftUI

/// Small icon button that pops out an explanation, keeping screens uncluttered.
/// Essential values stay visible; rates-as-of / source / estimate caveats live here.
struct InfoButton: View {
    let title: String
    let message: String
    @State private var showing = false
    var body: some View {
        Button { showing = true } label: {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("More information about \(title)")
        .accessibilityHint("Shows an explanation")
        .popover(isPresented: $showing) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                Text(message).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding()
            .frame(minWidth: 240, maxWidth: 320)
            .presentationCompactAdaptation(.popover)
        }
    }
}
