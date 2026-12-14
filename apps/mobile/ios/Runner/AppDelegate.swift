import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Show local reminder notifications while the app is in the foreground.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerFileChannel(engineBridge.pluginRegistry)
  }

  /// `voicemind/files`: marks downloaded speech models (75–470 MB,
  /// re-downloadable) as excluded from iCloud/iTunes backup, as Apple's
  /// storage guidelines require, and reports the device's physical memory
  /// so models too large for the phone are not offered.
  private func registerFileChannel(_ registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "VoiceMindFiles") else { return }
    let channel = FlutterMethodChannel(
      name: "voicemind/files", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      if call.method == "physicalMemoryMb" {
        result(Int(ProcessInfo.processInfo.physicalMemory / (1024 * 1024)))
        return
      }
      guard call.method == "excludeFromBackup",
        let args = call.arguments as? [String: Any],
        let path = args["path"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      var url = URL(fileURLWithPath: path)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      do {
        try url.setResourceValues(values)
        result(nil)
      } catch {
        result(FlutterError(code: "exclude_failed", message: error.localizedDescription, details: nil))
      }
    }
  }
}
