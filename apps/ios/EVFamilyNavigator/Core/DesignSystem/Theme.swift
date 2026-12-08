import SwiftUI

enum EVTheme {
    static let accent = Color.green
    static let charging = Color.teal
    static let warning = Color.orange
    static let danger = Color.red
    static let corner: CGFloat = 16
    static let padding: CGFloat = 16
}
struct ScoreBadge: View {
    let score: Double
    var body: some View {
        Text("\(Int(score * 100))%")
            .font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 4)
            .background(score >= 0.8 ? Color.green.opacity(0.2) : score >= 0.6 ? Color.orange.opacity(0.2) : Color.red.opacity(0.2))
            .foregroundStyle(score >= 0.8 ? .green : score >= 0.6 ? .orange : .red)
            .clipShape(Capsule())
    }
}
struct SocRing: View {
    let soc: Soc
    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 8)
            Circle().trim(from: 0, to: soc.percent / 100).stroke(EVTheme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round)).rotationEffect(.degrees(-90))
            Text("\(Int(soc.percent))%").font(.headline)
        }.frame(width: 72, height: 72)
    }
}
struct LoadingView: View { var body: some View { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) } }
struct ErrorBanner: View {
    let message: String
    var body: some View { Text(message).font(.footnote).foregroundStyle(.red).padding().background(Color.red.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: 12)) }
}
