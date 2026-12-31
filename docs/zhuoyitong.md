# 在鸿蒙手机上用卓易通试装「药时」

**[下载药时安卓版 v2.1.3（APK）](https://github.com/Solenyalyl/YaoShi/releases/download/v2.1.3/YaoShi-v2.1.3.apk)**　·　[查看发布页](https://github.com/Solenyalyl/YaoShi/releases/tag/v2.1.3)

适用于想在 HarmonyOS 5 及以上手机上试用安卓版的用户。卓易通使用 `.apk` 文件，鸿蒙原生应用的 `.hap` 文件不适用。是否能安装、能否在锁屏后按时响铃，取决于手机和卓易通的实际支持情况。

> **尚未在鸿蒙真机上验证。** 在确认手机长时间锁屏后也能准时响铃之前，请保留系统闹钟作为备用。收到一条通知或看到一条记录，都不能证明手机响过铃。

## 下载安装

1. 确认手机上已有卓易通。如果找不到，在华为应用市场搜索「卓易通」。
2. 用华为浏览器打开本页顶部的下载链接。若出现下载选项，选择「仍要下载」。下载完成后点「打开」，按卓易通提示安装。
3. 如果提示不支持安装，记下提示原文、机型、系统版本和卓易通版本。无需改动系统安全设置。若使用微信转发的文件，建议改用上方浏览器直链，避免文件后缀被改动。

## 先检查通知和音量

- **HarmonyOS 5.0 / 5.1**　打开「卓易通 → 我的 → 应用管理 → 药时 → 通知管理」，允许通知，开启锁屏通知和响铃。
- **HarmonyOS 6.0 及以上**　在手机「设置 → 应用和元服务」中找到对应的应用通知设置。不同系统版本显示的选项可能有差异。
- **药时**　点右上角齿轮打开「响铃检查」，查看通知权限、精确闹钟、提醒通知和系统闹钟音量。检查勿扰模式和静音设置。全屏显示和声音分开核对。

## 分两次测试锁屏响铃

用虚构的「测试」计划，避开已有的服药时间。锁屏期间不要打开药时或卓易通。

| 测试 | 怎么做 | 要观察什么 |
| --- | --- | --- |
| 10 秒试响 | 打开「响铃检查」，点「10 秒试响」，立即锁屏 | 解锁前是否实际听到铃声，能否停止。试响不会生成服药记录 |
| 锁屏半小时 | 点「添加提醒」，药名填「测试」，选「仅一天」，将日期和时间设为约 30 分钟后。保存并核对首页的下一次提醒，再锁屏 | 是否在计划时间响铃，是否延迟，是否只有通知，是否直到解锁才响 |

测试结束后点「停止响铃」，在「全部计划」点开「测试」，选择「删除计划」。已有的测试记录会保留，无需点「我已服用」。如果日常需要隔夜提醒，建议再按日常用机习惯测一次更长的锁屏时间，并保留备用闹钟。

### 没响或延迟怎么办

- 如果「药时」提示未能设置精确闹钟，先在「响铃检查」中确认对应权限可用。若卓易通未提供相关权限，请使用手机自带闹钟。
- 如果只有通知、没有持续的铃声，请分别检查通知响铃和系统闹钟音量。应用需要在后台启动播放服务，允许锁屏通知本身不能保证该服务成功启动。
- 如果解锁后才响或一直没响，请记下计划时间、第一次听到铃声的时间，以及解锁时间。**解锁后才出现的记录不能算作锁屏响铃成功。**

[反馈测试结果](https://github.com/Solenyalyl/YaoShi/issues/new)时，可以复制下面几行。仓库公开，请勿提交真实药名、服药记录、个人账号或设备标识。

```text
手机型号 / HarmonyOS 版本 / 卓易通版本 / 药时版本
安装是否成功（失败时附提示文字）
10 秒试响结果
长时间锁屏时长 / 计划时间 / 实际响铃时间 / 解锁时间
是否持续响铃 / 是否有锁屏通知 / 是否仅在解锁后响应
是否开启省电或勿扰模式
```

## 已完成哪些验证

电脑上的[排程测试](../tests/WayTest.java)与[延迟模拟](../tests/WakeDelayProbe.java)覆盖了时间计算、重复提醒和过期处理。模拟时把两次检查的时间拉开，检查应用在恢复运行时会不会请求响铃。普通提醒延迟不超过 15 分钟仍会请求响铃，超过 15 分钟只保留未确认记录。10 秒试响的延迟上限是 30 秒。

这些检查没有调用卓易通、锁定手机或播放铃声。华为云调试在 HarmonyOS 5 及以上设备上仅支持 HAP 和 APP 包，无法用此 APK 复现上述测试。

<details>
<summary>开发者复现方法（JDK 17，在仓库根目录执行）</summary>

```powershell
New-Item -ItemType Directory -Force -Path build/wakecheck | Out-Null
javac --release 8 -encoding UTF-8 -d build/wakecheck app/src/main/java/cn/solenya/zhishi/Way.java tests/WayTest.java tests/WakeDelayProbe.java
java -cp build/wakecheck cn.solenya.zhishi.WayTest
java -cp build/wakecheck cn.solenya.zhishi.WakeDelayProbe
```

`queued_to_ring=true` 表示该时刻的软件逻辑要求响铃。它无法检测扬声器是否发声。

</details>

安装步骤参考[华为浏览器下载说明](https://consumer.huawei.com/cn/support/content/zh-cn16010239/)和[华为应用安装说明](https://consumer.huawei.com/cn/support/content/zh-cn16061787/)。通知选项见[卓易通常见问题](https://www.droitong.com/CommonQues.html)，调试设备限制见[华为云调试说明](https://developer.huawei.com/consumer/cn/doc/appgallery-connect-Guides/agc-clouddebug-introduction-0000001057034023/)。
