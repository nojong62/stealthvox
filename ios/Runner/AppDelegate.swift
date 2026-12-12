import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = self.registrar(forPlugin: "DuoVoicePrivateStorage") {
      let channel = FlutterMethodChannel(
        name: "stealthvox/duo_voice_storage",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "privateDirectory" else {
          result(FlutterMethodNotImplemented)
          return
        }
        do {
          let manager = FileManager.default
          let support = try manager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
          )
          var folder = support.appendingPathComponent("DuoVoicePrivate", isDirectory: true)
          try manager.createDirectory(at: folder, withIntermediateDirectories: true)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try folder.setResourceValues(values)
          result(folder.path)
        } catch {
          result(FlutterError(code: "duo_voice_storage", message: "Private storage unavailable", details: nil))
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
