# 药时 · 鸿蒙原生版

**[下载未签名 HAP](https://github.com/Solenyalyl/YaoShi/releases/download/harmony-v1.0.0-preview.1/YaoShi-HarmonyOS-unsigned.hap)** · [开发预览版及文件校验值](https://github.com/Solenyalyl/YaoShi/releases/tag/harmony-v1.0.0-preview.1) · [构建与测试记录](https://github.com/Solenyalyl/YaoShi/actions/workflows/harmony.yml)

这是面向 HarmonyOS 5.0 及以上手机和平板的 ArkTS / ArkUI 应用，使用鸿蒙系统提醒。**开发预览版尚未签名，点开 HAP 不能直接安装，卓易通也无法安装 HAP。** 如果你只是想在手机上试用，可以先读[通过卓易通试装安卓 APK](../docs/zhuoyitong.md)。

## 怎么在自己的鸿蒙设备上运行

1. 在电脑上安装 [DevEco Studio](https://developer.huawei.com/consumer/cn/download/)，准备支持 HarmonyOS 5.1.0（API 18）的 SDK。下载并解压[此版本源码](https://github.com/Solenyalyl/YaoShi/archive/refs/tags/harmony-v1.0.0-preview.1.zip)，在 DevEco Studio 选择 **Open**，打开其中的 `harmony` 目录，等待同步结束。
2. 开启手机的开发者模式和 USB 调试，连接电脑，确认授权。在 DevEco Studio 的设备列表确认能选中这台手机。
3. 进入 **File → Project Structure → Project → Signing Configs**，登录自己的华为开发者账号，勾选 **Automatically generate signature** 并应用。如果包名已被占用，请将 `AppScope/app.json5` 中的 `bundleName` 改为自己可用的包名。签名文件及口令只留在本机，提交前检查本地构建配置。
4. 选择 `entry` 和已连接的手机，点击 **Run**。开发工具将从源码生成与设备匹配的调试包并安装。具体步骤见[华为真机运行说明](https://developer.huawei.com/consumer/cn/doc/harmonyOS-guides/start-with-ets-stage/)。
5. 若需要给其他人分发原生版，请使用开发者账号配置签名，再按[华为邀请测试指南](https://developer.huawei.com/consumer/cn/doc/app/agc-help-invite-test-overview-0000002287701773/)提交测试版本。本仓库没有发布邀请测试链接。

## 先确认系统能提醒

> 还没有在鸿蒙真机上测试锁屏响铃。请先保留系统闹钟。计划已保存、系统已接收请求、手机实际响铃是三个不同结果。

- 进入「响铃检查」，点「10 秒试响」，允许通知并立即锁屏。在解锁前确认是否听见铃声。再次点击可以取消待触发的试响。试响不会生成服药记录。
- 部分设备要求应用获取[华为代理提醒开放能力](https://developer.huawei.com/consumer/cn/doc/harmonyOS-guides/agent-powered-reminder)。开发者可按其中的吃药提醒场景申请。普通通知授权和开发者签名都不能代替该能力。
- 若提示系统拒绝或无法核对提醒，计划会在本机保留。先用系统闹钟，恢复权限后回到「响铃检查」点「重新检查系统提醒」。如果提示旧提醒取消失败，请核对原提醒是否仍会出现。
- 「响铃检查」中也可点某个时刻，打开系统日历。应用只预填通用标题、时间和重复设置。请核对后**亲自保存**，确认日历提醒已打开。日历的提醒方式和声音由系统管理，日程可能随日历账号同步。修改、暂停、删除药时计划或恢复系统提醒后，需在日历里单独调整日程，以免重复。
- 再添加一个名为「测试」的单日计划，安排在 30 分钟后。返回桌面，锁屏后不要打开药时，独立记录计划时间、实际听到铃声的时间和解锁时间。若只弹通知、只有解锁后才响或完全没响，请保留备用闹钟。不要把测试计划记为已服。删除计划会保留已产生的历史记录。

## 使用方法

- 「添加提醒」支持每天、指定星期和仅一天，每个计划可设置多个时刻。首页显示最近的计划时间，「全部计划」中可以编辑、暂停、启用或删除。编辑并保存会启用计划，取消原来的稍后提醒。
- 到时间后，在「今天」点对应药品确认服药，或选择「10 分钟后再提醒」。可从「记录」查看和撤销确认。通知上只出现通用提示，不展示药名和用量。关闭通知不会记作已服。
- 「剩余药量」可以给已有计划设置颗数，也能单独添加药板。**点按或横划某一颗药片才会划掉它，再点同一颗可恢复。** 每页 10 颗，补充药片时保留旧划痕，换新板前需要确认。记录、推迟、暂停、撤销服药都不会自动扣药。
- 应用不申请联网权限，不用注册药时账号。计划、记录、药板只保存在应用本机目录，不与其他版本同步。卸载或清除应用数据前请自行保存所需信息。
- 每项计划最多 12 个时刻，应用同时安排最多 30 个提醒时刻（含待触发的稍后提醒）。记录根据本地时间计算，恢复运行时最多回看 30 天，保留最近 200 条以及今天或仍在推迟的记录。记录只能表示计划时间已到或用户主动确认。跨时区后请核对系统提醒。

## 开发与验证

- 工程使用 Stage 模型，最低 API 12，目标 API 18。包名为 `cn.solenya.yaoshi`。参考[提醒实现](entry/src/main/ets/service/Reminders.ets)、[计划与药板](entry/src/main/ets/model/Book.ets)、[本地存储](entry/src/main/ets/model/Store.ets)和[界面](entry/src/main/ets/pages/Index.ets)。
- 仓库根目录使用 Node.js 24 运行 `node --test harmony/test/*.test.mjs`。测试直接执行排程和药板逻辑，并以模拟的系统服务验证权限拒绝、配额、取消失败、重试、日历导出和通知隐私。未在手机上播放声音。
- Linux x64 环境可用 JDK 17、Node.js 24、curl、unzip 和 sha256sum 运行 `bash harmony/ci.sh`。脚本下载华为命令行工具并校验 SHA-256，再构建、检查 HAP 和计算校验值。产物位于 `harmony/build/dist/`。不需要上传签名材料。
- 真机反馈请附机型、系统版本、是否为原生版、是否允许通知和两次锁屏测试的结果。公开反馈中请勿提供真实用药信息、设备标识或签名材料。
