import SwiftUI

struct RequestView: View {
    @EnvironmentObject private var settings: AppSettingsStore
    @EnvironmentObject private var jobsStore: JobsStore

    @StateObject private var speech = SpeechRecognitionService()

    @State private var title = "Add multilingual hello screen"
    @State private var requestBody = """
Create a simple multilingual hello screen.
Show a random greeting each time the app enters foreground.
Add a toggle near the bottom that controls whether audio playback is enabled.
Default audio playback to off.
Use system TTS only.
Open a draft PR.
"""
    @State private var requestSource: FeatureRequest.RequestSource = .text
    @State private var isSubmitting = false
    @State private var statusMessage: String?
    @State private var errorMessage: String?

    private let tokenStore = KeychainTokenStore()

    var body: some View {
        NavigationStack {
            Form {
                Section("Feature Request") {
                    TextField("Title", text: $title)
                    Picker("Input source", selection: $requestSource) {
                        ForEach(FeatureRequest.RequestSource.allCases) { source in
                            Text(source.rawValue.capitalized).tag(source)
                        }
                    }

                    TextEditor(text: $requestBody)
                        .frame(minHeight: 180)

                    if requestSource == .voice {
                        VoiceControlsView(
                            transcript: speech.transcript,
                            isRecording: speech.isRecording,
                            onRequestPermission: {
                                await speech.requestAuthorization()
                            },
                            onStart: {
                                try speech.start()
                            },
                            onStop: {
                                speech.stop()
                                requestBody = speech.transcript
                            }
                        )
                    }
                }

                Section("Dispatch") {
                    Button(isSubmitting ? "Submitting..." : "Create Draft PR Request") {
                        Task { await submit() }
                    }
                    .disabled(isSubmitting || !settings.isAdminUnlocked || title.isEmpty || requestBody.isEmpty)

                    if !settings.isAdminUnlocked {
                        Text("Unlock admin mode in Settings before using the repo token.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if let statusMessage {
                    Section("Status") {
                        Text(statusMessage)
                            .foregroundStyle(.green)
                    }
                }

                if let errorMessage {
                    Section("Error") {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Request")
        }
    }

    @MainActor
    private func submit() async {
        guard let configuration = settings.configuration else { return }

        isSubmitting = true
        defer { isSubmitting = false }

        let featureRequest = FeatureRequest(
            title: title,
            body: requestBody,
            source: requestSource,
            createdAt: Date()
        )

        let localJob = JobRecord(
            id: UUID(),
            featureRequest: featureRequest,
            createdAt: Date(),
            workflowRunID: nil,
            status: .queued,
            notes: "Workflow requested from app.",
            prURL: nil
        )

        await jobsStore.add(localJob)

        do {
            let api = GitHubAPI(configuration: configuration) {
                try tokenStore.loadToken(prompt: "Authenticate to dispatch a GitHub workflow")
            }

            _ = try await api.dispatchWorkflow(
                workflowID: configuration.codexWorkflowID,
                inputs: [
                    "feature_title": featureRequest.title,
                    "feature_request": featureRequest.body,
                    "request_source": featureRequest.source.rawValue,
                    "requested_by": configuration.githubUsername
                ]
            )

            statusMessage = "Workflow dispatched. GitHub accepted the request."
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            statusMessage = nil
            await jobsStore.update(localJob.id) { job in
                job.status = .failed
                job.notes = error.localizedDescription
            }
        }
    }
}

private struct VoiceControlsView: View {
    let transcript: String
    let isRecording: Bool
    let onRequestPermission: () async -> Void
    let onStart: () throws -> Void
    let onStop: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Speech input may be processed by Apple services. Surface that clearly in the product.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack {
                Button("Allow Speech") {
                    Task { await onRequestPermission() }
                }

                Button(isRecording ? "Stop" : "Start Recording") {
                    do {
                        if isRecording {
                            onStop()
                        } else {
                            try onStart()
                        }
                    } catch {
                        print(error.localizedDescription)
                    }
                }
            }

            if !transcript.isEmpty {
                Text("Transcript")
                    .font(.headline)
                Text(transcript)
                    .font(.body)
            }
        }
    }
}
