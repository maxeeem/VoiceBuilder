import Foundation

struct JobRecord: Codable, Identifiable, Equatable {
    enum Status: String, Codable, CaseIterable {
        case draft = "Draft PR pending"
        case queued = "Queued"
        case inProgress = "In progress"
        case waitingForReview = "Waiting for review"
        case buildApproved = "Build approved"
        case uploaded = "Uploaded to TestFlight"
        case failed = "Failed"
    }

    let id: UUID
    var featureRequest: FeatureRequest
    var createdAt: Date
    var workflowRunID: Int?
    var status: Status
    var notes: String?
    var prURL: URL?
}
