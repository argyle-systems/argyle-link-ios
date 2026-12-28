import Foundation

public struct UIEvent {
    public let name: String
    public let properties: [String: Any]
}

public struct AccountData {
    public let accountId: String
    public let userId: String
    public let itemId: String
}

public struct FormData {
    public let accountId: String
    public let userId: String
}

public enum ArgyleErrorType {
    @available(*, deprecated, message: "Since the linkKey parameter has been deprecated, the INVALID_LINK_KEY error is now obsolete.")
    case INVALID_LINK_KEY
    
    @available(*, deprecated, message: "Restrictions are now removed")
    case GIG_ITEMS_NOT_SUPPORTED
    
    @available(*, deprecated, message: "Restrictions are now removed")
    case BENEFITS_ITEMS_NOT_SUPPORTED
    
    case INVALID_USER_TOKEN
    case EXPIRED_USER_TOKEN
    case INVALID_DDS_CONFIG
    case INVALID_ITEMS
    case CALLBACK_UNDEFINED
    case CARD_ISSUER_UNAVAILABLE
    case GENERIC
    case INVALID_ACCOUNT_ID
    case DDS_NOT_SUPPORTED
    case INCOMPATIBLE_DDS_CONFIG
    case EXCLUDED_ITEM
    case EMBEDDED_EMPLOYER_INACCESSIBLE
}

public struct LinkError {
    public let errorType: ArgyleErrorType
    public let errorMessage: String
    public let errorDetails: String?
}

public enum Language: String {
    case EN, ES, RU, ZH, ZH_TW, HT, AR, BN, FR, IT, KO, PL, UR, YI
}

public struct LinkConfig {
    public let userToken: String?
    public let sandbox: Bool

    public var connectUrl: String? = nil
    public var language = Language.EN
    public var items: [String]? = nil
    public var accountId: String? = nil
    public var flowId: String? = nil
    public var ddsConfig: String? = nil
    public var internalConfig: String? = nil
    
    @available(*, deprecated, message: "Use flowId instead")
    public var customizationId: String? = nil

    public var onCantFindItemClicked: ((String) -> Void)? = nil
    public var onAccountCreated: ((AccountData) -> Void)? = nil
    public var onAccountConnected: ((AccountData) -> Void)? = nil
    public var onAccountRemoved: ((AccountData) -> Void)? = nil
    public var onAccountError: ((AccountData) -> Void)? = nil
    public var onDDSSuccess: ((AccountData) -> Void)? = nil
    public var onDDSError: ((AccountData) -> Void)? = nil
    public var onFormSubmitted: ((FormData) -> Void)? = nil
    public var onDocumentsSubmitted: ((FormData) -> Void)? = nil
    public var onError: ((LinkError) -> Void)? = nil
    public var onClose: (() -> Void)? = nil
    public var onTokenExpired: ((@escaping (String) -> Void) -> Void)? = nil
    public var onExitIntroClicked: (() -> Void)? = nil
    public var onUIEvent: ((UIEvent) -> Void)? = nil

    // undocumented properties which should not necessary be backwards compatible
    public var baseUrl: String? = nil
    public var wrapperSdk: String? = nil

    // periphery:ignore
    @available(*, deprecated, message: "The use of linkKey has been discontinued. LinkConfig can now be initialized without it.")
    public init(linkKey: String, userToken: String, sandbox: Bool) {
        self.userToken = userToken
        self.sandbox = sandbox
    }

    public init(userToken: String, sandbox: Bool) {
        self.userToken = userToken
        self.sandbox = sandbox
    }

    public init(userToken: String? = nil, connectUrl: String? = nil, sandbox: Bool) {
        self.userToken = userToken
        self.connectUrl = connectUrl
        self.sandbox = sandbox
    }

    public static func from(
        rawJson json: String,
        onCantFindItemClickedIfSet: ((String) -> Void)?
    ) throws -> LinkConfig {
        guard
            let data = json.data(using: .utf8),
            let intent = try? JSONDecoder().decode(InternalSdkConfigIntent.self, from: data)
        else {
            throw ArgyleInternalError.invalidInternalJson
        }
        var cfg = LinkConfig(
            userToken: intent.userToken,
            sandbox: intent.sandbox ?? true
        )
        if let value = intent.apiHost { cfg.baseUrl = value }
        if let value = intent.customizationId { cfg.customizationId = value }
        if let value = intent.flowId { cfg.flowId = value }
        if let value = intent.items { cfg.items = value }
        if let value = intent.accountId { cfg.accountId = value }
        if let value = intent.ddsConfig { cfg.ddsConfig = value }
        if let isTrue = intent.onCantFindItemClicked {
            if isTrue, let callback = onCantFindItemClickedIfSet {
                cfg.onCantFindItemClicked = callback
            }
        }
        cfg.internalConfig = intent.internalConfig?.encoded()
        return cfg
    }
}

private struct InternalSdkConfigIntent: Decodable {
    let apiHost: String?
    let sandbox: Bool?
    let customizationId: String?
    let flowId: String?
    let items: [String]?
    let accountId: String?
    let ddsConfig: String?
    let onCantFindItemClicked: Bool?
    let userToken: String
    let internalConfig: InternalConfig?
}

enum ArgyleInternalError: Error {
    case invalidInternalJson
}
