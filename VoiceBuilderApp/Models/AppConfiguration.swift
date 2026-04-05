import Foundation

struct AppConfiguration: Codable, Equatable {
    var githubUsername: String
    var repoOwner: String
    var repoName: String
    var defaultBranch: String
    var codexWorkflowID: String
    var approvedBuildWorkflowID: String
    var appDisplayName: String
}
