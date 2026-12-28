import XCTest
@testable import Argyle

final class LinkConfigTests: XCTestCase {

    func test_json_config_without_internal_config() throws {
        let config = try LinkConfig.from(
            rawJson: """
            {
              "apiHost": "https://api.example.com",
              "userToken": "jwt_token"
            }
            """,
            onCantFindItemClickedIfSet: nil
        )
        XCTAssertEqual(config.userToken, "jwt_token")
        XCTAssertEqual(config.baseUrl, "https://api.example.com")
        XCTAssertTrue(config.sandbox)
        XCTAssertNil(config.internalConfig)
    }

    func test_json_config_keeps_web_link_script_url() throws {
        let config = try LinkConfig.from(
            rawJson: """
            {
              "internalConfig": {
                "webLinkScriptUrl": "https://link.example.com/argyle.web.js",
                "sdkVariant": "native"
              },
              "userToken": "jwt_token",
              "sandbox": false
            }
            """,
            onCantFindItemClickedIfSet: nil
        )
        XCTAssertFalse(config.sandbox)
        XCTAssertEqual(
            InternalConfig.parse(config: config)?.webLinkScriptUrl,
            "https://link.example.com/argyle.web.js"
        )
    }

    func test_json_config_cant_find_item_callback_set_only_when_requested() throws {
        let json = { (enabled: Bool) in
            """
            {
              "userToken": "jwt_token",
              "onCantFindItemClicked": \(enabled)
            }
            """
        }
        let callback: (String) -> Void = { _ in }
        XCTAssertNotNil(try LinkConfig.from(rawJson: json(true), onCantFindItemClickedIfSet: callback).onCantFindItemClicked)
        XCTAssertNil(try LinkConfig.from(rawJson: json(false), onCantFindItemClickedIfSet: callback).onCantFindItemClicked)
    }

    func test_invalid_json_config_throws() {
        XCTAssertThrowsError(try LinkConfig.from(rawJson: "{}", onCantFindItemClickedIfSet: nil))
    }

    func test_unreleased_build_reports_placeholder_version() {
        XCTAssertEqual(ArgyleLink.version, "%LINK_VERSION%")
        XCTAssertFalse(ArgyleLink.isReleaseBuild)
    }
}
