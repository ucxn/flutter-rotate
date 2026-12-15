# brother_orientation

哥哥科技通用正交旋转引擎、Android 重力/陀螺仪传感器监测与配套可视化设置页（标准 Flutter Plugin）。

## 快速接入

1. 在宿主项目的 `pubspec.yaml` 中添加 Git 依赖：

```yaml
dependencies:
  brother_orientation:
    git:
      url: https://github.com/<你的用户名>/brother_orientation.git
      ref: main
```

2. 在 `main()` 初始化存储后、运行 `OrientationPolicy.initialize()` 前注入配置：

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
  onAppUpdate: () => Get.appUpdate(),
);
```

3. 挂载自带设置页（可选）：

```dart
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const OrientationSettingsPage()),
);
```
