import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Los audios van como carpeta "audio" dentro del bundle; Dart pide la ruta para reproducirlos.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "EbpBundle") {
      let channel = FlutterMethodChannel(name: "ebp/bundle", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        if call.method == "resourcePath" {
          result(Bundle.main.resourcePath)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
