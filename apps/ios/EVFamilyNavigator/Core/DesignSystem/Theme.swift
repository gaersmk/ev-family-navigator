import SwiftUI

enum EVTheme {
    static let accent = Color.green
    static let charging = Color.teal
    static let warning = Color.orange
    static let danger = Color.red
    /// Mystic Purple ambient base (approved 27–28 Dec 2026 preview);
    /// green stays on battery ring/bars and primary accents.
    static let ambientTop = Color(red: 0.11, green: 0.06, blue: 0.18)
    static let ambientBottom = Color(red: 0.03, green: 0.07, blue: 0.12)
    static let mysticPurple = Color(red: 0.49, green: 0.23, blue: 0.93)
    static let corner: CGFloat = 16
    static let padding: CGFloat = 16
}
/// Purple ambient gradient for planning screens only. Never over live
/// navigation, where the map and instructions own the screen.
struct AmbientBackground: View {
    var body: some View {
        LinearGradient(colors: [EVTheme.ambientTop, EVTheme.ambientBottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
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
    @State private var animatedFraction: Double = 0
    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 8)
            Circle().trim(from: 0, to: animatedFraction)
                .stroke(EVTheme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(soc.percent))%").font(.headline)
        }
        .frame(width: 72, height: 72)
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) { animatedFraction = soc.percent / 100 }
        }
        .onChange(of: soc.percent) { _, newValue in
            withAnimation(.easeOut(duration: 0.6)) { animatedFraction = newValue / 100 }
        }
    }
}
/// Pulsing bolt for planning/charge screens only — not while driving.
struct PulsingBolt: View {
    @State private var pulsing = false
    var body: some View {
        Image(systemName: "bolt.fill")
            .foregroundStyle(EVTheme.accent)
            .scaleEffect(pulsing ? 1.12 : 1.0)
            .opacity(pulsing ? 0.75 : 1.0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
    }
}
struct LoadingView: View { var body: some View { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) } }
struct ErrorBanner: View {
    let message: String
    var body: some View { Text(message).font(.footnote).foregroundStyle(.red).padding().background(Color.red.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: 12)) }
}
