package cn.solenya.zhishi;
public final class App extends android.app.Application {
    public void onCreate() {
        super.onCreate();
        Alarms.init(this);
    }
}
