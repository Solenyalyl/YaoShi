package cn.solenya.zhishi;

import android.Manifest;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.media.*;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import android.view.*;
import android.webkit.*;
import android.widget.*;
import java.lang.ref.WeakReference;
import java.time.*;
import java.util.*;
import org.json.*;
import static cn.solenya.zhishi.Way.*;

public final class HomeActivity extends Activity {
    private static WeakReference<HomeActivity> live=new WeakReference<>(null);
    private static final String ROOT="file:///android_asset/";
    private static final Set<String> ASSETS=new HashSet<>(Arrays.asList("index.html","ui.css","ui.js"));
    private Book b;
    private WebView web;
    private FrameLayout holder;
    private boolean ready,visible;
    private JSONArray review=new JSONArray();
    private JSONObject pending;
    
    private final Handler main=new Handler(Looper.getMainLooper());
    private final Runnable refresh=()->send("",false);

    static void refreshIfVisible() {
        HomeActivity a=live.get();
        if(a!=null && a.visible) {
            a.main.removeCallbacks(a.refresh);a.main.post(a.refresh);
        }
    }
    static void onAlarm() {
        HomeActivity a=live.get();
        if(a!=null && a.visible) {

            a.startActivity(RingService.screen(a));
        }
    }

    @android.annotation.SuppressLint("SetJavaScriptEnabled")
    public void onCreate(Bundle saved) {
        super.onCreate(saved);
        b=Book.get(this);live=new WeakReference<>(this);route(getIntent());
        holder=new FrameLayout(this);
        if(Build.VERSION.SDK_INT>=35) holder.setOnApplyWindowInsetsListener((v,wi)->{
            Insets x=wi.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout()|WindowInsets.Type.ime());
            v.setPadding(x.left,x.top,x.right,x.bottom);return WindowInsets.CONSUMED;
        });
        holder.setBackgroundColor(0xfff5f8fc);
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR|View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
        web=new WebView(this);
        holder.addView(web,-1,-1);setContentView(holder);
        web.setBackgroundColor(Color.TRANSPARENT);web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        WebSettings options=web.getSettings();
        options.setJavaScriptEnabled(true);options.setAllowContentAccess(false);options.setAllowFileAccess(false);
        options.setBlockNetworkLoads(true);options.setAllowFileAccessFromFileURLs(false);
        options.setAllowUniversalAccessFromFileURLs(false);options.setDomStorageEnabled(false);
        options.setSupportMultipleWindows(false);options.setGeolocationEnabled(false);
        web.setWebViewClient(new WebViewClient(){
            public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){return true;}
            public WebResourceResponse shouldInterceptRequest(WebView w,WebResourceRequest r) {
                String u=r.getUrl().toString();
                if(u.startsWith(ROOT)&&ASSETS.contains(u.substring(ROOT.length()))) return null;
                return new WebResourceResponse("text/plain","UTF-8",null);
            }
            public void onPageFinished(WebView w,String url) {
                if(url.equals(ROOT+"index.html")) {ready=true;send("",false);}
            }
        });
        web.addJavascriptInterface(new Commands(),"Medication");
        web.loadUrl(ROOT+"index.html");
    }
    private void route(Intent in) {
        if(!"cn.solenya.zhishi.REVIEW".equals(in.getAction()))return;
        ArrayList<String> keys=in.getStringArrayListExtra("review");
        if(keys!=null)for(String k:keys)if(b.way.records.containsKey(k))review.put(k);
        in.removeExtra("review");
    }
    protected void onNewIntent(Intent i) {super.onNewIntent(i);setIntent(i);route(i);send("",false);}
    protected void onResume() {
        super.onResume();visible=true;web.onResume();
        Alarms.sync(b,true);main.removeCallbacks(refresh);send("",false);
    }
    protected void onPause() {visible=false;web.onPause();super.onPause();}
    protected void onDestroy() {
        if(live.get()==this) live.clear();
        main.removeCallbacksAndMessages(null);ready=false;
        holder.removeView(web);web.removeJavascriptInterface("Medication");web.destroy();super.onDestroy();
    }
    public void onBackPressed() {
        if(!ready) {super.onBackPressed();return;}
        web.evaluateJavascript("window.goBack && window.goBack()",v->{if(!"true".equals(v)) moveTaskToBack(true);});
    }
    private void send(String message,boolean close) {
        if(!ready||isFinishing()||isDestroyed()) return;

        JSONObject event=Book.obj("message",message,"close",close,"review",review);
        review=new JSONArray();
        web.evaluateJavascript("window.receive("+b.snapshot()+","+event+")",null);
    }
    public final class Commands {
        @JavascriptInterface public void post(String json) {
            if(json==null||json.length()>8192) return;
            main.post(()->{
                if(!ready||isFinishing()||isDestroyed()) return;
                try {command(new JSONObject(json));}
                catch(Exception ex) {
                    send("操作未完成，请检查设置",false);
                }
            });
        }
    }
    private void settings(String page) {
        Uri uri=Uri.parse("package:"+getPackageName());
        Intent i=new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,uri);
        if(page.equals("post")) {
            if(Build.VERSION.SDK_INT>=33&&!b.asked&&checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED) {
                b.asked=true;b.save();requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},42);return;
            }
            i=new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,getPackageName());
        } else if(page.equals("exact")&&Build.VERSION.SDK_INT>=31) i=new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,uri);
        else if(page.equals("full")&&Build.VERSION.SDK_INT>=34) i=new Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,uri);
        else if(page.equals("audio")) i=new Intent(Settings.ACTION_SOUND_SETTINGS);
        else if(page.equals("channel")) i=new Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE,getPackageName()).putExtra(Settings.EXTRA_CHANNEL_ID,Alarms.CHANNEL);
        try {startActivity(i);} catch(ActivityNotFoundException e) {
            try { startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,uri)); }
            catch(RuntimeException fail) {send(getString(R.string.open_permissions,getString(R.string.app_name)),false);}
        }
    }
    private boolean allowed(JSONObject q) {
        if(!Alarms.notices(this).areNotificationsEnabled()){
            if(Build.VERSION.SDK_INT>=33&&!b.asked){pending=q;settings("post");return false;}
            prompt("post","通知权限","请允许通知，以便在锁屏和通知栏查看提醒。返回后请重新保存。");return false;
        }
        if(!Alarms.exact(this)){
            prompt("exact","精确闹钟","请开启「闹钟和提醒」，返回后重新保存。");return false;
        }
        if(Alarms.importance(this)<=0){
            prompt("channel","响铃通知已关闭","请开启服药闹钟的通知，返回后重新保存。");return false;
        }
        return true;
    }
    private void prompt(String key,String title,String text) {
        new AlertDialog.Builder(this).setTitle(title).setMessage(text).setPositiveButton("去设置",(d,w)->settings(key))
            .setNegativeButton("暂不开启",null).show();
    }
    public void onRequestPermissionsResult(int request,String[] p,int[] results) {
        super.onRequestPermissionsResult(request,p,results);
        if(request!=42) return;
        JSONObject task=pending;pending=null;
        if(results.length>0&&results[0]==PackageManager.PERMISSION_GRANTED) {
            if(task!=null) command(task);else send("通知已开启",false);
        } else send("通知未开启，暂时无法启用提醒",false);
    }
    private int quantity(JSONObject q) {
        String value=q.optString("quantity","");
        return value.matches("[0-9]{1,4}")?Integer.parseInt(value):-1;
    }
    // Board edits never change a plan's time, the alarm queue or a confirmation.
    private void board(JSONObject q,Plan p,String op){
        Way w=b.way;
        int version=q.optInt("version",-1);
        if("addBoard".equals(op)){
            String name=q.optString("name","").trim();int amount=quantity(q);
            if(name.isEmpty()||name.length()>60){send("请填写药名",false);return;}
            for(Plan other:w.plans.values())if(other.name.equalsIgnoreCase(name)){
                send("此药已在列表中，请直接设置它的药板",false);return;
            }
            p=new Plan();p.enabled=false;p.name=name;
            if(amount<1||!p.box.resize(0,amount,true)){send("请输入 1 至 9999 之间的整数",false);return;}
            p.id=w.serial++;w.plans.put(p.id,p);
        }else if(p==null||version!=p.box.revision()){
            send("药板已更新，请重新选择",true);return;
        }else if("markPill".equals(op)){
            if(!(q.opt("crossed") instanceof Boolean)||!p.box.mark(version,q.optInt("number",0),q.optBoolean("crossed"))){
                send("请重新选择药片",false);return;
            }
            b.save();send("",false);return;
        }else if("removeBoard".equals(op)){
            if(p.times.isEmpty())w.plans.remove(p.id);
            else p.box.resize(version,0,true);
            b.save();send("已移除药板",true);return;
        }else{
            int amount=quantity(q);
            if(amount<1||!p.box.resize(version,amount,"replaceBoard".equals(op))){
                send("总颗数需在 1 至 9999 之间",false);return;
            }
        }
        b.save();send("已保存，还剩 "+p.box.left()+" 颗",true);
    }
    private void command(JSONObject q) {
        String op=q.optString("op");
        int id=q.optInt("id",-1);
        if("settings".equals(op)){settings(q.optString("page"));return;}
        if("ring".equals(op)){if(RingService.current!=null)startActivity(RingService.screen(this));return;}
        if("clock".equals(op)){
            LocalTime time=LocalTime.now().plusMinutes(1);
            int m=q.optInt("minute",-1);if(m<0||m>=1440)m=time.getHour()*60+time.getMinute();
            new TimePickerDialog(this,(v,h,min)->{if(ready)web.evaluateJavascript("window.setTime("+(h*60+min)+")",null);},m/60,m%60,true).show();return;
        }
        if("calendar".equals(op)){
            LocalDate d=LocalDate.now();
            try{d=LocalDate.parse(q.optString("date"));}catch(Exception ignored){}
            DatePickerDialog picker=new DatePickerDialog(this,(v,y,m,day)->{
                String date=LocalDate.of(y,m+1,day).toString();
                if(ready)web.evaluateJavascript("window.setDate('"+date+"')",null);
            },d.getYear(),d.getMonthValue()-1,d.getDayOfMonth());
            picker.getDatePicker().setMinDate(LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli());
            picker.show();return;
        }
        if("refresh".equals(op)){Alarms.sync(b,false);return;}
        Way w=b.way;
        long now=System.currentTimeMillis();ZoneId z=ZoneId.systemDefault();
        Plan current=w.plans.get(id);Dose d=w.records.get(q.optString("key",""));
        String msg="";boolean close=true;
        switch(op) {
            case "addBoard":case "markPill":case "extendBoard":case "replaceBoard":case "removeBoard":
                board(q,current,op);return;
            case "test":
                if(!allowed(q))return;
                w.testAt=now+10_000L;msg="10 秒后试响";break;
            case "cancelTest":
                w.testAt=0;msg="试响已取消";break;
            case "save":{
                if(id!=-1&&current==null){send("记录已变动，请重新打开",true);return;}
                Plan p=new Plan();p.id=id==-1?w.serial:id;
                if(current!=null)p.box=current.box;
                if(p.box.size()==0&&q.has("quantity")){
                    int amount=quantity(q);
                    if(amount<1){send("药板颗数请填 1 至 9999 的整数，或留空",false);return;}
                    p.box=new PillBox();
                    if(current!=null)p.box.restore("",current.box.revision());
                    p.box.resize(p.box.revision(),amount,true);
                }
                p.name=q.optString("name","").trim();p.note=q.optString("note","").trim();
                if(p.name.isEmpty()||p.name.length()>60||p.note.length()>120){send("请检查药名和备注",false);return;}
                p.days=q.optInt("days",-1);
                if(p.days<0||p.days>127){send("请选择提醒日期",false);return;}
                if(p.days==0) {
                    try{p.date=LocalDate.parse(q.optString("date")).toString();}
                    catch(Exception e){send("请指定日期",false);return;}
                }
                JSONArray list=q.optJSONArray("times");
                if(list==null||list.length()==0){send("请至少选择一个时间",false);return;}
                for(int i=0;i<list.length();i++){
                    int m=list.optInt(i,-1);
                    if(m<0||m>=1440||!p.times.add(m)){send("请检查提醒时间是否重复",false);return;}
                }
                p.enabled=q.optBoolean("enabled",true);p.from=now;
                if(p.days==0&&p.enabled){
                    for(int m:p.times)if(at(LocalDate.parse(p.date),m,z)<=now&&!w.records.containsKey(key(p.id,LocalDate.parse(p.date),m))){
                        send("新增的时间已过，请选择将来的时间",false);return;
                    }
                    if(w.next(p,now,z)==0){send("请选择至少一个将来的时间",false);return;}
                }
                for(Plan other:w.plans.values())if(p.overlaps(other)){send("已有同名药品在该时间提醒，请修改原计划",false);return;}
                if(p.enabled&&!allowed(q))return;
                if(id==-1)w.serial++;
                if(current!=null)w.cancelPending(id);
                w.plans.put(p.id,p);
                msg=p.enabled?"已保存提醒":"已保存，提醒已暂停";
                break;
            }
            case "enable":{
                if(current==null)return;
                boolean enabled=q.optBoolean("enabled");
                if(enabled&&!allowed(q))return;
                current.enabled=enabled;current.from=now;
                if(enabled){
                    if(w.next(current,now,z)==0){
                        current.enabled=false;send("该日期已过，请编辑计划并选择新的时间",false);return;
                    }
                    for(Plan other:w.plans.values())if(current.overlaps(other)){
                        current.enabled=false;send("同名药品在此时已有提醒",false);return;
                    }
                }else w.cancelPending(id);
                msg=enabled?"已开启提醒":"已暂停提醒";break;
            }
            case "delete":
                w.cancelPending(id);w.plans.remove(id);msg="已删除计划，原有记录保留";break;
            case "confirm":
                if(d==null||!d.confirm(now)){send("该提醒已记录或尚未到时间",true);return;}
                msg="已记录服药时间";break;
            case "undo":
                if(d!=null&&d.undo())msg="已撤销，恢复为未确认";break;
            case "later":
                if(d==null||d.recorded!=0||!w.plans.containsKey(d.plan))return;
                if(!allowed(q))return;
                if(!d.defer(now)){send("此提醒尚未到时间",false);return;}
                msg="10 分钟后再次提醒";break;
            case "cancelLater":
                if(d!=null)d.snooze=0;msg="已取消稍后提醒";break;
            default:return;
        }
        Alarms.sync(b,true);main.removeCallbacks(refresh);
        if(!b.scheduled){
            if("test".equals(op))w.testAt=0;
            if("later".equals(op)&&d!=null)d.snooze=0;
            b.save();
            msg="下一次闹钟未排入系统，请检查权限";
        }
        send(msg,close);
    }
}
