import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let iconChannelName = "com.keepsvn.keepsvn/app_icon"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    installIconChannel()
    return launched
  }

  private func installIconChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return
    }
    let channel = FlutterMethodChannel(
      name: iconChannelName,
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "currentIcon":
        result.success(UIApplication.shared.alternateIconName ?? "default")
      case "setIcon":
        guard
          let args = call.arguments as? [String: Any],
          let key = args["key"] as? String
        else {
          result.success(false)
          return
        }
        self.setIcon(key: key, result: result)
      default:
        result.notImplemented()
      }
    }
  }

  private func setIcon(key: String, result: @escaping FlutterResult) {
    let valid = [
      "default", "black", "monochrome", "chrome", "ember", "gold", "rose",
      "ocean", "sky", "mint", "forest", "violet", "midnight"
    ]
    let selected = valid.contains(key) ? key : "default"
    let iconName = selected == "default" ? nil : "Icon" + selected.capitalized

    if #available(iOS 10.3, *) {
      UIApplication.shared.setAlternateIconName(iconName) { error in
        result.success(error == nil)
      }
    } else {
      result.success(false)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
