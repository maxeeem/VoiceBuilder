import Foundation
import Combine

@MainActor
final class AppSettingsStore: ObservableObject {
    @Published var configuration: AppConfiguration?
    @Published var isAdminUnlocked = false
    @Published var lastError: String?

    private let key = "voicebuilder.configuration"
    private let defaults = UserDefaults.standard

    func load() async {
        guard configuration == nil,
              let data = defaults.data(forKey: key) else { return }
        do {
            configuration = try JSONDecoder().decode(AppConfiguration.self, from: data)
        } catch {
            lastError = "Failed to load configuration: \(error.localizedDescription)"
        }
    }

    func save(configuration: AppConfiguration) async {
        do {
            let data = try JSONEncoder().encode(configuration)
            defaults.set(data, forKey: key)
            self.configuration = configuration
        } catch {
            lastError = "Failed to save configuration: \(error.localizedDescription)"
        }
    }

    func clear() async {
        defaults.removeObject(forKey: key)
        configuration = nil
        isAdminUnlocked = false
        lastError = nil
    }
}
