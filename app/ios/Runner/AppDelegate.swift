import Flutter
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var screenshotChannel: FlutterEventChannel?
  private var screenshotStreamHandler: ScreenshotStreamHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let handler = ScreenshotStreamHandler()
    let messenger = engineBridge.applicationRegistrar.messenger()
    let channel = FlutterEventChannel(
      name: "app.whotook/screenshots",
      binaryMessenger: messenger
    )
    channel.setStreamHandler(handler)
    FlutterMethodChannel(
      name: "app.whotook/screenshots_probe",
      binaryMessenger: messenger
    ).setMethodCallHandler { call, result in
      if call.method == "isSupported" {
        result(true)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    screenshotStreamHandler = handler
    screenshotChannel = channel

    FlutterMethodChannel(
      name: "app.whotook/distribution",
      binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "receiptEnvironment" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self else {
        result("sideloaded")
        return
      }
      self.resolveReceiptEnvironment { env in
        result(env)
      }
    }
  }

  /// TestFlight installs carry a sandboxReceipt or StoreKit 2 sandbox
  /// AppTransaction, App Store installs carry production receipts.
  /// AltStore/SideStore/TrollStore re-signs have neither.
  private func resolveReceiptEnvironment(completion: @escaping (String) -> Void) {
    if let receipt = Bundle.main.appStoreReceiptURL {
      if receipt.lastPathComponent == "sandboxReceipt" {
        completion("testflight")
        return
      }
      if FileManager.default.fileExists(atPath: receipt.path) {
        completion("app_store")
        return
      }
    }
    if #available(iOS 16.0, *) {
      Task {
        do {
          let verification = try await AppTransaction.shared
          let tx: AppTransaction
          switch verification {
          case .verified(let verified):
            tx = verified
          case .unverified(let unverified, _):
            tx = unverified
          }
          let env: String
          if tx.environment == .production {
            env = "app_store"
          } else if tx.environment == .sandbox {
            env = "testflight"
          } else {
            env = "sideloaded"
          }
          DispatchQueue.main.async {
            completion(env)
          }
        } catch {
          DispatchQueue.main.async {
            completion("sideloaded")
          }
        }
      }
      return
    }
    completion("sideloaded")
  }
}

/// Bridges `UIApplication.userDidTakeScreenshotNotification` to an event stream.
/// The observer only exists between `onListen` and `onCancel`.
private final class ScreenshotStreamHandler: NSObject, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var observer: NSObjectProtocol?

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    guard observer == nil else { return nil }
    observer = NotificationCenter.default.addObserver(
      forName: UIApplication.userDidTakeScreenshotNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      let timestamp = Int(Date().timeIntervalSince1970 * 1000)
      DispatchQueue.main.async {
        self?.eventSink?(timestamp)
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if let observer {
      NotificationCenter.default.removeObserver(observer)
    }
    observer = nil
    eventSink = nil
    return nil
  }

  deinit {
    if let observer {
      NotificationCenter.default.removeObserver(observer)
    }
  }
}
