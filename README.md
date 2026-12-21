# brother_orientation

可能是目前 Flutter 里最正交、最完备、最解耦的屏幕方向引擎。

哥哥科技出品。它把「APP 普通页面」「视频非全屏」「视频全屏」三个阶段的旋转策略拆开配置，带 Android 原生重力监测、Android 14+ 的系统建议方向，还附带一套 Material 3 设置页，宿主 APP 拿来就能给用户调。

用户的配置会先编译成一份静态计划，需要哪路监听才订阅哪路，离开对应场景立刻注销，全程不轮询。系统原生做不到的方向组合，引擎也按你的选择执行，不会擅自改写。

## 特性概览
- **零第三方依赖**：只依赖 Flutter SDK。存储和系统版本都由宿主注入，所以不绑定任何状态管理或持久化库。
- **Android 原生层**：内置基于加速度计与陀螺仪融合的重力旋转监测（含滞回防抖、平放与朝下翻转判定、硬件批处理省电），以及 Android 14+ 系统建议旋转方向通道与平板方向偏移辅助。
- **正交策略引擎与性能诊断**：支持按普通页面、视频非全屏、视频全屏三阶段独立编排方向策略，叠加画布旋转 / 底层方向映射，并附带只读的静态监听诊断。
- **开箱即用的可视化设置页**：内置方向策略设置页与重力传感器微调页，采用标准 Material 3 组件。

## 它管什么

Flutter 自带的 `SystemChrome.setPreferredOrientations` 只能设一个允许方向集合。视频类 APP 要的东西多得多：首页转不转，进视频页转不转，进全屏朝哪边，全屏里要不要跟着手转，退出全屏回到什么方向，手机横过来要不要自动进全屏。这个库把这些问题拆成互相独立的选项，由一个策略编译器统一处理。

### 三个阶段

APP 普通页面、视频非全屏、视频全屏。三个阶段共用同一套选项：进入时的方向、从下级页面返回时的方向、运行期间的旋转方式。全屏阶段还可以按进入原因（手动、播放自动、方向触发）分别指定方向，视频非全屏阶段可以按退出原因分别指定返回方向。

### 三套配置模式

简单配置、高级配置、哥哥科技模式。三套各自保存，不互相翻译。简单配置选项最少，适合大多数人。哥哥科技模式把所有能力都摊开，是唯一能用 Android 14+ 系统建议方向的模式。

### 方向信号

判断手机是不是横过来了，有三种信号可选，也可以组合并设置至少满足几个：

- 界面方向变化，也就是窗口尺寸变化，只在屏幕真的转了才回调，几乎没有开销。
- 系统建议方向，Android 14 起可用，系统回调，开销很小，系统旋转锁定时也有信号。
- APP 重力传感器，自己读传感器算方向，反应最跟手，也最耗电。

重力传感器和系统建议方向都可以选择是否遵守系统旋转锁定。

### 其他能力

- **预设槽位**：4 个槽位，可以互相复制，也可以从宿主提供的预设或空白重新开始。
- **被窝模式**：到点或系统切到深色时，把系统旋转锁当作开着，躺着看不乱转；也可以改成到点自动切换槽位。
- **方向叠加层**：画布旋转，或者底层方向映射，用于侧躺时让画面和握持方向对上。
- **最终允许方向集合**：无论上面怎么配，最后再用一个方向集合兜一层。
- **性能诊断**：设置页里有一块只读文字，列出当前配置实际订阅了哪些监听、哪些不订阅，以及各阶段用什么旋转方式。
- **重力传感器高级参数**（Android）：滞回角度、判定扇区、平放判定模式、后台是否暂停、加速度计和游戏旋转矢量的采样周期、最小合加速度、确认时长、批处理延迟、最大摆动角速度，全局生效。

## 平台

| 平台 | 内容 |
| --- | --- |
| Android | Kotlin 原生层：重力旋转监测，Android 14+ 系统建议方向监听 |
| iOS | Swift 原生层，以及一页 iOS 专用设置 |

## 快速接入

### 1. 添加依赖

```yaml
dependencies:
  brother_orientation:
    git:
      url: https://github.com/ucxn/flutter-rotate.git
      ref: Bro-Tech
```

### 2. 初始化

在 `main()` 里，宿主的本地存储准备好以后、调用 `OrientationPolicy.initialize()` 之前，注入一次配置：

```dart
BrotherOrientationConfig.configure(
  storage: BrotherOrientationStorage(
    read: (key, {defaultValue}) => myBox.get(key, defaultValue: defaultValue),
    write: (key, value) => myBox.put(key, value),
    delete: (key) => myBox.delete(key),
    containsKey: myBox.containsKey,
    writeAll: myBox.putAll,
    deleteAll: myBox.deleteAll,
  ),
  androidSdkInt: () => DeviceUtils.sdkInt,
  isTablet: () => DeviceUtils.isTablet,
  onAppUpdate: () => myTriggerRootRebuild(),
);

await OrientationPolicy.initialize();
```

几个参数的说明：

- `storage`：键值存储适配器。`containsKey`、`writeAll`、`deleteAll` 可以不传，不传时用 `read`、`write`、`delete` 逐个代替。不注入的话默认是内存存储，重启就丢。
- `androidSdkInt`：返回当前 Android 的 SDK 版本，用来判断能不能用系统建议方向。不传默认当成 34。
- `isTablet`：可选，只用来给没有本地配置的新用户挑默认值，默认 `false`。
- `onAppUpdate`：切换画布旋转角度时，需要宿主从根部重建一次界面，在这里触发。

存储键名都集中在 `OrientationKeys` 里。它沿用的是 PiliBro 原来的键名，从旧版本升级的用户，已有配置可以直接接上。

### 3. 打开设置页（可选）

```dart
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const OrientationSettingsPage()),
);
```

`OrientationSettingsPage` 有两个可选参数：

- `slotPresets`：`List<(String, Future<void> Function(int slot))>`。用户在某个槽位点「从零开始」时，会列出这些预设，选中后用对应函数往该槽位写配置。
- `appBarActionBuilder`：在标题栏中间放一个宿主自己的控件，比如「快速配置」按钮。回调里的 `refresh` 用来让设置页重新读取配置。

用户离开设置页时，如果配置有变化，会按最新配置重新应用 APP 的方向。

## 宿主播放器怎么配合

这个库负责编译策略、把方向落到系统上、提供各路方向信号。什么时候进全屏、什么时候退全屏、订阅哪路信号，是宿主播放器自己的事。PiliBro 的播放控制器是现成的参考实现，其中旋转相关的胶水代码大约 1300 行，围绕以下功能组织。

**读编译好的计划。** `OrientationPolicy.isBrotherTech` 判断当前是不是哥哥科技模式，是就读 `OrientationPolicy.brotherPlan`，否则读 `OrientationPolicy.plan`。`OrientationPolicy.supportsProposedRotation` 告诉你当前系统能不能用系统建议方向。设置页每改一次配置都会重新编译，`OrientationPolicy.compileSeq` 随之递增。

**按需订阅信号。** 计划里写明了当前配置用到哪几路信号，没用到的不要订阅。界面方向变化用 `WidgetsBinding` 的 `didChangeMetrics`，系统建议方向订阅 `OrientationPlatform.proposedRotations`，重力订阅 `OrientationPlatform.gravityRotations(angle)`。改倾斜角度用 `setGravityAngle`，不再需要时调 `clearGravityListening`。两路流发出的都是整数，非负时是 `DeviceOrientation.values` 的下标。另外 `OrientationPlatform.systemAutoRotate()` 查系统自动旋转有没有开，`currentOrientationBit()` 查当前窗口方向。

**进出视频页和全屏时落地方向。**

- 进入视频页：简单和高级模式调 `OrientationPolicy.applyWindowedRuntime`，哥哥科技模式把「视频非全屏」阶段应用一遍。
- 进入全屏：按进入原因（`FullscreenEntryCause`：`manual`、`playbackAuto`、`orientation`）从计划里取对应的进入方向，应用后再应用全屏期间的旋转方式。哥哥科技模式用 `applyBrotherDirectionAction` 和 `applyBrotherRuntime`，简单和高级模式用 `applySystemPolicy`。
- 退出全屏：按退出原因（`FullscreenExitCause`，同样是 `manual`、`playbackAuto`、`orientation`）取返回方向。简单和高级模式还要看 `exitMode`，是恢复 APP 方向、沿用播放器窗口的旋转方式，还是锁定。
- 离开播放器：调 `OrientationPolicy.restoreApp()`，免得视频页的策略漏到其他页面。

**手动退出全屏之后的拦截。** 用户手动退出全屏，又还横着拿手机时，宿主需要暂时拦住自动进全屏。什么时候解除拦截，由 `OrientationPolicy.manualExitVetoUnlockMask` 决定：物理离开横屏、切换视频、手动重新进全屏，可以任意组合。

## 许可协议

无论哪种使用方式，都必须保留「哥哥科技」的显著署名。授权路径和细则见仓库根目录的 [LICENSE](LICENSE.md)。