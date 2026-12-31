// Plain data objects so that the same rules run in ArkTS and in the host tests.
export class Plan {
  id: number = 0;
  name: string = '';
  note: string = '';
  times: number[] = [];
  days: number[] = [1, 2, 3, 4, 5, 6, 7];
  date: string = '';
  enabled: boolean = true;
  since: number = 0;
  marks: string = '';
}

export class Dose {
  key: string = '';
  planId: number = 0;
  name: string = '';
  note: string = '';
  due: number = 0;
  taken: number = 0;
  later: number = 0;
}

export class Ticket {
  key: string = '';
  id: number = -1;
  until: number = 0;
}

export class Book {
  serial: number = 1;
  plans: Plan[] = [];
  history: Dose[] = [];
  tickets: Ticket[] = [];
  checkedAt: number = 0;
  problem: string = '';
}

export class Slot {
  key: string = '';
  target: number = 0;
  days: number[] = [];
  notification: number = 0;
}

export const WEEK: string[] = ['一', '二', '三', '四', '五', '六', '日'];

export function pad(n: number): string {
  return n < 10 ? '0' + n : n.toString();
}

export function dayKey(t: number): string {
  const d = new Date(t);
  return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
}

export function minuteText(m: number): string {
  return pad(Math.floor(m / 60)) + ':' + pad(m % 60);
}

export function clock(t: number): string {
  const d = new Date(t);
  return minuteText(d.getHours() * 60 + d.getMinutes());
}

export function at(day: string, minute: number): number {
  const parts = day.split('-');
  return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]),
    Math.floor(minute / 60), minute % 60).getTime();
}

export function shift(t: number, n: number): number {
  const d = new Date(t);
  d.setDate(d.getDate() + n);
  return d.getTime();
}

export function label(p: Plan): string {
  if (p.date.length > 0) return p.date;
  if (p.days.length === 7) return '每天';
  return '周' + p.days.map((d: number) => WEEK[d - 1]).join('、');
}

export function includesDay(p: Plan, t: number): boolean {
  if (p.date.length > 0) return dayKey(t) === p.date;
  const dow = new Date(t).getDay();
  return p.days.includes(dow === 0 ? 7 : dow);
}

export function nextTime(p: Plan, m: number, now: number): number {
  if (!p.enabled) return 0;
  const start = Math.max(p.since, now);
  if (p.date.length > 0) {
    const target = at(p.date, m);
    return target > start ? target : 0;
  }
  for (let offset = 0; offset <= 7; offset++) {
    const day = shift(start, offset);
    if (!includesDay(p, day)) continue;
    const when = at(dayKey(day), m);
    if (when > start) return when;
  }
  return 0;
}

function overlaps(a: Plan, b: Plan): boolean {
  if (!a.enabled || !b.enabled || a.id === b.id || a.name.trim().toLowerCase() !== b.name.trim().toLowerCase()) return false;
  if (!a.times.some((m: number) => b.times.includes(m))) return false;
  if (a.date.length > 0) return includesDay(b, at(a.date, 720));
  if (b.date.length > 0) return includesDay(a, at(b.date, 720));
  return a.days.some((d: number) => b.days.includes(d));
}

export function validate(p: Plan, book: Book, now: number): string {
  if (!p.name.trim().length) return '请填写药名';
  if (p.marks.length > 9999 || /[^01]/.test(p.marks)) return '药板最多可放 9999 颗';
  if (!p.times.length) return p.marks.length > 0 ? '' : '请输入 1 至 9999 之间的颗数';
  if (p.times.length > 12) return '每项计划最多设置 12 个时刻';
  if (p.times.some((m: number, i: number) => !Number.isInteger(m) || m < 0 || m >= 1440 || p.times.indexOf(m) !== i)) {
    return '请检查时刻，不能重复';
  }
  if (!p.date.length && !p.days.length) return '请至少选择星期几';
  if (p.date.length && (dayKey(at(p.date, 720)) !== p.date || !p.times.some((m: number) => at(p.date, m) > now))) {
    return '请选择仍有未来提醒的日期和时间';
  }
  if (book.plans.some((item: Plan) => overlaps(item, p))) return '同名药品已有这个时刻的提醒';
  return '';
}

export function copyBook(b: Book): Book {
  return JSON.parse(JSON.stringify(b)) as Book;
}

export function mark(p: Plan, index: number, crossed: boolean): void {
  if (!Number.isInteger(index) || index < 0 || index >= p.marks.length) return;
  p.marks = p.marks.slice(0, index) + (crossed ? '1' : '0') + p.marks.slice(index + 1);
}

export function left(p: Plan): number {
  return p.marks.split('0').length - 1;
}

export function makeDose(p: Plan, when: number): Dose {
  const d = new Dose();
  d.planId = p.id;
  d.key = p.id + '/' + when;
  d.due = when;
  d.name = p.name;
  d.note = p.note;
  return d;
}

// History means a time was due. It never implies that a notification arrived or a dose was taken.
export function collect(b: Book, now: number): void {
  const from = Math.max(shift(now, -30), Math.min(now, b.checkedAt));
  const existing: Set<string> = new Set<string>(b.history.map((d: Dose) => d.key));
  for (const p of b.plans) {
    if (!p.enabled || !p.times.length) continue;
    const start = Math.max(p.since, from);
    for (let t = at(dayKey(start), 0); t <= now; t = shift(t, 1)) {
      if (!includesDay(p, t)) continue;
      for (const m of p.times) {
        const when = at(dayKey(t), m);
        if (when <= start || when > now) continue;
        const d = makeDose(p, when);
        if (!existing.has(d.key)) {
          existing.add(d.key);
          b.history.push(d);
        }
      }
    }
    if (p.date.length && !p.times.some((m: number) => at(p.date, m) > now)) p.enabled = false;
  }
  b.checkedAt = now;
  b.history.sort((a: Dose, d: Dose) => d.due - a.due);
  b.history = b.history.filter((d: Dose, i: number) => i < 200 || d.later > now || dayKey(d.due) === dayKey(now));
  for (const d of b.history) {
    if (d.later <= now) d.later = 0;
  }
}

export function today(b: Book, now: number): Dose[] {
  const date = dayKey(now);
  const out = b.history.filter((d: Dose) => dayKey(d.due) === date || d.later > now);
  for (const p of b.plans) {
    if (!p.enabled || !includesDay(p, now)) continue;
    for (const m of p.times) {
      const target = at(date, m);
      if (target > Math.max(now, p.since) && !out.some((d: Dose) => d.due === target && d.planId === p.id)) {
        out.push(makeDose(p, target));
      }
    }
  }
  return out.sort((a: Dose, d: Dose) => a.due - d.due);
}

export function record(b: Book, key: string, now: number, action: string): boolean {
  const dose = b.history.find((d: Dose) => d.key === key);
  if (!dose || dose.due > now) return false;
  if (action === 'undo' && dose.taken !== 0) {
    dose.taken = 0;
  } else if (action === 'confirm' && dose.taken === 0) {
    dose.taken = now;
    dose.later = 0;
  } else if (action === 'later' && !dose.taken && !dose.later && b.plans.some((p: Plan) => p.id === dose.planId)) {
    dose.later = now + 600000;
  } else {
    return false;
  }
  return true;
}

export function clearLater(b: Book, planId: number): void {
  for (const d of b.history) {
    if (d.planId === planId) d.later = 0;
  }
}

export function slots(b: Book, now: number): Slot[] {
  const result: Slot[] = [];
  for (const p of b.plans) {
    for (const m of p.times) {
      const tick = nextTime(p, m, now);
      if (!tick) continue;
      const slot = new Slot();
      slot.key = 'p/' + p.id + '/' + m + '/' + (p.date.length ? p.date : p.days.join(','));
      slot.target = tick;
      slot.days = p.date.length ? [] : p.days.slice();
      slot.notification = p.id * 1440 + m;
      result.push(slot);
    }
  }
  for (const d of b.history) {
    if (d.taken || d.later <= now) continue;
    const s = new Slot();
    s.key = 's/' + d.key + '/' + d.later;
    s.target = d.later;
    s.notification = 1000000000 + (Math.floor(d.due / 60000) % 1000000) * 1000 + d.planId % 1000;
    result.push(s);
  }
  return result.sort((a: Slot, d: Slot) => a.target - d.target);
}
