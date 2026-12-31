<p align="center">
  <img src="docs/images/icon.png" width="96" alt="药时的蓝色胶囊图标">
</p>
<h1 align="center">药时 · YaoShi</h1>
<p align="center">Android、鸿蒙和 iPhone 上的离线服药提醒与手动药板</p>
<p align="center">
  <a href="https://github.com/Solenyalyl/YaoShi/releases/download/v2.1.3/YaoShi-v2.1.3.apk"><strong>下载 Android APK · v2.1.3</strong></a>
  &nbsp; · &nbsp;
  <a href="docs/zhuoyitong.md">鸿蒙手机 · 卓易通试装与锁屏测试</a>
  &nbsp; · &nbsp;
  <a href="harmony/README.md">鸿蒙原生版 · 签名与测试</a>
  &nbsp; · &nbsp;
  <a href="ios/README.md"><strong>iPhone 版 · Xcode 工程与测试指南</strong></a>
</p>

给每种药设置一个或多个提醒时间，按天或按星期重复。服药后可以记录时间，也可以在药板上划掉对应的药片。**只有手动划掉或恢复药片，药板上的划痕才会改变。** 关铃、推迟、确认已服或撤销记录都不会自动扣减药量。

药时无需注册应用账号。三个版本的计划、药板与记录分别保存在各自设备上。预览使用虚构的药品和时间，初次安装没有预设用药计划。

| 平台 | 系统要求 | 下载与测试 |
| --- | --- | --- |
| Android | Android 8.0 或更高版本 | [安装包、源码及校验值](https://github.com/Solenyalyl/YaoShi/releases/tag/v2.1.3) |
| 鸿蒙手机试用安卓版 | HarmonyOS 5 及以上，通过卓易通尝试安装 | [下载与锁屏测试说明](docs/zhuoyitong.md) · 未经真机验证 |
| 鸿蒙原生开发预览版 | HarmonyOS 5.0 及以上，真机需要签名 | [未签名 HAP](https://github.com/Solenyalyl/YaoShi/releases/tag/harmony-v1.0.0-preview.1) · [源码与签名步骤](harmony/) |
| iPhone | iOS 16 或更高版本 | [Xcode 工程](ios/) · [构建记录](https://github.com/Solenyalyl/YaoShi/actions/workflows/ios.yml) |

### 鸿蒙手机

**通过卓易通试装**　使用上方 Android APK。[操作指南](docs/zhuoyitong.md)包含通知设置、10 秒试响和半小时锁屏测试。

**鸿蒙原生版**　使用 ArkUI 和鸿蒙系统提醒，可手动添加备用日历日程。[开发预览版](harmony/)需在 DevEco Studio 签名后安装。卓易通无法安装 HAP。

两种方式尚未在鸿蒙真机上验证锁屏响铃。请保留系统闹钟，确认能准时听到铃声后再决定如何使用。

### iPhone

iPhone 版使用原生 SwiftUI。iOS 26 及以上可使用系统闹钟，也可以选择本地通知。真机安装需要签名，详见 [iOS 测试指南](ios/README.md)。

<p align="center">
  <img src="docs/images/ios-overview.png" width="980" alt="iPhone 模拟器截图，从左至右为初次使用、今天、添加提醒和手动药板">
</p>

### Android

<p align="center">
  <img src="docs/images/overview.png" width="680" alt="左侧为可逐颗划掉的药板，右侧为当天的服药提醒列表">
</p>

## Android v2.1.3 更新

修复部分手机上点「添加提醒」、设置、记录或「添加药板」后弹窗落在屏幕外的问题。现在刚打开应用就能填写药名。小屏幕上也能滚动到保存按钮。

<details>
<summary>查看添加提醒、响铃检查和添加药板的界面</summary>

![小屏幕模拟预览](docs/images/dialogs.png)

</details>

## Android 手动划药片

1. 打开「剩余药量」。已有提醒的药品点「设置颗数」，填写手上现有的颗数。也可点「添加药板」，单独记药量，不设闹钟。
2. 点一下或横划任意一颗，药片会变灰并出现红色斜线。横划经过多颗时，只划掉手指起点的那颗。误划后再点同一颗即可恢复。
3. 剩余颗数按未划掉的药片统计。每板最多显示 10 颗，可用下方箭头翻页。不同药品、不同计划的药板独立保存。同一计划的多个提醒时间共用一块药板。
4. 点「调整药板 → 补充药片」可以追加新药片，保留原先的划痕。换新盒时可点「重新设置」，确认后才会清空划痕。移除药板会保留关联的闹钟和记录。删除整个提醒计划则会同时移除它的药板。
5. 药片只是手动计数标记。划掉或恢复药片不会改动提醒和服药记录。要记录服药时间，仍请在对应的提醒里单独确认。

## Android 第一次使用

1. 打开「药时」，先点「10 秒试响」。允许通知后锁屏等待。此操作不生成服药记录。
2. 点「添加提醒」，填写药名，按需填写用量或备注。请依据自己的处方或药品说明填写。应用只负责提醒与记录。
3. 点「选择时间」，同一种药可用「再加时间」设置多个时刻。选择每天、指定星期或仅一天。保存后，首页显示下一次提醒。新计划从保存后的时刻开始生效。
4. 到点后，可停止响铃、推迟 10 分钟，或解锁核对药名。只有主动点「我已服用，记录时间」才会记录当前时间。同一时间有多项提醒时，关铃和推迟对当前响铃组生效，服药确认需要逐项进行。
5. 点「记录」可查看最近 200 项已到时间的提醒，误记可以撤销。「未确认」只代表没有记录，无法判断是否实际服用。记录时间是点击确认的时间。撤销不会重新响铃。
6. 在「全部计划」点药名可编辑或删除，开关用于暂停或恢复。修改、暂停、删除计划会取消该计划等待中的稍后提醒，已有记录保留。

## Android 设备说明

- 首次安装后请确认锁屏试响。右上角齿轮提供权限和音量检查。手机的勿扰模式、省电和后台管理可能影响闹钟。若被系统强行停止，请重新打开应用。
- 响铃使用手机系统闹钟音量和铃声，无法读取铃声时使用内置提示音，同时振动。响铃最长 3 分钟。锁屏时不显示药名和备注。是否能全屏弹出取决于手机设置。
- 提醒按手机本地时间排程。关机时无法提醒。恢复运行时，超过 15 分钟的旧提醒不再补响。最近 30 天内可恢复的过期提醒只显示为未确认。切换时区后按新时区计算未来时刻，不追补旧时区的提醒。
- 从「药时」2.1.2 或「服药提醒」2.0.0 至 2.1.1 升级时直接安装新版本，无需卸载。应用沿用原有本地数据存储。从 2.0.0 或 2.0.1 升级时，旧药品的药板初始为未设置，不会根据历史服药记录推算数量。应用没有网络同步，计划、药板和记录存入本机设备加密存储。清除应用数据或卸载将清除本地数据。
- 未在真机或安卓模拟器上运行。电脑端测试覆盖日期与排程逻辑、界面交互、编译、签名和对齐。锁屏唤醒、后台运行、重启恢复和升级安装仍需在设备上验证。

## Android 开发与构建

Windows 下安装 JDK 17、Android SDK Platform 35 及 Build Tools 35.0.1 后，可用 PowerShell 从项目目录执行下列命令。SDK 路径按需替换。

```powershell
.\build.ps1 -Sdk 'C:\Android\Sdk' -Test
```

脚本生成 `build/Medication.apk`。仓库不含发布密钥。默认首次构建会在 `.signing/` 生成本地密钥，使用新密钥签名的安装包无法直接覆盖发布版。可用 `-SigningDir` 指向已有的项目签名目录。附带的 Gradle 工程采用单独的调试包名，本次构建和测试通过 PowerShell 脚本完成。

- 原生 Java 代码在 app/src/main/java/cn/solenya/zhishi。Way 处理本地排程，Book 保存数据，Alarms 和 Receiver 负责系统提醒，RingService 和 RingActivity 处理响铃。
- 使用本地 WebView 显示界面，文件位于 app/src/main/assets。内置单次钟声来自前一版的原创合成提示音。
- `tests/WayTest.java` 通过构建脚本运行。界面测试也可以传入从 APK 解压的 `assets` 目录，同时检查旧内核忽略 `inset` 和 `gap` 时的可见性、点按和缩小窗口后的滚动。
- 图标由 tools/icons.cjs 生成。在项目根目录运行 `node tools/icons.cjs --write` 同步 Android 矢量资源和内置 SVG。运行 `node tests/icon-preview.cjs` 可核对资源并输出不同尺寸与形状的模拟预览。

### 界面测试

在项目根目录使用 Node.js 22 或更高版本运行以下命令。浏览器模拟使用测试数据，不会在手机上设置闹钟。

```powershell
npm install --no-save --package-lock=false playwright
npx playwright install chromium
node tests/ui.cjs
node tests/gallery.cjs
node tests/icon-preview.cjs
```
