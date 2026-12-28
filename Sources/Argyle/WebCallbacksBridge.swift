import Foundation

class WebCallbacksBridge {

    private typealias Handler = ([String: Any]) throws -> Void

    var evaluateJavaScript: ((String) -> Void)?

    private(set) var jsDefs = [""]

    private var handlers: [String: Handler] = [:]

    private let bridgeName: String

    init(bridgeName: String) {
        self.bridgeName = bridgeName
    }

    func build(for config: LinkConfig) {
        addCallbackHandlerIfNeeded(name: "onAccountCreated", callback: config.onAccountCreated, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onAccountConnected", callback: config.onAccountConnected, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onAccountRemoved", callback: config.onAccountRemoved, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onAccountError", callback: config.onAccountError, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onDDSSuccess", callback: config.onDDSSuccess, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onDDSError", callback: config.onDDSError, dataParser: AccountData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onUIEvent", callback: config.onUIEvent, dataParser: UIEvent.parse(_:))
        addCallbackHandlerIfNeeded(name: "onError", callback: config.onError, dataParser: LinkError.parse(_:))
        addCallbackHandlerIfNeeded(name: "onClose", callback: config.onClose)
        addCallbackHandlerIfNeeded(name: "onCantFindItemClicked", callback: config.onCantFindItemClicked, dataParser: parseItemNotFoundData(_:))
        addCallbackHandlerIfNeeded(name: "onExitIntroClicked", callback: config.onExitIntroClicked)
        addCallbackHandlerIfNeeded(name: "onFormSubmitted", callback: config.onFormSubmitted, dataParser: FormData.parse(_:))
        addCallbackHandlerIfNeeded(name: "onDocumentsSubmitted", callback: config.onDocumentsSubmitted, dataParser: FormData.parse(_:))

        let jsTokenUpdateFunc = "window.argyleInterfaceOnTokenUpdate"
        let onTokenExpired: (() -> Void)? = if let onRefresh = config.onTokenExpired {
            { [weak self] in
                onRefresh({ newToken in
                    self?.evaluateJavaScript?("\(jsTokenUpdateFunc)('\(newToken)');")
                })
            }
        } else {
            nil
        }
        addOnTokenExpiredCallbackHandlerIfNeeded(callback: onTokenExpired, updateFunc: jsTokenUpdateFunc)
    }

    func handleCallback(body: [String: Any]) throws {
        let name: String = try cast(body["name"])
        let object = try parseData(body: body)
        try handlers[name]?(object)
    }

    private func addCallbackHandlerIfNeeded<T>(
        name: String,
        callback: ((T) -> Void)?,
        isJson: Bool = true,
        dataParser: @escaping ([String: Any]) throws -> T
    ) {
        guard let callback else {
            return
        }
        jsDefs.append(defineCallback(name: name, containsData: true, isJson: isJson))
        handlers[name] = { object in
            let ev = try dataParser(object)
            callback(ev)
        }
    }

    private func addCallbackHandlerIfNeeded(name: String, callback: (() -> Void)?) {
        guard let callback else {
            return
        }
        jsDefs.append(defineCallback(name: name, containsData: false, isJson: true))
        handlers[name] = { _ in
            callback()
        }
    }

    private func addOnTokenExpiredCallbackHandlerIfNeeded(callback: (() -> Void)?, updateFunc: String) {
        guard let callback else {
            return
        }
        let name = "onTokenExpired"
        jsDefs.append(
            """
            \(name): (refreshToken) => {
                \(updateFunc) = refreshToken;
                window.webkit.messageHandlers.\(bridgeName).postMessage({
                    name: '\(name)',
                    data: JSON.stringify({})
                });
            },
            """
        )
        handlers[name] = { _ in
            callback()
        }
    }

    private func defineCallback(name: String, containsData: Bool, isJson: Bool) -> String {
        let evVar = containsData ? "ev" : ""
        let dataObj = containsData ? (isJson ? "ev" : "{value: ev}") : "{}"
        return """
        \(name): (\(evVar)) => {
            window.webkit.messageHandlers.\(bridgeName).postMessage({
                name: '\(name)',
                data: JSON.stringify(\(dataObj))
            })
        },
        """
    }

    private func parseData(body: [String: Any]) throws -> [String: Any] {
        let data: Data = try cast((cast(body["data"]) as String).data(using: .utf8))
        return try cast(JSONSerialization.jsonObject(with: data, options: [])) as [String: Any]
    }
}

private struct ParsingError: Error {}

private func cast<T>(_ value: Any?) throws -> T {
    guard let typedVal = value as? T else {
        throw ParsingError()
    }
    return typedVal
}

func parseItemNotFoundData(_ object: [String: Any]) throws -> String {
    return try cast(object["search"])
}

extension LinkError {
    static func parse(_ object: [String: Any]) throws -> LinkError {
        let codeMap: [String: ArgyleErrorType] = [
            "invalid_user_token": .INVALID_USER_TOKEN,
            "expired_user_token": .EXPIRED_USER_TOKEN,
            "invalid_dds_config": .INVALID_DDS_CONFIG,
            "invalid_items": .INVALID_ITEMS,
            "callback_undefined": .CALLBACK_UNDEFINED,
            "card_issuer_unavailable": .CARD_ISSUER_UNAVAILABLE,
            "invalid_account_id": .INVALID_ACCOUNT_ID,
            "dds_not_supported": .DDS_NOT_SUPPORTED,
            "incompatible_dds_config": .INCOMPATIBLE_DDS_CONFIG,
            "excluded_item": .EXCLUDED_ITEM,
            "embedded_employer_inaccessible": .EMBEDDED_EMPLOYER_INACCESSIBLE,
            "generic": .GENERIC,
        ]
        return LinkError(
            errorType: (try? codeMap[cast(object["errorType"])]) ?? .GENERIC,
            errorMessage: (try? cast(object["errorMessage"])) ?? "",
            errorDetails: try? cast(object["errorDetails"])
        )
    }
}

extension AccountData {
    static func parse(_ object: [String: Any]) throws -> AccountData {
        return try AccountData(
            accountId: cast(object["accountId"]),
            userId: cast(object["userId"]),
            itemId: cast(object["itemId"])
        )
    }
}

extension FormData {
    static func parse(_ object: [String: Any]) throws -> FormData {
        return try FormData(
            accountId: (try? cast(object["accountId"])) ?? "",
            userId: cast(object["userId"])
        )
    }
}

extension UIEvent {
    static func parse(_ object: [String: Any]) throws -> UIEvent {
        return try UIEvent(
            name: cast(object["name"]),
            properties: cast(object["properties"])
        )
    }
}
