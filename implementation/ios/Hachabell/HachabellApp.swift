import SwiftUI

@main
struct HachabellApp: App {
    init() {
        Fonts.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
