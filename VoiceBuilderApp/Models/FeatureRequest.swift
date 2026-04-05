import Foundation

struct FeatureRequest: Codable, Equatable {
    var title: String
    var body: String
    var source: RequestSource
    var createdAt: Date

    enum RequestSource: String, Codable, CaseIterable, Identifiable {
        case text
        case voice

        var id: String { rawValue }
    }
}
