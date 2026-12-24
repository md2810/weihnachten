import SwiftUI

/// Zentriert kurzen Inhalt und wird scrollbar, sobald große Schrift oder Querformat mehr Platz brauchen.
struct CenteredScrollView<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content.frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollClipDisabled()
        }
    }
}
