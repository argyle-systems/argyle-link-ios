import Foundation

struct InternalConfig: Codable {
    var webLinkScriptUrl: String?

    static func parse(config: LinkConfig) -> InternalConfig? {
        guard let data = config.internalConfig?.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(InternalConfig.self, from: data)
    }

    func encoded() -> String? {
        guard let data = try? JSONEncoder().encode(self), data.count > 2 else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
