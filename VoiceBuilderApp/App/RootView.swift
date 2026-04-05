import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettingsStore
    @EnvironmentObject private var jobsStore: JobsStore

    var body: some View {
        Group {
            if settings.configuration == nil {
                SetupView()
            } else {
                MainTabView()
            }
        }
        .task {
            await settings.load()
            await jobsStore.load()
        }
    }
}
