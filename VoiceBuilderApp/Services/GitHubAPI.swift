import Foundation

struct WorkflowDispatchResponse {
    let accepted: Bool
}

struct WorkflowRunSummary: Decodable {
    let id: Int
    let name: String?
    let status: String?
    let conclusion: String?
    let htmlURL: URL?

    enum CodingKeys: String, CodingKey {
        case id, name, status, conclusion
        case htmlURL = "html_url"
    }
}

struct WorkflowRunsResponse: Decodable {
    let workflowRuns: [WorkflowRunSummary]

    enum CodingKeys: String, CodingKey {
        case workflowRuns = "workflow_runs"
    }
}

enum GitHubAPIError: Error, LocalizedError {
    case invalidURL
    case unauthorized
    case unexpectedStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid GitHub URL."
        case .unauthorized:
            return "GitHub authentication failed."
        case .unexpectedStatus(let code, let body):
            return "GitHub returned status \(code): \(body)"
        }
    }
}

struct GitHubAPI {
    let configuration: AppConfiguration
    let tokenProvider: () throws -> String

    private var baseRepoURL: String {
        "https://api.github.com/repos/\(configuration.repoOwner)/\(configuration.repoName)"
    }

    func dispatchWorkflow(
        workflowID: String,
        inputs: [String: String]
    ) async throws -> WorkflowDispatchResponse {
        let urlString = "\(baseRepoURL)/actions/workflows/\(workflowID)/dispatches"
        guard let url = URL(string: urlString) else { throw GitHubAPIError.invalidURL }

        let body: [String: Any] = [
            "ref": configuration.defaultBranch,
            "inputs": inputs
        ]

        let (data, response) = try await request(url: url, method: "POST", jsonBody: body)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 204 { return WorkflowDispatchResponse(accepted: true) }
        if status == 401 || status == 403 { throw GitHubAPIError.unauthorized }
        throw GitHubAPIError.unexpectedStatus(status, String(data: data, encoding: .utf8) ?? "")
    }

    func listWorkflowRuns(workflowID: String, perPage: Int = 20) async throws -> [WorkflowRunSummary] {
        let urlString = "\(baseRepoURL)/actions/workflows/\(workflowID)/runs?per_page=\(perPage)"
        guard let url = URL(string: urlString) else { throw GitHubAPIError.invalidURL }

        let (data, response) = try await request(url: url, method: "GET", jsonBody: nil)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 200 {
            return try JSONDecoder().decode(WorkflowRunsResponse.self, from: data).workflowRuns
        }
        if status == 401 || status == 403 { throw GitHubAPIError.unauthorized }
        throw GitHubAPIError.unexpectedStatus(status, String(data: data, encoding: .utf8) ?? "")
    }

    private func request(url: URL, method: String, jsonBody: [String: Any]?) async throws -> (Data, URLResponse) {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(try tokenProvider())", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("VoiceBuilder", forHTTPHeaderField: "User-Agent")

        if let jsonBody {
            request.httpBody = try JSONSerialization.data(withJSONObject: jsonBody)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        return try await URLSession.shared.data(for: request)
    }
}
