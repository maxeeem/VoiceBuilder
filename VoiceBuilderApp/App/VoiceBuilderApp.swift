import SwiftUI

@main
struct VoiceBuilderApp: App {
    @StateObject private var settings = AppSettingsStore()
    @StateObject private var jobsStore = JobsStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(jobsStore)
        }
    }
}
