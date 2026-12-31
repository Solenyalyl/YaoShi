// Execute actual scheduling logic with deterministic doubles for the Huawei SDK.
// This suite cannot evaluate OS delivery, audio, or lock screen behavior.
import { test } from 'node:test'
import { readFileSync } from 'node:fs'
import { stripTypeScriptTypes } from 'node:module'
import assert from 'node:assert/strict'

const load = file => readFileSync(new URL('../entry/src/main/ets/' + file + '.ets', import.meta.url), 'utf8')
const source = load('model/Book') + '\n' + load('service/Reminders').replace(/^import .*;$/gm, '')
const code = stripTypeScriptTypes(source).replace(/^export /gm, '')
const makeService = new Function('agent', 'notificationManager', 'calendarManager', 'saveBook',
  code + '\nreturn { Book, Plan, slots, synchronize, trial, cancelTrial, calendar, record, collect, at, dayKey };')

function setup() {
  const active = new Map()
  const calls = []
  const state = { allowed: true, failCancel: false, limit: 30, serial: 0, saved: null, event: null }
  const agent = {
    ReminderType: { REMINDER_TYPE_CALENDAR: 2, REMINDER_TYPE_TIMER: 1 },
    ActionButtonType: { ACTION_BUTTON_TYPE_CLOSE: 0 },
    async getAllValidReminders() {
      return Array.from(active, ([reminderId,reminderReq]) => ({reminderId,reminderReq}))
    },
    async publishReminder(req) {
      if (!state.allowed || active.size >= state.limit) throw Object.assign(new Error(), {code: 1700002})
      const id = ++state.serial
      active.set(id,req)
      calls.push(['publish',id])
      return id
    },
    async cancelReminder(id) {
      if (state.failCancel) throw new Error()
      calls.push(['cancel',id])
      active.delete(id)
    }
  }
  const notifications = { SlotType: {SERVICE_INFORMATION:1},
    async isNotificationEnabled(){return state.allowed}, async requestEnableNotification(){} }
  const cal = { EventType:{NORMAL:1},RecurrenceFrequency:{DAILY:1,WEEKLY:2},
    getCalendarManager: () => ({async editEvent(e){state.event=e;return 17}}) }
  const api = makeService(agent,notifications,cal,(path,book)=>{state.saved=structuredClone(book)})
  const book = new api.Book()
  const p = new api.Plan()
  p.id = book.serial++; p.name = 'PRIVATE_NAME'; p.note = 'PRIVATE_NOTE'
  p.days = [1,3,7]; p.times=[480,540]; p.since=Date.now()
  book.plans.push(p)
  const ctx={filesDir:'mock',applicationInfo:{name:'cn.solenya.yaoshi'}}
  const sync = () => api.synchronize(ctx,book,true)
  return {api, active, calls, state, book, p, ctx, sync}
}

test('weekly delivery requests use local times, redact names and leave unrelated handles intact', async () => {
  const {active,calls,book,p,sync}=setup()
  await sync()
  assert.equal(book.problem,'')
  assert.equal(active.size,2)
  const first = [...active.values()]
  assert.deepEqual(first.map(x => x.dateTime.hour).sort(),[8,9])
  assert.deepEqual(first[0].daysOfWeek,[1,3,7])
  assert.doesNotMatch(JSON.stringify(first),/PRIVATE/)
  await sync()
  assert.equal(calls.length,2)
  p.times=[480,630]
  await sync()
  assert.equal(calls.length,4)
  assert.equal(active.size,2)
  assert.ok([...active.values()].some(v=>v.dateTime.hour===10 && v.dateTime.minute===30))
  p.enabled=false
  await sync()
  assert.equal(active.size,0)
})

test('if the OS drops a handle, only the missing reminder is rearmed', async () => {
  const {active,book,sync}=setup()
  await sync()
  const kept = book.tickets[1].id
  active.delete(book.tickets[0].id)
  await sync()
  assert.equal(active.size,2)
  assert.ok(active.has(kept))
  assert.ok(book.tickets.every(t=>active.has(t.id)))
})

test('failed cancellation keeps a retryable handle and never doubles the schedule', async () => {
  const {state,book,p,active,sync}=setup()
  await sync()
  state.failCancel=true
  p.days=[5]
  await sync()
  assert.equal(active.size,2)
  assert.match(book.problem,/未能取消/)
  state.failCancel=false
  await sync()
  assert.equal(book.problem,'')
  assert.deepEqual([...active.values()].map(t=>t.daysOfWeek),[[5],[5]])
})

test('permission denial, partial system quota and retry are observable and recoverable', async () => {
  const {state,book,active,sync}=setup()
  state.allowed=false
  await sync()
  assert.match(book.problem,/通知未开启/)
  assert.equal(active.size,0)
  state.allowed=true; state.limit=1
  await sync()
  assert.notEqual(book.problem,'')
  assert.equal(state.saved.tickets.length,1)
  state.limit=30
  await sync()
  assert.equal(active.size,2)
  assert.equal(book.problem,'')
})

test('test alarm can be cancelled without affecting a real reminder or the medication log', async () => {
  const {api,active,book,ctx,sync}=setup()
  await sync()
  const first=await api.trial(ctx)
  assert.equal(active.get(first).triggerTimeInSeconds,10)
  await api.trial(ctx)
  assert.equal(active.size,3)
  await api.cancelTrial()
  assert.equal(active.size,2)
  assert.equal(book.history.length,0)
})

test('calendar preview omits private text and supports weekly, daily and one-time rules', async () => {
  const {api,p,state,ctx}=setup()
  assert.ok(await api.calendar(ctx,p,480))
  assert.doesNotMatch(JSON.stringify(state.event),/PRIVATE/)
  assert.deepEqual(state.event.recurrenceRule.daysOfWeek,p.days)
  p.days=[1,2,3,4,5,6,7]
  await api.calendar(ctx,p,480)
  assert.equal(state.event.recurrenceRule.recurrenceFrequency,1)
  p.date=api.dayKey(Date.now()+86400000)
  await api.calendar(ctx,p,480)
  assert.equal(state.event.recurrenceRule,undefined)
  assert.deepEqual(state.event.reminderTime,[0])
})
