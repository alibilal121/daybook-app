import Flutter
import UIKit
import CoreMotion

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let stepCounter = CMPedometer()
  private func registerSteps(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.erydu.book/steps", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "stepsBetween",
            let args = call.arguments as? [String: NSNumber],
            let from = args["from"]?.doubleValue,
            let to = args["to"]?.doubleValue else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard CMPedometer.isStepCountingAvailable() else {
        result(FlutterError(code: "steps_unavailable", message: "Step counting unavailable", details: nil))
        return
      }
      self?.stepCounter.queryPedometerData(
        from: Date(timeIntervalSince1970: from / 1000),
        to: Date(timeIntervalSince1970: to / 1000)
      ) { data, error in
        DispatchQueue.main.async {
          if let error = error {
            result(FlutterError(code: "steps_permission", message: error.localizedDescription, details: nil))
          } else {
            result(data?.numberOfSteps.intValue ?? 0)
          }
        }
      }
    }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerSteps(with: engineBridge.applicationRegistrar.messenger())
  }
}
