import CoreMotion
import Foundation
import ObjectiveC.runtime
import UIKit

private final class BksProbeDelegate: NSObject {
  var onOrientation: ((Int32) -> Void)?
  var onAccel: ((Double, Float, Float, Float, Int32) -> Void)?

  @objc(accelerometer:didChangeDeviceOrientation:)
  func bksAccelerometer(_ acc: AnyObject, didChangeDeviceOrientation orientation: Int32) {
    onOrientation?(orientation)
  }

  @objc(accelerometer:didAccelerateWithTimeStamp:x:y:z:eventType:)
  func bksAccelerometer(
    _ acc: AnyObject,
    didAccelerateWithTimeStamp timestamp: Double,
    x: Float,
    y: Float,
    z: Float,
    eventType: Int32
  ) {
    onAccel?(timestamp, x, y, z, eventType)
  }
}

final class IosSensorLab: NSObject {
  static let shared = IosSensorLab()

  private let lock = NSLock()
  private let queue: OperationQueue = {
    let q = OperationQueue()
    q.name = "brother_orientation.sensor_lab"
    q.maxConcurrentOperationCount = 1
    q.qualityOfService = .utility
    return q
  }()
  private let motionManager = CMMotionManager()

  private var running = false
  private var bksObject: NSObject?
  private var bksDelegate: BksProbeDelegate?
  private var bksMode = 0 // 0=主动方向, 1=被动方向, 2=主动方向+原始加速度
  private var bksStatus = "未启动"
  private var bksOriCount = 0
  private var bksLastOri: Int32 = -1
  private var bksLastOriTime = "-"
  private var bksAccelCount = 0
  private var bksLastAccel = "-"

  private var uiDeviceCount = 0
  private var uiDeviceLastOri = -1
  private var uiDeviceLastTime = "-"

  private var cmAccelCount = 0
  private var cmAccelText = "-"
  private var cmAccelLastOri = -1

  private var cmMotionCount = 0
  private var cmMotionText = "-"
  private var cmMotionLastOri = -1

  private var eventLog: [String] = []

  func handle(
    action: String,
    arg: Int,
    applyMask: (Int) -> Void,
    activeScene: () -> UIWindowScene?
  ) -> String {
    switch action {
    case "start":
      startAll(mode: bksMode)
      return snapshot(scene: activeScene())
    case "stop":
      stopAll()
      return "已停止全部探针"
    case "bksMode":
      bksMode = arg
      if running {
        restartBks(mode: arg)
      }
      return snapshot(scene: activeScene())
    case "lockPortrait":
      applyMask(1)
      appendLog("[Window] 触发锁死正竖屏 (mask=1)")
      return snapshot(scene: activeScene())
    case "unlockAll":
      applyMask(15)
      appendLog("[Window] 触发放开四向 (mask=15)")
      return snapshot(scene: activeScene())
    case "clearLog":
      lock.lock()
      eventLog.removeAll()
      lock.unlock()
      return snapshot(scene: activeScene())
    case "dumpMethods":
      return dumpRuntimeMethods(scene: activeScene())
    default:
      return snapshot(scene: activeScene())
    }
  }

  private func startAll(mode: Int) {
    stopAll()
    running = true
    bksMode = mode

    // 1. 后台板私有类 BKSAccelerometer
    restartBks(mode: mode)

    // 2. 公开 UIDevice 朝向通知
    UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(onUiDeviceChanged),
      name: UIDevice.orientationDidChangeNotification,
      object: nil
    )
    let curUi = UIDevice.current.orientation.rawValue
    lock.lock()
    uiDeviceLastOri = curUi
    uiDeviceLastTime = nowStamp()
    lock.unlock()

    // 3. CoreMotion 原始三轴加速度计 (10 Hz)
    if motionManager.isAccelerometerAvailable {
      motionManager.accelerometerUpdateInterval = 0.1
      motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
        guard let self = self, let a = data?.acceleration else { return }
        let ori = self.classifyGravity(x: a.x, y: a.y, z: a.z)
        let flatDeg = self.tiltDegrees(x: a.x, y: a.y, z: a.z)
        let txt = String(
          format: "x=%+.2f y=%+.2f z=%+.2f 倾角=%.0f° 判定=%@",
          a.x, a.y, a.z, flatDeg, self.flutterOriName(ori)
        )
        var changed = false
        self.lock.lock()
        self.cmAccelCount += 1
        self.cmAccelText = txt
        if ori >= 0 && ori != self.cmAccelLastOri {
          self.cmAccelLastOri = ori
          changed = true
        }
        self.lock.unlock()
        if changed {
          self.appendLog("[CM-Accel] -> \(self.flutterOriName(ori)) (倾角\(Int(flatDeg))°)")
        }
      }
    }

    // 4. CoreMotion 传感器融合 (纯重力 + 角速度, 10 Hz)
    if motionManager.isDeviceMotionAvailable {
      motionManager.deviceMotionUpdateInterval = 0.1
      motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
        guard let self = self, let m = motion else { return }
        let g = m.gravity
        let r = m.rotationRate
        let ori = self.classifyGravity(x: g.x, y: g.y, z: g.z)
        let omega = sqrt(r.x * r.x + r.y * r.y + r.z * r.z)
        let txt = String(
          format: "gx=%+.2f gy=%+.2f gz=%+.2f 角速=%.2f 判定=%@",
          g.x, g.y, g.z, omega, self.flutterOriName(ori)
        )
        var changed = false
        self.lock.lock()
        self.cmMotionCount += 1
        self.cmMotionText = txt
        if ori >= 0 && ori != self.cmMotionLastOri {
          self.cmMotionLastOri = ori
          changed = true
        }
        self.lock.unlock()
        if changed {
          self.appendLog("[CM-Fusion] -> \(self.flutterOriName(ori))")
        }
      }
    }

    appendLog("[Lab] 全部探针已点火 (BKS模式=\(mode))")
  }

  private func stopAll() {
    stopBks()
    if running {
      NotificationCenter.default.removeObserver(self)
      UIDevice.current.endGeneratingDeviceOrientationNotifications()
    }
    motionManager.stopAccelerometerUpdates()
    motionManager.stopDeviceMotionUpdates()
    queue.cancelAllOperations()
    running = false
  }

  private func stopBks() {
    if let obj = bksObject {
      _ = callBoolSetter(obj, "setOrientationEventsEnabled:", false)
      _ = callBoolSetter(obj, "setAccelerometerEventsEnabled:", false)
      _ = callObjectSetter(obj, "setDelegate:", nil)
    }
    bksObject = nil
    bksDelegate = nil
  }

  private func restartBks(mode: Int) {
    stopBks()
    guard let cls = NSClassFromString("BKSAccelerometer") as? NSObject.Type else {
      bksStatus = "内存未找到 BKSAccelerometer 类"
      appendLog("[BKS] 未找到类")
      return
    }
    let obj = cls.init()
    let delegate = BksProbeDelegate()
    delegate.onOrientation = { [weak self] ori in
      guard let self = self else { return }
      let ts = self.nowStamp()
      self.lock.lock()
      self.bksOriCount += 1
      self.bksLastOri = ori
      self.bksLastOriTime = ts
      self.lock.unlock()
      self.appendLog("[BKS-回调] orientation=\(ori) (\(self.rawDeviceOriName(Int(ori))))")
    }
    delegate.onAccel = { [weak self] _, x, y, z, evt in
      guard let self = self else { return }
      let txt = String(format: "x=%+.2f y=%+.2f z=%+.2f type=%d", x, y, z, evt)
      self.lock.lock()
      self.bksAccelCount += 1
      self.bksLastAccel = txt
      self.lock.unlock()
    }
    bksObject = obj
    bksDelegate = delegate

    let okDel = callObjectSetter(obj, "setDelegate:", delegate)
    let passive = mode == 1
    let okPass = callBoolSetter(obj, "setPassiveOrientationEvents:", passive)
    let okOri = callBoolSetter(obj, "setOrientationEventsEnabled:", true)
    let wantRaw = mode == 2
    let okAcc = callBoolSetter(obj, "setAccelerometerEventsEnabled:", wantRaw)
    var okInt = false
    if wantRaw {
      okInt = callDoubleSetter(obj, "setUpdateInterval:", 0.1)
    }
    bksStatus = "已挂接(delegate=\(okDel ? "Y" : "N") passive=\(passive ? "开" : "关")(\(okPass ? "Y" : "N")) ori=\(okOri ? "Y" : "N") rawAcc=\(wantRaw ? "开" : "关")(\(okAcc ? "Y" : "N")/\(okInt ? "Y" : "N")))"
    appendLog("[BKS] 重置模式=\(mode) passive=\(passive) rawAcc=\(wantRaw)")
  }

  @objc private func onUiDeviceChanged() {
    let raw = UIDevice.current.orientation.rawValue
    let ts = nowStamp()
    lock.lock()
    uiDeviceCount += 1
    uiDeviceLastOri = raw
    uiDeviceLastTime = ts
    lock.unlock()
    appendLog("[UIDevice] -> \(raw) (\(rawDeviceOriName(raw)))")
  }

  private func snapshot(scene: UIWindowScene?) -> String {
    var lines: [String] = []
    let dev = UIDevice.current
    lines.append("设备: \(dev.model) / \(dev.systemName) \(dev.systemVersion) / 运行=\(running ? "是" : "否")")

    // UIWindowScene & iOS 26 effectiveGeometry
    if let scene = scene {
      var sceneLine = "窗口界面方向: \(interfaceOriName(scene.interfaceOrientation))"
      if let geom = callObjGetter(scene, "effectiveGeometry") {
        if let locked = callBoolGetter(geom, "isInterfaceOrientationLocked") {
          sceneLine += " | iOS26锁定态=\(locked ? "已锁" : "未锁")"
        } else {
          sceneLine += " | effectiveGeometry存在(无lock属性)"
        }
      } else {
        sceneLine += " | 无effectiveGeometry"
      }
      lines.append(sceneLine)
    }

    // BKSAccelerometer 实时直读 + 回调统计
    var bksDirect = "未实例化"
    if let obj = bksObject {
      if let (val, enc) = callIntGetter(obj, "currentDeviceOrientation") {
        bksDirect = "\(val) (\(rawDeviceOriName(val))) [type:\(enc)]"
      } else {
        bksDirect = "无currentDeviceOrientation选择器"
      }
    }

    lock.lock()
    let bStatus = bksStatus
    let bCount = bksOriCount
    let bLast = bksLastOri
    let bTime = bksLastOriTime
    let bAccCnt = bksAccelCount
    let bAccTxt = bksLastAccel
    let uCount = uiDeviceCount
    let uLast = uiDeviceLastOri
    let uTime = uiDeviceLastTime
    let cAccCnt = cmAccelCount
    let cAccTxt = cmAccelText
    let cMotCnt = cmMotionCount
    let cMotTxt = cmMotionText
    let logs = eventLog
    lock.unlock()

    lines.append("")
    lines.append("【1. 后台板私有类 BKSAccelerometer】")
    lines.append("状态: \(bStatus)")
    lines.append("同步直读: \(bksDirect)")
    lines.append("方向回调: \(bCount) 次 | 最新=\(bLast) (\(rawDeviceOriName(Int(bLast)))) @ \(bTime)")
    lines.append("原始加速回调: \(bAccCnt) 次 | \(bAccTxt)")

    lines.append("")
    lines.append("【2. 公开系统通知 UIDevice】")
    lines.append("同步直读: \(dev.orientation.rawValue) (\(rawDeviceOriName(dev.orientation.rawValue)))")
    lines.append("通知回调: \(uCount) 次 | 最新=\(uLast) (\(rawDeviceOriName(uLast))) @ \(uTime)")

    lines.append("")
    lines.append("【3. 硬件三轴加速度计 CoreMotion】")
    lines.append("采样: \(cAccCnt) 次 | \(cAccTxt)")

    lines.append("")
    lines.append("【4. 传感器融合(纯重力+角速) CoreMotion】")
    lines.append("采样: \(cMotCnt) 次 | \(cMotTxt)")

    lines.append("")
    lines.append("【最近事件流水（新→旧）】")
    if logs.isEmpty {
      lines.append("(暂无方向跳变事件，请旋转或锁屏测试)")
    } else {
      for entry in logs.reversed() {
        lines.append(entry)
      }
    }
    return lines.joined(separator: "\n")
  }

  private func dumpRuntimeMethods(scene: UIWindowScene?) -> String {
    var out: [String] = []
    out.append("=== BKSAccelerometer 实例方法表 ===")
    if let cls = NSClassFromString("BKSAccelerometer") {
      out.append(contentsOf: listMethods(cls, filter: nil))
    } else {
      out.append("(未找到 BKSAccelerometer)")
    }

    out.append("")
    out.append("=== UIDevice 含 orient/lock 方法 ===")
    out.append(contentsOf: listMethods(UIDevice.self, filter: ["orient", "lock", "accel", "sensor"]))

    out.append("")
    out.append("=== UIWindowScene 含 orient/lock/geom 方法 ===")
    if let scene = scene {
      out.append(contentsOf: listMethods(type(of: scene), filter: ["orient", "lock", "geom"]))
    } else {
      out.append("(无 active scene)")
    }

    out.append("")
    out.append("=== 其他私房类探测 ===")
    for name in [
      "SBOrientationLockManager",
      "BKSHIDEventObserver",
      "BKSDisplayServices",
      "_UIDeviceInitialDeviceConfigurationLoader",
    ] {
      let exists = NSClassFromString(name) != nil
      out.append("\(name): \(exists ? "存在!" : "无")")
    }
    return out.joined(separator: "\n")
  }

  private func listMethods(_ cls: AnyClass, filter: [String]?) -> [String] {
    var count: UInt32 = 0
    guard let list = class_copyMethodList(cls, &count) else { return ["(空)"] }
    defer { free(list) }
    var items: [String] = []
    for i in 0..<Int(count) {
      let m = list[i]
      let name = NSStringFromSelector(method_getName(m))
      if let f = filter {
        let lower = name.lowercased()
        if !f.contains(where: { lower.contains($0) }) { continue }
      }
      let enc = method_getTypeEncoding(m).map { String(cString: $0) } ?? "?"
      items.append("\(name)  [\(enc)]")
    }
    items.sort()
    return items.isEmpty ? ["(无匹配)"] : items
  }

  private func appendLog(_ msg: String) {
    let line = "\(nowStamp()) \(msg)"
    lock.lock()
    eventLog.append(line)
    if eventLog.count > 16 {
      eventLog.removeFirst(eventLog.count - 16)
    }
    lock.unlock()
  }

  private func nowStamp() -> String {
    let t = Date().timeIntervalSince1970
    let sec = Int(t) % 60
    let min = (Int(t) / 60) % 60
    let ms = Int((t - floor(t)) * 1000)
    return String(format: "%02d:%02d.%03d", min, sec, ms)
  }

  private func tiltDegrees(x: Double, y: Double, z: Double) -> Double {
    let xy = sqrt(x * x + y * y)
    return atan2(xy, abs(z)) * 180.0 / .pi
  }

  private func classifyGravity(x: Double, y: Double, z: Double) -> Int {
    let xy2 = x * x + y * y
    let total2 = xy2 + z * z
    if total2 < 0.04 || xy2 < total2 * 0.25 { return -1 } // <30° 视为平放
    let ax = abs(x)
    let ay = abs(y)
    let tanSector = 0.46630766
    if ax < ay * tanSector { return y < 0 ? 0 : 2 }
    if ay < ax * tanSector { return x < 0 ? 1 : 3 }
    return -1
  }

  private func flutterOriName(_ code: Int) -> String {
    switch code {
    case 0: return "正竖(0)"
    case 1: return "左横(1)"
    case 2: return "倒竖(2)"
    case 3: return "右横(3)"
    default: return "平放/死区(-1)"
    }
  }

  private func rawDeviceOriName(_ raw: Int) -> String {
    switch raw {
    case 0: return "unknown"
    case 1: return "正竖"
    case 2: return "倒竖"
    case 3: return "左横(home右)"
    case 4: return "右横(home左)"
    case 5: return "朝上平放"
    case 6: return "朝下倒扣"
    default: return "未知(\(raw))"
    }
  }

  private func interfaceOriName(_ ori: UIInterfaceOrientation) -> String {
    switch ori {
    case .portrait: return "正竖"
    case .portraitUpsideDown: return "倒竖"
    case .landscapeRight: return "左横(interfaceRight)"
    case .landscapeLeft: return "右横(interfaceLeft)"
    default: return "未知"
    }
  }

  private func callBoolSetter(_ obj: AnyObject, _ selName: String, _ val: Bool) -> Bool {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return false
    }
    typealias Fn = @convention(c) (AnyObject, Selector, Bool) -> Void
    unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel, val)
    return true
  }

  private func callDoubleSetter(_ obj: AnyObject, _ selName: String, _ val: Double) -> Bool {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return false
    }
    typealias Fn = @convention(c) (AnyObject, Selector, Double) -> Void
    unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel, val)
    return true
  }

  private func callObjectSetter(_ obj: AnyObject, _ selName: String, _ val: AnyObject?) -> Bool {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return false
    }
    typealias Fn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void
    unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel, val)
    return true
  }

  private func callIntGetter(_ obj: AnyObject, _ selName: String) -> (Int, String)? {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return nil
    }
    let retPtr = method_copyReturnType(m)
    let enc = String(cString: retPtr)
    free(retPtr)
    if enc.hasPrefix("q") || enc.hasPrefix("Q") || enc.hasPrefix("l") || enc.hasPrefix("L") {
      typealias Fn64 = @convention(c) (AnyObject, Selector) -> Int64
      return (Int(unsafeBitCast(method_getImplementation(m), to: Fn64.self)(obj, sel)), enc)
    }
    typealias Fn32 = @convention(c) (AnyObject, Selector) -> Int32
    return (Int(unsafeBitCast(method_getImplementation(m), to: Fn32.self)(obj, sel)), enc)
  }

  private func callBoolGetter(_ obj: AnyObject, _ selName: String) -> Bool? {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return nil
    }
    typealias Fn = @convention(c) (AnyObject, Selector) -> Bool
    return unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel)
  }

  private func callObjGetter(_ obj: AnyObject, _ selName: String) -> AnyObject? {
    let sel = NSSelectorFromString(selName)
    guard obj.responds(to: sel), let m = class_getInstanceMethod(type(of: obj), sel) else {
      return nil
    }
    typealias Fn = @convention(c) (AnyObject, Selector) -> Unmanaged<AnyObject>?
    return unsafeBitCast(method_getImplementation(m), to: Fn.self)(obj, sel)?.takeUnretainedValue()
  }
}