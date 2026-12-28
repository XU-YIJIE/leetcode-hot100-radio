package cn.xuyijie.hot100radio;

import android.app.*;
import android.content.*;
import android.graphics.*;
import android.graphics.drawable.*;
import android.media.AudioManager;
import android.net.Uri;
import android.os.*;
import android.view.*;
import android.view.inputmethod.InputMethodManager;
import android.widget.*;
import android.window.OnBackInvokedDispatcher;
import static cn.xuyijie.hot100radio.Views.*;
import static cn.xuyijie.hot100radio.Listening.*;

public final class MainActivity extends Activity {
    Views v;
    RadioService radio;
    Listening state;
    private RadioService.Listener observer;
    private boolean bound;
    LinearLayout root;
    private FrameLayout content;
    Library library;
    PlayerPage player;
    private boolean wide, browsing;
    private int lastWidth,lastHeight,restoreCode=-1,restoreSolution=-1;
    private final ServiceConnection connection=new ServiceConnection(){
        @Override public void onServiceConnected(ComponentName name,IBinder binder){
            radio=((RadioService.LocalBinder)binder).radio();
            state=radio.state;
            if(state==null){problem();return;}
            // 播放前转屏会重建绑定服务。只恢复原题的阅读状态，不改变播放位置。
            if(!radio.playing && state.current==restoreSolution)state.revealed=true;
            restoreSolution=-1;
            observer=MainActivity.this::render;
            radio.listener=observer;
            layoutIfNeeded();
        }
        @Override public void onServiceDisconnected(ComponentName name) {radio=null;state=null;problem();}
    };
    private void problem(){
        TextView message=v.label("题库加载失败，请重新打开应用。",16,INK,false);
        content.removeAllViews();
        content.addView(message);
    }
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        v=new Views(this);
        setVolumeControlStream(AudioManager.STREAM_MUSIC);
        if(Build.VERSION.SDK_INT>=30)getWindow().setDecorFitsSystemWindows(false);
        else getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN|
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE|View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR|
                View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
        root=v.column();
        root.setBackgroundColor(WHITE);
        content=new FrameLayout(this);
        v.put(root,content,MATCH,0,1);
        content.addView(v.label("正在打开题库…",15,SUB,false));
        root.setOnApplyWindowInsetsListener((view,insets)->{
            int top,bottom,left,right;
            if(Build.VERSION.SDK_INT>=30){
                Insets bars=insets.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout()|
                    WindowInsets.Type.ime());
                top=bars.top;bottom=bars.bottom;left=bars.left;right=bars.right;
            }else{
                top=insets.getSystemWindowInsetTop();bottom=insets.getSystemWindowInsetBottom();
                left=insets.getSystemWindowInsetLeft();right=insets.getSystemWindowInsetRight();
            }
            root.setBackground(new LayerDrawable(new Drawable[]{new ColorDrawable(0xfff1f4ff),
                new InsetDrawable(new ColorDrawable(WHITE),0,top,0,0)}));
            view.setPadding(left,top,right,bottom);
            return insets;
        });
        content.addOnLayoutChangeListener((view,l,t,r,b,oldL,oldT,oldR,oldB)->layoutIfNeeded());
        setContentView(root);
        if(saved!=null){
            browsing=saved.getBoolean("library");
            restoreCode=saved.getInt("codeQuestion",-1);
            restoreSolution=saved.getInt("solutionQuestion",restoreCode);
        }
        if(Build.VERSION.SDK_INT>=33)registerBack();
        bound=bindService(new Intent(this,RadioService.class),connection,BIND_AUTO_CREATE);
        if(!bound)problem();
    }
    @android.annotation.TargetApi(33)
    private void registerBack(){
        getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
            OnBackInvokedDispatcher.PRIORITY_DEFAULT,this::backAction);
    }
    @Override public void onBackPressed(){backAction();}
    private void backAction(){
        if(!wide && browsing){closeLibrary();return;}
        if(library!=null && library.search.hasFocus()){hideKeyboard();return;}
        moveTaskToBack(true);
    }
    @Override protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        out.putBoolean("library",browsing);
        if(player!=null && player.state.revealed){
            out.putInt("solutionQuestion",player.state.current);
            if(player.code.isOpen())out.putInt("codeQuestion",player.state.current);
        }
    }
    private void layoutIfNeeded(){
        if(state==null || content.getWidth()==0 || content.getHeight()==0)return;
        int w=Math.round(content.getWidth()/v.d);
        int h=Math.round(content.getHeight()/v.d);
        if(player!=null && w==lastWidth && (h==lastHeight || library.search.hasFocus()))return;
        lastWidth=w;
        lastHeight=h;
        wide=w>=640 && h>=460;
        if(wide)browsing=false;
        // 折叠、旋转或调整窗口后，继续显示同一题的代码。
        if(player!=null && player.code.isOpen())restoreCode=player.state.current;
        content.removeAllViews();
        int rail=wide?clamp(Math.round(w*.335f),238,295):0;
        library=new Library(this,wide,h<430 && w>=550);
        player=new PlayerPage(this,w-rail,h,wide);
        if(wide){
            LinearLayout both=v.row();
            v.put(both,library.view,rail,MATCH);
            View divider=new View(this);
            divider.setBackgroundColor(RULE);
            both.addView(divider,new LinearLayout.LayoutParams(1,MATCH));
            v.put(both,player.page,0,MATCH,1);
            content.addView(both);
        }else{
            content.addView(player.page);
            content.addView(library.view);
            library.view.setVisibility(browsing?View.VISIBLE:View.GONE);
            player.page.setVisibility(browsing?View.GONE:View.VISIBLE);
        }
        render(true);
        if(restoreCode==state.current && state.revealed)player.showSolutionCode();
        restoreCode=-1;
        library.locate();
    }
    private void render(boolean full){
        if(player==null || radio==null)return;
        player.update(full);
        if(full)library.update();
    }
    void openLibrary(boolean find){
        if(!wide){
            browsing=true;
            player.page.setVisibility(View.GONE);
            library.view.setVisibility(View.VISIBLE);
        }
        if(find)library.find();
        else if(library.search.length()==0 && library.filter==0)library.locate();
    }
    void hideKeyboard(){
        getSystemService(InputMethodManager.class).hideSoftInputFromWindow(content.getWindowToken(),0);
        if(library!=null)library.search.clearFocus();
    }
    void closeLibrary(){
        hideKeyboard();
        if(!wide){
            browsing=false;
            library.view.setVisibility(View.GONE);
            player.page.setVisibility(View.VISIBLE);
        }
    }
    void select(int id,boolean answer){
        closeLibrary();
        radio.select(id,answer);
    }
    void web(Catalog.Question q){
        try {startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse(q.link)));}
        catch(ActivityNotFoundException e){Toast.makeText(this,"没有可用的浏览器",Toast.LENGTH_SHORT).show();}
    }
    void choices(String title,String[] values,int selected,java.util.function.IntConsumer changed) {
        new AlertDialog.Builder(this).setTitle(title).setSingleChoiceItems(values,selected,
            (dialog,index)->{dialog.dismiss();changed.accept(index);}).setNegativeButton("取消",null).show();
    }
    @Override public boolean onKeyDown(int code,KeyEvent event){
        if(radio!=null && library!=null && !library.search.hasFocus() && event.getRepeatCount()==0){
            if(event.isMetaPressed() || event.isCtrlPressed()){
                switch(code){
                    case KeyEvent.KEYCODE_LEFT_BRACKET:radio.back();return true;
                    case KeyEvent.KEYCODE_RIGHT_BRACKET:radio.next();return true;
                    case KeyEvent.KEYCODE_R:radio.replay();return true;
                    case KeyEvent.KEYCODE_J:radio.answer();return true;
                    case KeyEvent.KEYCODE_D:radio.favorite(state.current);return true;
                    case KeyEvent.KEYCODE_F:openLibrary(true);return true;
                    case KeyEvent.KEYCODE_L:openLibrary(false);library.locate();return true;
                }
            }else if(event.hasNoModifiers()){
                switch(code){
                    case KeyEvent.KEYCODE_SPACE:radio.toggle();return true;
                    case KeyEvent.KEYCODE_DPAD_LEFT:radio.move(-10000);return true;
                    case KeyEvent.KEYCODE_DPAD_RIGHT:radio.move(10000);return true;
                }
            }
        }
        return super.onKeyDown(code,event);
    }
    @Override protected void onStop(){
        if(state!=null)state.save();
        super.onStop();
    }
    @Override protected void onDestroy(){
        if(radio!=null && radio.listener==observer)radio.listener=null;
        if(bound)unbindService(connection);
        super.onDestroy();
    }
}
