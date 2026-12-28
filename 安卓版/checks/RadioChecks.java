package cn.xuyijie.hot100radio;

import android.app.*;
import android.graphics.*;
import android.os.*;
import android.content.*;
import android.content.res.AssetFileDescriptor;
import android.media.MediaMetadataRetriever;
import android.util.Base64;
import android.view.*;
import android.widget.*;
import java.io.ByteArrayOutputStream;
import java.util.HashSet;
import static cn.xuyijie.hot100radio.Listening.*;

/** 仅用于独立的自检包。只抓取自己绘制的视图，全部截图通过测试输出返回。 */
public final class RadioChecks extends Instrumentation {
    private MainActivity a;
    private RadioService r;
    private Listening s;
    private Bundle options;
    private volatile Throwable error;
    private Bitmap image;
    @Override public void onCreate(Bundle args){options=args;start();}
    private void result(String msg){
        Bundle b=new Bundle();b.putString("radio",msg);sendStatus(1,b);
    }
    private void check(boolean ok,String note){
        if(!ok)throw new AssertionError(note+(s==null?"":" stage="+s.stage+" pos="+s.position+" active="+r.playing));
    }
    private void ui(Runnable action){
        error=null;
        runOnMainSync(()->{
            try{action.run();}catch(Throwable t){error=t;}
        });
        if(error!=null)throw new AssertionError(error);
    }
    private void waitMs(int milliseconds){SystemClock.sleep(milliseconds);}
    private void capture(View view,int w,int h){
        int width=View.MeasureSpec.makeMeasureSpec(w,View.MeasureSpec.EXACTLY);
        int height=View.MeasureSpec.makeMeasureSpec(h,View.MeasureSpec.EXACTLY);
        view.measure(width,height);
        view.layout(0,0,w,h);
        image=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888);
        Canvas c=new Canvas(image);
        c.drawColor(Color.WHITE);
        view.draw(c);
    }
    private void transmit(String name){
        ByteArrayOutputStream buf=new ByteArrayOutputStream();
        image.compress(Bitmap.CompressFormat.PNG,100,buf);
        image.recycle();
        String text=Base64.encodeToString(buf.toByteArray(),Base64.NO_WRAP);
        for(int i=0;i<text.length();i+=20000){
            result("image/"+name+"/"+text.substring(i,Math.min(i+20000,text.length())));
        }
        result("view "+name);
    }
    private void shot(String name){
        waitMs(230);
        ui(()->capture(a.root,a.root.getWidth(),a.root.getHeight()));
        transmit(name);
    }
    private void modelScreen(String name,int w,int h,boolean split){
        ui(()->{
            LinearLayout row=a.v.row();
            int rail=split?242:0;
            if(split){
                Library other=new Library(a,true,false);
                other.update();
                a.v.put(row,other.view,rail,Views.MATCH);
            }
            PlayerPage page=new PlayerPage(a,w-rail,h,split);
            page.update(true);
            a.v.put(row,page.page,w-rail,h);
            capture(row,a.v.dp(w),a.v.dp(h));
        });
        transmit(name);
    }
    private void inspectLabels(int w,int h){
        ui(()->{
            int restore=s.current;
            PlayerPage page=new PlayerPage(a,w,h,false);
            int width=View.MeasureSpec.makeMeasureSpec(a.v.dp(w),View.MeasureSpec.EXACTLY);
            int height=View.MeasureSpec.makeMeasureSpec(a.v.dp(h),View.MeasureSpec.EXACTLY);
            StringBuilder issues=new StringBuilder();
            for(int id:s.book.ids) {
                s.current=id;
                page.update(true);
                page.page.measure(width,height);
                page.page.layout(0,0,a.v.dp(w),a.v.dp(h));
                for(TextView text:new TextView[]{page.number,page.topic,page.level,page.title,
                    page.expand,page.jump,page.favorite,page.controls.gap,page.controls.mode,page.controls.speed}){
                    android.text.Layout layout=text.getLayout();
                    if(layout==null || layout.getLineCount()==0 || layout.getEllipsisCount(0)>0 || text.getWidth()<=0){
                        if(issues.length()<120)issues.append(id).append(" ").append(text.getText()).append(" ");
                    }
                }
            }
            s.current=restore;
            result("title check "+w+" dp, 100 questions "+(issues.length()==0?"OK":"clipping "+issues));
        });
    }
    private void verifyAudio() throws Exception {
        long total=0;
        for(Catalog.Question q:s.book.items.values())for(int p=0;p<2;p++){
            MediaMetadataRetriever m=new MediaMetadataRetriever();
            try (AssetFileDescriptor file=a.getAssets().openFd(q.track(p))){
                m.setDataSource(file.getFileDescriptor(),file.getStartOffset(),file.getLength());
                int length=Integer.parseInt(m.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION));
                check(length>3000 && Math.abs(length-(p==0?q.boundary:q.length-q.boundary))<160,q.track(p));
                total+=length;
            }finally{m.release();}
        }
        result("200 tracks verified "+total+"ms");
    }
    private void setQuestion(int id){
        s.current=id; s.stage=PROMPT; s.position=0; s.remaining=0; s.revealed=false; r.revision++;
        r.update();
    }
    @Override public void onStart(){
        Bundle report=new Bundle();
        try{
            Context context=getTargetContext();
            check(context.getPackageName().endsWith(".verify"),"仅可使用自检包");
            context.getSharedPreferences("radio",0).edit().clear().commit();
            a=(MainActivity)startActivitySync(new Intent(context,MainActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_CLEAR_TASK));
            for(int i=0;i<100 && a.player==null;i++){waitMs(60);waitForIdleSync();}
            ui(()->{
                check(a.player!=null && a.library!=null,"界面加载");
                r=a.radio;
                r.muted=true;
                s=a.state;
                check(s.book.ids.size()==100 && s.mode==RANDOM && s.gap==5 && !r.playing,"初始状态");
                check(a.library.list.getCount()==100,"题库");
                if(a.player.controls.wave.getWidth()>0){
                    Views.Wave wave=a.player.controls.wave;
                    long now=SystemClock.uptimeMillis();
                    for(int act:new int[]{MotionEvent.ACTION_DOWN,MotionEvent.ACTION_MOVE,MotionEvent.ACTION_UP}){
                        MotionEvent event=MotionEvent.obtain(now,now+act,act,wave.getWidth()*(act==MotionEvent.ACTION_DOWN?.10f:.68f),wave.getHeight()/2f,0);
                        wave.dispatchTouchEvent(event);
                        event.recycle();
                    }
                    check(Math.abs(s.position-s.q().length*.68)<250 && !r.playing,"拖动进度并保持暂停");
                }
                setQuestion(42);
            });
            result("mounted "+a.root.getWidth()+"x"+a.root.getHeight());
            shot("cover");
            ui(()->{
                a.player.favorite.callOnClick();
                check(s.favorites.contains(42),"收藏");
                a.player.expand.callOnClick();
                check(s.revealed && !r.playing,"只展开解法");
            });
            shot("answer");
            ui(()->{
                setQuestion(34);
                a.closeLibrary();
            });
            shot("long");
            ui(()->{a.openLibrary(false);a.library.tabs[1].callOnClick();
                check(a.library.list.getCount()==1,"收藏筛选");
                a.library.search.setText("二分");
                check(a.library.list.getCount()==0,"空筛选");
                a.library.locate();
                a.library.search.setText("困难");
                check(a.library.list.getCount()>0,"难度筛选");
                a.library.search.setText("在排序数组");
                check(a.library.list.getCount()==1,"题名筛选");
                a.library.search.setText("双指针");
                check(a.library.list.getCount()>0,"分类筛选");
                a.library.search.setText("42");
                check(a.library.list.getCount()>0,"题号筛选");
                a.library.locate();
            });
            shot("library");
            ui(()->{a.closeLibrary();setQuestion(42);});
            modelScreen("wide",710,730,true);
            modelScreen("narrow",320,655,false);
            modelScreen("landscape",796,312,false);
            ui(()->{setQuestion(34);r.reveal();});
            modelScreen("wideanswer",846,700,true);
            ui(()->{setQuestion(42);});
            modelScreen("tablet",1136,755,true);
            ui(()->{setQuestion(4);r.reveal();});
            modelScreen("inner",672,662,true);
            ui(()->{setQuestion(42);});
            inspectLabels(320,655);
            inspectLabels(360,775);
            Views original=a.v;
            ui(()->{
                android.content.res.Configuration config=new android.content.res.Configuration(a.getResources().getConfiguration());
                config.fontScale=1.3f;
                config.uiMode=(config.uiMode & ~android.content.res.Configuration.UI_MODE_NIGHT_MASK) |
                    android.content.res.Configuration.UI_MODE_NIGHT_YES;
                Context skin=new ContextThemeWrapper(a.createConfigurationContext(config),R.style.RadioTheme);
                a.v=new Views(skin);
                setQuestion(34);
                r.setSpeed(175);
                r.setGap(60);
            });
            modelScreen("large",360,760,false);
            inspectLabels(360,760);
            ui(()->setQuestion(1143));
            modelScreen("tags",360,760,false);
            ui(()->{a.v=original;setQuestion(42);r.setSpeed(100);r.setGap(5);});
            result("title, library, filters, favorite, solution, foldable layouts OK");
            if(!"views".equals(options.getString("only"))){
                playback();
                verifyAudio();
            }
            ui(()->{r.pause();a.finishAndRemoveTask();});
            report.putString("result","PASS");
            finish(Activity.RESULT_OK,report);
        }catch(Throwable t) {
            if(r!=null)runOnMainSync(()->r.pause());
            report.putString("result","FAIL "+android.util.Log.getStackTraceString(t));
            finish(Activity.RESULT_CANCELED,report);
        }
    }

    private void playback(){
        ui(()->{
            Listening sim=new Listening(s.book,a.getSharedPreferences("simulation",0));
            for(int cycle=0;cycle<10;cycle++){
                HashSet<Integer> picked=new HashSet<>();
                for(int i=0;i<100;i++){
                    if(cycle>0 || i>0){int last=sim.current;sim.next();check(last!=sim.current,"跨轮重复");}
                    picked.add(sim.current);
                }
                check(picked.size()==100,"轮内重复");
            }
            r.select(1,false);
        });
        waitMs(850);
        shot("playing");
        ui(()->{
            check(r.playing && s.position>200,"真机播放");
            a.player.controls.play.callOnClick();
            check(!r.playing,"暂停");
            r.setSpeed(150);
            r.setGap(3);
            r.seek(3100);
            Listening restored=new Listening(s.book,a.getSharedPreferences("radio",0));
            check(restored.current==1 && restored.position==3100 && restored.favorites.contains(42)
                && restored.gap==3 && restored.speed==150,"记录恢复");
            a.player.controls.forward.callOnClick();check(s.position==13100,"前进十秒");
            a.player.controls.rewind.callOnClick();check(s.position==3100,"后退十秒");
            a.player.controls.play.callOnClick();
        });
        waitMs(650);
        ui(()->{
            check(s.position>3500 && r.playing,"变速续播");
            r.seek(s.q().boundary-600);
        });
        waitMs(1050);
        ui(()->{
            check(s.stage==THINKING && r.playing && s.remaining>1600,"思考时间");
            r.pause();
        });
        int remained=s.remaining;
        shot("thinking");
        waitMs(300);
        ui(()->{
            check(remained==s.remaining && !r.playing,"暂停倒计时");
            r.toggle();
            a.moveTaskToBack(true);
        });
        waitMs(remained+750);
        ui(()->{
            check(s.stage==ANSWER && s.revealed && r.playing && s.position>s.q().boundary,"后台自动讲解");
            r.seek(s.q().length-650);
        });
        waitMs(1110);
        ui(()->{
            check(s.current!=1 && s.stage==PROMPT && r.playing && s.completed.contains(1),"自动下一题");
            int id=s.current;
            r.back();check(s.current==1,"上一题");r.next();check(s.current==id,"下一题历史");
            r.back();r.setGap(0);r.seek(s.q().boundary-440);
        });
        waitMs(880);
        ui(()->{
            check(s.stage==ANSWER && r.playing,"零秒跳转");
            r.setMode(ONCE);r.seek(s.q().length-500);
        });
        waitMs(950);
        ui(()->{
            check(!r.playing && s.stage==FINISHED,"单题停止");
            r.setMode(ORDERED);r.next();check(s.current==49,"顺序");
            r.setMode(LOOP);r.answer();r.seek(s.q().length-500);
        });
        waitMs(1000);
        ui(()->{
            check(s.current==49 && s.stage==PROMPT && r.playing,"循环");
            r.setMode(RANDOM);
            for(int i=0;i<10;i++)r.next();
            r.answer();
        });
        waitMs(720);
        ui(()->{
            check(s.stage==ANSWER && r.playing && s.position>s.q().boundary,"快速切换");
            r.pause();
        });
        result("shuffle 1000, seek, pause, speed, restore, thinking, background answer, auto-next, history, repeat OK");
    }
}
