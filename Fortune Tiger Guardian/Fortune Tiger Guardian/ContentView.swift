import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()

    var body: some View {
        ZStack(alignment: .bottom) {
            TigerBackground()
            Group {
                switch appState.selectedTab {
                case .journal:
                    JournalView()
                case .analytics:
                    AnalyticsView()
                case .temple:
                    TempleView()
                case .session:
                    SessionView()
                case .scroll:
                    ImperialScrollView()
                }
            }
            .environmentObject(appState)
            .safeAreaPadding(.bottom, 86)

            GuardianTabBar(selection: $appState.selectedTab)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
        .preferredColorScheme(.light)
        .alert("Fortune Tiger Guardian", isPresented: Binding(
            get: { appState.userMessage != nil },
            set: { if !$0 { appState.userMessage = nil } }
        )) {
            Button("OK", role: .cancel) { appState.userMessage = nil }
        } message: {
            Text(appState.userMessage ?? "")
        }
    }
}
