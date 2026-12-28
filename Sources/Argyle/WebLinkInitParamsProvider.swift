import Foundation

class WebLinkInitParamsProvider {
    func provideJs(for linkConfig: LinkConfig) -> String {
        let envParam: String?
        if let url = linkConfig.baseUrl {
            var apiHostComps = URLComponents(string: url)
            apiHostComps?.scheme = "https"
            let apiHost = apiHostComps?.url?.absoluteString ?? ""
            envParam = toJsParam(key: "apiHost", apiHost) { "'\($0)'" }
        } else {
            envParam = toJsParam(key: "sandbox", linkConfig.sandbox) { "\($0)"}
        }
        var nativeSdkContext = [("sdk", "iOS")]
        if let wrapperSdk = linkConfig.wrapperSdk {
            nativeSdkContext.append(("wrapperSdk", wrapperSdk))
        }
        return [
            envParam,
            toJsParam(key: "userToken", linkConfig.userToken) { "'\($0)'" },
            toJsParam(key: "connectUrl", linkConfig.connectUrl) { "'\($0)'" },
            toJsParam(key: "flowId", linkConfig.flowId ?? linkConfig.customizationId) { "'\($0)'" },
            toJsParam(key: "items", linkConfig.items) { items in
                "[" + items.map { "'\($0)'" }.joined(separator: ",") + "]"
            },
            toJsParam(key: "ddsConfig", linkConfig.ddsConfig) { "'\($0)'" },
            toJsParam(key: "accountId", linkConfig.accountId) { "'\($0)'" },
            toJsParam(key: "nativeSdkContext", nativeSdkContext) { value in
                "{\(value.map { "\($0): '\($1)'"}.joined(separator: ", "))}"
            },
            toJsParam(key: "language", linkConfig.language) { "'\($0.rawValue)'" },
        ].compactMap { $0 }.joined(separator: ",\n") + ","
    }

    private func toJsParam<T>(key: String, _ param: T?, transform: (T) -> String) -> String? {
        return if let value = param {
            "\(key): \(transform(value))"
        } else {
            nil
        }
    }
}
