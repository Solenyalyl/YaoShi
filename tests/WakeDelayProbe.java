package cn.solenya.zhishi;

import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.List;

/** Simulates clock gaps only. Does not run an OS alarm, lock a phone or play sound. */
public final class WakeDelayProbe {
    private static final ZoneId Z = ZoneId.of("Asia/Shanghai");
    private static final long AT = ZonedDateTime.of(2026, 12, 30, 8, 0, 0, 0, Z).toInstant().toEpochMilli();

    private static void check(boolean value, String message) {
        if (!value) throw new AssertionError(message);
    }

    private static void exercise(boolean trial, int minutesBefore, long delay, boolean expectRing) {
        long from = AT - (trial ? 10_000L : minutesBefore * 60_000L);
        long now = AT + delay;
        Way w = new Way();
        if (trial) {
            w.testAt = AT;
        } else {
            Way.Plan p = new Way.Plan();
            p.name = "TEST";
            p.id = w.serial++;
            p.from = from;
            p.times.add(480);
            w.plans.put(p.id, p);
        }
        String label = (trial ? "trial" : "daily") + " wait_s=" + (AT - from) / 1000 + " delay_ms=" + delay;
        check(w.collect(from, Z).isEmpty(), label + " early trigger");
        check(w.upcoming(from, Z) == AT, label + " wrong scheduled time");
        List<String> due = w.collect(now, Z);
        check(due.size() == (expectRing ? 1 : 0), label + " due list");
        check(w.records.size() == (trial ? 0 : 1), label + " records");
        if (!trial) {
            check(w.records.values().iterator().next().recorded == 0, label + " must stay unconfirmed");
            check(w.upcoming(now, Z) == AT + 86_400_000L, label + " next day");
        }
        check(w.collect(now + 100, Z).isEmpty(), label + " duplicate trigger");
        System.out.println(label + " queued_to_ring=" + !due.isEmpty() + " records=" + w.records.size());
    }

    public static void main(String[] args) {
        exercise(true, 0, 0, true);
        exercise(true, 0, 30_000L, true);
        exercise(true, 0, 30_001L, false);
        for (int held : new int[]{30, 480}) {
            exercise(false, held, 0, true);
            exercise(false, held, 60_000L, true);
            exercise(false, held, 900_000L, true);
            exercise(false, held, 900_001L, false);
            exercise(false, held, 1_800_000L, false);
        }
    }
}
