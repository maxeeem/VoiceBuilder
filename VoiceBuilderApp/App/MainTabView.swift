import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            RequestView()
                .tabItem {
                    Label("Request", systemImage: "sparkles")
                }

            JobsView()
                .tabItem {
                    Label("Jobs", systemImage: "clock.arrow.circlepath")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}
