package cn.solenya.zhishi;

import android.content.*;

public final class Receiver extends BroadcastReceiver {
    public void onReceive(Context c,Intent i) {
        if(Alarms.OLD.equals(i.getAction()))return;
        Book b=Book.get(c);
        Alarms.sync(b,true);
    }
}
