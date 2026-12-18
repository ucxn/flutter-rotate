import CoreMotion
import Flutter
import ObjectiveC.runtime
import UIKit
private var boHomeIndicatorOverride = -1 // -1=原样, 0=常显, 1=自动淡出
private var boDeferredEdgesOverride = -1 // -1=原样, 0..15=四边掩码
private var boStatusBarAnimOverride = -1 // -1=原样, 0=none, 1=fade, 2=slide
private var boStatusBarStyleOverride = 0 // 0=原样, 1=light, 2=dark
private var boHooksInstalled = false
private var boSceneClientTouched = false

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
  private static let updateClientSettingsSel = NSSelectorFromString("_updateUIClientSettingsWithBlock:")
  private static let setInterfaceOriSel = NSSelectorFromString("setInterfaceOrientation:")
  private static let setSupportedOriSel = NSSelectorFromString("setSupportedInterfaceOrientations:")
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
    case "iosSensorLab":
      let dict = call.arguments as? [String: Any]
      let action = dict?["action"] as? String ?? "snapshot"
      let arg = dict?["arg"] as? Int ?? 0
      result(
        IosSensorLab.shared.handle(
          action: action,
          arg: arg,
          applyMask: { [weak self] mask in self?.applyIosOrientationMask(mask) },
          activeScene: { [weak self] in self?.activeWindowScene() }
        )
      )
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
    guard let scene = activeWindowScene() else { return }
    if #available(iOS 16.0, *), UIDevice.current.userInterfaceIdiom != .pad {
      scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { [weak self] _ in
        if Thread.isMainThread {
          self?.applySceneClientSettings(scene, mask: mask)
        } else {
          DispatchQueue.main.async {
            self?.applySceneClientSettings(scene, mask: mask)
          }
        }
      }
    } else {
      applySceneClientSettings(scene, mask: mask)
    }
  }

  private func orientationMaskBit(_ ori: UIInterfaceOrientation) -> UIInterfaceOrientationMask {
    switch ori {
    case .portrait:
      return .portrait
    case .portraitUpsideDown:
      return .portraitUpsideDown
    case .landscapeRight:
      return .landscapeRight
    case .landscapeLeft:
      return .landscapeLeft
    default:
      return []
    }
  }

  private func pickTargetOrientation(for mask: UIInterfaceOrientationMask) -> UIInterfaceOrientation? {
    switch UIDevice.current.orientation {
    case .portrait where mask.contains(.portrait):
      return .portrait
    case .portraitUpsideDown where mask.contains(.portraitUpsideDown):
      return .portraitUpsideDown
    case .landscapeLeft where mask.contains(.landscapeRight):
      return .landscapeRight
    case .landscapeRight where mask.contains(.landscapeLeft):
      return .landscapeLeft
    default:
      break
    }
    if mask.contains(.portrait) { return .portrait }
    if mask.contains(.landscapeRight) { return .landscapeRight }
    if mask.contains(.landscapeLeft) { return .landscapeLeft }
    if mask.contains(.portraitUpsideDown) { return .portraitUpsideDown }
    return nil
  }

  private func applySceneClientSettings(_ scene: UIWindowScene, mask: UIInterfaceOrientationMask) {
    if !boSceneClientTouched && mask == .all {
      return
    }
    let sel = BrotherOrientationPlugin.updateClientSettingsSel
    guard scene.responds(to: sel), let m = class_getInstanceMethod(type(of: scene), sel) else {
      return
    }
    boSceneClientTouched = true
    let needRotate = !mask.contains(orientationMaskBit(scene.interfaceOrientation))
    let targetOri = needRotate ? pickTargetOrientation(for: mask) : nil
    typealias UpdateFn = @convention(c) (AnyObject, Selector, @convention(block) (AnyObject) -> Void) -> Void
    let updateFn = unsafeBitCast(method_getImplementation(m), to: UpdateFn.self)
    updateFn(scene, sel, { settings in
      let sOri = BrotherOrientationPlugin.setInterfaceOriSel
      if let target = targetOri,
         settings.responds(to: sOri),
         let mOri = class_getInstanceMethod(type(of: settings), sOri) {
        typealias SetOri = @convention(c) (AnyObject, Selector, Int) -> Void
        unsafeBitCast(method_getImplementation(mOri), to: SetOri.self)(settings, sOri, target.rawValue)
      }
      let sMask = BrotherOrientationPlugin.setSupportedOriSel
      if settings.responds(to: sMask),
         let mMask = class_getInstanceMethod(type(of: settings), sMask) {
        typealias SetMask = @convention(c) (AnyObject, Selector, UInt) -> Void
        unsafeBitCast(method_getImplementation(mMask), to: SetMask.self)(settings, sMask, mask.rawValue)
      }
    })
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
  private let lock = NSLock()
  private let queue: OperationQueue = {
    let q = OperationQueue()
    q.name = "brother_orientation.ios_gravity"
    q.maxConcurrentOperationCount = 1
    q.qualityOfService = .utility
    return q
  }()
  private let motionManager = CMMotionManager()
  private var sink: FlutterEventSink?
  private var active = false
  private var usingFallbackUiDevice = false
  private var last = -1
  private var pending = -1
  private var flat = false
  private var exitFlatSin2 = 0.25 // 默认 30°
  private var enterFlatSin2 = 0.1786062 // 默认 25° 滞回
  private let tanSector = 0.46630766 // tan(25°)，与安卓端保持一致

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    onCancel(withArguments: nil)
    let deg = max(5, min(85, (arguments as? Int) ?? 30))
    let exitRad = Double(deg) * (.pi / 180.0)
    let enterRad = Double(max(0, deg - 5)) * (.pi / 180.0)
    let exitS = sin(exitRad)
    let enterS = sin(enterRad)
    let initialFallback = currentInterfaceCode()

    lock.lock()
    sink = events
    active = true
    last = -1
    pending = -1
    flat = false
    exitFlatSin2 = exitS * exitS
    enterFlatSin2 = enterS * enterS
    lock.unlock()

    if motionManager.isAccelerometerAvailable {
      usingFallbackUiDevice = false
      motionManager.accelerometerUpdateInterval = 0.08
      motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
        guard let self = self, let a = data?.acceleration else { return }
        self.processAccel(x: a.x, y: a.y, z: a.z, initialFallback: initialFallback)
      }
      return nil
    }

    // 模拟器等无硬件加速度计环境回退到系统通知
    usingFallbackUiDevice = true
    UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(onFallbackChanged),
      name: UIDevice.orientationDidChangeNotification,
      object: nil
    )
    emitFallbackCurrent()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    lock.lock()
    let wasActive = active
    active = false
    sink = nil
    last = -1
    pending = -1
    flat = false
    lock.unlock()
    guard wasActive else { return nil }
    if usingFallbackUiDevice {
      NotificationCenter.default.removeObserver(self)
      UIDevice.current.endGeneratingDeviceOrientationNotifications()
      usingFallbackUiDevice = false
    } else {
      motionManager.stopAccelerometerUpdates()
      queue.cancelAllOperations()
    }
    return nil
  }

  private func processAccel(x: Double, y: Double, z: Double, initialFallback: Int?) {
    let xy2 = x * x + y * y
    let total2 = xy2 + z * z
    if total2 < 0.04 { return }

    var toEmit: Int?
    lock.lock()
    if !active {
      lock.unlock()
      return
    }
    if flat {
      if xy2 < total2 * exitFlatSin2 {
        lock.unlock()
        return
      }
      flat = false
      pending = -1
    } else if xy2 < total2 * enterFlatSin2 {
      flat = true
      pending = -1
      // 刚进播放页时若正平放，先用当前窗口方向建一次基线，避免第一次抬起横拿被当成初始态吞掉
      if last < 0, let fallback = initialFallback {
        last = fallback
        toEmit = fallback
      }
      lock.unlock()
      if let v = toEmit { emitOnMain(v) }
      return
    }

    let ax = abs(x)
    let ay = abs(y)
    let raw: Int
    if ax < ay * tanSector {
      raw = y < 0 ? 0 : 2
    } else if ay < ax * tanSector {
      raw = x < 0 ? 1 : 3
    } else {
      pending = -1
      lock.unlock()
      return
    }

    if raw == last {
      pending = -1
    } else if last < 0 {
      // 首帧立即建立基线
      last = raw
      pending = -1
      toEmit = raw
    } else if raw == pending {
      // 连续 2 帧一致（~80ms）即确认，过滤单帧甩手尖峰
      last = raw
      pending = -1
      toEmit = raw
    } else {
      pending = raw
    }
    lock.unlock()

    if let v = toEmit { emitOnMain(v) }
  }

  private func emitOnMain(_ value: Int) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.lock.lock()
      let currentSink = self.active ? self.sink : nil
      self.lock.unlock()
      currentSink?(value)
    }
  }

  private func currentInterfaceCode() -> Int? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
      return nil
    }
    switch scene.interfaceOrientation {
    case .portrait:
      return 0
    case .landscapeRight:
      return 1
    case .portraitUpsideDown:
      return 2
    case .landscapeLeft:
      return 3
    default:
      return nil
    }
  }

  @objc private func onFallbackChanged() {
    emitFallbackCurrent()
  }

  private func emitFallbackCurrent() {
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
    lock.lock()
    let shouldEmit = active && value != last
    if shouldEmit { last = value }
    let currentSink = shouldEmit ? sink : nil
    lock.unlock()
    currentSink?(value)
  }
}