import XCTest
@testable import Argyle

final class WebCallbacksBridgeTests: XCTestCase {

    func test_documents_submitted_without_account_calls_callback() throws {
        var received: FormData?
        var config = LinkConfig(userToken: "token", sandbox: true)
        config.onDocumentsSubmitted = { received = $0 }
        let bridge = WebCallbacksBridge(bridgeName: "bridge")
        bridge.build(for: config)

        try bridge.handleCallback(body: [
            "name": "onDocumentsSubmitted",
            "data": #"{"accountId":null,"userId":"user_1"}"#
        ])

        XCTAssertEqual(received?.accountId, "")
        XCTAssertEqual(received?.userId, "user_1")
    }

    func test_bridge_is_released_with_token_expired_callback() {
        var config = LinkConfig(userToken: "token", sandbox: true)
        config.onTokenExpired = { refresh in refresh("new_token") }
        weak var weakBridge: WebCallbacksBridge?
        autoreleasepool {
            let bridge = WebCallbacksBridge(bridgeName: "bridge")
            bridge.build(for: config)
            weakBridge = bridge
        }
        XCTAssertNil(weakBridge)
    }

    func test_token_expired_passes_new_token_to_web_link() throws {
        var config = LinkConfig(userToken: "token", sandbox: true)
        config.onTokenExpired = { refresh in refresh("new_token") }
        let bridge = WebCallbacksBridge(bridgeName: "bridge")
        var evaluated: String?
        bridge.evaluateJavaScript = { evaluated = $0 }
        bridge.build(for: config)

        try bridge.handleCallback(body: ["name": "onTokenExpired", "data": "{}"])

        XCTAssertEqual(evaluated, "window.argyleInterfaceOnTokenUpdate('new_token');")
    }

    func test_page_closes_natively_when_web_link_fails_to_load() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "index", withExtension: "html"))
        let html = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(html.contains("// ARGYLE_INIT_PARAMS"))
        XCTAssertTrue(html.contains(#"onerror="argyleCloseNatively("#))
        XCTAssertTrue(html.contains("typeof Argyle !== 'undefined'"))
    }
}
