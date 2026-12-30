package cn.solenya.zhishi;

import android.app.*;
import android.content.*;
import android.media.*;
import android.os.*;
import android.widget.Toast;
import java.util.*;

public final class RingService extends Service {
    static final String PLAY="medication.ring";
    static final int ID=415;
    static RingService current;
    private final Handler handler=new Handler(Looper.getMainLooper());
    final Set<String> keys=new LinkedHashSet<>();
    private Book b;
    private MediaPlayer sound;
    private PowerManager.WakeLock awake;
    private Vibrator vibrator;
    private AudioFocusRequest focus;
    private long token;
    private static final AudioAttributes ATTRS=new AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build();

    public IBinder onBind(Intent i){return null;}
    public void onCreate(){super.onCreate();b=Book.get(this);}
    static Intent screen(Context c) {
        return new Intent(c,RingActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|
            Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP|Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS);
    }
    PendingIntent button(String act) {
        Intent i=new Intent(this,RingService.class).setAction(act).putExtra("generation",token);
        return PendingIntent.getService(this,409,i,Alarms.FLAGS);
    }
    boolean test(){return keys.size()==1&&keys.contains("test");}
    String summary() {
        if(test())return "这是一次试响，不会保存服药记录。";
        int count=keys.size()-(keys.contains("test")?1:0);
        return count+" 项服药提醒待核对，关铃不会记为已服。";
    }
    Notification notification() {
        PendingIntent show=PendingIntent.getActivity(this,407,screen(this),Alarms.FLAGS);
        Notification.Builder n=new Notification.Builder(this,Alarms.CHANNEL)
            .setSmallIcon(R.drawable.bell).setColor(0xff1867da)
            .setContentTitle(test()?"闹钟试响":getString(R.string.reminder_title)).setContentText(summary()).setContentIntent(show)
            .setCategory(Notification.CATEGORY_ALARM).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setOngoing(true).setAutoCancel(false).setOnlyAlertOnce(true)
            .addAction(new Notification.Action.Builder(null,"停止响铃",button("stop")).build());
        if(!test())n.addAction(new Notification.Action.Builder(null,"10 分钟后提醒",button("later")).build());
        if(Alarms.full(this))n.setFullScreenIntent(show,true);
        if(Build.VERSION.SDK_INT>=31)n.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE);
        return n.build();
    }
    public int onStartCommand(Intent i,int flags,int startId) {
        if(i==null){stopSelf();return START_NOT_STICKY;}
        if(PLAY.equals(i.getAction())) {
            boolean first=keys.isEmpty();
            List<String> arriving=i.getStringArrayListExtra("keys");
            if(arriving!=null)for(String key:arriving){
                Way.Dose d=b.way.records.get(key);
                if("test".equals(key)||(d!=null&&d.recorded==0&&d.snooze==0))keys.add(key);
            }
            token=SystemClock.elapsedRealtimeNanos();current=this;
            try {startForeground(ID,notification());}
            catch(RuntimeException e){Alarms.fallback(this);finishAlarm();return START_NOT_STICKY;}
            if(keys.isEmpty()){finishAlarm();return START_NOT_STICKY;}
            if(first){
                awake=getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK,"medication:ring");
                awake.acquire(190000L);play();
                handler.postDelayed(this::finishAlarm,180000L);
            }
            RingActivity.sync();HomeActivity.onAlarm();
        } else if(keys.isEmpty())stopSelf();
        else if(i.getLongExtra("generation",-1)==token)act(i.getAction());
        return START_NOT_STICKY;
    }
    void act(String action) {
        if(current!=this)return;
        if("later".equals(action)&&!test()) {
            long now=System.currentTimeMillis();
            for(String key:keys){
                Way.Dose d=b.way.records.get(key);
                if(d!=null)d.defer(now);
            }
            Alarms.sync(b,true);
            if(!b.scheduled){
                for(String key:keys){
                    Way.Dose d=b.way.records.get(key);if(d!=null)d.snooze=0;
                }
                Alarms.sync(b,true);
                Toast.makeText(this,"未能设置稍后提醒，请检查闹钟权限",Toast.LENGTH_LONG).show();return;
            }
            Toast.makeText(this,"10 分钟后再次提醒",Toast.LENGTH_SHORT).show();
        }
        finishAlarm();
    }
    void finishAlarm(){clean();stopForeground(STOP_FOREGROUND_REMOVE);stopSelf();}
    private void play() {
        try {
            focus=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(ATTRS).setOnAudioFocusChangeListener(change->{}).build();
            getSystemService(AudioManager.class).requestAudioFocus(focus);
        }catch(RuntimeException ignored){}
        try {
            android.net.Uri uri=RingtoneManager.getActualDefaultRingtoneUri(this,RingtoneManager.TYPE_ALARM);
            if(uri!=null)sound=MediaPlayer.create(this,uri,null,ATTRS,AudioManager.AUDIO_SESSION_ID_GENERATE);
            if(sound!=null){sound.setLooping(true);sound.start();}
        }catch(Exception e){if(sound!=null)sound.release();sound=null;}
        if(sound==null)try{
            sound=MediaPlayer.create(this,R.raw.bell,ATTRS,AudioManager.AUDIO_SESSION_ID_GENERATE);
            if(sound!=null){sound.setLooping(true);sound.start();}
        }catch(RuntimeException ignored){}
        try{
            vibrator=getSystemService(Vibrator.class);
            if(vibrator!=null&&vibrator.hasVibrator())
                vibrator.vibrate(VibrationEffect.createWaveform(new long[]{0,450,180,350,1800},0),ATTRS);
        }catch(RuntimeException ignored){}
    }
    private void clean() {
        handler.removeCallbacksAndMessages(null);
        if(sound!=null){sound.release();sound=null;}
        if(vibrator!=null){vibrator.cancel();vibrator=null;}
        if(awake!=null&&awake.isHeld())awake.release();
        if(focus!=null){getSystemService(AudioManager.class).abandonAudioFocusRequest(focus);focus=null;}
        if(current==this){current=null;keys.clear();RingActivity.sync();HomeActivity.refreshIfVisible();}
    }
    public void onDestroy(){clean();super.onDestroy();}
}
