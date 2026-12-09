import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // Apple's unified toolbar: an empty toolbar makes the title bar 52 pt tall, with the window buttons centered
    // in it. Flutter draws its own toolbar there, beside the buttons: MyWindowManager hides the title bar (the app
    // content extends under it) and its bars are MyWindowManager.macOSToolbarHeight tall.
    let toolbar = NSToolbar(identifier: "MainToolbar")
    toolbar.allowsUserCustomization = false
    self.toolbar = toolbar
    self.toolbarStyle = .unified

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
