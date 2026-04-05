import SwiftUI

struct JobsView: View {
    @EnvironmentObject private var settings: AppSettingsStore
    @EnvironmentObject private var jobsStore: JobsStore

    @State private var isRefreshing = false
    @State private var errorMessage: String?

    private let tokenStore = KeychainTokenStore()

    var body: some View {
        NavigationStack {
            List {
                if jobsStore.jobs.isEmpty {
                    ContentUnavailableView(
                        "No Jobs Yet",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Dispatch your first feature request from the Request tab.")
                    )
                } else {
                    ForEach(jobsStore.jobs) { job in
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(job.featureRequest.title)
                                    .font(.headline)
                                Text(job.status.rawValue)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                if let notes = job.notes {
                                    Text(notes)
                                        .font(.footnote)
                                }
                                if let prURL = job.prURL {
                                    Link("Open Draft PR", destination: prURL)
                                }
                                if job.status == .waitingForReview || job.status == .buildApproved {
                                    ApproveBuildButton(job: job)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Jobs")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isRefreshing ? "Refreshing..." : "Refresh") {
                        Task { await refreshStatuses() }
                    }
                    .disabled(isRefreshing)
                }
            }
        }
    }

    @MainActor
    private func refreshStatuses() async {
        guard let configuration = settings.configuration else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let api = GitHubAPI(configuration: configuration) {
                try tokenStore.loadToken(prompt: "Authenticate to read workflow runs")
            }
            let runs = try await api.listWorkflowRuns(workflowID: configuration.codexWorkflowID)

            for run in runs {
                if let job = jobsStore.jobs.first(where: { $0.workflowRunID == nil }) {
                    await jobsStore.update(job.id) {
                        $0.workflowRunID = run.id
                        $0.status = map(run)
                        $0.notes = run.htmlURL?.absoluteString ?? "Run ID: \(run.id)"
                    }
                }
            }

            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func map(_ run: WorkflowRunSummary) -> JobRecord.Status {
        if run.conclusion == "failure" {
            return .failed
        }
        switch run.status {
        case "queued":
            return .queued
        case "in_progress":
            return .inProgress
        case "completed":
            return .waitingForReview
        default:
            return .draft
        }
    }
}

private struct ApproveBuildButton: View {
    @EnvironmentObject private var settings: AppSettingsStore
    @EnvironmentObject private var jobsStore: JobsStore

    let job: JobRecord
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    private let tokenStore = KeychainTokenStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(isSubmitting ? "Approving..." : "Approve Build") {
                Task { await approveBuild() }
            }
            .disabled(isSubmitting || !settings.isAdminUnlocked)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func approveBuild() async {
        guard let configuration = settings.configuration else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let api = GitHubAPI(configuration: configuration) {
                try tokenStore.loadToken(prompt: "Authenticate to approve a TestFlight build")
            }

            _ = try await api.dispatchWorkflow(
                workflowID: configuration.approvedBuildWorkflowID,
                inputs: [
                    "feature_title": job.featureRequest.title,
                    "job_id": job.id.uuidString
                ]
            )

            await jobsStore.update(job.id) {
                $0.status = .buildApproved
                $0.notes = "Approved build workflow requested from app."
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
