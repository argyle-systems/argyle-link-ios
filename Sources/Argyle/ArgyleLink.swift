import UIKit

@objc public class ArgyleLink: NSObject {

    public static let version = sdkVersion

    static var isReleaseBuild: Bool { !version.hasPrefix("%") }

    private static weak var linkController: WebLinkViewController?

    public static func start(from viewController: UIViewController, config: LinkConfig) {
        guard linkController == nil else {
            return
        }
        let controller = WebLinkViewController(config: config)
        controller.modalPresentationStyle = .fullScreen
        linkController = controller
        viewController.present(controller, animated: true)
    }

    public static func close() {
        linkController?.close()
    }
}
