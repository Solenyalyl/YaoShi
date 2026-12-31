import { common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { reminderAgentManager as agent } from '@kit.BackgroundTasksKit';
import { calendarManager } from '@kit.CalendarKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Book, Plan, Slot, Ticket, nextTime, slots } from '../model/Book';
import { saveBook } from '../model/Store';

export async function enable(ctx: common.UIAbilityContext): Promise<boolean> {
  if (!await notificationManager.isNotificationEnabled()) {
    await notificationManager.requestEnableNotification(ctx);
  }
  return notificationManager.isNotificationEnabled();
}

export function problem(code: number): string {
  if (code === 1700001) return '通知未开启，请在系统设置中允许药时发送通知。';
  if (code === 1700002) return '系统提醒数量已满，请减少提醒时刻并重试。';
  return '系统未接受提醒。请检查通知权限和代理提醒资格，或使用系统日历。' +
    (code ? '（' + code + '）' : '');
}

export async function trial(ctx: common.UIAbilityContext): Promise<number> {
  if (!await enable(ctx)) throw new Error('notifications disabled');
  await cancelTrial();
  const req: agent.ReminderRequestTimer = {
    reminderType: agent.ReminderType.REMINDER_TYPE_TIMER,
    triggerTimeInSeconds: 10,
    title: '药时 · 试响',
    content: '这是一次试响，不会写入服药记录。',
    notificationId: 411,
    slotType: notificationManager.SlotType.SERVICE_INFORMATION,
    ringDuration: 15,
    actionButton: [{ title: '关闭', type: agent.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }],
    wantAgent: { pkgName: ctx.applicationInfo.name, abilityName: 'EntryAbility' }
  };
  return agent.publishReminder(req);
}

export async function cancelTrial(): Promise<void> {
  const live = await agent.getAllValidReminders();
  for (const notice of live) {
    if (notice.reminderReq.notificationId === 411) await agent.cancelReminder(notice.reminderId);
  }
}

async function publish(ctx: common.UIAbilityContext, slot: Slot): Promise<number> {
  const d = new Date(slot.target);
  const request: agent.ReminderRequestCalendar = {
    reminderType: agent.ReminderType.REMINDER_TYPE_CALENDAR,
    dateTime: { year: d.getFullYear(), month: d.getMonth() + 1, day: d.getDate(),
      hour: d.getHours(), minute: d.getMinutes(), second: d.getSeconds() },
    title: '药时',
    content: '有一项服药提醒，请打开药时核对。',
    ringDuration: 60,
    notificationId: slot.notification,
    slotType: notificationManager.SlotType.SERVICE_INFORMATION,
    actionButton: [{ title: '关闭', type: agent.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }],
    wantAgent: { pkgName: ctx.applicationInfo.name, abilityName: 'EntryAbility' }
  };
  if (slot.days.length > 0) request.daysOfWeek = slot.days;
  return agent.publishReminder(request);
}

// Only change affected reminders. Persist each successful change so a later failure
// does not lose the handles for a user's other plans.
export async function synchronize(ctx: common.UIAbilityContext, b: Book, ask: boolean): Promise<void> {
  const now = Date.now();
  const needed = slots(b, now);
  b.problem = '';
  if (!needed.length && !b.tickets.length) {
    saveBook(ctx.filesDir, b);
    return;
  }
  // The OS may have dropped an alarm while the app was closed. Re-check its
  // handle before trusting local metadata, including when the user taps Retry.
  let live: agent.ReminderInfo[] = [];
  try {
    live = await agent.getAllValidReminders();
  } catch (e) {
    b.problem = '无法核对系统提醒，旧提醒也可能仍然有效。请先使用备用闹钟，并检查代理提醒权限。';
    saveBook(ctx.filesDir, b);
    return;
  }
  const retained: Ticket[] = [];
  for (const ticket of b.tickets) {
    if (ticket.until && ticket.until <= now) continue;
    const entry = live.find((n: agent.ReminderInfo) => n.reminderId === ticket.id);
    if (!entry) continue;
    if (needed.some((s: Slot) => s.key === ticket.key && s.notification === entry.reminderReq.notificationId)) {
      retained.push(ticket);
    } else {
      try {
        await agent.cancelReminder(ticket.id);
      } catch (e) {
        if ((e as BusinessError).code === 1700003) continue;
        retained.push(ticket);
        b.problem = '有旧提醒未能取消，请在「响铃检查」中重试。';
      }
    }
  }
  b.tickets = retained;
  saveBook(ctx.filesDir, b);
  if (!needed.length || b.problem.length > 0) return;
  try {
    const allowed = ask ? await enable(ctx) : await notificationManager.isNotificationEnabled();
    if (!allowed) {
      b.problem = '通知未开启，请在系统设置中允许药时发送通知。';
      return;
    }
    for (const slot of needed) {
      if (b.tickets.some((r: Ticket) => r.key === slot.key)) continue;
      if (b.tickets.length >= 30) {
        b.problem = '已达到 30 个提醒时刻的上限，请减少提醒时刻。';
        break;
      }
      const ticket = new Ticket();
      ticket.key = slot.key;
      ticket.until = slot.days.length ? 0 : slot.target;
      ticket.id = await publish(ctx, slot);
      if (ticket.id < 0) throw new Error('publish failure');
      b.tickets.push(ticket);
      saveBook(ctx.filesDir, b);
    }
  } catch (e) {
    b.problem = problem((e as BusinessError).code);
  } finally {
    saveBook(ctx.filesDir, b);
  }
}

// Explicit calendar handoff. No calendar read permission and no medication names.
export async function calendar(ctx: common.UIAbilityContext, plan: Plan, minute: number): Promise<boolean> {
  const start = nextTime(plan, minute, Date.now());
  if (start <= 0) return false;
  const event: calendarManager.Event = {
    title: '药时 · 请核对提醒', type: calendarManager.EventType.NORMAL,
    startTime: start, endTime: start + 300000, reminderTime: [0]
  };
  if (!plan.date.length && plan.days.length === 7) {
    event.recurrenceRule = { recurrenceFrequency: calendarManager.RecurrenceFrequency.DAILY };
  } else if (!plan.date.length) {
    event.recurrenceRule = {
      recurrenceFrequency: calendarManager.RecurrenceFrequency.WEEKLY,
      daysOfWeek: plan.days.slice()
    };
  }
  const mgr = calendarManager.getCalendarManager(ctx);
  return (await mgr.editEvent(event)) > 0;
}
