import { common } from '@kit.AbilityKit';
import { trial } from '../service/Reminders';

@Entry
@Component
struct Index {
  @State message: string = '请允许通知，点击后立即锁屏。';
  @State pending: boolean = false;

  async check(): Promise<void> {
    if (this.pending) return;
    this.pending = true;
    try {
      const id = await trial(this.getUIContext().getHostContext() as common.UIAbilityContext);
      this.message = id >= 0 ? '系统已接受试响，请锁屏等待 10 秒。' : '试响未设置。';
    } catch (e) {
      this.message = '试响未设置，请检查通知和代理提醒权限。';
    } finally {
      this.pending = false;
    }
  }

  build() {
    Column({ space: 20 }) {
      Image($r('app.media.capsule')).width(100).height(100)
      Text('药时').fontSize(28).fontWeight(FontWeight.Bold)
      Text(this.message).fontColor('#526985')
      Button('10 秒试响').enabled(!this.pending).onClick(() => this.check())
    }.width('100%').height('100%').justifyContent(FlexAlign.Center).padding(20).backgroundColor('#F5F8FC')
  }
}
