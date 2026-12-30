package cn.solenya.zhishi;

import android.app.*;
import android.content.*;
import android.media.AudioManager;
import android.os.Build;
import java.time.*;
import java.util.*;
import org.json.*;

final class Alarms {
    static final String CHANNEL="meds_alarm_v2",BACKUP="meds_notice_v2";
    static final String OLD="cn.solenya.zhishi.FIRE",FIRE="cn.solenya.zhishi.MEDICATION";
    static final int FLAGS=PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT;
    static final int MISSED=416;
    static AlarmManager manager(Context c){return c.getSystemService(AlarmManager.class);}
    static NotificationManager notices(Context c){return c.getSystemService(NotificationManager.class);}
    static boolean exact(Context c){return Build.VERSION.SDK_INT<31||manager(c).canScheduleExactAlarms();}
    static boolean full(Context c){return Build.VERSION.SDK_INT<34||notices(c).canUseFullScreenIntent();}
    static int importance(Context c) {
        NotificationChannel ch=notices(c).getNotificationChannel(CHANNEL);
        return ch==null?0:ch.getImportance();
    }
    static JSONObject status(Context c) {
        return Book.obj("post",notices(c).areNotificationsEnabled(),"exact",exact(c),"full",full(c),
                "volume",c.getSystemService(AudioManager.class).getStreamVolume(AudioManager.STREAM_ALARM),
                "channel",importance(c)>0,"high",importance(c)>=NotificationManager.IMPORTANCE_HIGH);
    }
    static void init(Context c) {
        NotificationManager n=notices(c);
        NotificationChannel ch=new NotificationChannel(CHANNEL,"服药闹钟",NotificationManager.IMPORTANCE_HIGH);
        ch.setSound(null,null);ch.setShowBadge(false);
        ch.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
        n.createNotificationChannel(ch);
        n.createNotificationChannel(new NotificationChannel(BACKUP,"未响铃提示",NotificationManager.IMPORTANCE_DEFAULT));
        retireLegacy(c.createDeviceProtectedStorageContext());
    }
    // Only retire the previous release's alarm identities. Do not interpret them as medication.
    static void retireLegacy(Context c) {
        SharedPreferences s=c.getSharedPreferences("medication_2",0);
        if(s.getBoolean("legacyRetired",false))return;
        NotificationManager n=notices(c);
        String old=c.getSharedPreferences("zhishi_v1",0).getString("book",null);
        if(old!=null) {
            List<Integer> ids=new ArrayList<>(Arrays.asList(-2,0));
            try {
                JSONArray tasks=new JSONObject(old).optJSONArray("tasks");
                if(tasks!=null)for(int i=0;i<tasks.length();i++)ids.add(tasks.getJSONObject(i).getInt("id"));
            } catch(JSONException ignored) {}
            for(int id:ids) {
                for(int i=0;i<2;i++) {
                    PendingIntent op=PendingIntent.getBroadcast(c,id*2+i,new Intent(c,Receiver.class).setAction(OLD),
                            PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_NO_CREATE);
                    if(op!=null){manager(c).cancel(op);op.cancel();}
                }
                n.cancel(id+5000);
            }
            n.cancel(310);
        }
        if(n.getNotificationChannel("morning")!=null)n.deleteNotificationChannel("morning");
        if(n.getNotificationChannel("habits")!=null)n.deleteNotificationChannel("habits");
        s.edit().putBoolean("legacyRetired",true).apply();
    }
    static PendingIntent home(Context c) {
        return PendingIntent.getActivity(c,102,new Intent(c,HomeActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP),FLAGS);
    }
    static boolean set(Book b,long stamp) {
        Context c=b.c;
        PendingIntent timer=PendingIntent.getBroadcast(c,101,new Intent(c,Receiver.class).setAction(FIRE),FLAGS);
        try {
            if(stamp==0){manager(c).cancel(timer);return true;}
            if(!exact(c))return false;
            manager(c).setAlarmClock(new AlarmManager.AlarmClockInfo(stamp,home(c)),timer);
            return true;
        } catch(RuntimeException ex){return false;}
    }
    /** A single system alarm wakes all simultaneous slots. Each has its own confirmation and snooze. */
    static void sync(Book b,boolean force) {
        long now=System.currentTimeMillis();
        ZoneId z=ZoneId.systemDefault();
        List<String> due=b.way.collect(now,z);
        long next=b.way.upcoming(now,z);
        if(force||!b.scheduled||next!=b.armed||!due.isEmpty()||!exact(b.c)) {
            b.scheduled=set(b,next);
            b.armed=b.scheduled?next:0;
        }
        b.save();
        if(!due.isEmpty()) {
            Intent i=new Intent(b.c,RingService.class).setAction(RingService.PLAY)
                    .putStringArrayListExtra("keys",new ArrayList<>(due));
            try {b.c.startForegroundService(i);}
            catch(RuntimeException e){fallback(b.c);}
        }
        HomeActivity.refreshIfVisible();
    }
    static void fallback(Context c) {
        Notification n=new Notification.Builder(c,BACKUP).setSmallIcon(R.drawable.bell)
            .setCategory(Notification.CATEGORY_ALARM).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentTitle(c.getString(R.string.reminder_title)).setContentText("无法持续响铃，请打开应用核对提醒。")
            .setContentIntent(home(c)).setAutoCancel(true).build();
        try {notices(c).notify(MISSED,n);} catch(SecurityException ignored){}
    }
}
