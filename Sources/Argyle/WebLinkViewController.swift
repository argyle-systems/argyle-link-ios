import UIKit
import WebKit
import SafariServices

final class WebLinkViewController: UIViewController, WKScriptMessageHandler, WKUIDelegate {

    static let defaultScriptUrl = "https://plugin.argyle.com/argyle.web.v5.js"

    private static let nativeBridgeKey = "argyleNativeSdkBridge"

    private let linkConfig: LinkConfig
    private let initParamsProvider = WebLinkInitParamsProvider()
    private let callbacksBridge = WebCallbacksBridge(bridgeName: WebLinkViewController.nativeBridgeKey)

    private lazy var webView: WKWebView = {
        let config = WKWebViewConfiguration()
        config.userContentController.add(WeakScriptMessageHandler(self), name: WebLinkViewController.nativeBridgeKey)
        let view = WKWebView(frame: self.view.bounds, configuration: config)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    init(config: LinkConfig) {
        self.linkConfig = config
        super.init(nibName: nil, bundle: nil)
        view.backgroundColor = .white
        overrideUserInterfaceStyle = .light
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        .portrait
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        extendedLayoutIncludesOpaqueBars = true

        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        guard
            let url = Bundle.module.url(forResource: "index", withExtension: "html"),
            let content = try? String(contentsOf: url, encoding: .utf8)
        else {
            return
        }

        callbacksBridge.build(for: linkConfig)
        callbacksBridge.evaluateJavaScript = { [weak self] script in
            Task {
                try? await self?.webView.evaluateJavaScript(script)
            }
        }
        let initParams = initParamsProvider.provideJs(for: linkConfig)
        let callbacks = callbacksBridge.jsDefs.joined(separator: "")
        let scriptUrl = InternalConfig.parse(config: linkConfig)?.webLinkScriptUrl ?? Self.defaultScriptUrl

        webView.loadHTMLString(
            content
                .replacingOccurrences(of: "// ARGYLE_INIT_PARAMS", with: initParams + callbacks)
                .replacingOccurrences(of: "__WEB_LINK_URL__", with: scriptUrl),
            baseURL: url
        )
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never // needed for CSS env() insets to work
        webView.uiDelegate = self

        if #available(iOS 16.4, *), !ArgyleLink.isReleaseBuild {
            webView.isInspectable = true
        }
    }

    func close() {
        webView.evaluateJavaScript("window.argyle ? window.argyle.close() : argyleCloseNatively();")
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        if url.scheme?.starts(with: "https") == true || url.scheme?.starts(with: "http") == true {
            let controller = SFSafariViewController(url: url)
            controller.modalPresentationStyle = .formSheet
            present(controller, animated: true)
        } else {
            UIApplication.shared.open(url)
        }
        return nil
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == WebLinkViewController.nativeBridgeKey else {
            return
        }
        if let body = message.body as? String, body == "action_close_sdk" {
            presentingViewController?.dismiss(animated: true)
        } else if let body = message.body as? [String: Any] {
            try? callbacksBridge.handleCallback(body: body)
        }
    }

    deinit {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: WebLinkViewController.nativeBridgeKey)
    }
}

/// `WKUserContentController` retains its handlers, so the controller is referenced weakly to let it deallocate.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}
