import SwiftUI

@main
struct WeihnachtenApp: App {
    @State private var store = GiftStore()

    var body: some Scene {
        WindowGroup {
            GiftListView()
                .environment(store)
                .tint(.pine)
        }
    }
}
