import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var settings: AppSettingsStore

    @State private var githubUsername = ""
    @State private var repoOwner = ""
    @State private var repoName = "VoiceBuilder"
    @State private var defaultBranch = "main"
    @State private var codexWorkflowID = "codex-feature.yml"
    @State private var approvedBuildWorkflowID = "approved-build.yml"
    @State private var appDisplayName = "VoiceBuilder"
    @State private var token = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    private let tokenStore = KeychainTokenStore()

    var body: some View {
        NavigationStack {
            Form {
                Section("Repo") {
                    TextField("GitHub username", text: $githubUsername)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Repo owner", text: $repoOwner)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Repo name", text: $repoName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Default branch", text: $defaultBranch)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Workflows") {
                    TextField("Codex workflow file name", text: $codexWorkflowID)
                    TextField("Approved build workflow file name", text: $approvedBuildWorkflowID)
                    TextField("App display name", text: $appDisplayName)
                }

                Section("GitHub token") {
                    SecureField("Fine-grained PAT", text: $token)
                    Text("Store a repo-scoped token in Keychain. Do not use a broad classic PAT for this v1.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button(isSaving ? "Saving..." : "Save Setup") {
                        Task { await save() }
                    }
                    .disabled(isSaving || githubUsername.isEmpty || repoOwner.isEmpty || repoName.isEmpty || token.isEmpty)
                }
            }
            .navigationTitle("VoiceBuilder Setup")
        }
    }

    @MainActor
    private func save() async {
        isSaving = true
        defer { isSaving = false }

        do {
            try tokenStore.save(token: token)
            let configuration = AppConfiguration(
                githubUsername: githubUsername,
                repoOwner: repoOwner,
                repoName: repoName,
                defaultBranch: defaultBranch,
                codexWorkflowID: codexWorkflowID,
                approvedBuildWorkflowID: approvedBuildWorkflowID,
                appDisplayName: appDisplayName
            )
            await settings.save(configuration: configuration)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
