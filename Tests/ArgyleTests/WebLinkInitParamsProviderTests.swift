import XCTest
@testable import Argyle

class WebLinkInitParamsProviderTests: XCTestCase {

    func test_basic_prod() {
        let res = WebLinkInitParamsProvider()
            .provideJs(for: LinkConfig(userToken: "token", sandbox: false))
        let exp = """
        sandbox: false,
        userToken: 'token',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_customization_used_as_flow() {
        var config = LinkConfig(userToken: "token", sandbox: false)
        config.customizationId = "123456"
        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        sandbox: false,
        userToken: 'token',
        flowId: '123456',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_wrapper_sdk() {
        var config = LinkConfig(userToken: "token", sandbox: false)
        config.wrapperSdk = "Flutter"
        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        sandbox: false,
        userToken: 'token',
        nativeSdkContext: {sdk: 'iOS', wrapperSdk: 'Flutter'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_dev_environment() {
        var config = LinkConfig(userToken: "token", sandbox: false)
        config.baseUrl = "https://api.example.com"
        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        apiHost: 'https://api.example.com',
        userToken: 'token',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_connect_url_passed_when_set() {
        var config = LinkConfig(userToken: "token", sandbox: false)
        config.connectUrl = "https://app.argyle.com/connect?user_token=token"
        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        sandbox: false,
        userToken: 'token',
        connectUrl: 'https://app.argyle.com/connect?user_token=token',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_connect_url_without_user_token() {
        var config = LinkConfig(connectUrl: "https://app.argyle.com/connect?user_token=abc", sandbox: true)
        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        sandbox: true,
        connectUrl: 'https://app.argyle.com/connect?user_token=abc',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'EN',
        """
        XCTAssertEqual(res, exp)
    }

    func test_sandbox_all_params() {
        var config = LinkConfig(userToken: "token", sandbox: true)
        config.flowId = "123456"
        config.items = ["item_0001", "item_0002"]
        config.accountId = "account_1"
        config.ddsConfig = "dds-config"
        config.language = .ZH

        let res = WebLinkInitParamsProvider()
            .provideJs(for: config)
        let exp = """
        sandbox: true,
        userToken: 'token',
        flowId: '123456',
        items: ['item_0001','item_0002'],
        ddsConfig: 'dds-config',
        accountId: 'account_1',
        nativeSdkContext: {sdk: 'iOS'},
        language: 'ZH',
        """
        XCTAssertEqual(res, exp)
    }
}
