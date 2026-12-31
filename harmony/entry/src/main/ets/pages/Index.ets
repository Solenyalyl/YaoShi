import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Book, Plan, Slot, Dose, Ticket, WEEK, at, clock, collect, copyBook, dayKey, label, left, mark,
  minuteText, nextTime, record, slots, today, validate, clearLater } from '../model/Book';
import { readBook, saveBook } from '../model/Store';
import { calendar, cancelTrial, problem, synchronize, trial } from '../service/Reminders';

const INK = '#142842';
const SUB = '#516883';
const BLUE = '#155FDA';
const PALE = '#E6F0FF';
const GREEN = '#10725A';
const MINT = '#DCF6ED';
const RED = '#B5373D';
const WHITE = '#FFFFFF';

@Extend(Text)
function heading() {
  .fontColor(INK).fontSize(19).fontWeight(FontWeight.Bold).textAlign(TextAlign.Start)
}

@Extend(Text)
function hint() {
  .fontColor(SUB).fontSize(14).lineHeight(22)
}

@Entry
@Component
struct Index {
  @StorageLink('foregroundAt') @Watch('resume') foregroundAt: number = 0;
  @State book: Book = new Book();
  @State now: number = Date.now();
  @State view: string = 'home';
  @State tab: number = 0;
  @State ready: boolean = false;
  @State busy: boolean = false;
  @State broken: boolean = false;
  @State message: string = '';
  @State testUntil: number = 0;
  @State draft: Plan = new Plan();
  @State frequency: number = 0;
  @State countText: string = '';
  @State boardPage: number = 0;
  @State editingBoard: number = 0;
  @State boardOnly: boolean = false;
  @State detailKey: string = '';
  private timer: number = -1;
  private scroll: Scroller = new Scroller();

  private contextOfApp(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  aboutToAppear(): void {
    try {
      this.book = readBook(this.contextOfApp().filesDir);
      this.ready = true;
      this.resume();
    } catch (e) {
      this.broken = true;
    }
  }

  onPageShow(): void {
    if (this.timer !== -1) clearInterval(this.timer);
    this.timer = setInterval(() => {
      const time = Date.now();
      if (Math.floor(time / 60000) !== Math.floor(this.now / 60000)) this.tick();
      else if (this.testUntil > 0 && time >= this.testUntil) this.testUntil = 0;
    }, 1000);
  }

  onPageHide(): void {
    clearInterval(this.timer);
    this.timer = -1;
  }

  aboutToDisappear(): void {
    this.onPageHide();
  }

  private resume(): void {
    if (!this.ready || this.busy || this.broken) return;
    this.commit(copyBook(this.book), true, false);
  }

  private tick(): void {
    if (!this.ready || this.busy || this.broken) return;
    const time = Date.now();
    const next = copyBook(this.book);
    collect(next, time);
    if (next.history.length !== this.book.history.length || dayKey(time) !== dayKey(this.now) ||
        next.tickets.some((t: Ticket) => t.until > 0 && t.until <= time) ||
        next.history.some((d: Dose, i: number) => d.key !== this.book.history[i].key || d.later !== this.book.history[i].later)) {
      this.commit(next, false, false);
    } else {
      this.now = time;
    }
  }

  private async commit(next: Book, sync: boolean, ask: boolean): Promise<boolean> {
    if (this.busy || this.broken) return false;
    this.busy = true;
    try {
      this.now = Date.now();
      collect(next, this.now);
      const ctx = this.contextOfApp();
      saveBook(ctx.filesDir, next);
      if (sync) await synchronize(ctx, next, ask);
      this.book = next;
      return true;
    } catch (e) {
      this.broken = true;
      return false;
    } finally {
      this.busy = false;
    }
  }

  private show(page: string): void {
    this.message = '';
    this.view = page;
    this.scroll.scrollTo({ xOffset: 0, yOffset: 0 });
  }

  private goBack(): void {
    if (this.view === 'dose') {
      this.show(this.detailKey.startsWith('history:') ? 'history' : 'home');
    } else {
      this.show('home');
    }
  }

  onBackPress(): boolean {
    if (this.view === 'home') return false;
    if (!this.busy) this.goBack();
    return true;
  }

  private notice(text: string): void {
    this.getUIContext().getPromptAction().showToast({ message: text, duration: 2500 });
  }

  private edit(p: Plan, only: boolean): void {
    const next = JSON.parse(JSON.stringify(p)) as Plan;
    this.boardOnly = only;
    if (!only && !next.times.length) {
      const start = new Date(Date.now() + 30 * 60000);
      next.times = [start.getHours() * 60 + start.getMinutes()];
    }
    this.countText = '';
    this.frequency = next.date.length ? 2 : next.days.length === 7 ? 0 : 1;
    this.draft = next;
    this.show('edit');
  }

  private changeFrequency(mode: number): void {
    this.frequency = mode;
    this.draft.date = mode === 2 ? (this.draft.date || dayKey(Date.now())) : '';
    if (mode === 0) this.draft.days = [1, 2, 3, 4, 5, 6, 7];
    if (mode === 1 && this.draft.days.length === 7) this.draft.days = [1, 2, 3, 4, 5];
  }

  private toggleDay(d: number): void {
    const arr = this.draft.days.slice();
    if (arr.includes(d)) arr.splice(arr.indexOf(d), 1);
    else arr.push(d);
    this.draft.days = arr.sort((a: number, b: number) => a - b);
  }

  private pickTime(index: number): void {
    const times = this.draft.times.slice();
    const base = index < times.length ? times[index] : (times[times.length - 1] + 240) % 1440;
    this.getUIContext().showTimePickerDialog({
      selected: new Date(at(dayKey(Date.now()), base)),
      useMilitaryTime: true,
      onAccept: (v: TimePickerResult) => {
        const value = (v.hour ?? 0) * 60 + (v.minute ?? 0);
        if (times.some((m: number, i: number) => i !== index && m === value)) {
          this.notice('已经添加过这个时间');
          return;
        }
        times[index] = value;
        this.draft.times = times.sort((a: number, b: number) => a - b);
      }
    });
  }

  private pickDate(): void {
    this.getUIContext().showDatePickerDialog({
      start: new Date(Date.now()), end: new Date(2100, 11, 31),
      selected: new Date(at(this.draft.date, 720)),
      onAccept: (v: DatePickerResult) => {
        if (v.year !== undefined && v.month !== undefined && v.day !== undefined) {
          this.draft.date = dayKey(new Date(v.year, v.month, v.day).getTime());
        }
      }
    });
  }

  private async savePlan(): Promise<void> {
    const now = Date.now();
    const b = copyBook(this.book);
    collect(b, now);
    const p = JSON.parse(JSON.stringify(this.draft)) as Plan;
    p.name = p.name.trim();
    p.note = p.note.trim();
    if (!p.marks.length && this.countText.length) {
      if (!/^[1-9][0-9]{0,3}$/.test(this.countText)) {
        this.message = '请输入 1 至 9999 之间的颗数';
        return;
      }
      p.marks = '0'.repeat(Number(this.countText));
    }
    if (!this.boardOnly) p.enabled = true;
    p.since = now;
    const invalid = validate(p, b, now);
    if (invalid) { this.message = invalid; return; }
    const idx = b.plans.findIndex((a: Plan) => a.id === p.id);
    if (idx < 0) {
      p.id = b.serial++;
      b.plans.push(p);
    } else {
      clearLater(b, p.id);
      b.plans[idx] = p;
    }
    if (slots(b, now).length > 30) {
      this.message = '提醒时刻合计不能超过 30 个，请先减少其他计划的时刻。';
      return;
    }
    if (await this.commit(b, !this.boardOnly, !this.boardOnly)) {
      this.tab = this.boardOnly ? 2 : 1;
      this.show('home');
      this.notice(this.boardOnly ? '药板已保存' : this.book.problem ? '计划已保存，请检查系统提醒' : '已保存提醒');
    }
  }

  private async toggle(p: Plan): Promise<void> {
    const b = copyBook(this.book);
    const now = Date.now();
    collect(b, now);
    const item = b.plans.find((v: Plan) => v.id === p.id);
    if (!item) return;
    item.enabled = !p.enabled;
    item.since = now;
    clearLater(b, p.id);
    if (item.enabled) {
      const issue = validate(item, b, now);
      if (issue || slots(b, now).length > 30) {
        this.notice(issue || '请先减少其他提醒时刻');
        return;
      }
    }
    await this.commit(b, true, item.enabled);
  }

  private async remove(id: number): Promise<void> {
    const b = copyBook(this.book);
    collect(b, Date.now());
    b.plans = b.plans.filter((p: Plan) => p.id !== id);
    clearLater(b, id);
    if (await this.commit(b, true, false)) this.show('home');
  }

  private askRemove(): void {
    this.getUIContext().showAlertDialog({
      title: '删除「' + this.draft.name + '」？',
      message: '这项计划和对应药板将被移除，已有服药记录会保留。手动添加到系统日历的日程需另行删除。',
      primaryButton: { value: '返回', action: () => {} },
      secondaryButton: { value: '确认删除', fontColor: RED, action: () => { this.remove(this.draft.id); } }
    });
  }

  private async cross(id: number, index: number, value: boolean): Promise<void> {
    const b = copyBook(this.book);
    const p = b.plans.find((item: Plan) => item.id === id);
    if (!p) return;
    mark(p, index, value);
    await this.commit(b, false, false);
  }

  private adjust(p: Plan): void {
    this.draft = JSON.parse(JSON.stringify(p)) as Plan;
    this.countText = '';
    this.show('adjust');
  }

  private async resize(reset: boolean, remove: boolean): Promise<void> {
    const b = copyBook(this.book);
    const p = b.plans.find((v: Plan) => v.id === this.draft.id);
    if (!p) return;
    const n = Number(this.countText);
    if (!remove && (!/^[1-9][0-9]{0,3}$/.test(this.countText) || (!reset && p.marks.length + n > 9999))) {
      this.message = '请输入正整数，调整后总数不能超过 9999 颗';
      return;
    }
    p.marks = remove ? '' : (reset ? '' : p.marks) + '0'.repeat(n);
    if (!p.marks.length && !p.times.length) b.plans = b.plans.filter((x: Plan) => x.id !== p.id);
    if (await this.commit(b, false, false)) {
      this.editingBoard = p.id;
      this.boardPage = 0;
      this.show('home');
    }
  }

  private askReset(remove: boolean): void {
    this.getUIContext().showAlertDialog({
      title: remove ? '移除药板？' : '换新药板？',
      message: '原来的划痕会清空，已设置的提醒和服药记录不受影响。',
      primaryButton: { value: '返回', action: () => {} },
      secondaryButton: { value: '确认', fontColor: RED, action: () => { this.resize(true, remove); } }
    });
  }

  private async action(dose: Dose, op: string): Promise<void> {
    const b = copyBook(this.book);
    if (!record(b, dose.key, Date.now(), op)) {
      this.notice('记录已变化，请返回重新查看');
      return;
    }
    if (op === 'later' && slots(b, Date.now()).length > 30) {
      this.notice('提醒已满，未设置稍后提醒');
      return;
    }
    if (await this.commit(b, true, op === 'later')) {
      this.goBack();
      if (op === 'later') this.notice(this.book.problem ? '请检查稍后提醒是否已设置' : '10 分钟后再次提醒');
    }
  }

  private async testSound(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    this.message = '';
    const stopping = this.testUntil > Date.now();
    try {
      if (stopping) {
        await cancelTrial();
        this.testUntil = 0;
        this.message = '试响已取消';
        return;
      }
      const id = await trial(this.contextOfApp());
      if (id < 0) throw new Error('Not scheduled');
      this.testUntil = Date.now() + 10000;
      this.message = '已提交 10 秒试响，请立即锁屏。试响不会创建服药记录。';
    } catch (e) {
      this.message = stopping ? '未能取消试响，请留意系统提示。' : '试响未设置。' + problem((e as BusinessError).code);
    } finally {
      this.busy = false;
    }
  }

  private async retry(): Promise<void> {
    this.message = '';
    if (await this.commit(copyBook(this.book), true, true)) {
      if (!this.book.problem) this.message = '已核对提醒设置，请再做一次锁屏试响。';
    }
  }

  private async exportTime(p: Plan, m: number): Promise<void> {
    this.busy = true;
    try {
      const ok = await calendar(this.contextOfApp(), p, m);
      this.notice(ok ? '请在系统日历中管理此日程' : '未添加日程');
    } catch (e) {
      this.notice('无法打开日历，请在系统时钟中手动设置备用闹钟。');
    } finally {
      this.busy = false;
    }
  }

  private pageTitle(): string {
    if (this.view === 'edit') return this.boardOnly ? '添加药板' : this.draft.id ? '编辑提醒' : '添加提醒';
    if (this.view === 'adjust') return '调整药板';
    if (this.view === 'history') return '服药记录';
    if (this.view === 'dose') return '核对提醒';
    if (this.view === 'settings') return '响铃检查';
    return '药时';
  }

  private plans(): Plan[] {
    return this.book.plans.filter((p: Plan) => p.times.length > 0);
  }

  private pending(p: Plan): number {
    if (!p.enabled) return 0;
    const wanted = slots(this.book, this.now).filter((s: Slot) => s.key.startsWith('p/' + p.id + '/'));
    return wanted.filter((s: Slot) => !this.book.tickets.some((t: Ticket) => t.key === s.key)).length;
  }

  private next(): number {
    const upcoming = slots(this.book, this.now);
    return upcoming.length ? upcoming[0].target : 0;
  }

  private nextLabel(): string {
    const n = this.next();
    if (!n) return '暂无安排';
    return (dayKey(n) === dayKey(this.now) ? '今天' : dayKey(n).slice(5)) + '  ' + clock(n);
  }

  private detail(): Dose[] {
    return this.book.history.filter((d: Dose) => this.detailKey.endsWith(':' + d.key));
  }

  private boardOffset(p: Plan): number {
    return p.id === this.editingBoard ? this.boardPage * 10 : 0;
  }

  private rowIndices(p: Plan, line: number): number[] {
    const first = this.boardOffset(p) + line * 5;
    return [first, first + 1, first + 2, first + 3, first + 4].filter((n: number) => n < p.marks.length);
  }

  private turn(p: Plan, by: number): void {
    const start = this.boardOffset(p) / 10;
    this.boardPage = Math.max(0, Math.min(Math.ceil(p.marks.length / 10) - 1, start + by));
    this.editingBoard = p.id;
  }

  @Styles
  card() {
    .width('100%').padding(16).backgroundColor(WHITE).borderRadius(20)
  }

  @Builder
  button(labelText: string, handler: () => void, filled: boolean = false, danger: boolean = false) {
    Button(labelText, { type: ButtonType.Normal })
      .fontWeight(FontWeight.Medium).fontSize(16).fontColor(danger ? RED : filled ? WHITE : BLUE)
      .width('100%').height(48).borderRadius(15)
      .backgroundColor(danger ? '#FFF0F0' : filled ? BLUE : PALE)
      .onClick(handler)
  }

  @Builder
  link(labelText: string, handler: () => void) {
    Button(labelText, { type: ButtonType.Normal })
      .fontSize(15).fontColor(BLUE).backgroundColor(Color.Transparent)
      .height(42).padding({ left: 8, right: 8 }).onClick(handler)
  }

  @Builder
  top() {
    Row({ space: 6 }) {
      if (this.view === 'home') {
        Image($r('app.media.yaoshi')).height(36).width(36).borderRadius(10)
      } else {
        this.link('‹ 返回', () => this.goBack())
      }
      Text(this.pageTitle()).fontSize(23).fontColor(INK).fontWeight(FontWeight.Bold).layoutWeight(1)
      if (this.view === 'home') {
        this.link('记录', () => this.show('history'))
        this.link('响铃检查', () => this.show('settings'))
      }
    }.height(66).width('100%')
  }

  @Builder
  tabs() {
    Row({ space: 3 }) {
      ForEach(['今天', '全部计划', '剩余药量'], (name: string, index: number) => {
        Button(name, { type: ButtonType.Normal }).layoutWeight(1).height(42).padding(0)
          .backgroundColor(this.tab === index ? WHITE : Color.Transparent)
          .fontColor(this.tab === index ? BLUE : SUB).fontSize(15).borderRadius(12)
          .fontWeight(this.tab === index ? FontWeight.Bold : FontWeight.Normal)
          .onClick(() => { this.tab = index; this.message = ''; })
      }, (name: string) => name)
    }.width('100%').backgroundColor('#E8EFF8').borderRadius(16).padding(4)
  }

  @Builder
  upcoming() {
    Row() {
      Column({ space: 6 }) {
        Text(this.book.problem ? '计划时间 · 提醒待检查' : '下一次提醒').fontSize(14).fontColor('#DCEBFF')
        Text(this.nextLabel()).fontSize(29).fontColor(WHITE).fontWeight(FontWeight.Bold)
          .minFontSize(20).maxFontSize(29).maxLines(1)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Image($r('app.media.capsule')).width(75).height(75).objectFit(ImageFit.Contain)
    }.width('100%').padding({ left: 20, right: 14, top: 12, bottom: 12 }).borderRadius(22)
      .linearGradient({ angle: 110, colors: [['#1867DA', 0.0], ['#134FC1', 1.0]] })
  }

  @Builder
  blank(title: string, note: string, checkSound: boolean = false) {
    Column({ space: 12 }) {
      Image($r('app.media.capsule')).width(102).height(102).objectFit(ImageFit.Contain)
      Text(title).heading().textAlign(TextAlign.Center)
      Text(note).hint().textAlign(TextAlign.Center)
      if (checkSound) { this.link(this.testUntil > this.now ? '取消试响' : '10 秒试响', () => { this.testSound(); }) }
    }.card()
  }

  @Builder
  warning() {
    if (this.book.problem.length) {
      Column({ space: 4 }) {
        Text(this.book.problem).fontSize(15).lineHeight(23).fontColor('#834309')
        if (this.view === 'home') {
          this.link('检查或改用日历  ›', () => this.show('settings'))
        }
      }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#FFF1D8').borderRadius(15).padding(14)
    }
  }

  @Builder
  doseRow(d: Dose, historical: boolean) {
    Row({ space: 10 }) {
      Column({ space: 3 }) {
        Text(clock(d.due)).fontWeight(FontWeight.Bold).fontColor(INK).fontSize(19)
        if (historical || dayKey(d.due) !== dayKey(this.now)) {
          Text(dayKey(d.due).slice(5)).fontColor(SUB).fontSize(12)
        }
      }
      Column({ space: 4 }) {
        Text(d.name).fontSize(17).fontColor(INK).fontWeight(FontWeight.Medium).maxLines(3)
        if (d.note) {
          Text(d.note).hint().maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Text(d.taken ? '已服 ' + clock(d.taken) : d.later > this.now ?
          (this.book.problem ? '推迟待检查' : '稍后 ' + clock(d.later)) : d.due > this.now ? '未到时' : '未确认')
        .fontColor(d.taken ? GREEN : d.due > this.now ? SUB : BLUE).fontSize(13)
        .backgroundColor(d.taken ? MINT : PALE).borderRadius(10).padding(8)
    }.card().onClick(() => {
      if (d.due > Date.now()) {
        this.notice('到提醒时间后可以记录');
        return;
      }
      this.tick();
      this.detailKey = (historical ? 'history:' : 'today:') + d.key;
      this.show('dose');
    })
  }

  @Builder
  planCard(p: Plan) {
    Column({ space: 7 }) {
      Row() {
        Text(p.name).heading().layoutWeight(1)
        this.link('编辑', () => this.edit(p, false))
      }.width('100%')
      Text(p.times.map((m: number) => minuteText(m)).join('    ')).fontSize(20).fontColor(BLUE)
        .fontWeight(FontWeight.Medium).lineHeight(30)
      Text(label(p)).hint()
      if (p.note) {
        Text(p.note).hint()
      }
      if (this.pending(p) > 0) {
        Text(this.pending(p) + ' 个时刻尚未交给系统').fontColor(RED).fontSize(14)
      }
      Row() {
        Text(p.enabled ? '已启用' : p.date && !p.times.some((m: number) => at(p.date, m) > this.now) ?
          '已结束' : '已暂停').fontColor(p.enabled ? GREEN : SUB).fontSize(14).layoutWeight(1)
        this.link(p.enabled ? '暂停' : '启用', () => this.toggle(p))
      }.width('100%')
    }.card().alignItems(HorizontalAlign.Start)
  }

  @Builder
  pill(p: Plan, n: number) {
    Stack() {
      Column() {
        Row() {
          Row().width(14).height(16).backgroundColor(p.marks[n] === '1' ? '#ABB7C4' : '#16BAA9')
          Row().width(14).height(16).backgroundColor(WHITE)
        }.borderRadius(10).clip(true).rotate({ angle: -35 })
      }.width(38).height(38).borderRadius(19).justifyContent(FlexAlign.Center)
        .backgroundColor(p.marks[n] === '1' ? '#E8ECF2' : '#CEE4FB')
      if (p.marks[n] === '1') {
        Row().width(42).height(3).backgroundColor('#D14449').borderRadius(2).rotate({ angle: 43 })
      }
    }.width(44).height(48).accessibilityText('第' + (n + 1) + '颗，' + (p.marks[n] === '1' ? '已划掉，点按恢复' : '未划掉'))
      .gesture(GestureGroup(GestureMode.Exclusive,
        PanGesture({ direction: PanDirection.Horizontal, distance: 10 })
          .onActionEnd(() => { this.cross(p.id, n, true); }),
        TapGesture().onAction(() => { this.cross(p.id, n, p.marks[n] !== '1'); })
      ))
  }

  @Builder
  pillRow(p: Plan, line: number) {
    Row() {
      ForEach(this.rowIndices(p, line), (n: number) => {
        this.pill(p, n)
      }, (n: number) => n.toString() + p.marks[n])
    }.width('100%').justifyContent(FlexAlign.SpaceEvenly)
  }

  @Builder
  boardCard(p: Plan) {
    Column({ space: 8 }) {
      Row() {
        Text(p.name).heading().layoutWeight(1)
        this.link(p.marks.length ? '调整药板' : '设置颗数', () => this.adjust(p))
      }.width('100%')
      if (p.marks.length > 0) {
        Row({ space: 6 }) {
          Text('还剩 ' + left(p) + ' 颗').fontColor(left(p) ? GREEN : RED).fontSize(20).fontWeight(FontWeight.Bold)
          Text('共 ' + p.marks.length + ' 颗').hint()
        }.width('100%')
        Column() {
          this.pillRow(p, 0)
          if (this.rowIndices(p, 1).length) { this.pillRow(p, 1) }
        }.width('100%').backgroundColor('#F2F7FD').borderRadius(16).padding({ top: 8, bottom: 8 })
        if (p.marks.length > 10) {
          Row() {
            this.link('上一板', () => this.turn(p, -1))
            Text((this.boardOffset(p) / 10 + 1) + ' / ' + Math.ceil(p.marks.length / 10)).hint()
            this.link('下一板', () => this.turn(p, 1))
          }.width('100%').justifyContent(FlexAlign.SpaceBetween)
        }
      } else {
        Text('尚未设置药量').hint()
      }
    }.card().alignItems(HorizontalAlign.Start)
  }

  @Builder
  home() {
    this.warning()
    if (this.plans().length) { this.upcoming() }
    this.tabs()
    if (this.tab === 0) {
      if (!today(this.book, this.now).length) {
        this.blank(this.plans().length ? '今天没有安排' : '还没有服药提醒', '添加药名和服药时间，到点后再核对。', true)
      }
      ForEach(today(this.book, this.now), (d: Dose) => {
        this.doseRow(d, false)
      }, (d: Dose) => d.key + '/' + d.taken + '/' + d.later + '/' + (d.due <= this.now))
    } else if (this.tab === 1) {
      if (!this.plans().length) {
        this.blank('还没有提醒计划', '每天、指定星期或仅一天，都可以设置多个时间。')
      }
      ForEach(this.plans(), (p: Plan) => {
        this.planCard(p)
      }, (p: Plan) => JSON.stringify(p) + '/' + this.pending(p))
    } else {
      if (!this.book.plans.length) {
        this.blank('还没有药板', '可以单独添加药板，只记药量。')
      } else {
        Text('点一下或横划一颗药片即可划掉，再点可以恢复。服药记录不会改变药量。').hint()
      }
      ForEach(this.book.plans, (p: Plan) => {
        this.boardCard(p)
      }, (p: Plan) => p.id + '/' + p.name + '/' + this.boardOffset(p) + '/' + p.marks)
    }
  }

  @Builder
  countInput(placeholder: string) {
    TextInput({ text: this.countText, placeholder: placeholder }).type(InputType.Number)
      .maxLength(4).height(48).fontSize(16).fontColor(INK)
      .borderRadius(13).backgroundColor('#F1F5FA')
      .onChange((v: string) => { this.countText = v; this.message = ''; })
  }

  @Builder
  editor() {
    Column({ space: 10 }) {
      Text('药名').heading()
      TextInput({ placeholder: '填写药品名称', text: this.draft.name }).maxLength(60)
        .fontSize(16).height(48).borderRadius(13).fontColor(INK).backgroundColor('#F1F5FA')
        .onChange((s: string) => { this.draft.name = s; this.message = ''; })
      if (!this.boardOnly) {
        TextInput({ placeholder: '用量或备注（选填）', text: this.draft.note }).maxLength(180)
          .fontSize(16).height(48).borderRadius(13).fontColor(INK).backgroundColor('#F1F5FA')
          .onChange((s: string) => { this.draft.note = s; })
      }
      if (!this.draft.marks.length) {
        this.countInput(this.boardOnly ? '现有药片颗数' : '现有药片颗数（选填）')
      }
      if (this.boardOnly) {
        Text('只设置药量，不会产生服药提醒。').hint()
      }
    }.card().alignItems(HorizontalAlign.Start)
    if (!this.boardOnly) {
      Column({ space: 9 }) {
        Text('服药时间').heading()
        ForEach(this.draft.times, (m: number, idx: number) => {
          Row({ space: 8 }) {
            Button(minuteText(m) + '   ›', { type: ButtonType.Normal }).fontSize(22).fontColor(BLUE)
              .fontWeight(FontWeight.Medium).layoutWeight(1).height(48).borderRadius(13)
              .backgroundColor(PALE).onClick(() => this.pickTime(idx))
            if (this.draft.times.length > 1) {
              this.link('移除', () => { this.draft.times = this.draft.times.filter((v: number) => v !== m); })
            }
          }.width('100%')
        }, (m: number, i: number) => i + '-' + m)
        if (this.draft.times.length < 12) {
          this.link('＋ 再加时间', () => this.pickTime(this.draft.times.length))
        }
        Text('重复').heading()
        Row({ space: 4 }) {
          ForEach(['每天', '指定星期', '仅一天'], (option: string, idx: number) => {
            Button(option, { type: ButtonType.Normal }).layoutWeight(1).height(42)
              .fontSize(14).fontColor(this.frequency === idx ? WHITE : SUB).borderRadius(12).padding(0)
              .backgroundColor(this.frequency === idx ? BLUE : '#F1F5FA').onClick(() => this.changeFrequency(idx))
          }, (option: string) => option)
        }.width('100%')
        if (this.frequency === 1) {
          Row({ space: 3 }) {
            ForEach(WEEK, (word: string, i: number) => {
              Button(word, { type: ButtonType.Normal }).padding(0).layoutWeight(1).height(41)
                .borderRadius(12).fontSize(15).fontColor(this.draft.days.includes(i + 1) ? WHITE : SUB)
                .backgroundColor(this.draft.days.includes(i + 1) ? BLUE : '#F1F5FA')
                .onClick(() => this.toggleDay(i + 1))
            }, (word: string) => word)
          }.width('100%')
        } else if (this.frequency === 2) {
          this.button(this.draft.date + '   ›', () => this.pickDate())
        }
      }.card().alignItems(HorizontalAlign.Start)
      if (this.draft.id > 0) {
        Text('保存后将启用这项计划，原计划的稍后提醒会取消。系统日历中的日程需单独调整。').hint()
      }
    }
    if (this.message) { Text(this.message).fontColor(RED).fontSize(15) }
    this.button(this.boardOnly ? '添加药板' : '保存提醒', () => { this.savePlan(); }, true)
    if (this.draft.id > 0) {
      this.button('删除计划', () => this.askRemove(), false, true)
    }
  }

  @Builder
  adjustBoard() {
    Column({ space: 14 }) {
      Text(this.draft.name).heading()
      if (this.draft.marks.length) {
        Text('剩余 ' + left(this.draft) + ' 颗   /   共 ' + this.draft.marks.length + ' 颗').hint()
      }
      this.countInput(this.draft.marks.length ? '要补充的颗数或新药板的总颗数' : '设置药板总颗数')
      if (this.message) { Text(this.message).fontColor(RED).fontSize(15) }
      this.button(this.draft.marks.length ? '补充药片，保留划痕' : '设置颗数', () => { this.resize(false, false); }, true)
      if (this.draft.marks.length) {
        this.button('重新设置颗数', () => this.askReset(false))
        this.button('移除药板', () => this.askReset(true), false, true)
      }
    }.card().alignItems(HorizontalAlign.Start)
  }

  @Builder
  history() {
    if (!this.book.history.length) {
      this.blank('暂无记录', '提醒时间到了以后，可以在这里核对。')
    } else {
      Text('只记录主动确认的服药时间。未确认的记录不能用来判断是否已经服药。').hint()
      ForEach(this.book.history, (d: Dose) => {
        this.doseRow(d, true)
      }, (d: Dose) => 'log/' + d.key + '/' + d.taken + '/' + d.later)
    }
  }

  @Builder
  doseDetails() {
    ForEach(this.detail(), (d: Dose) => {
      Column({ space: 14 }) {
        Text(d.name).heading()
        if (d.note) { Text(d.note).fontSize(16).fontColor(INK) }
        Text('计划时间　' + dayKey(d.due) + '  ' + clock(d.due)).hint()
        if (d.taken) {
          Text('记录时间　' + dayKey(d.taken) + '  ' + clock(d.taken)).fontColor(GREEN)
          this.button('撤销这条记录', () => { this.action(d, 'undo'); })
        } else {
          Text('请在实际服药后确认。要变更药量，请在「剩余药量」中手动划掉药片。').hint()
          this.button('我已服用，记录时间', () => { this.action(d, 'confirm'); }, true)
          if (d.later > this.now) {
            Text(this.book.problem ? '请核对稍后提醒是否成功' : '稍后提醒　' + clock(d.later)).hint()
          } else if (dayKey(d.due) === dayKey(this.now) && this.book.plans.some((p: Plan) => p.id === d.planId)) {
            this.button('10 分钟后再提醒', () => { this.action(d, 'later'); })
          }
        }
      }.card().alignItems(HorizontalAlign.Start)
    }, (d: Dose) => 'detail/' + d.key + '/' + d.taken + '/' + d.later)
  }

  @Builder
  settings() {
    this.warning()
    Column({ space: 12 }) {
      Text('锁屏试响').heading()
      Text('请允许通知，检查系统音量、勿扰模式和锁屏通知。点试响后立即锁屏，确认是否听见铃声。').hint()
      this.button(this.testUntil > this.now ? '取消试响' : '10 秒试响', () => { this.testSound(); }, true)
      if (this.message) { Text(this.message).fontSize(15).fontColor(INK) }
      this.button('重新检查系统提醒', () => { this.retry(); })
      Text('若系统未开放代理提醒，请保留系统闹钟。仅看到服药记录不能说明已响铃。').hint()
    }.card().alignItems(HorizontalAlign.Start)
    Column({ space: 12 }) {
      Text('备用方案 · 系统日历').heading()
      Text('点一个时刻，核对日历中的重复规则和提醒后再保存。只填通用标题，不写入药名和用量。日历可能随你的账号同步。').hint()
      Text('将按计划预填重复规则，请在保存前核对。日历日程需在日历中单独修改或删除，注意避免重复提醒。').hint()
      if (!this.plans().length) {
        Text('添加提醒计划后，这里会列出可以写入日历的时间。').hint()
      }
      ForEach(this.plans(), (p: Plan) => {
        if (p.enabled) {
          Text(p.name + ' · ' + label(p)).fontSize(16).fontColor(INK)
          ForEach(p.times, (m: number) => {
            if (nextTime(p, m, this.now) > 0) {
              this.button(minuteText(m) + '   在日历中打开  ›', () => { this.exportTime(p, m); })
            }
          }, (m: number) => m.toString())
        }
      }, (p: Plan) => 'cal/' + JSON.stringify(p))
    }.card().alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      if (this.broken) {
        Column({ space: 14 }) {
          Text('未能安全读写本机数据').heading()
          Text('为保护原有计划，已停止修改。请检查存储空间，重新打开药时并核对提醒。请先使用系统闹钟。').hint()
        }.card()
      } else {
        this.top()
        Scroll(this.scroll) {
          Column({ space: 14 }) {
            if (this.view === 'home') {
              this.home()
              if (this.message) { Text(this.message).fontSize(15).fontColor(INK) }
            } else if (this.view === 'edit') {
              this.editor()
            } else if (this.view === 'adjust') {
              this.adjustBoard()
            } else if (this.view === 'history') {
              this.history()
            } else if (this.view === 'dose') {
              this.doseDetails()
            } else {
              this.settings()
            }
          }.width('100%').padding({ top: 6, bottom: 20 })
        }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
        if (this.view === 'home') {
          Column() {
            this.button(this.tab === 2 ? '＋ 添加药板' : '＋ 添加提醒', () => this.edit(new Plan(), this.tab === 2), true)
          }.padding({ top: 8, bottom: 14 }).width('100%')
        }
      }
    }.width('100%').height('100%').padding({ left: 16, right: 16 })
      .constraintSize({ maxWidth: 680 }).enabled(!this.busy).backgroundColor('#F5F8FC')
  }
}
