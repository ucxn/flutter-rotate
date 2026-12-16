import Flutter
import ObjectiveC.runtime
import UIKit
private var boHomeIndicatorOverride = -1 // -1=原样, 0=常显, 1=自动淡出
private var boDeferredEdgesOverride = -1 // -1=原样, 0..15=四边掩码
private var boStatusBarAnimOverride = -1 // -1=原样, 0=none, 1=fade, 2=slide
private var boStatusBarStyleOverride = 0 // 0=原样, 1=light, 2=dark
private var boHooksInstalled = false

private func boSwizzle(_ cls: AnyClass, _ original: Selector, _ replacement: Selector) {
  guard let origMethod = class_getInstanceMethod(cls, original),
        let replMethod = class_getInstanceMethod(cls, replacement) else {
    return
  }
  let added = class_addMethod(
    cls,
    original,
    method_getImplementation(replMethod),
    method_getTypeEncoding(replMethod)
  )
  if added {
    class_replaceMethod(
      cls,
      replacement,
      method_getImplementation(origMethod),
      method_getTypeEncoding(origMethod)
    )
  } else {
    method_exchangeImplementations(origMethod, replMethod)
  }
}

private func boInstallViewControllerHooksOnce() {
  guard !boHooksInstalled else { return }
  boHooksInstalled = true
  let cls: AnyClass = FlutterViewController.self
  boSwizzle(
    cls,
    #selector(getter: UIViewController.prefersHomeIndicatorAutoHidden),
    #selector(FlutterViewController.bo_prefersHomeIndicatorAutoHidden)
  )
  boSwizzle(
    cls,
    #selector(getter: UIViewController.preferredScreenEdgesDeferringSystemGestures),
    #selector(FlutterViewController.bo_preferredScreenEdgesDeferringSystemGestures)
  )
  boSwizzle(
    cls,
    #selector(getter: UIViewController.preferredStatusBarUpdateAnimation),
    #selector(FlutterViewController.bo_preferredStatusBarUpdateAnimation)
  )
  boSwizzle(
    cls,
    #selector(getter: UIViewController.preferredStatusBarStyle),
    #selector(FlutterViewController.bo_preferredStatusBarStyle)
  )
}

extension FlutterViewController {
  @objc func bo_prefersHomeIndicatorAutoHidden() -> Bool {
    if boHomeIndicatorOverride < 0 {
      return self.bo_prefersHomeIndicatorAutoHidden()
    }
    return boHomeIndicatorOverride != 0
  }

  @objc func bo_preferredScreenEdgesDeferringSystemGestures() -> UIRectEdge {
    if boDeferredEdgesOverride < 0 {
      return self.bo_preferredScreenEdgesDeferringSystemGestures()
    }
    var edges: UIRectEdge = []
    if (boDeferredEdgesOverride & 1) != 0 { edges.insert(.top) }
    if (boDeferredEdgesOverride & 2) != 0 { edges.insert(.left) }
    if (boDeferredEdgesOverride & 4) != 0 { edges.insert(.bottom) }
    if (boDeferredEdgesOverride & 8) != 0 { edges.insert(.right) }
    return edges
  }

  @objc func bo_preferredStatusBarUpdateAnimation() -> UIStatusBarAnimation {
    switch boStatusBarAnimOverride {
    case 0:
      return .none
    case 1:
      return .fade
    case 2:
      return .slide
    default:
      return self.bo_preferredStatusBarUpdateAnimation()
    }
  }

  @objc func bo_preferredStatusBarStyle() -> UIStatusBarStyle {
    if boStatusBarStyleOverride == 1 {
      return .lightContent
    }
    if boStatusBarStyleOverride == 2 {
      return .darkContent
    }
    return self.bo_preferredStatusBarStyle()
  }
}

@objc public class BrotherOrientationPlugin: NSObject, FlutterPlugin {
  private let gravityHandler = IosGravityStreamHandler()

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = BrotherOrientationPlugin()
    let methodChannel = FlutterMethodChannel(
      name: "brother_orientation/method",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(instance, channel: methodChannel)

    let gravityChannel = FlutterEventChannel(
      name: "brother_orientation/gravity",
      binaryMessenger: registrar.messenger()
    )
    gravityChannel.setStreamHandler(instance.gravityHandler)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "currentOrientation":
      result(currentOrientationCode())
    case "setIosOrientation":
      if let maskBits = call.arguments as? Int {
        applyIosOrientationMask(maskBits)
      }
      result(nil)
    case "setIosSystemBars":
      if let args = call.arguments as? [Int], args.count >= 4 {
        applyIosSystemBars(args)
      }
      result(nil)
    case "iosLab":
      IosRotationLab.handle(call.arguments, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func activeWindowScene() -> UIWindowScene? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    return scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
  }

  private func activeRootViewController() -> UIViewController? {
    guard let scene = activeWindowScene() else { return nil }
    return scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
      ?? scene.windows.first?.rootViewController
  }

  private func currentOrientationCode() -> Int? {
    guard let scene = activeWindowScene() else { return nil }
    switch scene.interfaceOrientation {
    case .portrait:
      return 1
    case .portraitUpsideDown:
      return 9
    case .landscapeRight:
      return 0
    case .landscapeLeft:
      return 8
    default:
      return nil
    }
  }

  private func applyIosOrientationMask(_ maskBits: Int) {
    var mask: UIInterfaceOrientationMask = []
    if (maskBits & 1) != 0 { mask.insert(.portrait) }
    if (maskBits & 2) != 0 { mask.insert(.portraitUpsideDown) }
    if (maskBits & 4) != 0 { mask.insert(.landscapeRight) }
    if (maskBits & 8) != 0 { mask.insert(.landscapeLeft) }
    if mask.isEmpty { mask = .all }
    if #available(iOS 16.0, *) {
      guard let scene = activeWindowScene() else { return }
      scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
    }
  }

  private func applyIosSystemBars(_ args: [Int]) {
    if args[0] >= 0 || args[1] >= 0 || args[2] >= 0 || args[3] != 0 {
      boInstallViewControllerHooksOnce()
    } else if !boHooksInstalled {
      return
    }
    boHomeIndicatorOverride = args[0]
    boDeferredEdgesOverride = args[1]
    boStatusBarAnimOverride = args[2]
    boStatusBarStyleOverride = args[3]
    guard let vc = activeRootViewController() else { return }
    vc.setNeedsUpdateOfHomeIndicatorAutoHidden()
    vc.setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
    vc.setNeedsStatusBarAppearanceUpdate()
  }
}

private final class IosGravityStreamHandler: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var last = -1

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    onCancel(withArguments: nil)
    sink = events
    UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(onChanged),
      name: UIDevice.orientationDidChangeNotification,
      object: nil
    )
    emitCurrent()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    guard sink != nil else { return nil }
    NotificationCenter.default.removeObserver(self)
    UIDevice.current.endGeneratingDeviceOrientationNotifications()
    sink = nil
    last = -1
    return nil
  }

  @objc private func onChanged() {
    emitCurrent()
  }

  private func emitCurrent() {
    let value: Int
    switch UIDevice.current.orientation {
    case .portrait:
      value = 0
    case .landscapeLeft:
      value = 1
    case .portraitUpsideDown:
      value = 2
    case .landscapeRight:
      value = 3
    default:
      return
    }
    if value != last {
      last = value
      sink?(value)
    }
  }
}