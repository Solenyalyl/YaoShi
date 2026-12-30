package cn.solenya.zhishi;
import static cn.solenya.zhishi.Way.*;
import java.time.*;
import java.util.*;

public final class WayTest {
    static final ZoneId Z=ZoneId.of("Asia/Shanghai");
    static final LocalDate MON=LocalDate.of(2026,12,28);
    static int count;
    static void check(boolean value,String label){if(!value)throw new AssertionError(label);count++;}
    static long t(int days,int minute){return at(MON.plusDays(days),minute,Z);}
    static Plan add(Way w,String name,long start,int... times) {
        Plan p=new Plan();p.id=w.serial++;p.name=name;p.from=start;
        for(int m:times)p.times.add(m);
        w.plans.put(p.id,p);return p;
    }
    static void manualBoard(){
        Way w=new Way();
        Plan a=add(w,"A",t(0,330),420,720),b=add(w,"B",t(0,330),420);
        PillBox box=a.box;
        check(box.size()==0&&box.left()==0,"old plans have no invented pills");
        check(box.resize(0,12,true)&&box.left()==12,"initial pack");
        check(b.box.resize(0,4,true)&&b.box.left()==4,"separate pack");
        int v=box.revision();
        check(box.mark(v,8,true)&&box.mark(v,2,true)&&box.mark(v,11,true),"arbitrary positions");
        check(box.positions().equals("010000010010")&&box.left()==9,"exact crossed positions");
        check(box.mark(v,2,true)&&box.left()==9,"replayed crossing idempotent");
        check(box.mark(v,8,false)&&box.left()==10&&box.positions().equals("010000000010"),"restore only selected position");
        check(!box.mark(v,0,true)&&!box.mark(v,13,true)&&b.box.left()==4,"bounds and isolation");
        check(w.upcoming(t(0,340),Z)==t(0,420)&&w.records.isEmpty(),"taps do not create doses");
        String expected=box.positions();
        w.collect(t(0,420),Z);
        Dose d=w.records.get(key(a.id,MON,420));
        check(d.defer(t(0,421))&&box.positions().equals(expected),"snooze changes no pills");
        check(d.confirm(t(0,422))&&box.positions().equals(expected),"confirmation must not decrement");
        check(d.undo()&&box.positions().equals(expected),"undo must not change markings");
        check(box.mark(v,5,true)&&d.recorded==0,"manual position never confirms medication");
        check(d.confirm(t(0,423))&&box.mark(v,5,false)&&d.recorded==t(0,423),"restoring pill does not undo medication");
        PillBox reopened=new PillBox();reopened.restore(box.positions(),box.revision());
        check(reopened.positions().equals(expected)&&reopened.left()==10,"saved positions round-trip");
        check(reopened.resize(v,4,false)&&reopened.left()==14&&reopened.positions().equals(expected+"0000"),"refill appends untouched pills");
        check(!reopened.resize(v,4,false)&&!reopened.mark(v,1,true),"old board messages ignored");
        check(reopened.resize(reopened.revision(),3,true)&&reopened.positions().equals("000"),"new box is unmarked");
        for(int i=1;i<=3;i++)reopened.mark(reopened.revision(),i,true);
        check(reopened.left()==0&&reopened.positions().equals("111"),"empty box retains crosses");
        check(reopened.mark(reopened.revision(),3,false)&&reopened.left()==1,"recover from zero");
        check(!reopened.resize(reopened.revision(),-1,true)&&!reopened.resize(reopened.revision(),9999,false),"invalid counts");
        check(reopened.resize(reopened.revision(),0,true)&&reopened.size()==0,"remove board");
        w.collect(t(2,720),Z);
        check(box.positions().equals(expected)&&b.box.left()==4,"elapsed scheduled doses do not change counts");
    }
    public static void main(String[] args) {
        manualBoard();
        Way w=new Way();check(w.upcoming(t(0,0),Z)==0&&w.plans.isEmpty(),"blank install");
        Plan a=add(w,"A",t(0,432),480,740,1080),b=add(w,"B",t(0,474),480,1438);
        check(w.today(t(0,475),Z).size()==5,"all scheduled slots visible");
        check(w.upcoming(t(0,475),Z)==t(0,480),"earliest");
        check(w.collect(t(0,480)-1,Z).isEmpty(),"no early trigger");
        List<String> fired=w.collect(t(0,480),Z);
        check(fired.size()==2,"simultaneous alarms, two records");
        check(w.collect(t(0,480),Z).isEmpty(),"duplicate delivery");
        Dose a1=w.records.get(fired.get(0)),b1=w.records.get(fired.get(1));
        check(a1.recorded==0&&b1.recorded==0,"ringing is not confirming");
        check(!a1.confirm(t(0,479)),"no advance confirmation");
        check(a1.defer(t(0,481))&&w.upcoming(t(0,481),Z)==t(0,491),"snooze");
        check(b1.confirm(t(0,483))&&!b1.confirm(t(0,484))&&b1.recorded==t(0,483),"idempotent confirmation");
        check(!b1.defer(t(0,486))&&a1.recorded==0,"independent");
        check(w.collect(t(0,491),Z).equals(Collections.singletonList(a1.key)),"snooze reuses record");
        check(w.records.size()==2,"no new dose on snooze");
        a1.defer(t(0,492));a1.confirm(t(0,493));
        check(a1.snooze==0&&w.upcoming(t(0,493),Z)==t(0,740),"confirm cancels snooze");
        check(a1.undo()&&!a1.undo()&&w.collect(t(0,495),Z).isEmpty(),"undo never rerings");
        check(w.collect(t(0,740),Z).size()==1,"second time same medication");
        check(w.collect(t(0,785),Z).isEmpty(),"no replay");
        check(w.collect(t(0,1438),Z).size()==1,"only current after offline gap");
        check(w.records.size()==5,"late entries stay unconfirmed");
        Dose last=w.records.get(key(b.id,MON,1438));
        last.defer(t(0,1439));
        check(w.upcoming(t(0,1439),Z)==t(1,9),"snooze across midnight");
        check(w.collect(t(1,9),Z).get(0).equals(last.key),"original date survives midnight");
        last.confirm(t(1,10));
        check(last.date.equals(MON.toString())&&last.recorded==t(1,10),"two dates retained");
        check(w.upcoming(t(1,10),Z)==t(1,480),"tomorrow slots remain");
        Way n=new Way();Plan one=add(n,"C",t(3,1110),10,700);
        one.days=0;one.date=MON.plusDays(4).toString();
        check(n.upcoming(t(3,1110),Z)==t(4,10),"New Year one-day plan");
        check(n.collect(t(4,10),Z).size()==1&&one.enabled,"first one-day time");
        check(n.collect(t(4,700),Z).size()==1&&!one.enabled&&n.upcoming(t(4,700),Z)==0,"one-day completion");
        Way g=new Way();Plan p=add(g,"A",t(0,600),480,710);
        check(g.today(t(0,600),Z).size()==1,"no earlier entries on new plan");
        p.days=31;check(g.next(p,t(4,721),Z)==t(7,480),"weekday");
        p.days=96;check(g.next(p,t(4,721),Z)==t(5,480),"weekend");
        Plan same=add(g,"A",t(0,600),480);
        check(same.overlaps(p)&&!p.overlaps(p),"prevent duplicate same medication");
        same.days=31;check(!same.overlaps(p),"allow different days");
        same.days=0;same.date=MON.plusDays(5).toString();check(same.overlaps(p),"one-day overlap");
        same.enabled=false;check(!same.overlaps(p),"disabled overlap");
        g.testAt=t(0,601);
        check(g.collect(t(0,601),Z).equals(Collections.singletonList("test"))&&g.records.isEmpty(),"test doesn't add records");
        check(g.collect(t(0,602),ZoneId.of("Asia/Tokyo")).isEmpty(),"new zone no backfill");
        Way h=new Way();Plan daily=add(h,"A",t(0,310),480);
        h.collect(t(0,480),Z);h.collect(t(0,420),Z);
        check(h.collect(t(0,480),Z).isEmpty(),"no duplicate after clock moved back");
        ZoneId ny=ZoneId.of("America/New_York");LocalDate spring=LocalDate.of(2026,3,8);
        check(at(spring,150,ny)==at(spring,210,ny),"DST gap");
        LocalDate fall=LocalDate.of(2026,11,1);
        check(at(fall,90,ny)==Instant.parse("2026-11-01T05:30:00Z").toEpochMilli(),"DST overlap");
        Way q=new Way();Plan x=add(q,"D",t(0,1),275,808,1335);
        for(int mask=1;mask<=127;mask++)for(int k=0;k<7;k++)for(int m:new int[]{0,275,810,1335}){
            x.days=mask;
            long now=t(k,m),next=q.next(x,now,Z);
            check(next>now&&next<=now+7*86400000L&&x.includes(day(next,Z)),"recurrence "+mask);
        }
        System.out.println("Passed "+count+" scheduling and record assertions.");
    }
}
