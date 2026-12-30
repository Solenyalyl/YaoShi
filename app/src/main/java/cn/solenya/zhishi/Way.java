package cn.solenya.zhishi;

import java.time.*;
import java.util.*;

/** The schedule is in local wall time. A record identifies a plan, civil date and planned minute. */
final class Way {
    static final int SNOOZE=10;
    static final long GRACE=15*60_000L;
    static String hm(int minute) {
        return String.format(Locale.ROOT,"%02d:%02d",minute/60,minute%60);
    }
    static LocalDate day(long ms,ZoneId z) {return Instant.ofEpochMilli(ms).atZone(z).toLocalDate();}
    static long at(LocalDate d,int minute,ZoneId zone) {
        return d.atTime(minute/60,minute%60).atZone(zone).toInstant().toEpochMilli();
    }
    static String key(int id,LocalDate d,int minute) {return id+"_"+d+"_"+minute;}
    static long earliest(long a,long b) {return a==0?b:b==0?a:Math.min(a,b);}
    /** One character per physical position. This is independent of scheduled doses and their log. */
    static final class PillBox {
        static final int MAX=9999;
        private final StringBuilder cells=new StringBuilder();
        private int revision;
        int revision(){return revision;}
        int size(){return cells.length();}
        String positions(){return cells.toString();}
        int left(){
            int count=0;
            for(int i=0;i<cells.length();i++)if(cells.charAt(i)=='0')count++;
            return count;
        }
        void restore(String data,int version) {
            if(data==null||data.length()>MAX)return;
            for(int i=0;i<data.length();i++)if(data.charAt(i)!='0'&&data.charAt(i)!='1')return;
            cells.setLength(0);cells.append(data);revision=version;
        }
        boolean resize(int expected,int quantity,boolean replace) {
            if(expected!=revision||quantity<0||quantity>MAX||(!replace&&(quantity==0||size()+quantity>MAX)))return false;
            if(replace)cells.setLength(0);
            for(int i=0;i<quantity;i++)cells.append('0');
            revision++;
            return true;
        }
        boolean mark(int expected,int number,boolean crossed) {
            if(expected!=revision||number<1||number>size())return false;
            cells.setCharAt(number-1,crossed?'1':'0');
            return true;
        }
    }
    static final class Plan {
        int id,days=127;
        PillBox box=new PillBox();
        final SortedSet<Integer> times=new TreeSet<>();
        String name="",note="",date="";
        boolean enabled=true;
        long from;
        boolean includes(LocalDate d) {
            return days==0?date.equals(d.toString()):(days & (1<<(d.getDayOfWeek().getValue()-1)))!=0;
        }
        String summary() {
            List<String> result=new ArrayList<>();for(int m:times)result.add(hm(m));
            return String.join("、",result);
        }
        boolean overlaps(Plan other) {
            if(id==other.id||!enabled||!other.enabled||!name.trim().equalsIgnoreCase(other.name.trim()))return false;
            if(Collections.disjoint(times,other.times))return false;
            if(days==0)return other.includes(LocalDate.parse(date));
            if(other.days==0)return includes(LocalDate.parse(other.date));
            return (days & other.days)!=0;
        }
    }
    static final class Dose {
        String key,name,note,date;
        int plan,minute;
        long when,recorded,snooze;
        Dose(){}
        Dose(Plan p,LocalDate d,int m,ZoneId zone) {
            key=Way.key(p.id,d,m);plan=p.id;name=p.name;note=p.note;date=d.toString();
            minute=m;when=at(d,m,zone);
        }
        boolean confirm(long now) {
            if(recorded!=0||when>now)return false;
            recorded=now;snooze=0;return true;
        }
        boolean undo() {if(recorded==0)return false;recorded=0;return true;}
        boolean defer(long now) {
            if(recorded!=0||when>now)return false;
            snooze=now+SNOOZE*60_000L;return true;
        }
    }
    final Map<Integer,Plan> plans=new LinkedHashMap<>();
    final Map<String,Dose> records=new LinkedHashMap<>();
    long testAt;
    int serial=1;
    String zoneId="";
    long next(Plan p,long now,ZoneId zone) {
        if(!p.enabled||p.times.isEmpty())return 0;
        LocalDate d=day(now,zone);
        if(p.days==0) {
            d=LocalDate.parse(p.date);
            if(d.isBefore(day(now,zone)))return 0;
        }
        long result=0;
        for(int i=0;i<=(p.days==0?0:7);i++,d=d.plusDays(1)) {
            if(!p.includes(d))continue;
            for(int m:p.times) {
                long stamp=at(d,m,zone);
                if(stamp>now && stamp>p.from && !records.containsKey(key(p.id,d,m)))result=earliest(result,stamp);
            }
            if(result>0)return result;
        }
        return 0;
    }
    long upcoming(long now,ZoneId z) {
        long n=testAt;
        for(Plan p:plans.values())n=earliest(n,next(p,now,z));
        for(Dose d:records.values()) if(d.recorded==0)n=earliest(n,d.snooze);
        return n;
    }
    List<Dose> today(long now,ZoneId z) {
        LocalDate today=day(now,z);List<Dose> result=new ArrayList<>();
        for(Dose d:records.values()) {
            if(d.date.equals(today.toString())||d.snooze>0)result.add(d);
        }
        for(Plan p:plans.values()) {
            if(!p.enabled||!p.includes(today))continue;
            for(int m:p.times) {
                if(records.containsKey(key(p.id,today,m)))continue;
                Dose d=new Dose(p,today,m,z);
                if(d.when>now&&d.when>p.from)result.add(d);
            }
        }
        result.sort(Comparator.comparingLong(d->d.when));return result;
    }
    void cancelPending(int id) {
        for(Dose d:records.values())if(d.plan==id)d.snooze=0;
    }
    /** Consume elapsed times exactly once. Silenced and expired reminders remain unconfirmed. */
    List<String> collect(long now,ZoneId zone) {
        List<String> due=new ArrayList<>();
        boolean moved=!zoneId.isEmpty()&&!zoneId.equals(zone.getId());
        zoneId=zone.getId();
        if(testAt>0&&testAt<=now) {
            if(now-testAt<=30_000L)due.add("test");
            testAt=0;
        }
        for(Dose d:records.values()) {
            if(d.snooze>0&&d.snooze<=now) {
                if(d.recorded==0&&now-d.snooze<=GRACE)due.add(d.key);
                d.snooze=0;
            }
        }
        LocalDate end=day(now,zone);
        for(Plan p:plans.values()) {
            if(!p.enabled)continue;
            long since=p.from;
            // Never backfill doses for a newly selected time zone or on a backwards clock reset.
            if(moved||since>now||since<=0)since=now;
            LocalDate start=day(since,zone);
            if(start.isBefore(end.minusDays(30)))start=end.minusDays(30);
            for(LocalDate d=start;!d.isAfter(end);d=d.plusDays(1)) {
                if(!p.includes(d))continue;
                for(int m:p.times) {
                    long stamp=at(d,m,zone);
                    if(stamp<=since||stamp>now||records.containsKey(key(p.id,d,m)))continue;
                    Dose event=new Dose(p,d,m,zone);
                    records.put(event.key,event);
                    if(now-stamp<=GRACE)due.add(event.key);
                }
            }
            p.from=now;
            if(p.days==0&&next(p,now,zone)==0)p.enabled=false;
        }
        return due;
    }
}
