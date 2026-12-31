import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { stripTypeScriptTypes } from 'node:module'

process.env.TZ = 'Asia/Shanghai'
const source = readFileSync(new URL('../entry/src/main/ets/model/Book.ets', import.meta.url), 'utf8')
const mod = await import('data:text/javascript;base64,' + Buffer.from(stripTypeScriptTypes(source)).toString('base64'))
const { Book, Plan, slots, at, collect, today, mark, left, record, nextTime, validate, copyBook, clearLater } = mod
const t = (min) => at('2026-12-28', min)
function fixture() {
  const b = new Book(), p = new Plan()
  p.name = '测试'
  p.id = b.serial++
  p.since = t(450)
  p.times = [480, 600]
  p.marks = '000000'
  b.plans.push(p)
  return {b, p}
}
test('marks are manual, reversible, and preserved by refill and persistence', () => {
  const {b,p} = fixture()
  mark(p,3,true); mark(p,3,true); mark(p,-1,true); mark(p,99,true)
  assert.equal(p.marks,'000100')
  p.marks += '000'
  const restored = copyBook(b)
  assert.equal(left(restored.plans[0]),8)
  mark(p,3,false)
  assert.equal(left(p),9)
  assert.equal(b.history.length,0)
  p.times=[]
  assert.deepEqual(slots(b,t(465)),[])
})
test('trial data never implies a dose. Confirmation, snooze and undo leave pills alone', () => {
  const {b,p} = fixture()
  collect(b,t(455)); assert.equal(b.history.length,0)
  collect(b,t(480)); collect(b,t(480))
  assert.equal(b.history.length,1)
  assert.equal(b.history[0].taken,0)
  const key=b.history[0].key
  assert.equal(record(b,key,t(470),'confirm'),false)
  assert.ok(record(b,key,t(481),'later'))
  assert.equal(slots(b,t(482))[0].target,t(491))
  assert.ok(record(b,key,t(483),'confirm'))
  assert.equal(slots(b,t(484))[0].target,t(600))
  assert.equal(record(b,key,t(485),'confirm'),false)
  assert.ok(record(b,key,t(486),'undo'))
  assert.equal(b.history[0].later,0)
  assert.equal(p.marks,'000000')
})
test('new plans do not backfill; suspended plans skip missed times', () => {
  const {b,p}=fixture()
  p.times=[410,480,600]
  collect(b,t(470))
  assert.deepEqual(today(b,t(470)).map(d=>d.due),[t(480),t(600)])
  p.enabled=false
  collect(b,t(510))
  assert.equal(b.history.length,0)
  assert.deepEqual(slots(b,t(510)),[])
})
test('one day, recurring weekdays and boundary crossing', () => {
  const {b,p}=fixture()
  p.days=[7]
  assert.equal(nextTime(p,480,t(460)),at('2027-01-03',480))
  p.date='2027-01-01'
  assert.equal(slots(b,t(480))[0].target,at(p.date,480))
  collect(b,at(p.date,601))
  assert.equal(p.enabled,false)
  assert.equal(b.history.length,2)
  assert.equal(validate(p,b,at(p.date,610)).length>0,true)
})
test('two drugs at the same time stay independent; duplicate schedules rejected', () => {
  const {b,p}=fixture()
  const q=copyBook(b).plans[0]; q.id=b.serial++
  assert.ok(validate(q,b,t(455)))
  q.name='另一项'
  assert.equal(validate(q,b,t(455)),'')
  b.plans.push(q)
  assert.equal(new Set(slots(b,t(455)).map(s=>s.key)).size,4)
  collect(b,t(480))
  assert.equal(b.history.length,2)
  record(b,b.history[0].key,t(480),'later')
  clearLater(b,p.id)
  assert.equal(b.history[0].later,0)
})
test('overdue entries stop at 30 days and never imply past playback', () => {
  const {b,p}=fixture()
  collect(b,at('2027-02-20',601))
  assert.ok(b.history.length>=60 && b.history.length<=62)
  assert.ok(b.history.every(d=>!d.taken && !d.later))
  assert.equal(left(p),6)
})
