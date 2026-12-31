# 药时 · iPhone 版

药时支持每天、指定星期或指定日期提醒。可以核对服药时间，手动划掉药板上的药片。适用于 iOS 16 及以上的 iPhone。界面使用 SwiftUI，应用无需联网或注册。

![iPhone 模拟器中的首次使用、今天、添加提醒与剩余药量](../docs/images/ios-overview.png)

## 在 iPhone 上测试

1. 在 Mac 上用 Xcode 26 或更高版本打开 `YaoShi.xcodeproj`，选择 **YaoShi** 方案。该工程没有第三方包依赖。
2. 需要真机测试时，在 Xcode 设置里添加自己的 Apple 账户。选中 YaoShi 应用目标，在 **Signing & Capabilities** 里启用自动签名，选择自己的 Team。如果标识符不可用，将 `cn.solenya.yaoshi` 改为自己唯一的标识符。
3. 连接并选择 iPhone，按 Xcode 的提示完成设备配对，按 ⌘R 运行。初次安装时不会生成示例计划。
4. 在「响铃设置」中检查授权。点「10 秒试响」，锁屏确认是否收到提醒，再建立一个临近的测试计划。试响不会生成服药记录。

GitHub Actions 中的 `YaoShi-iOS-unsigned.ipa` 是**未签名的设备构建**，需要开发者签名和匹配的描述文件，不能点开直接安装。`YaoShi-Simulator.zip` 只供 Mac 上的 iOS 模拟器使用。有关设备配对和运行，见 [Apple 的 Xcode 设备运行说明](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device)和[账户与个人设备测试说明](https://developer.apple.com/help/account/basics/about-your-developer-account/)。

## 提醒与记录

- 点「添加提醒」，填写药名，选择一个或多个提醒时间。「用量或备注」和「现有药片」都可以留空。新计划从保存后开始生效。
- iOS 26 及以上默认使用 [AlarmKit 系统闹钟](https://developer.apple.com/documentation/alarmkit/scheduling-an-alarm-with-alarmkit)。也可以在「响铃设置」切换到本地通知。
- iOS 16 至 18 使用 [本地通知](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)。通知声音可能受系统静音、专注模式和通知权限影响。应用将本地通知请求限制为 60 个，同一时刻指定多个星期时每个选中的星期各占一个，每天重复只占一个。
- 锁屏提醒隐藏药名和备注。打开「今天」，点到时间的项目可以确认已服或推迟 10 分钟。停止响铃、关闭通知都不会自动记作已服。需要更正时在「记录」里撤销。
- 一次性的提醒在设置时按手机本地时间换算为具体时刻。跨时区后请检查当天的提醒时间。计划、记录和药板保存在本机，和 Android 版不共享数据。没有内置同步或数据迁移功能。

## 手动药板

- 可以在添加提醒时输入现有颗数，也可以在「剩余药量」里单独添加药板。
- 轻点或横划一颗药片会留下红色斜线，再点同一颗可以恢复。横划经过多颗时，只标记起点的一颗。每板显示 10 颗。
- 补充药片会保留原来的划痕。重新设置和移除药板都需要确认。服药时间与药板分开保存，确认、推迟或撤销记录不会改变划痕。

## 本地开发与验证

从本目录运行核心测试。

```sh
swiftc -parse-as-library YaoShi/Model.swift Tests/ModelChecks.swift -o /tmp/yaoshi-checks
/tmp/yaoshi-checks
```

Mac 上安装 iPhone 模拟器运行时后，可以在 Xcode 中按 ⌘U 运行交互测试，或运行 `bash ci.sh` 编译未签名设备包、截取模拟器画面并执行交互测试。脚本会启动一个可用的 iPhone 模拟器，并在其中安装测试版应用。

模拟器调试配置下，`-uiTest` 使用空白的临时数据，`-demo` 载入示例数据。两者均不写入日常记录，也不向系统注册真实闹钟。模拟器界面测试不能验证真机锁屏、外放音量或实际服药情况。

[1.0.0 构建与测试结果](https://github.com/Solenyalyl/YaoShi/actions/runs/52897465061)包含未签名的 iPhone 构建、10,528 次逻辑检查和 3 项模拟器交互测试。真机锁屏响铃仍需实测。

[查看后续 GitHub Actions 构建记录](https://github.com/Solenyalyl/YaoShi/actions/workflows/ios.yml)
