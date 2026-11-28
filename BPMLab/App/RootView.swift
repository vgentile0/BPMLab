import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var app = app

        TabView(selection: $app.selectedTab) {
            ListenView()
                .tabItem { Label("Listen", systemImage: "mic.fill") }
                .tag(AppTab.listen)
            TapView()
                .tabItem { Label("Tap", systemImage: "hand.tap.fill") }
                .tag(AppTab.tap)
            PitchView()
                .tabItem { Label("Pitch", systemImage: "slider.vertical.3") }
                .tag(AppTab.pitch)
        }
        .onChange(of: scenePhase) { _, phase in
            // Without a background audio mode iOS would stop the microphone anyway.
            if phase == .background { app.listen.stop() }
        }
    }
}

#Preview {
    RootView()
        .environment(AppModel())
        .preferredColorScheme(.dark)
}
