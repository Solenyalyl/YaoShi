package cn.solenya.zhishi;

import android.app.*;
import android.content.*;
import android.graphics.*;
import android.graphics.drawable.*;
import android.os.*;
import android.view.*;
import android.widget.*;
import java.lang.ref.WeakReference;
import java.util.*;

public final class RingActivity extends Activity {
    private static WeakReference<RingActivity> live=new WeakReference<>(null);
    private TextView title,detail;
    private Button view,later;
    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    static void sync(){
        RingActivity a=live.get();if(a!=null&&!a.isFinishing())a.update();
    }
    private boolean locked(){
        KeyguardManager km=getSystemService(KeyguardManager.class);
        return km.isKeyguardLocked()||km.isDeviceLocked();
    }
    private void update(){
        RingService r=RingService.current;
        if(r==null){finishAndRemoveTask();return;}
        if(title==null)return;
        boolean test=r.test();
        title.setText(test?"闹钟试响":getString(R.string.ring_title,getString(R.string.app_name)));
        String message=r.summary();
        if(!test&&!locked()){
            List<String> labels=new ArrayList<>();Book b=Book.get(this);
            for(String key:r.keys){
                Way.Dose d=b.way.records.get(key);
                if(d!=null)labels.add(Way.hm(d.minute)+"   "+d.name+(d.note.isEmpty()?"":"  ·  "+d.note));
            }
            message=String.join("\n",labels)+"\n关铃不会记为已服。";
        }
        detail.setText(message);
        view.setText(locked()?"解锁后核对":"查看并记录");
        view.setVisibility(test?View.GONE:View.VISIBLE);
        later.setVisibility(test?View.GONE:View.VISIBLE);
    }
    private void openPlan(){
        RingService r=RingService.current;if(r==null)return;
        ArrayList<String> ids=new ArrayList<>(r.keys);
        Intent i=new Intent(this,HomeActivity.class).setAction("cn.solenya.zhishi.REVIEW")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putStringArrayListExtra("review",ids);
        startActivity(i);r.act("stop");
    }
    private void review(){
        if(!locked()){openPlan();return;}
        getSystemService(KeyguardManager.class).requestDismissKeyguard(this,new KeyguardManager.KeyguardDismissCallback(){
            public void onDismissSucceeded(){if(!isFinishing())openPlan();}
            public void onDismissError(){Toast.makeText(RingActivity.this,getString(R.string.open_after_unlock,getString(R.string.app_name)),Toast.LENGTH_SHORT).show();}
        });
    }
    TextView text(LinearLayout box,int size,int color){
        TextView t=new TextView(this);t.setTextSize(size);t.setTextColor(color);
        t.setGravity(Gravity.CENTER);t.setPadding(0,dp(10),0,dp(8));box.addView(t,-1,-2);return t;
    }
    Button button(LinearLayout box,String label,int color,int fg,View.OnClickListener action) {
        Button v=new Button(this);
        GradientDrawable bg=new GradientDrawable();bg.setCornerRadius(dp(18));bg.setColor(color);
        v.setBackground(new RippleDrawable(android.content.res.ColorStateList.valueOf(0x303f8dee),bg,null));
        v.setText(label);v.setTextSize(18);v.setTextColor(fg);v.setOnClickListener(action);
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,dp(60));p.topMargin=dp(12);box.addView(v,p);
        return v;
    }
    public void onCreate(Bundle saved){
        super.onCreate(saved);
        if(RingService.current==null){finishAndRemoveTask();return;}
        live=new WeakReference<>(this);
        if(Build.VERSION.SDK_INT>=27){setShowWhenLocked(true);setTurnScreenOn(true);}
        else getWindow().addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED|WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON|WindowManager.LayoutParams.FLAG_SECURE);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.setFitsSystemWindows(true);
        LinearLayout box=new LinearLayout(this);box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);box.setPadding(dp(25),dp(32),dp(25),dp(32));scroll.addView(box,-1,-2);
        ImageView logo=new ImageView(this);logo.setImageResource(R.mipmap.launcher);box.addView(logo,dp(84),dp(84));
        title=text(box,23,0xff155dcc);title.setTypeface(Typeface.DEFAULT_BOLD);
        TextClock clock=new TextClock(this);clock.setFormat12Hour("HH:mm");clock.setFormat24Hour("HH:mm");
        clock.setTextSize(58);clock.setTextColor(0xff142c4a);clock.setGravity(Gravity.CENTER);box.addView(clock,-1,-2);
        detail=text(box,17,0xff4b617d);detail.setLineSpacing(dp(6),1);detail.setPadding(0,dp(10),0,dp(32));
        view=button(box,"查看并记录",0xff155fda,Color.WHITE,v->review());
        later=button(box,"10 分钟后再提醒",0xffe2edff,0xff145bcf,v->act("later"));
        button(box,"停止响铃",Color.WHITE,0xff22405c,v->act("stop"));
        setContentView(scroll);update();
    }
    private void act(String op){if(RingService.current!=null)RingService.current.act(op);}
    protected void onResume(){super.onResume();update();}
    protected void onPause(){if(detail!=null)detail.setText(R.string.reminder_title);super.onPause();}
    public void onWindowFocusChanged(boolean focus){super.onWindowFocusChanged(focus);if(focus)update();}
    public void onBackPressed(){moveTaskToBack(true);}
    protected void onDestroy(){if(live.get()==this)live.clear();super.onDestroy();}
}
