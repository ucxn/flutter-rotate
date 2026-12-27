# bro_rotate · Bro-Tech Orientation Engine
![Deps](https://img.shields.io/badge/Third--Party%20Deps-0-brightgreen)
[![License](https://img.shields.io/badge/License-Attribution%20Required-EA4B71)](LICENSE)  
[![Reference:APL for Bro](https://img.shields.io/badge/Open%20Source-APL_Bro--Tech_Edition-3DA639?logo=opensourceinitiative&logoColor=white&labelColor=222222)](https://raw.githubusercontent.com/ucxn/ZTE-Stat_Max/refs/heads/main/LICENSE/APL-Bro-License.txt)
[![Or: CC BY-ND 4.0](https://img.shields.io/badge/Alt%20License-CC_BY--ND_4.0-EF9421?logo=creativecommons&logoColor=white&labelColor=222222)](https://creativecommons.org/licenses/by-nd/4.0/deed.en)
[![BR-PBY-1.0](https://img.shields.io/badge/Attribution-BR--PBY--1.0-6A5ACD?labelColor=222222)](https://github.com/ucxn/ZTE-Stat_Max/blob/main/LICENSE/BR-PBY-1.0.md)

**English** | [简体中文](https://github.com/ucxn/flutter-rotate/blob/Bro-Tech/.github/README.md)

Arguably the most orthogonal, comprehensive, and decoupled screen orientation engine in the Flutter ecosystem.

Mobile operating systems hand users a single toggle for screen rotation. Video viewers, though, have wildly different habits: some keep rotation lock on yet still want instant fullscreen the moment they turn their phone sideways; some watch in bed and dread accidental flips; others want fullscreen pinned to one specific side so the charging cable doesn't dig into their palm. This plugin breaks those habits into independent building blocks so everyone can assemble their own ideal setup.

Built by **Bro-Tech (哥哥科技)**. It separates orientation policies across three distinct stages—**Regular App Pages**, **Inline Video (Non-Fullscreen)**, and **Fullscreen Video**—packs native Android gravity-based orientation tracking and Android 14+ system proposed rotation support, and ships with a drop-in Material 3 settings UI ready to wire straight into your app.

User settings are compiled ahead of time into a static execution plan. Only the listeners actually required get subscribed, they tear down the instant you leave that context, and there is zero polling anywhere. Even for orientation combinations the OS doesn't natively offer, the engine honors your exact choice instead of silently rewriting it.

## Feature Highlights
- **Zero Third-Party Dependencies**: Depends solely on the Flutter SDK. Storage and OS version lookups are injected by the host app, keeping you decoupled from any state management or persistence library.
- **Native Android Layer**: Built-in accelerometer + gyroscope fusion gravity tracker (complete with hysteresis debouncing, flat/face-down posture detection, and hardware sensor batching for power efficiency), plus an Android 14+ system proposed-rotation channel and tablet orientation-offset utilities.
- **Orthogonal Policy Engine & Performance Diagnostics**: Orchestrate independent rotation policies across regular pages, inline video, and fullscreen video; layer on canvas rotation or low-level orientation remapping; and inspect live, read-only static listener diagnostics.
- **Drop-In Visual Settings UI**: Comes with ready-to-use orientation policy settings and gravity sensor fine-tuning screens built with standard Material 3 components.

### What Is This?
Flutter's built-in `SystemChrome.setPreferredOrientations` only lets you declare a flat set of allowed orientations. Video apps need much more nuance: should the home feed rotate? What about the video page? Which side should fullscreen snap to? Should fullscreen keep following your hand? What orientation should you return to after leaving fullscreen? Should tilting the phone sideways automatically trigger fullscreen? This library splits every one of those questions into independent options and runs them through a single unified policy compiler.

## Design Philosophy
One tiny OS rotation toggle can never satisfy every video-watching habit—some users want tilt-to-fullscreen even with rotation lock on, while people watching in bed just want the screen to stay put. Bro-Tech's approach is simple: untangle each behavior and let users configure every piece on its own.

## Rotation in 60 Seconds

### Rotation and Fullscreen Are Separate Concerns
A landscape layout doesn't have to be fullscreen, and a fullscreen video can still be portrait. This library tracks *which way the screen faces* separately from *whether fullscreen is active*, making setups like "auto-rotate the UI, but don't auto-enter fullscreen" completely effortless.

### Decoupling Sensing from Control
**Sensing** is figuring out how the phone is physically held; **control** is deciding which way the UI actually faces.

Control boils down to a single outlet: the app tells the OS what orientation its window wants. Sensing, on the other hand, comes from three signal sources:

- **UI orientation changes** (window dimension/configuration changes): fires only when the screen actually rotates, with virtually zero overhead.
- **System proposed rotation** (Android 14+): OS-pushed callbacks with minimal power draw; still emits events even when system rotation lock is turned on.
- **App gravity sensor**: reads raw device sensors directly to compute orientation—maximum tunability, highest battery cost.

Both the gravity sensor and system proposed rotation can be configured to either respect or ignore the system rotation lock.

All three sources can be combined—and you can even require a quorum ("at least *N* signals must agree") to put an end to false triggers.

### Who Calls the Shots?
Every rotation mode ultimately answers one question: *who's in charge?*

- **Direct assignment.** Fixed landscape, reverse portrait, or locking the current orientation all fall here—the app issues one command and is done.
- **Delegate to the OS.** The app gives the system a rule, and the OS handles both sensing and rotating from there. This splits into respecting or ignoring the system rotation lock; both hand window management over to the OS, differing only in whether the system pays attention to the user's lock toggle.
- **App takes the wheel.** The app learns the device's physical orientation and issues window commands itself. This brings a huge ergonomic win: tap landscape while still holding your phone vertically, and the video stays firmly in landscape instead of getting snapped back to portrait by the OS.

That third approach supports two sensing backends:
- **App gravity sensor** puts both sensing and control in the app's hands—letting you dial in tilt angles and thresholds at the cost of extra battery usage.
- **System proposed rotation** (Android 14+) lets the OS sense while the app controls—the OS only notifies you when its suggested orientation changes, keeping power draw low. It continues firing even when rotation lock is enabled, and you decide whether to honor that lock.

## All 22 Rotation Modes, Broken Down
This is one of the defining capabilities of **Bro-Tech Mode**: all 16 Android orientation primitives, 5 custom engine modes, plus an "Inherit" option. Native Android constant names are listed in parentheses for quick reference.

### Quick-Reference Matrix

Android's 16 primitives sound intimidating on paper, but they really just answer two questions: **which orientations are allowed**, and **whether the rotation lock is respected**. The app hands the OS an intent; the OS watches the sensors and rotates the screen.

| Allowed Orientations | Respects Rotation Lock | Ignores Rotation Lock | Fixed (No Rotation) |
| --- | --- | --- | --- |
| Landscape only | `USER_LANDSCAPE` | `SENSOR_LANDSCAPE` | `LANDSCAPE`, `REVERSE_LANDSCAPE` |
| Portrait only | `USER_PORTRAIT` | `SENSOR_PORTRAIT` | `PORTRAIT`, `REVERSE_PORTRAIT` |
| 3 directions (most phones) | `USER` | `SENSOR` | |
| All 4 directions | `FULL_USER` | `FULL_SENSOR` | |

Four remaining primitives sit outside the grid: `UNSPECIFIED`, `BEHIND`, `NOSENSOR`, and `LOCKED`. Once you grasp this table, the catalog below is just a quick lookup reference.

### Hands-Off / Deferral (3 Modes)

| Mode | How It Works |
| --- | --- |
| Inherit Current | Sends no directive at all—whatever was active before stays in effect. |
| System Default (`UNSPECIFIED`) | Tells the OS the app has no preference and leaves it up to the system. Exact behavior may vary slightly across OEMs. |
| Follow Behind (`BEHIND`) | Matches whatever orientation the activity/window directly underneath is using. |

### Direct Assignment (6 Modes)

| Mode | How It Works |
| --- | --- |
| Portrait (`PORTRAIT`) | Upright portrait; stays put no matter how you tilt the phone. |
| Landscape (`LANDSCAPE`) | Fixed to the standard landscape side. |
| Reverse Portrait (`REVERSE_PORTRAIT`) | Upside-down portrait. |
| Reverse Landscape (`REVERSE_LANDSCAPE`) | Fixed to the opposite landscape side—a lifesaver when your charging port digs into your hand. |
| Lock Current (`LOCKED`) | Pins the screen to whichever orientation it's currently in. |
| Natural Orientation (`NOSENSOR`) | Ignores sensors and returns to the device's factory default orientation (portrait on most phones, landscape on many tablets). |

### OS-Managed, Ignoring Rotation Lock (4 Modes)
The OS continuously watches sensors and rotates even when the user's rotation lock is enabled.

| Mode | Allowed Orientations |
| --- | --- |
| Both Landscapes (`SENSOR_LANDSCAPE`) | Flips freely between left and right landscape; never switches to portrait. |
| Both Portraits (`SENSOR_PORTRAIT`) | Flips freely between upright and upside-down portrait. |
| Sensor Rotation (`SENSOR`) | Three directions on most phones (excludes upside-down portrait). |
| Full 4-Way Sensor (`FULL_SENSOR`) | All four orientations unlocked. |

### OS-Managed, Respecting Rotation Lock (4 Modes)
Rotates with the device when unlocked; stays put when rotation lock is on.

| Mode | Allowed Orientations |
| --- | --- |
| Follow Rotation Lock (`USER`) | Follows the user's system setting (typically 3 directions, excluding reverse portrait). |
| Landscape w/ Lock (`USER_LANDSCAPE`) | Always landscape; flips left/right when unlocked. |
| Portrait w/ Lock (`USER_PORTRAIT`) | Always portrait; flips upright/upside-down when unlocked. |
| Full 4-Way w/ Lock (`FULL_USER`) | All four orientations available when unlocked. |

### Custom Composite Modes (3 Modes)

| Mode | How It Works |
| --- | --- |
| Respect Lock, Constrained to Allowed Set | Pick any custom subset of orientations; the OS rotates only within that subset while honoring rotation lock. |
| Ignore Lock, Constrained to Allowed Set | Same custom subset constraint, except it still rotates when rotation lock is on. |
| Snapshot System Lock Toggle | Checks the system rotation lock once at the moment orientation is applied: locks in place if enabled, or opens full 4-way rotation if unlocked. |

Not every custom combination maps to a native OS constant (for example, "upright portrait + left landscape only"). In those cases on Android, the engine lets the OS rotate while monitoring the window—and immediately snaps it back if it strays outside your allowed set.

### App-Controlled Modes (2 Modes)

**App Gravity Sensor Control.** The app tells the OS "I've got this," handling both sensing and rotation commands itself. This unlocks tuning knobs the OS never exposes: exact tilt angles, hysteresis near boundary angles to stop jittery flip-flopping, flat-surface handling (even recognizing when you spin the phone flat on a desk), and filtering out rapid shakes, bumps, or free-fall. The trade-off is continuous sensor polling, so this mode isn't offered on regular app pages—browsing a home feed doesn't justify that kind of heavy machinery.  
Globally configurable parameters include: hysteresis angle, detection sectors, flat-posture detection mode, pause-in-background toggle, sampling intervals for the accelerometer and game rotation vector, minimum resultant acceleration, confirmation duration, hardware batching latency, and maximum swing angular velocity.

**System Proposed Rotation Control.** Sensing stays with the OS; execution belongs to the app. Starting in Android 14, the system notifies the app whenever it thinks the screen should rotate—powered by the exact same signal behind the little corner rotate button that appears when rotation lock is on, except users never have to tap it. It's battery-friendly, uses native system sensitivity, and lets you decide whether to respect the rotation lock.

## Three Stages, Independently Configured
Scrolling a home feed, watching an inline video, and watching fullscreen all call for very different behavior. This library splits the lifecycle into **Regular App Pages**, **Inline Video (Non-Fullscreen)**, and **Fullscreen Video**, with each stage answering three questions:

1. **Orientation on entry.** Keep current, match the video's aspect ratio, match the screen's aspect ratio (great for foldables), snap to a specific side, or adopt whichever side the phone was tilted toward when fullscreen was triggered.
2. **Orientation when returning from a deeper stage.** Can be configured completely independently from initial entry.
3. **Rotation behavior while active.** Pick any of the 22 modes above.

Fullscreen can also branch by *entry trigger*—manual button tap, auto-fullscreen on playback start, or tilting the phone sideways—with the same per-trigger granularity on exit.

## Auto Fullscreen Entry & Exit

- **Trigger matrix.** Independently toggle any of the four pairings between landscape/portrait videos and horizontal/vertical device orientations.
- **Independent enter vs. exit thresholds.** Set how many agreeing signals are required separately for entering fullscreen, exiting fullscreen, and exiting after a *manual* fullscreen entry.
- **Anti-accidental exit.** For manually entered fullscreen, require the phone to be held upright a specified number of times before exiting—so rolling over in bed won't kick you out of your video.
- **No instant snap-back after exiting.** Exited fullscreen manually to read the comments? Even if your phone is still held sideways, it won't immediately drag you back into fullscreen. Choose when auto-fullscreen re-arms: once you leave landscape, switch videos, or manually enter fullscreen again.

## And Much More

- **Rule switching after the first rotation.** For instance, rotate freely at first and lock the moment it lands in landscape—or defer a mode until the device rotates for the first time.
- **4 Preset Slots.** Copy configurations between slots, load built-in presets, or start from a blank slate.
- **Bedtime Mode.** Automatically lock orientation—or switch to another preset slot—during scheduled bedtime hours or whenever the system enters Dark Mode.
- **Two Extra Locks.** An in-app virtual rotation lock scoped strictly to your app, plus optional linking with the player's on-screen controls lock.
- **Canvas-Only Rotation ("Malicious Compliance").** Keeps the OS window untouched and rotates only the rendered UI canvas.
- **Low-Level Orientation Remapping.** Offset all orientations globally by 90°, 180°, or 270°, so watching while lying on your side feels just like sitting upright. Both this and canvas rotation are power-user features.
- **System Bar Controls.** Manage the status bar, navigation bar, and display cutout areas right alongside orientation.
- **Performance Diagnostics.** The settings page lists every listener subscribed by the active configuration. Policies are pre-compiled so only required listeners spin up, and they unsubscribe the instant you leave that stage.

## Three Configuration Tiers

**Simple Mode** keeps options minimal—plenty for most users. **Advanced Mode** separates initial entry orientation from active runtime rotation. **Bro-Tech Mode** unlocks the entire engine and is the only tier with access to system proposed rotation. All three tiers save independently, so switching between them never overwrites your other setups.

## Android vs. iOS Differences
Android offers a rich menu of built-in orientation directives alongside its excellent proposed-rotation API. On iOS, the engine cross-references multiple signal sources to virtually infer whether the system rotation lock is engaged, coordinating device posture with lock state behind the scenes. Consequently, while "System Proposed Rotation" and "Gravity Sensor" on iOS differ drastically in mechanism and battery draw, both ultimately mean the app determines orientation and drives rotation itself. Better still, on iPad it can rotate without declaring `UIRequiresFullScreen`, so you never have to sacrifice Split View or Slide Over multitasking.

Put simply: Android hands you a menu where the app orders by name; iOS asks for a checklist where the app can only declare "which orientations are allowed." The engine translates every primitive into two things—what goes on the allowed list, and whether the app needs to actively watch posture and rotate on its own. That way, the exact same configuration works seamlessly across both platforms.

## Three Quick Tips

**1. Honest, Transparent Performance Diagnostics**

The settings screen includes a read-only diagnostics section that spells out exactly what your active config is running—line by line, with no black boxes: which listeners are active, which are off, and what rotation strategy each of the three stages uses. If the gravity sensor is working under the hood, it tells you straight up. Worried about battery? Just head back into settings and pick a lighter mode.

**2. Android 17 Large-Screen Restrictions**

When an app targets Android 17 (API 37), the OS ignores app-requested orientations by default on screens with a smallest width of 600dp or more (tablets and unfolded foldables). To unlock full window-orientation control on those devices, the app must be declared as a game—or users can manually opt back in via the system's aspect-ratio settings.

This is an Android platform policy rather than a plugin limitation—and on large screens, windowing is increasingly meant to be OS-managed anyway. Phones are completely exempt, so on handsets this engine still packs its full punch.

**3. Everything Standard, Plus Two Clever Tricks**

Every rotation capability the OS exposes is pushed to its full potential here. Beyond that, you get two extra tricks up your sleeve:

- **Canvas-Only Rotation ("Malicious Compliance")**: Keeps the window stationary and rotates only the rendered UI canvas. Great for situations where the OS won't let your window rotate—and completely above board.
- **Virtual Angle Mapping**: Shifts your device's effective grip orientation by 90°, 180°, or 270° globally—super handy when watching videos lying on your side.

## Quick Start

### 1. Add the Dependency
```yaml
dependencies:
  bro_rotate: ^1.0.0
```

### 2. Initialize

Inside `main()`, once your host app's local storage is ready and before calling `OrientationPolicy.initialize()`, inject your configuration once:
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

Parameter breakdown:

- `storage`: Key-value storage adapter. `containsKey`, `writeAll`, and `deleteAll` are optional—if omitted, the engine falls back to calling `read`, `write`, and `delete` individually. If `storage` isn't injected at all, configs default to in-memory storage and reset on restart.
- `androidSdkInt`: Returns the current Android SDK version, used to check whether system proposed rotation is available. Defaults to `34` if omitted.
- `isTablet`: Optional. Used only to pick sensible defaults for first-time users without saved preferences. Defaults to `false`.
- `onAppUpdate`: Called when the canvas rotation angle changes, allowing your host app to trigger a root widget-tree rebuild.

All storage keys are centralized in `OrientationKeys`. They retain the original PiliBro key names, so users upgrading from older versions carry over their existing settings seamlessly.

### 3. Open the Settings Page
```dart
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const OrientationSettingsPage()),
);
```

`OrientationSettingsPage` accepts these optional parameters:

- `slotPresets`: `List<(String, Future<void> Function(int slot))>`. Shown when the user taps **"Start from Scratch"** on a preset slot; picking an item runs its callback to populate that slot.
- `appBarActionBuilder`: Lets you drop a custom host widget into the center of the app bar (such as a **"Quick Setup"** button). Invoke the provided `refresh` callback to have the settings page reload its configuration.
- `firstRunBuilder`: Replaces the parameter section on first visit so the host can display a device chooser or step-by-step setup wizard. See the [Orientation Setup Wizard Reference](docs/wizard.md) for the complete questionnaire flow.

When the user leaves the settings page, if anything changed, the engine automatically re-applies the updated app orientation policy.

## Integrating with Your Video Player
This library strictly manages screen orientation. Your player decides *when* to enter or exit fullscreen, while the compiled plan specifies *which* signals you need to listen to. Your player simply needs to:

1. **Read the compiled plan.** Use `OrientationPolicy.brotherPlan` in Bro-Tech Mode, or `OrientationPolicy.plan` in all other modes.
2. **Subscribe to signals as specified.** Use `OrientationPlatform.proposedRotations` for system proposed rotation and `OrientationPlatform.gravityRotations(angle)` for the gravity sensor.
3. **Apply stage transitions.** Call the corresponding apply methods when entering or leaving the video page and fullscreen mode.
4. **Clean up on exit.** Call `OrientationPolicy.restoreApp()` when leaving the player so other pages aren't affected.  

For a complete end-to-end reference, check out PiliBro's video playback controller.

## License

Regardless of how you use this project, prominent attribution to **哥哥科技** must be preserved. See [LICENSE](LICENSE) for full licensing paths and terms.