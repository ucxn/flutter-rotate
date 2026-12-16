# brother_orientation

哥哥科技通用正交旋转引擎，集成 Android 原生重力与系统建议旋转通道、跨阶段方向策略编译器、被窝叠加层与配套 Material 3 设置页（零第三方依赖的标准 Flutter 插件）。

## 特性概览

- **零第三方依赖**：仅依赖 Flutter SDK，通过初始化注入存储与系统能力回调，不绑定任何状态管理或持久化框架。
- **Android 原生层**：内置基于加速度计与陀螺仪融合的重力旋转监测（含滞回防抖、平放与朝下翻转判定、硬件批处理省电），以及 Android 14+ 系统建议旋转方向通道与平板方向偏移辅助。
- **正交策略引擎与性能诊断**：支持按普通页面、视频非全屏、视频全屏三阶段独立编排方向策略，叠加画布旋转 / 底层方向映射，并附带只读的静态监听诊断。
- **开箱即用的可视化设置页**：内置方向策略设置页与重力传感器微调页，采用标准 Material 3 组件。

## 快速接入

1. 在宿主项目的 `pubspec.yaml` 中添加 Git 依赖：

```yaml
dependencies:
  brother_orientation:
    git:
      url: https://github.com/ucxn/flutter-rotate.git
      ref: Bro-Tech
```

2. 在 `main()` 初始化本地存储后、调用 `OrientationPolicy.initialize()` 前注入配置：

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
  isTablet: () => DeviceUtils.isTablet, // 可选，默认 false，仅用于无本地配置时的兜底默认值
  onAppUpdate: () => myTriggerRootRebuild(), // 切换画布旋转角度时触发根部重建
);
```

3. 打开自带设置页（可选）：

```dart
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const OrientationSettingsPage()),
);
```

## 许可协议

详见仓库根目录 [LICENSE](LICENSE.md)。