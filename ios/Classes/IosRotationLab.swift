import Flutter
import ObjectiveC.runtime
import UIKit

private var boLabSupportedMask: UInt = 0 // 0=不干预
private var boLabSpoofFullScreen = false
private var boLabNativeViewTurns = 0 // 0..3: 仅旋转 FlutterViewController.view
private var boLabNativeWindowTurns = 0 // 0..3: 直接旋转整个 UIWindow
private var boLabOrigWindowBounds: CGRect?
private var boLabOrigWindowCenter: CGPoint?

private var boLabVcHooked = false
private var boLabBundleHooked = false
private var boLabLayoutHooked = false

private func boLabSwizzle(_ cls: AnyClass, _ original: Selector, _ replacement: Selector) {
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

private func boLabInstallVcHookOnce() {
  guard !boLabVcHooked else { return }
  boLabVcHooked = true
  boLabSwizzle(
    FlutterViewController.self,
    #selector(getter: UIViewController.supportedInterfaceOrientations),
    #selector(FlutterViewController.boLab_supportedInterfaceOrientations)
  )
}

private func boLabInstallBundleHookOnce() {
  guard !boLabBundleHooked else { return }
  boLabBundleHooked = true
  boLabSwizzle(
    Bundle.self,
    #selector(Bundle.object(forInfoDictionaryKey:)),
    #selector(Bundle.boLab_object(forInfoDictionaryKey:))
  )
  boLabSwizzle(
    Bundle.self,
    #selector(getter: Bundle.infoDictionary),
    #selector(Bundle.boLab_infoDictionary)
  )
}

private func boLabInstallLayoutHookOnce() {
  guard !boLabLayoutHooked else { return }
  boLabLayoutHooked = true
  boLabSwizzle(
    UIWindow.self,
    #selector(UIWindow.layoutSubviews),
    #selector(UIWindow.boLab_layoutSubviews)
  )
  boLabSwizzle(
    FlutterViewController.self,
    #selector(UIViewController.viewDidLayoutSubviews),
    #selector(FlutterViewController.boLab_viewDidLayoutSubviews)
  )
}

private func boLabApproxTransform(_ a: CGAffineTransform, _ b: CGAffineTransform) -> Bool {
  return abs(a.a - b.a) < 0.001 && abs(a.b - b.b) < 0.001
    && abs(a.c - b.c) < 0.001 && abs(a.d - b.d) < 0.001
    && abs(a.tx - b.tx) < 0.5 && abs(a.ty - b.ty) < 0.5
}

private func boLabApproxRect(_ a: CGRect, _ b: CGRect) -> Bool {
  return abs(a.origin.x - b.origin.x) < 0.5 && abs(a.origin.y - b.origin.y) < 0.5
    && abs(a.size.width - b.size.width) < 0.5 && abs(a.size.height - b.size.height) < 0.5
}

private func boLabApproxPoint(_ a: CGPoint, _ b: CGPoint) -> Bool {
  return abs(a.x - b.x) < 0.5 && abs(a.y - b.y) < 0.5
}

private func boLabApplyNativeViewTransform(window: UIWindow, view: UIView) {
  let turns = boLabNativeViewTurns & 3
  let wb = window.bounds
  let angle = CGFloat(turns) * (.pi / 2.0)
  let targetTransform = turns == 0 ? CGAffineTransform.identity : CGAffineTransform(rotationAngle: angle)
  let targetBounds = (turns & 1) == 1
    ? CGRect(x: 0, y: 0, width: wb.height, height: wb.width)
    : CGRect(x: 0, y: 0, width: wb.width, height: wb.height)
  let targetCenter = CGPoint(x: wb.width * 0.5, y: wb.height * 0.5)
  if turns == 0 {
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
  } else {
    view.autoresizingMask = []
  }
  if !boLabApproxTransform(view.transform, targetTransform) {
    view.transform = targetTransform
  }
  if !boLabApproxRect(view.bounds, targetBounds) {
    view.bounds = targetBounds
  }
  if !boLabApproxPoint(view.center, targetCenter) {
    view.center = targetCenter
  }
}

private func boLabApplyNativeWindowTransform(window: UIWindow) {
  let turns = boLabNativeWindowTurns & 3
  if boLabOrigWindowBounds == nil {
    boLabOrigWindowBounds = window.bounds
    boLabOrigWindowCenter = window.center
  }
  guard let orig = boLabOrigWindowBounds, let origCenter = boLabOrigWindowCenter else { return }
  let angle = CGFloat(turns) * (.pi / 2.0)
  let targetTransform = turns == 0 ? CGAffineTransform.identity : CGAffineTransform(rotationAngle: angle)
  let targetBounds = (turns & 1) == 1
    ? CGRect(x: 0, y: 0, width: orig.height, height: orig.width)
    : CGRect(x: 0, y: 0, width: orig.width, height: orig.height)
  if !boLabApproxTransform(window.transform, targetTransform) {
    window.transform = targetTransform
  }
  if !boLabApproxRect(window.bounds, targetBounds) {
    window.bounds = targetBounds
  }
  if !boLabApproxPoint(window.center, origCenter) {
    window.center = origCenter
  }
  if let rootView = window.rootViewController?.view {
    let rb = CGRect(origin: .zero, size: targetBounds.size)
    if !boLabApproxRect(rootView.frame, rb) {
      rootView.frame = rb
    }
  }
  if turns == 0 {
    boLabOrigWindowBounds = nil
    boLabOrigWindowCenter = nil
  }
}

extension FlutterViewController {
  @objc func boLab_supportedInterfaceOrientations() -> UIInterfaceOrientationMask {
    if boLabSupportedMask != 0 {
      return UIInterfaceOrientationMask(rawValue: boLabSupportedMask)
    }
    return self.boLab_supportedInterfaceOrientations()
  }

  @objc func boLab_viewDidLayoutSubviews() {
    self.boLab_viewDidLayoutSubviews()
    if boLabNativeViewTurns != 0, let w = self.view.window {
      boLabApplyNativeViewTransform(window: w, view: self.view)
    }
  }
}

extension UIWindow {
  @objc func boLab_layoutSubviews() {
    self.boLab_layoutSubviews()
    if boLabNativeViewTurns != 0, let vc = self.rootViewController as? FlutterViewController {
      boLabApplyNativeViewTransform(window: self, view: vc.view)
    }
  }
}

extension Bundle {
  @objc func boLab_object(forInfoDictionaryKey key: String) -> Any? {
    if boLabSpoofFullScreen && self === Bundle.main && key == "UIRequiresFullScreen" {
      return NSNumber(value: true)
    }
    return self.boLab_object(forInfoDictionaryKey: key)
  }

  @objc func boLab_infoDictionary() -> [String: Any]? {
    var dict = self.boLab_infoDictionary()
    if boLabSpoofFullScreen && self === Bundle.main {
      if dict == nil { dict = [:] }
      dict?["UIRequiresFullScreen"] = NSNumber(value: true)
    }
    return dict
  }
}

private final class BoLabModalViewController: UIViewController {
  private let targetMask: UIInterfaceOrientationMask
  private let targetOrientation: UIInterfaceOrientation
  private let statusLabel = UILabel()

  init(mask: UIInterfaceOrientationMask, orientation: UIInterfaceOrientation) {
    self.targetMask = mask
    self.targetOrientation = orientation
    super.init(nibName: nil, bundle: nil)
    self.modalPresentationStyle = .fullScreen
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError()
  }

  override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    return targetMask
  }

  override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    return targetOrientation
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = UIColor(white: 0.08, alpha: 1.0)

    statusLabel.numberOfLines = 0
    statusLabel.textColor = .white
    statusLabel.font = UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)
    statusLabel.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(statusLabel)

    let closeBtn = UIButton(type: .system)
    closeBtn.setTitle("关闭原生全屏模态页", for: .normal)
    closeBtn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
    closeBtn.setTitleColor(.white, for: .normal)
    closeBtn.backgroundColor = UIColor.systemRed
    closeBtn.layer.cornerRadius = 10
    closeBtn.translatesAutoresizingMaskIntoConstraints = false
    closeBtn.addTarget(self, action: #selector(onClose), for: .touchUpInside)
    view.addSubview(closeBtn)

    NSLayoutConstraint.activate([
      statusLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
      statusLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
      statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 32),
      closeBtn.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      closeBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
      closeBtn.widthAnchor.constraint(equalToConstant: 240),
      closeBtn.heightAnchor.constraint(equalToConstant: 52),
    ])
    refreshStatus(extra: "刚弹出，正在尝试请求场景方向...")
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    var errMsg = "未触发错误回调"
    if #available(iOS 16.0, *) {
      setNeedsUpdateOfSupportedInterfaceOrientations()
      view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: targetMask)) { err in
        let ns = err as NSError
        errMsg = "报错: [\(ns.domain) code=\(ns.code)] \(ns.localizedDescription)"
        DispatchQueue.main.async { [weak self] in
          self?.refreshStatus(extra: errMsg)
        }
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
      self?.refreshStatus(extra: errMsg)
    }
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    refreshStatus(extra: nil)
  }

  private var lastExtra = ""

  private func refreshStatus(extra: String?) {
    if let extra = extra { lastExtra = extra }
    let ori = view.window?.windowScene?.interfaceOrientation.rawValue ?? -1
    let vb = view.bounds
    let wb = view.window?.bounds ?? .zero
    statusLabel.text = """
    【原生全屏模态页实测】
    目标界面方向编号: \(targetOrientation.rawValue)
    当前场景方向编号: \(ori) (\(IosRotationLab.oriName(ori)))
    窗口尺寸: \(Int(wb.width)) x \(Int(wb.height))
    模态页尺寸: \(Int(vb.width)) x \(Int(vb.height))
    \(lastExtra)
    """
  }

  @objc private func onClose() {
    dismiss(animated: true)
  }
}

enum IosRotationLab {
  static func oriName(_ raw: Int) -> String {
    switch raw {
    case 1: return "正竖(1)"
    case 2: return "倒竖(2)"
    case 3: return "左横·听筒在左(UI=3)"
    case 4: return "右横·听筒在右(UI=4)"
    default: return "未知(\(raw))"
    }
  }

  private static func devOriName(_ o: UIDeviceOrientation) -> String {
    switch o {
    case .portrait: return "正竖(1)"
    case .portraitUpsideDown: return "倒竖(2)"
    case .landscapeLeft: return "左横·听筒在左(Dev=3)"
    case .landscapeRight: return "右横·听筒在右(Dev=4)"
    case .faceUp: return "面朝上(5)"
    case .faceDown: return "面朝下(6)"
    default: return "未知(\(o.rawValue))"
    }
  }

  private static func maskFor(_ targetOri: Int) -> (UIInterfaceOrientationMask, UIInterfaceOrientation) {
    switch targetOri {
    case 2: return (.portraitUpsideDown, .portraitUpsideDown)
    case 3: return (.landscapeRight, .landscapeRight)
    case 4: return (.landscapeLeft, .landscapeLeft)
    default: return (.portrait, .portrait)
    }
  }

  private static func activeScene() -> UIWindowScene? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    return scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
  }

  private static func activeWindow() -> UIWindow? {
    guard let scene = activeScene() else { return nil }
    return scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first
  }

  private static func activeRootVC() -> UIViewController? {
    return activeWindow()?.rootViewController
  }

  private static func formatRect(_ r: CGRect) -> String {
    return "\(Int(r.width))x\(Int(r.height))"
  }

  static func handle(_ args: Any?, result: @escaping FlutterResult) {
    guard let dict = args as? [String: Any],
          let action = dict["action"] as? String else {
      result("参数错误")
      return
    }
    let target = (dict["arg"] as? Int) ?? 3

    switch action {
    case "info":
      result(collectInfo())
    case "official":
      runOfficial(target: target, spoof: false, result: result)
    case "spoofBundle":
      boLabSpoofFullScreen = (target != 0)
      if boLabSpoofFullScreen { boLabInstallBundleHookOnce() }
      let v = Bundle.main.object(forInfoDictionaryKey: "UIRequiresFullScreen")
      result("进程内配置撒谎开关: \(boLabSpoofFullScreen ? "开启" : "关闭")\n此刻进程内查全屏配置返回: \(String(describing: v))")
    case "officialSpoof":
      runOfficial(target: target, spoof: true, result: result)
    case "winSetRotatable":
      runWindowPrivate(
        selectorName: "_setRotatableViewOrientation:updateStatusBar:duration:force:",
        target: target,
        kind: 1,
        result: result
      )
    case "winRotateWindow":
      runWindowPrivate(
        selectorName: "_rotateWindowToOrientation:updateStatusBar:duration:skipCallbacks:",
        target: target,
        kind: 1,
        result: result
      )
    case "winSetRotatable3":
      runWindowPrivate(
        selectorName: "_setRotatableViewOrientation:duration:force:",
        target: target,
        kind: 2,
        result: result
      )
    case "winUpdateToOri":
      runWindowPrivate(
        selectorName: "_updateToInterfaceOrientation:duration:force:",
        target: target,
        kind: 2,
        result: result
      )
    case "sceneClientSettings":
      runSceneClientSettings(target: target, result: result)
    case "deviceKvc":
      runDeviceKvc(target: target, result: result)
    case "modalFullScreen":
      runModalFullScreen(target: target, result: result)
    case "nativeView":
      result(runNativeView(turns: target))
    case "nativeWindow":
      result(runNativeWindow(turns: target))
    case "resetAll":
      result(resetAll())
    case "scanSelectors":
      result(scanSelectors())
    default:
      result("未知实验项: \(action)")
    }
  }

  private static func collectInfo() -> String {
    let dev = UIDevice.current
    let idiom = dev.userInterfaceIdiom == .pad ? "iPad" : (dev.userInterfaceIdiom == .phone ? "iPhone" : "其他")
    let scene = activeScene()
    let win = activeWindow()
    let vc = activeRootVC()
    let screenBounds = UIScreen.main.bounds
    let winBounds = win?.bounds ?? .zero
    let viewBounds = vc?.view.bounds ?? .zero
    let sceneOri = scene?.interfaceOrientation.rawValue ?? -1
    let fullScreenVal = Bundle.main.object(forInfoDictionaryKey: "UIRequiresFullScreen")
    let vcSupported = vc?.supportedInterfaceOrientations.rawValue ?? 0

    let probeSelectors = [
      ("主窗口", win as AnyObject?, "_setRotatableViewOrientation:updateStatusBar:duration:force:"),
      ("主窗口", win as AnyObject?, "_rotateWindowToOrientation:updateStatusBar:duration:skipCallbacks:"),
      ("主窗口", win as AnyObject?, "_setRotatableViewOrientation:duration:force:"),
      ("主窗口", win as AnyObject?, "_updateToInterfaceOrientation:duration:force:"),
      ("场景", scene as AnyObject?, "_updateUIClientSettingsWithBlock:"),
      ("场景", scene as AnyObject?, "_FBSScene"),
    ]
    var hits: [String] = []
    for (owner, obj, name) in probeSelectors {
      let ok = obj?.responds(to: NSSelectorFromString(name)) ?? false
      hits.append("  \(ok ? "[存在]" : "[无]  ") \(owner).\(name)")
    }

    var geomLine = ""
    if #available(iOS 16.0, *), let sc = scene {
      let g = sc.effectiveGeometry
      geomLine = "\n当前有效几何: 方向=\(oriName(g.interfaceOrientation.rawValue)), 场景坐标=\(formatRect(sc.coordinateSpace.bounds))"
    }

    return """
    系统: \(dev.systemName) \(dev.systemVersion) (\(idiom))
    屏幕尺寸: \(formatRect(screenBounds)) | 主窗口: \(formatRect(winBounds)) | 根视图: \(formatRect(viewBounds))
    场景界面方向: \(oriName(sceneOri)) | 物理姿态: \(devOriName(dev.orientation))\(geomLine)
    进程内读取全屏配置: \(String(describing: fullScreenVal)) (撒谎开关=\(boLabSpoofFullScreen ? "开" : "关"))
    根页面当前允许方向掩码: \(vcSupported) (覆写掩码=\(boLabSupportedMask))
    原生根视图旋转: \(boLabNativeViewTurns * 90)° | 原生主窗口旋转: \(boLabNativeWindowTurns * 90)°
    私有接口探测:
    \(hits.joined(separator: "\n"))
    """
  }

  private static func runOfficial(target: Int, spoof: Bool, result: @escaping FlutterResult) {
    if spoof {
      boLabSpoofFullScreen = true
      boLabInstallBundleHookOnce()
    }
    boLabInstallVcHookOnce()
    let (mask, ori) = maskFor(target)
    boLabSupportedMask = mask.rawValue
    guard let scene = activeScene() else {
      result("失败：找不到活跃场景")
      return
    }
    let beforeOri = scene.interfaceOrientation.rawValue
    let beforeWin = formatRect(activeWindow()?.bounds ?? .zero)
    var errText = "未触发错误回调"
    if #available(iOS 16.0, *) {
      activeRootVC()?.setNeedsUpdateOfSupportedInterfaceOrientations()
      scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { err in
        let ns = err as NSError
        errText = "错误域=\(ns.domain), 错误码=\(ns.code)\n描述=\(ns.localizedDescription)\n附加=\(ns.userInfo)"
      }
    } else {
      errText = "系统低于 iOS 16，无此接口"
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
      let afterOri = scene.interfaceOrientation.rawValue
      let afterWin = formatRect(activeWindow()?.bounds ?? .zero)
      result("""
      【\(spoof ? "撒谎全屏 + 场景请求" : "对照组：正规场景请求")】
      目标: \(oriName(ori.rawValue)) (掩码=\(mask.rawValue))
      请求前: \(oriName(beforeOri)), 窗口=\(beforeWin)
      0.3秒后: \(oriName(afterOri)), 窗口=\(afterWin)
      是否变化: \(beforeOri != afterOri ? "成功转了！" : "没动")
      回调详情: \(errText)
      """)
    }
  }

  private static func runWindowPrivate(
    selectorName: String,
    target: Int,
    kind: Int,
    result: @escaping FlutterResult
  ) {
    boLabInstallVcHookOnce()
    let (mask, ori) = maskFor(target)
    boLabSupportedMask = mask.rawValue
    guard let win = activeWindow() else {
      result("失败：找不到主窗口")
      return
    }
    let sel = NSSelectorFromString(selectorName)
    guard win.responds(to: sel), let m = class_getInstanceMethod(type(of: win), sel) else {
      result("主窗口不存在该方法: \(selectorName)")
      return
    }
    let argc = method_getNumberOfArguments(m)
    let enc = method_getTypeEncoding(m).map { String(cString: $0) } ?? "?"
    let expectedArgc: UInt32 = (kind == 1) ? 6 : 5
    if argc != expectedArgc {
      result("参数个数不匹配，中止调用防跑飞\n方法: \(selectorName)\n实际参数数(含隐藏)=\(argc), 预期=\(expectedArgc), 签名=\(enc)")
      return
    }
    let beforeOri = activeScene()?.interfaceOrientation.rawValue ?? -1
    let beforeWin = formatRect(win.bounds)
    let beforeView = formatRect(win.rootViewController?.view.bounds ?? .zero)
    let imp = method_getImplementation(m)
    if kind == 1 {
      typealias Fn = @convention(c) (AnyObject, Selector, Int, ObjCBool, Double, ObjCBool) -> Void
      let fn = unsafeBitCast(imp, to: Fn.self)
      fn(win, sel, ori.rawValue, ObjCBool(true), 0.25, ObjCBool(true))
    } else {
      typealias Fn = @convention(c) (AnyObject, Selector, Int, Double, ObjCBool) -> Void
      let fn = unsafeBitCast(imp, to: Fn.self)
      fn(win, sel, ori.rawValue, 0.25, ObjCBool(true))
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
      let afterOri = activeScene()?.interfaceOrientation.rawValue ?? -1
      let afterWin = formatRect(win.bounds)
      let afterView = formatRect(win.rootViewController?.view.bounds ?? .zero)
      result("""
      【直捅主窗口私有方法】
      方法: \(selectorName)
      底层签名: \(enc)
      目标: \(oriName(ori.rawValue))
      调用前: 场景=\(oriName(beforeOri)), 窗口=\(beforeWin), 根视图=\(beforeView)
      0.35秒后: 场景=\(oriName(afterOri)), 窗口=\(afterWin), 根视图=\(afterView)
      结果: 没崩！(请肉眼确认画面是否转了)
      """)
    }
  }

  private static func runSceneClientSettings(target: Int, result: @escaping FlutterResult) {
    boLabInstallVcHookOnce()
    let (mask, ori) = maskFor(target)
    boLabSupportedMask = mask.rawValue
    guard let scene = activeScene() else {
      result("失败：找不到活跃场景")
      return
    }
    let beforeOri = scene.interfaceOrientation.rawValue
    let beforeWin = formatRect(activeWindow()?.bounds ?? .zero)
    var logs: [String] = []

    let updateSel = NSSelectorFromString("_updateUIClientSettingsWithBlock:")
    if scene.responds(to: updateSel), let m = class_getInstanceMethod(type(of: scene), updateSel) {
      let enc = method_getTypeEncoding(m).map { String(cString: $0) } ?? "?"
      logs.append("命中场景 _updateUIClientSettingsWithBlock: (签名=\(enc))")
      typealias Fn = @convention(c) (AnyObject, Selector, @convention(block) (AnyObject) -> Void) -> Void
      let fn = unsafeBitCast(method_getImplementation(m), to: Fn.self)
      fn(scene, updateSel, { settings in
        logs.append("回调对象类: \(NSStringFromClass(type(of: settings)))")
        let s1 = NSSelectorFromString("setInterfaceOrientation:")
        if settings.responds(to: s1), let m1 = class_getInstanceMethod(type(of: settings), s1) {
          typealias SetOri = @convention(c) (AnyObject, Selector, Int) -> Void
          unsafeBitCast(method_getImplementation(m1), to: SetOri.self)(settings, s1, ori.rawValue)
          logs.append("已写入 setInterfaceOrientation: \(ori.rawValue)")
        } else {
          logs.append("对象无 setInterfaceOrientation:")
        }
        let s2 = NSSelectorFromString("setSupportedInterfaceOrientations:")
        if settings.responds(to: s2), let m2 = class_getInstanceMethod(type(of: settings), s2) {
          typealias SetMask = @convention(c) (AnyObject, Selector, UInt) -> Void
          unsafeBitCast(method_getImplementation(m2), to: SetMask.self)(settings, s2, mask.rawValue)
          logs.append("已写入 setSupportedInterfaceOrientations: \(mask.rawValue)")
        } else {
          logs.append("对象无 setSupportedInterfaceOrientations:")
        }
      })
    } else {
      logs.append("场景无 _updateUIClientSettingsWithBlock:")
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
      let afterOri = scene.interfaceOrientation.rawValue
      let afterWin = formatRect(activeWindow()?.bounds ?? .zero)
      result("""
      【直捅底层场景客户端设置】
      目标: \(oriName(ori.rawValue)) (掩码=\(mask.rawValue))
      调用前: \(oriName(beforeOri)), 窗口=\(beforeWin)
      0.35秒后: \(oriName(afterOri)), 窗口=\(afterWin)
      执行轨迹:
      \(logs.joined(separator: "\n"))
      """)
    }
  }

  private static func runDeviceKvc(target: Int, result: @escaping FlutterResult) {
    boLabInstallVcHookOnce()
    let (mask, ori) = maskFor(target)
    boLabSupportedMask = mask.rawValue
    let beforeOri = activeScene()?.interfaceOrientation.rawValue ?? -1
    let beforeWin = formatRect(activeWindow()?.bounds ?? .zero)
    UIDevice.current.setValue(NSNumber(value: ori.rawValue), forKey: "orientation")
    UIViewController.attemptRotationToDeviceOrientation()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
      let afterOri = activeScene()?.interfaceOrientation.rawValue ?? -1
      let afterWin = formatRect(activeWindow()?.bounds ?? .zero)
      result("""
      【老派设备方向注入】
      目标: \(oriName(ori.rawValue))
      调用前: \(oriName(beforeOri)), 窗口=\(beforeWin)
      0.3秒后: \(oriName(afterOri)), 窗口=\(afterWin)
      是否变化: \(beforeOri != afterOri ? "竟然动了！" : "已被系统无视")
      """)
    }
  }

  private static func runModalFullScreen(target: Int, result: @escaping FlutterResult) {
    guard let root = activeRootVC() else {
      result("失败：找不到根控制器")
      return
    }
    let (mask, ori) = maskFor(target)
    let modal = BoLabModalViewController(mask: mask, orientation: ori)
    root.present(modal, animated: true)
    result("已弹出原生全屏模态页，请直接在弹窗里看是否触发了真旋转")
  }

  private static func runNativeView(turns: Int) -> String {
    guard let win = activeWindow(), let vc = win.rootViewController else {
      return "失败：找不到主窗口或根控制器"
    }
    if boLabNativeWindowTurns != 0 {
      boLabNativeWindowTurns = 0
      boLabApplyNativeWindowTransform(window: win)
    }
    boLabInstallLayoutHookOnce()
    boLabNativeViewTurns = turns & 3
    boLabApplyNativeViewTransform(window: win, view: vc.view)
    vc.view.setNeedsLayout()
    vc.view.layoutIfNeeded()
    return """
    【野路子 2A：原生根视图连根旋转】
    当前角度: \(boLabNativeViewTurns * 90)°
    主窗口尺寸: \(formatRect(win.bounds))
    根视图局部尺寸: \(formatRect(vc.view.bounds))
    现在可以退出试验台，直接去点视频、弹菜单、全屏播放实测触控和画面！
    """
  }

  private static func runNativeWindow(turns: Int) -> String {
    guard let win = activeWindow(), let vc = win.rootViewController else {
      return "失败：找不到主窗口或根控制器"
    }
    if boLabNativeViewTurns != 0 {
      boLabNativeViewTurns = 0
      boLabApplyNativeViewTransform(window: win, view: vc.view)
    }
    boLabNativeWindowTurns = turns & 3
    boLabApplyNativeWindowTransform(window: win)
    win.setNeedsLayout()
    win.layoutIfNeeded()
    return """
    【野路子 2B：原生主窗口整体旋转】
    当前角度: \(boLabNativeWindowTurns * 90)°
    主窗口局部尺寸: \(formatRect(win.bounds))
    根视图尺寸: \(formatRect(vc.view.bounds))
    现在可以退出试验台实测触控、弹窗与播放器画面！
    """
  }

  private static func resetAll() -> String {
    boLabSupportedMask = 0
    boLabSpoofFullScreen = false
    if let win = activeWindow() {
      if boLabNativeWindowTurns != 0 {
        boLabNativeWindowTurns = 0
        boLabApplyNativeWindowTransform(window: win)
      }
      if boLabNativeViewTurns != 0, let vc = win.rootViewController {
        boLabNativeViewTurns = 0
        boLabApplyNativeViewTransform(window: win, view: vc.view)
      }
      win.setNeedsLayout()
      win.layoutIfNeeded()
    }
    if #available(iOS 16.0, *) {
      activeRootVC()?.setNeedsUpdateOfSupportedInterfaceOrientations()
    }
    return "已全部归零复原（角度=0°、取消掩码覆写、关闭配置撒谎）"
  }

  private static func scanSelectors() -> String {
    let keywords = ["orient", "rotat", "fullscreen", "windowing", "geometry", "clientsettings"]
    let targets: [(String, AnyClass)] = [
      ("UIWindow", UIWindow.self),
      ("UIWindowScene", UIWindowScene.self),
      ("UIApplication", UIApplication.self),
    ]
    var out: [String] = []
    for (name, cls) in targets {
      var found = Set<String>()
      var cur: AnyClass? = cls
      while let c = cur, c !== NSObject.self {
        var count: UInt32 = 0
        if let list = class_copyMethodList(c, &count) {
          for i in 0..<Int(count) {
            let selName = NSStringFromSelector(method_getName(list[i]))
            let low = selName.lowercased()
            if keywords.contains(where: { low.contains($0) }) {
              found.insert(selName)
            }
          }
          free(list)
        }
        cur = class_getSuperclass(c)
      }
      out.append("=== \(name) (\(found.count)条) ===")
      out.append(contentsOf: found.sorted())
    }
    return out.joined(separator: "\n")
  }
}