import UIKit
import React

final class RNHelloViewController: UIViewController {
  override func viewDidLoad() {
    super.viewDidLoad()
    let root = RCTRootView(
      bridge: RNHost.shared.bridge,
      moduleName: "RNHello",
      initialProperties: ["user": ["name": "Ales"]]
    )
    root.backgroundColor = .systemBackground
    view = root
    title = "RN Screen"
  }
}
