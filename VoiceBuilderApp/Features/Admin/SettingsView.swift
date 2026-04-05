import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettingsStore

    @State private var authError: String?
    private let auth = AdminAuthService()
    private let tokenStore = KeychainTokenStore()

    var body: some View {
        NavigationStack {
            Form {
                if let configuration = settings.configuration {
                    Section("Repository") {
                        LabeledContent("Owner", value: configuration.repoOwner)
                        LabeledContent("Repo", value: configuration.repoName)
                        LabeledContent("Branch", value: configuration.defaultBranch)
                    }
                }

                Section("Admin") {
                    HStack {
                        Text("Admin unlocked")
                        Spacer()
                        Image(systemName: settings.isAdminUnlocked ? "checkmark.shield.fill" : "lock.fill")
                            .foregroundStyle(settings.isAdminUnlocked ? .green : .secondary)
                    }

                    Button("Unlock Admin Mode") {
                        Task { await unlock() }
                    }

                    Button("Remove GitHub Token", role: .destructive) {
                        do {
                            try tokenStore.delete()
                        } catch {
                            authError = error.localizedDescription
                        }
                    }
                }

                if let authError {
                    Section {
                        Text(authError)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }

    @MainActor
    private func unlock() async {
        do {
            try await auth.unlock()
            settings.isAdminUnlocked = true
            authError = nil
        } catch {
            authError = error.localizedDescription
        }
    }
}
