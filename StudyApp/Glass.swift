import SwiftUI

extension View {
    /// Liquid Glass na iOS 26+, materiał na starszych systemach.
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}

struct AppBackground: View {
    var body: some View {
        LinearGradient(colors: [.indigo.opacity(0.3), .teal.opacity(0.2), .purple.opacity(0.25)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}
