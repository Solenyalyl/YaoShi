package cn.solenya.zhishi;

import android.content.*;
import java.time.*;
import java.util.*;
import org.json.*;
import static cn.solenya.zhishi.Way.*;

final class Book {
    private static Book instance;
    final Context c;
    final SharedPreferences storage;
    final Way way=new Way();
    boolean asked,scheduled=true;
    long armed;
    static Book get(Context c) {
        if(instance==null)instance=new Book(c.getApplicationContext());
        return instance;
    }
    static JSONObject obj(Object... data) {
        JSONObject o=new JSONObject();
        try {for(int i=0;i<data.length;i+=2)o.put((String)data[i],data[i+1]);}
        catch(JSONException e){throw new IllegalStateException(e);}
        return o;
    }
    Book(Context context) {
        c=context.createDeviceProtectedStorageContext();
        storage=c.getSharedPreferences("medication_2",0);
        String json=storage.getString("plans",null);
        if(json==null)return;
        try {
            JSONObject saved=new JSONObject(json);
            way.serial=saved.getInt("serial");way.testAt=saved.optLong("test");
            way.zoneId=saved.optString("zone");asked=saved.optBoolean("asked");armed=saved.optLong("armed");
            scheduled=saved.optBoolean("scheduled",true);
            JSONArray plans=saved.getJSONArray("items"),history=saved.getJSONArray("history");
            for(int i=0;i<plans.length();i++) {
                JSONObject o=plans.getJSONObject(i);Plan p=new Plan();
                p.id=o.getInt("id");p.name=o.getString("name");p.note=o.optString("note");p.days=o.getInt("days");
                p.date=o.optString("date");p.enabled=o.getBoolean("enabled");p.from=o.getLong("from");
                p.box.restore(o.optString("box",""),o.optInt("boxVersion",0));
                JSONArray ms=o.getJSONArray("times");
                for(int j=0;j<ms.length();j++)p.times.add(ms.getInt(j));way.plans.put(p.id,p);
            }
            for(int i=0;i<history.length();i++) {
                JSONObject o=history.getJSONObject(i);Dose d=new Dose();
                d.key=o.getString("key");d.plan=o.getInt("plan");d.name=o.getString("name");d.note=o.optString("note");
                d.date=o.getString("date");d.minute=o.getInt("minute");d.when=o.getLong("when");
                d.recorded=o.optLong("recorded");d.snooze=o.optLong("snooze");
                way.records.put(d.key,d);
            }
        } catch(JSONException e){throw new IllegalStateException("无法读取提醒记录",e);}
    }
    JSONObject dose(Dose d) {
        return obj("plan",d.plan,"key",d.key,"name",d.name,"note",d.note,"date",d.date,"minute",d.minute,
            "when",d.when,"recorded",d.recorded,"snooze",d.snooze);
    }
    JSONArray plans(long now) {
        JSONArray arr=new JSONArray();
        for(Plan p:way.plans.values())arr.put(obj("id",p.id,"name",p.name,"note",p.note,"days",p.days,
            "times",new JSONArray(p.times),"enabled",p.enabled,"date",p.date,"from",p.from,
            "box",p.box.positions(),"boxVersion",p.box.revision(),
            "next",now==0?0:way.next(p,now,ZoneId.systemDefault())));
        return arr;
    }
    void save() {
        JSONArray log=new JSONArray();
        for(Dose d:way.records.values())log.put(dose(d));
        JSONObject value=obj("items",plans(0),"history",log,"serial",way.serial,"test",way.testAt,
                "zone",way.zoneId,"asked",asked,"scheduled",scheduled,"armed",armed);
        storage.edit().putString("plans",value.toString()).apply();
    }
    JSONObject snapshot() {
        long now=System.currentTimeMillis();
        JSONArray today=new JSONArray(),log=new JSONArray(),pending=new JSONArray();
        for(Dose d:way.today(now,ZoneId.systemDefault()))today.put(dose(d));
        List<Dose> history=new ArrayList<>(way.records.values());
        history.sort((a,b)->Long.compare(b.when,a.when));
        for(Dose d:history) {
            if(log.length()<200)log.put(dose(d));
            if(d.snooze>0)pending.put(dose(d));
        }
        return obj("items",plans(now),"history",log,"today",today,"pending",pending,
            "date",LocalDate.now().toString(),"status",Alarms.status(c),"testAt",way.testAt,
            "active",RingService.current!=null,"scheduled",scheduled,"armed",armed);
    }
}
