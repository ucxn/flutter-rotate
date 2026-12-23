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
  private let proposedHandler = IosProposedStreamHandler()
  private let gravityHandler = IosGravityStreamHandler()
  private var uiDeviceNotifsStarted = false
  private var autoAllowedMask = 0
  private var lastAutoAppliedBit = 0

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = BrotherOrientationPlugin()
    registrar.addMethodCallDelegate(
      instance,
      channel: FlutterMethodChannel(
        name: "brother_orientation/method",
        binaryMessenger: registrar.messenger()
      )
    )
    FlutterEventChannel(
      name: "brother_orientation/proposed",
      binaryMessenger: registrar.messenger()
    ).setStreamHandler(instance.proposedHandler)
    FlutterEventChannel(
      name: "brother_orientation/gravity",
      binaryMessenger: registrar.messenger()
    ).setStreamHandler(instance.gravityHandler)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "systemAutoRotate":
      result(isSystemAutoRotateEnabled())
    case "currentOrientation":
      result(currentOrientationCode())
    case "setIosOrientation":
      if let rawMask = call.arguments as? Int {
        handleSetIosOrientation(rawMask)
      }
      result(nil)
    case "updateGravityConfig":
      if let deg = call.arguments as? Int {
        gravityHandler.updateAngle(deg)
      }
      result(nil)
    case "setIosSystemBars":
      if let args = call.arguments as? [Int], args.count >= 4 {
        applyIosSystemBars(args)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func isSystemAutoRotateEnabled() -> Bool {
    if !uiDeviceNotifsStarted {
      uiDeviceNotifsStarted = true
      UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    }
    let ui = UIDevice.current.orientation.rawValue
    if ui == 0 {
      return false
    }
    let bks = proposedHandler.activeOrientation() ?? boReadOneShotBksOrientation()
    if bks != 0 && bks != ui {
      return false
    }
    return true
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

  private func handleSetIosOrientation(_ rawMask: Int) {
    let maskBits = rawMask & 0x0F
    let effectiveMask = maskBits == 0 ? 0x0F : maskBits
    if (rawMask & 0x100) != 0 && effectiveMask.nonzeroBitCount > 1 {
      autoAllowedMask = effectiveMask
      lastAutoAppliedBit = 0
      proposedHandler.setAutoRotateCallback { [weak self] bit in
        guard let self = self,
              self.autoAllowedMask != 0,
              (bit & self.autoAllowedMask) != 0,
              bit != self.lastAutoAppliedBit else {
          return
        }
        self.lastAutoAppliedBit = bit
        self.applyIosOrientationMask(bit)
      }
      if lastAutoAppliedBit == 0 {
        applyIosOrientationMask(effectiveMask)
      }
      return
    }
    if autoAllowedMask != 0 {
      autoAllowedMask = 0
      lastAutoAppliedBit = 0
      proposedHandler.setAutoRotateCallback(nil)
    }
    applyIosOrientationMask(effectiveMask)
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
    let targetOri = !mask.contains(orientationMaskBit(scene.interfaceOrientation))
      ? pickTargetOrientation(for: mask)
      : nil
    typealias UpdateFn = @convention(c) (AnyObject, Selector, @convention(block) (AnyObject) -> Void) -> Void
    unsafeBitCast(method_getImplementation(m), to: UpdateFn.self)(scene, sel, { settings in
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

private func boCallBoolSetter(_ obj: AnyObject, _ selName: String, _ val: Bool) {
  let sel = NSSelectorFromString(selName)
  guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
    return
  }
  typealias Fn = @convention(c) (AnyObject, Selector, Bool) -> Void
  unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel, val)
}

private func boCallObjectSetter(_ obj: AnyObject, _ selName: String, _ val: AnyObject?) {
  let sel = NSSelectorFromString(selName)
  guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
    return
  }
  typealias Fn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void
  unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel, val)
}

private func boCallIntGetter(_ obj: AnyObject, _ selName: String) -> Int? {
  let sel = NSSelectorFromString(selName)
  guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
    return nil
  }
  let retPtr = method_copyReturnType(m)
  let enc = String(cString: retPtr)
  free(retPtr)
  if enc.hasPrefix("q") || enc.hasPrefix("Q") || enc.hasPrefix("l") || enc.hasPrefix("L") {
    typealias Fn64 = @convention(c) (AnyObject, Selector) -> Int64
    return Int(unsafeBitCast(method_getImplementation(m), to: Fn64.self)(obj, sel))
  }
  typealias Fn32 = @convention(c) (AnyObject, Selector) -> Int32
  return Int(unsafeBitCast(method_getImplementation(m), to: Fn32.self)(obj, sel))
}

private func boReadOneShotBksOrientation() -> Int {
  guard let cls = NSClassFromString("BKSAccelerometer") as? NSObject.Type else {
    return 0
  }
  let obj = cls.init()
  boCallBoolSetter(obj, "setPassiveOrientationEvents:", false)
  boCallBoolSetter(obj, "setOrientationEventsEnabled:", true)
  let val = boCallIntGetter(obj, "currentDeviceOrientation") ?? 0
  boCallBoolSetter(obj, "setOrientationEventsEnabled:", false)
  return val
}

private final class BksOrientationDelegate: NSObject {
  var onOrientation: ((Int32) -> Void)?

  @objc(accelerometer:didChangeDeviceOrientation:)
  func bksAccelerometer(_ acc: AnyObject, didChangeDeviceOrientation orientation: Int32) {
    onOrientation?(orientation)
  }
}

private final class IosProposedStreamHandler: NSObject, FlutterStreamHandler {
  private let lock = NSLock()
  private var bksObject: NSObject?
  private var bksDelegate: BksOrientationDelegate?
  private var sink: FlutterEventSink?
  private var active = false
  private var last = -1
  private var autoCallback: ((Int) -> Void)?
  private var lastAutoBit = 0
  private var pausedForBackground = false

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func onDidEnterBackground() {
    lock.lock()
    let obj = bksObject
    if obj != nil { pausedForBackground = true }
    lock.unlock()
    if let obj = obj {
      boCallBoolSetter(obj, "setOrientationEventsEnabled:", false)
    }
  }

  @objc private func onWillEnterForeground() {
    lock.lock()
    let obj = pausedForBackground ? bksObject : nil
    pausedForBackground = false
    lock.unlock()
    guard let obj = obj else { return }
    boCallBoolSetter(obj, "setOrientationEventsEnabled:", true)
    if let initial = boCallIntGetter(obj, "currentDeviceOrientation") {
      handleRawOrientation(initial)
    }
  }

  func activeOrientation() -> Int? {
    lock.lock()
    let obj = bksObject
    lock.unlock()
    guard let obj = obj else { return nil }
    return boCallIntGetter(obj, "currentDeviceOrientation")
  }

  private func ensureBksStarted() -> NSObject? {
    lock.lock()
    if let existing = bksObject {
      lock.unlock()
      return existing
    }
    lock.unlock()
    guard let cls = NSClassFromString("BKSAccelerometer") as? NSObject.Type else {
      return nil
    }
    let obj = cls.init()
    let delegate = BksOrientationDelegate()
    delegate.onOrientation = { [weak self] raw in
      self?.handleRawOrientation(Int(raw))
    }
    lock.lock()
    if let existing = bksObject {
      lock.unlock()
      return existing
    }
    bksObject = obj
    bksDelegate = delegate
    lock.unlock()
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(onDidEnterBackground),
      name: UIApplication.didEnterBackgroundNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(onWillEnterForeground),
      name: UIApplication.willEnterForegroundNotification,
      object: nil
    )
    boCallObjectSetter(obj, "setDelegate:", delegate)
    boCallBoolSetter(obj, "setPassiveOrientationEvents:", false)
    boCallBoolSetter(obj, "setOrientationEventsEnabled:", true)
    return obj
  }

  private func stopBksIfIdle() {
    lock.lock()
    if active || autoCallback != nil {
      lock.unlock()
      return
    }
    let obj = bksObject
    bksObject = nil
    bksDelegate = nil
    pausedForBackground = false
    lock.unlock()
    if let obj = obj {
      NotificationCenter.default.removeObserver(self)
      boCallBoolSetter(obj, "setOrientationEventsEnabled:", false)
      boCallObjectSetter(obj, "setDelegate:", nil)
    }
  }

  func setAutoRotateCallback(_ cb: ((Int) -> Void)?) {
    lock.lock()
    autoCallback = cb
    lastAutoBit = 0
    lock.unlock()
    if cb == nil {
      stopBksIfIdle()
      return
    }
    if let obj = ensureBksStarted(),
       let initial = boCallIntGetter(obj, "currentDeviceOrientation") {
      let bit = Self.rawToMaskBit(initial)
      if bit != 0 {
        lock.lock()
        lastAutoBit = bit
        lock.unlock()
        if Thread.isMainThread {
          cb?(bit)
        } else {
          DispatchQueue.main.async { cb?(bit) }
        }
      }
    }
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    lock.lock()
    sink = events
    active = true
    last = -1
    lock.unlock()
    if let obj = ensureBksStarted(),
       let initial = boCallIntGetter(obj, "currentDeviceOrientation") {
      handleRawOrientation(initial)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    lock.lock()
    active = false
    sink = nil
    last = -1
    lock.unlock()
    stopBksIfIdle()
    return nil
  }

  private static func rawToMaskBit(_ raw: Int) -> Int {
    switch raw {
    case 1:
      return 1
    case 2:
      return 2
    case 3:
      return 4
    case 4:
      return 8
    default:
      return 0
    }
  }

  private func handleRawOrientation(_ raw: Int) {
    let mapped: Int
    let bit: Int
    switch raw {
    case 1:
      mapped = 0
      bit = 1
    case 3:
      mapped = 1
      bit = 4
    case 2:
      mapped = 2
      bit = 2
    case 4:
      mapped = 3
      bit = 8
    default:
      return
    }
    lock.lock()
    let shouldEmitSink = active && mapped != last
    if shouldEmitSink { last = mapped }
    let shouldEmitAuto = autoCallback != nil && bit != lastAutoBit
    if shouldEmitAuto { lastAutoBit = bit }
    lock.unlock()
    if !shouldEmitSink && !shouldEmitAuto { return }
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.lock.lock()
      let liveSink = shouldEmitSink && self.active ? self.sink : nil
      let liveAuto = shouldEmitAuto ? self.autoCallback : nil
      self.lock.unlock()
      liveSink?(mapped)
      liveAuto?(bit)
    }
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
  private var last = -2
  private var pending = -1
  private var flat = false
  private var exitFlatSin2 = 0.25 // 默认 30°
  private var enterFlatSin2 = 0.1786062 // 默认 25° 滞回
  private let tanSector = 0.46630766 // tan(25°)，与安卓端保持一致

  private static func tiltSin2(_ deg: Int) -> Double {
    if deg <= 0 { return 0.0 }
    if deg > 90 { return 2.0 }
    let s = sin(Double(deg) * (.pi / 180.0))
    return s * s
  }

  func updateAngle(_ deg: Int) {
    let exitSin2 = IosGravityStreamHandler.tiltSin2(deg)
    let enterSin2 = IosGravityStreamHandler.tiltSin2(deg - 5)
    lock.lock()
    exitFlatSin2 = exitSin2
    enterFlatSin2 = enterSin2
    lock.unlock()
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    onCancel(withArguments: nil)
    guard motionManager.isAccelerometerAvailable else {
      return nil
    }
    let deg = (arguments as? Int) ?? 30
    let exitSin2 = IosGravityStreamHandler.tiltSin2(deg)
    let enterSin2 = IosGravityStreamHandler.tiltSin2(deg - 5)

    lock.lock()
    sink = events
    active = true
    last = -2
    pending = -1
    flat = false
    exitFlatSin2 = exitSin2
    enterFlatSin2 = enterSin2
    lock.unlock()

    motionManager.accelerometerUpdateInterval = 0.08
    motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
      guard let self = self, let a = data?.acceleration else { return }
      self.processAccel(x: a.x, y: a.y, z: a.z)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    lock.lock()
    let wasActive = active
    active = false
    sink = nil
    last = -2
    pending = -1
    flat = false
    lock.unlock()
    guard wasActive else { return nil }
    motionManager.stopAccelerometerUpdates()
    queue.cancelAllOperations()
    return nil
  }

  private func processAccel(x: Double, y: Double, z: Double) {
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
      if last == -2 {
        last = -1
        toEmit = -1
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
      last = raw
      pending = -1
      toEmit = raw
    } else if raw == pending {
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
}