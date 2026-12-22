# brother_orientation · 哥哥科技旋转引擎
![Flutter](https://img.shields.io/badge/Flutter-插件-02569B?logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/平台-Android%20%7C%20iOS-3DDC84)
![Deps](https://img.shields.io/badge/第三方依赖-0-brightgreen)
[![License](https://img.shields.io/badge/许可-保留显著署名-EA4B71)](LICENSE.md)  
[![Reference:APL for Bro](https://img.shields.io/badge/开源-APL_哥哥科技版-3DA639?logo=opensourceinitiative&logoColor=white&labelColor=222222)](https://raw.githubusercontent.com/ucxn/ZTE-Stat_Max/refs/heads/main/LICENSE/APL-Bro-License.txt)
[![Or: CC BY-ND 4.0](https://img.shields.io/badge/可另选-CC_BY--ND_4.0-EF9421?logo=creativecommons&logoColor=white&labelColor=222222)](https://creativecommons.org/licenses/by-nd/4.0/deed.zh-hans)
[![BR-PBY-1.0](https://img.shields.io/badge/%E7%BD%B2%E5%90%8D-BR--PBY--1.0-6A5ACD?labelColor=222222&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBvbHlnb24gcG9pbnRzPSIxMiwxIDIyLDYuNSAyMiwxNy41IDEyLDIzIDIsMTcuNSAyLDYuNSIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjE4Ii8%2BPHBvbHlnb24gcG9pbnRzPSIxMiwxIDIyLDYuNSAxMiwxMiAyLDYuNSIgZmlsbD0iI2ZmZmZmZiIvPjxwb2x5Z29uIHBvaW50cz0iMTIsMTIgMjIsNi41IDIyLDE3LjUgMTIsMjMiIGZpbGw9IiNjNGI1ZmQiLz48cG9seWdvbiBwb2ludHM9IjEyLDEyIDIsNi41IDIsMTcuNSAxMiwyMyIgZmlsbD0iI2U5ZDVmZiIgZmlsbC1vcGFjaXR5PSIwLjcyIi8%2BPC9zdmc%2B)](https://github.com/ucxn/ZTE-Stat_Max/blob/main/LICENSE/BR-PBY-1.0.md)

可能是目前 Flutter 里最正交、最完备、最解耦的屏幕方向引擎。

手机系统在旋转上只给了用户一个开关。可是看视频的人习惯千奇百怪：有人锁着方向也想一横过来就全屏，有人躺着刷最怕画面乱翻，有人进了全屏只想固定朝一边，好让充电线别硌手。这个库把这些习惯拆成一个个独立的选项，让每个人拼出自己的那一套。

哥哥科技出品。它把「APP 普通页面」「视频非全屏」「视频全屏」三个阶段的旋转策略拆开配置，带 Android 原生重力监测、Android 14+ 的系统建议方向，还附带一套 Material 3 设置页，接进你的 APP 就能用。

使用者配置会先编译成一份静态计划，需要哪路监听才订阅哪路，离开对应场景立刻注销，全程不轮询。系统原生做不到的方向组合，引擎也按你的选择执行，不会擅自改写。

## 特性概览
- **零第三方依赖**：只依赖 Flutter SDK。存储和系统版本都由宿主注入，所以不绑定任何状态管理或持久化库。
- **Android 原生层**：内置基于加速度计与陀螺仪融合的重力旋转监测（含滞回防抖、平放与朝下翻转判定、硬件批处理省电），以及 Android 14+ 系统建议旋转方向通道与平板方向偏移辅助。
- **正交策略引擎与性能诊断**：支持按普通页面、视频非全屏、视频全屏三阶段独立编排方向策略，叠加画布旋转 / 底层方向映射，并附带只读的静态监听诊断。
- **开箱即用的可视化设置页**：内置方向策略设置页与重力传感器微调页，采用标准 Material 3 组件。

### 这是什么
Flutter 自带的 `SystemChrome.setPreferredOrientations` 只能设一个允许方向集合。视频类 APP 要的东西多得多：首页转不转，进视频页转不转，进全屏朝哪边，全屏里要不要跟着手转，退出全屏回到什么方向，手机横过来要不要自动进全屏。这个库把这些问题拆成互相独立的选项，由一个策略编译器统一处理。

## 设计思路
屏幕旋转在系统里只有一个小开关，到了视频 APP 里却是众口难调：有人锁了方向也想横过来就全屏，有人躺着看最怕画面乱转。哥哥科技的做法是把问题拆开，每一件单独让你选。
## 先花一分钟看懂旋转

### 转屏和全屏是两件事
横过来的画面可以还是普通页面，全屏的视频也可以是竖着的。本库把“朝哪边”和“要不要全屏”分开记录，所以能配出“自动转但别自动全屏”这类组合。

### 测和控分开的理念
“测”是弄清楚手机现在朝哪边，“控”是决定画面朝哪边。控制最终都要经过窗口：APP 告诉系统，自己这个窗口想要什么方向。区别在于由谁拿主意。

- **直接指定。** 横屏、反向竖屏、锁定当前方向都属于这一类，APP 说一次就行。
- **交给系统。** APP 告诉系统按什么规则转，之后测量和旋转都由系统完成。遵守旋转锁和忽略旋转锁都在这一类，区别只是系统理不理用户那个开关。
- **APP 拿主意。** APP 得知手机朝向后，自己指定方向。手机还竖着时点了横屏，画面可以一直横着，不会被系统转回去。

第三类有两种测法。APP 重力传感器是测和控都自己来，倾斜角度等参数可以细调，代价是费电。系统建议方向是系统测、APP 控，Android 14 起才有，建议的方向变了才通知一次，比较省电；系统旋转锁开着时它照样通知，听不听锁由你选。

控制基本只有一个出口：APP 告诉系统，我这个窗口想要什么方向。测量则有三个来源：

- 界面方向变化，也就是窗口尺寸变化，只在屏幕真的转了才回调，几乎没有开销。
- 系统建议方向，Android 14 起可用，系统回调，开销很小，系统旋转锁定时也有信号。
- APP 重力传感器，自己读传感器算方向，微调起来最自由，也最耗电。

重力传感器和系统建议方向都可以选择是否遵守系统旋转锁定。

三种可以组合使用，还能要求“至少几个同时成立”才算数，专治误触。

### 最后看谁拿主意

任何一种旋转方式，都是在回答“这事交给谁”。APP 可以**直接指定**一个方向，说完就完事；可以**交给系统**，定好规则后测和转都由系统完成；也可以**自己拿主意**，拿到手机朝向后亲自下指令。

交给系统时还分听不听旋转锁。两者都是把窗口托管给系统，区别只在系统理不理用户那个开关。

自己拿主意有个独特的好处：手机还竖着时点了横屏，画面能稳稳横着，不会被系统转回竖屏。

## 22 种旋转方式，逐个拆开
这是哥哥科技模式的可配置性之一：Android 的 16 种原语、5 种自研方式，再加一个“沿用”。括号里是系统原名，方便查文档。

### 先看一张表

16 种原语名字很唬人，拆开看只在回答两个问题：**能转到哪几个方向**，以及**听不听旋转锁**。APP 递给系统的是一个意愿，传感器由系统看，画面由系统转。

| 能转到哪 | 听旋转锁 | 无视旋转锁 | 固定不动 |
| --- | --- | --- | --- |
| 只要横屏 | USER_LANDSCAPE | SENSOR_LANDSCAPE | LANDSCAPE、REVERSE_LANDSCAPE |
| 只要竖屏 | USER_PORTRAIT | SENSOR_PORTRAIT | PORTRAIT、REVERSE_PORTRAIT |
| 三个方向（多数手机） | USER | SENSOR | |
| 四个方向 | FULL_USER | FULL_SENSOR | |

表外还有四个：UNSPECIFIED、BEHIND、NOSENSOR、LOCKED。看懂这张表，下面的清单就是查字典。

### 不表态：3 种

| 方式 | 原理 |
| --- | --- |
| 沿用当前设置 | 什么指令都不发，上一次是怎样就还是怎样。 |
| 系统默认（UNSPECIFIED） | APP 声明自己没有要求，由系统决定。各家手机的表现可能略有差别。 |
| 跟随下层界面（BEHIND） | 下面那层界面朝哪边，自己就朝哪边。 |

### 直接指定：6 种

| 方式 | 原理 |
| --- | --- |
| 竖屏（PORTRAIT） | 正着竖，手机怎么晃都不动。 |
| 横屏（LANDSCAPE） | 固定朝常规那一侧横过来。 |
| 反向竖屏（REVERSE_PORTRAIT） | 倒着竖。 |
| 反向横屏（REVERSE_LANDSCAPE） | 朝另一侧横过来，充电口硌手时很有用。 |
| 锁定当前方向（LOCKED） | 现在朝哪就钉在哪。 |
| 自然方向（NOSENSOR） | 不看传感器，回到设备出厂时的朝向。手机一般是竖屏，不少平板是横屏。 |

### 交给系统，无视旋转锁：4 种
系统一直看着传感器，用户开了旋转锁也照转。

| 方式 | 能转到哪 |
| --- | --- |
| 左右横屏（SENSOR_LANDSCAPE） | 只在两个横屏之间翻，绝不变竖屏。 |
| 正倒竖屏（SENSOR_PORTRAIT） | 只在两个竖屏之间翻。 |
| 传感器旋转（SENSOR） | 多数手机是三个方向，倒竖屏除外。 |
| 四向旋转（FULL_SENSOR） | 四个方向全开。 |

### 交给系统，尊重旋转锁：4 种
用户没锁就跟着转，锁了就老实待着。

| 方式 | 能转到哪 |
| --- | --- |
| 跟随旋转锁（USER） | 按用户的系统设置走，多数手机不含倒竖屏。 |
| 横屏内跟随（USER_LANDSCAPE） | 一定是横屏，没锁时可以左右翻。 |
| 竖屏内跟随（USER_PORTRAIT） | 一定是竖屏，没锁时可以正倒翻。 |
| 四向跟随（FULL_USER） | 没锁时四个方向都能去。 |

### 自研组合：3 种

| 方式 | 原理 |
| --- | --- |
| 听旋转锁，限于最终许可 | 你先勾好允许哪几个方向，系统只在这个范围里转，并且听旋转锁。 |
| 无视旋转锁，限于最终许可 | 同上，但锁了也照转。 |
| 只读系统旋转开关 | 设置方向的那一刻看一眼开关：锁着就定住，没锁就自己开四向。 |

你勾的方向组合，系统未必有现成的指令，比如“正竖屏加左横屏”。遇到这种情况，Android 上引擎会先让系统转，同时盯着窗口，一旦转到许可之外就拉回来。

### APP 接管：2 种

**APP 重力传感器控制。** APP 对系统说“我自己来”，之后测量和下指令全由自己完成。这样就能调很多系统不开放的东西：倾斜多少度才算转、在临界角附近怎么防止来回抽搐、手机平放时怎么判断（放在桌上转一下也能认出来）、甩动太快或颠簸失重时要不要忽略。代价是要持续读传感器。普通页面不提供这一项，刷首页犯不上这么大阵仗。\
支持配置滞回角度、判定扇区、平放判定模式、后台是否暂停、加速度计和游戏旋转矢量的采样周期、最小合加速度、确认时长、批处理延迟、最大摆动角速度，全局生效。

**系统建议方向控制。** 测量交给系统，执行留给 APP。Android 14 起，系统判断手机该转向时会通知 APP，和旋转锁开着时角落冒出的那个小按钮同一个来源，用户不用去点它。它省电，灵敏度由系统决定，要不要遵守旋转锁由你选。

## 三个阶段，分开配置
刷首页、看小窗视频、看全屏，需求往往完全不同。本库把它们分成 **APP 普通页面**、**视频非全屏**、**视频全屏** 三个阶段，每个阶段回答三个问题：

1. **进来时朝哪。** 保持原样、按视频横竖、按屏幕比例（照顾折叠屏）、指定某一侧，或者用触发全屏时手机的朝向。
2. **从下一层回来时朝哪。** 可以和刚进来时不一样。
3. **停留期间怎么转。** 就是上面那 22 种。

全屏还能按进入原因分别设置：手动点按钮、播放时自动进、横过手机触发。退出也一样分原因处理。

## 自动进出全屏

- **谁能触发。** 横屏视频和竖屏视频，配上设备横置和竖置，四种组合单独勾选。
- **进和退分开算。** 进入、退出、手动进入后的退出，各自设定需要几个信号成立。
- **防止误退。** 手动进入的全屏，可以要求竖过来达到指定次数才退出，躺着翻个身不至于退掉。
- **退出后别马上拉回去。** 手动退出全屏想看评论时，手机还横着也不会被立刻拽回全屏。什么时候恢复自动进入，可以选离开横屏、切换视频或手动再进一次。

## 还有这些

- **转一次以后换规则。** 例如先自由转，一转到横屏就锁住；也可以让某种方式等手机第一次转动后才生效。
- **4 个预设槽位。** 可以互相复制，或者从预设、空白开始。
- **被窝模式。** 到了睡觉时间或系统切到深色，自动锁住方向，也可以改为切换到另一个槽位。
- **两把额外的锁。** 应用内虚拟旋转锁只管自己这个 APP；播放器的控件锁也可以顺带锁住方向。
- **阳奉阴违。** 窗口保持原样，只把画面转过去。
- **底层方向映射。** 把所有方向整体偏转 90°、180° 或 270°，侧躺时的手感和坐着一样。这两项属于进阶玩法。
- **系统栏设置。** 状态栏、导航栏、刘海区域一起管。
- **性能诊断。** 设置页直接列出当前配置订阅了哪些监听。配置先编译好，用到哪路才开哪路，离开场景就注销。

## 三套配置模式

**简单配置** 选项最少，够大多数人用。**高级配置** 把初始方向和运行期间的旋转分开。**哥哥科技模式** 开放全部能力，也是唯一能用系统建议方向的模式。三套各自保存，切换时互不覆盖。

## Android 和 iOS 的区别
Android 现成的方向指令很丰富，系统建议方向也是非常好的接口；iOS 通过多个信息源的交叉来虚拟判定旋转锁是否打开，由引擎按设备姿态与系统旋转锁状态协同处理。所以 iOS 的“系统建议方向”和“重力传感器”虽然原理、耗电差别很大，实际都是 APP 自己弄清朝向、自己动手转屏。iPad 上还能在不声明“始终全屏”的情况下完成转屏，无需牺牲小窗功能。

打个比方，Android 给的是菜单，APP 按名字点菜；iOS 要的是清单，APP 只能报“允许哪几个方向”。引擎把每一种原语翻译成两件事：清单里写什么，要不要自己盯着朝向去转。同一套设置在两个平台上都能用。

## 三个小 Tips

**1. 性能诊断很透明，有什么说什么**

设置页里有一块只读的诊断区，当前配置实际开了什么，一条条照实翻译、显示给用户：哪些监听开着，哪些没开，三个阶段分别用什么方式旋转。重力传感器要是在后台干活，它不会瞒着你。嫌费电，回设置里换一种方式就行。

**2. 安卓 17 的平板限制**

应用以 Android 17（API 37）为目标版本时，在最小宽度 600dp 及以上的屏幕上（平板、展开的折叠屏），系统默认不理会应用指定的方向。想完全发挥所有功能，要把应用声明成游戏；用户也可以在系统的宽高比设置里手动放开。

这是系统的规定，不是插件的问题，何况大屏设备的窗口本来就更多由系统来管。手机不受这条限制，在手机上它照样很能打。

**3. 常规功能不输别人，还有两手巧招**

系统开放的旋转能力，本插件都用足了。除此之外还有：

- **阳奉阴违**：窗口不动，只把画面转过去。系统不让窗口转的时候可以用它，本身属于正规方法。
- **虚拟角度映射**：把手机的握持方向整体偏 90°、180° 或 270°。侧躺着看视频时很方便。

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

不注入 `storage` 时配置只存在内存里，重启就丢。`androidSdkInt` 不传默认按 34 处理。`isTablet` 只用来给新用户挑默认值。`onAppUpdate` 在画面旋转角度改变时重建界面。存储键名沿用 PiliBro 旧版，老配置可以直接接上。

### 3. 打开设置页
```dart
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const OrientationSettingsPage()),
);
```

`OrientationSettingsPage` 有两个可选参数：

- `slotPresets`：`List<(String, Future<void> Function(int slot))>`。用户在某个槽位点「从零开始」时，会列出这些预设，选中后用对应函数往该槽位写配置。
- `appBarActionBuilder`：在标题栏中间放一个宿主自己的控件，比如「快速配置」按钮。回调里的 `refresh` 用来让设置页重新读取配置。

用户离开设置页时，如果配置有变化，会按最新配置重新应用 APP 的方向。

想加自己的预设或“快速配置”按钮，传 `slotPresets` 和 `appBarActionBuilder` 即可。

## 播放器怎么配合
这个库只处理屏幕方向。何时进出全屏由你的播放器决定，需要订阅哪些信号，编译出的方案里会写明。播放器要做的：

1. 读取方案。哥哥科技模式读 `OrientationPolicy.brotherPlan`，其他模式读 `OrientationPolicy.plan`。
2. 按方案订阅信号。系统建议方向用 `OrientationPlatform.proposedRotations`，重力用 `OrientationPlatform.gravityRotations(angle)`。
3. 进出视频页和全屏时调用对应的应用方法。
4. 离开播放器时调用 `OrientationPolicy.restoreApp()`，免得影响其他页面。  
完整写法可以参考 PiliBro 的播放控制器。

## 许可协议

无论哪种使用方式，都必须保留“哥哥科技”的显著署名。授权路径和细则见 [LICENSE](LICENSE.md)。