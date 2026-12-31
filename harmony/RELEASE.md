## 如何选择安装包

- **想用卓易通试装**　请下载[安卓版 APK](https://github.com/Solenyalyl/YaoShi/releases/download/v2.1.3/YaoShi-v2.1.3.apk)，按[安装和锁屏测试说明](https://github.com/Solenyalyl/YaoShi/blob/main/docs/zhuoyitong.md)操作。兼容性取决于设备。
- **想运行鸿蒙原生版**　下方的 `YaoShi-HarmonyOS-unsigned.hap` 是未签名的开发预览包，不能直接点击安装。请从本页下载源码，在 DevEco Studio 打开 `harmony`，按[真机签名与调试说明](https://github.com/Solenyalyl/YaoShi/blob/harmony-v1.0.0-preview.1/harmony/README.md)操作。

原生版支持多时刻提醒、按星期或单日安排、稍后提醒、服药记录、手动划药和系统日历备用入口。提醒与药板相互独立。只在本机保存药时数据。

**验证范围**　已执行自动化逻辑测试及 HAP 编译检查。鸿蒙真机的通知授权、代理提醒资格、后台唤醒和锁屏响铃仍待验证。手机拒绝代理提醒时，请先使用系统闹钟并检查「响铃检查」中的提示。
