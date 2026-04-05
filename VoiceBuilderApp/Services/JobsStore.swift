import Foundation
import Combine

@MainActor
final class JobsStore: ObservableObject {
    @Published private(set) var jobs: [JobRecord] = []

    private let key = "voicebuilder.jobs"
    private let defaults = UserDefaults.standard

    func load() async {
        guard let data = defaults.data(forKey: key) else { return }
        do {
            jobs = try JSONDecoder().decode([JobRecord].self, from: data)
        } catch {
            jobs = []
        }
    }

    func add(_ job: JobRecord) async {
        jobs.insert(job, at: 0)
        persist()
    }

    func update(_ id: UUID, mutate: (inout JobRecord) -> Void) async {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        mutate(&jobs[index])
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(jobs) {
            defaults.set(data, forKey: key)
        }
    }
}
