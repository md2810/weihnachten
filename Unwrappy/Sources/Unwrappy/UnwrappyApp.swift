import SwiftUI

@main
struct UnwrappyApp: App {
    @State private var store = GiftStore()

    var body: some Scene {
        WindowGroup {
            GiftListView()
                .environment(store)
                .tint(.pine)
        }
    }
}
