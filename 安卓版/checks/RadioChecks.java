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
            if(name.startsWith("code"))page.code.toggle.callOnClick();
            capture(row,a.v.dp(w),a.v.dp(h));
            if(name.startsWith("code")){
                for(TextView text:new TextView[]{page.code.toggle,page.code.copy})
                    check(text.getLayout().getEllipsisCount(0)==0,"代码按钮 "+name);
                checkCodeLayout(page.code);
            }
        });
        transmit(name);
    }
    // 检查播放器内部的可见性。锁屏时整个 Activity 的窗口可能不可见。
    private boolean inLayout(View field){
        while(field!=a.player.page){
            if(field.getVisibility()!=View.VISIBLE || !(field.getParent() instanceof View))return false;
            field=(View)field.getParent();
        }
        return field.getVisibility()==View.VISIBLE;
    }
    private void checkCodeLayout(CodeSection code){
        android.text.Layout layout=code.source.getLayout();
        check(code.source.getHeight()>0 && layout!=null,"代码高度");
        for(int i=0;i<layout.getLineCount();i++){
            check(layout.getEllipsisCount(i)==0 && layout.getLineRight(i)<=layout.getWidth()+1,
                "代码显示不全 "+i);
        }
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
                Catalog.Question q=s.q();
                check(page.input.getText().toString().equals(q.input.replace('，','\n'))
                    || page.input.getText().toString().equals(q.input),"题例输入 "+id);
                check(page.output.getText().toString().equals(q.output)
                    && page.explanation.getText().toString().equals(q.explanation),"题例与题号一致 "+id);
                for(TextView field:new TextView[]{page.input,page.output,page.explanation}){
                    android.text.Layout layout=field.getLayout();
                    check(field.length()>0 && layout!=null && field.getHeight()>=layout.getHeight(),"题例高度 "+id);
                    for(int line=0;line<layout.getLineCount();line++)
                        check(layout.getEllipsisCount(line)==0 && layout.getLineRight(line)<=layout.getWidth()+1,
                            "题例显示不全 "+id+" 行 "+line+" 宽 "+w+" "+field.getText());
                }
                for(TextView text:new TextView[]{page.number,page.topic,page.level,page.title,
                    page.expand,page.jump,page.favorite,page.controls.gap,page.controls.mode,page.controls.speed}){
                    android.text.Layout layout=text.getLayout();
                    if(layout==null || layout.getLineCount()==0 || layout.getEllipsisCount(0)>0 || text.getWidth()<=0){
                        if(issues.length()<120)issues.append(id).append(" ").append(text.getText()).append(" ");
                    }
                }
            }
            s.current=restore;
            check(issues.length()==0,"标题截断 "+issues);
            result("title check "+w+" dp, 155 questions and examples OK");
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
        result("310 tracks verified "+total+"ms");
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
                check(s.book.ids.size()==155 && s.scope==MIXED && s.mode==RANDOM && s.gap==5 && !r.playing,"初始状态");
                check(a.library.list.getCount()==155,"题库");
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
                check(inLayout(a.player.input) && a.player.input.getText().toString().contains("[3, 0, 1, 3]")
                    && a.player.output.getText().toString().equals("5"),"未展开也能看题例");
            });
            ui(()->{
                a.player.favorite.callOnClick();
                check(s.favorites.contains(42),"收藏");
                a.player.expand.callOnClick();
                check(s.revealed && a.player.code.isOpen() && !r.playing,"一次展开解法和代码");
            });
            shot("answer");
            ui(()->{
                CodeSection code=a.player.code;
                check(code.view.getVisibility()==View.VISIBLE && code.view.getHeight()>0 && code.isOpen(),"展开后代码可读");
                int top=a.player.body.getTop()+a.player.solutionHead.getTop()-a.player.scroll.getScrollY();
                check(inLayout(a.player.input) && inLayout(a.player.output),"展开后仍能上滑回看题例");
                check(top>=0 && top<=a.v.dp(12),"从解法开头阅读 "+top);
                check(!r.playing && code.isOpen() && code.copy.getVisibility()==View.VISIBLE,"展开不启动播放");
                check(code.source.getText().toString().contains("def trap(self, height)"),"接雨水代码");
                check(code.clip().getItemAt(0).getText().equals(s.q().python),"复制原始源码");
                code.toggle.callOnClick();
                check(s.revealed && !code.isOpen(),"可独立收起代码");
                code.toggle.callOnClick();
            });
            shot("code");
            ui(()->{
                CodeSection code=a.player.code;
                checkCodeLayout(code);
                code.toggle.callOnClick();
                check(!code.isOpen(),"收起代码");
                code.toggle.callOnClick();
                check(code.isOpen(),"再次展开");
                a.player.expand.callOnClick();
                check(!s.revealed && !code.isOpen() && code.view.getVisibility()==View.GONE,"收起解法和代码");
                a.player.expand.callOnClick();
                check(s.revealed && code.isOpen() && !r.playing,"再次展开仍显示两项");
                setQuestion(34);
                check(!code.isOpen() && code.view.getVisibility()==View.GONE && code.source.length()==0,"切题隐藏代码");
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
            ui(()->{
                Library lib=a.library;
                lib.selectScope(FIRST);
                check(s.scope==FIRST && s.current==34 && !r.playing,"保留两份题单都有的题");
                check(lib.list.getCount()==100 && lib.list.getItemIdAtPosition(0)==1
                    && lib.list.getItemIdAtPosition(99)==100,"前一百按题号排列");
                lib.search.setText("整数反转");
                check(lib.list.getCount()==1 && lib.list.getItemIdAtPosition(0)==7,"新题检索");
                lib.selectScope(HOT);
                check(lib.list.getCount()==0 && s.current==34,"热题中排除新增题");
                lib.search.setText("");
                check(lib.list.getCount()==100,"热题数量");
                lib.selectScope(FIRST);
                lib.tabs[1].callOnClick();
                check(lib.list.getCount()==1 && lib.list.getItemIdAtPosition(0)==42,"题单叠加收藏");
                lib.tabs[0].callOnClick();
                setQuestion(7);
            });
            shot("firstbank");
            ui(()->{
                check(a.library.scope.getLayout().getEllipsisCount(0)==0,"题单切换按钮");
                s.completed.add(7);
                s.completed.add(128);
                r.update();
                check(a.library.progress.getMax()==100 && a.library.progress.getProgress()==1,"前100进度");
                a.library.selectScope(MIXED);
                check(a.library.progress.getMax()==155 && a.library.progress.getProgress()==2,"混合进度");
                a.library.selectScope(FIRST);
                s.completed.clear();
                r.update();
            });
            ui(()->{a.closeLibrary();a.player.expand.callOnClick();});
            shot("newanswer");
            ui(()->{
                check(a.player.code.isOpen(),"前一百题一并展开代码");
                a.player.scroll.scrollTo(0,a.player.body.getTop()+a.player.cost.getBottom());
            });
            shot("newcode");
            ui(()->{
                check(a.player.code.source.getText().toString().contains("def reverse(self, x)"),"新增题代码");
                r.setScope(HOT);
                check(s.book.hot.contains(s.current) && !s.revealed && !r.playing,"切换至不含当前题的题单");
                Listening restored=new Listening(s.book,a.getSharedPreferences("radio",0));
                check(restored.scope==HOT && restored.current==s.current && restored.favorites.contains(42),"题单设置恢复");
                r.setScope(MIXED);
                setQuestion(42);
            });
            modelScreen("wide",710,730,true);
            modelScreen("narrow",320,655,false);
            modelScreen("landscape",796,312,false);
            ui(()->setQuestion(1));
            modelScreen("twosum",390,804,false);
            ui(()->setQuestion(37));
            shot("sudoku");
            ui(()->a.player.scroll.scrollTo(0,a.player.body.getBottom()));
            shot("sudokubottom");
            ui(()->{
                a.player.expand.callOnClick();
                check(a.player.code.isOpen(),"长题例展开解法和代码");
            });
            shot("sudokuanswer");
            ui(()->{
                int top=a.player.body.getTop()+a.player.solutionHead.getTop()-a.player.scroll.getScrollY();
                check(top>=0 && top<=a.v.dp(12),"长题例定位解法 "+top);
                a.player.expand.callOnClick();
            });
            shot("sudokureturn");
            ui(()->check(a.player.scroll.getScrollY()==0 && inLayout(a.player.input),"返回题干与题例"));
            ui(()->setQuestion(146));
            modelScreen("operations",360,760,false);
            ui(()->{setQuestion(34);r.reveal();});
            modelScreen("wideanswer",846,700,true);
            ui(()->{setQuestion(42);});
            modelScreen("tablet",1136,755,true);
            ui(()->{setQuestion(4);r.reveal();});
            modelScreen("inner",672,662,true);
            modelScreen("codewide",846,700,true);
            ui(()->{setQuestion(146);r.reveal();});
            modelScreen("codesmall",320,655,false);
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
            ui(r::reveal);
            modelScreen("codelarge",360,760,false);
            ui(()->{a.v=original;setQuestion(42);r.setSpeed(100);r.setGap(5);});
            result("title, library, filters, favorite, solution, foldable layouts OK");
            ui(()->{
                CodeSection code=new CodeSection(a.v,()->{});
                for(Catalog.Question q:s.book.items.values()){
                    code.bind(q,true);
                    code.toggle.callOnClick();
                    check(code.source.getText().toString().equals(q.python)
                        && code.clip().getItemAt(0).getText().equals(q.python)
                        && q.python.contains("class "),"代码与复制内容 "+q.id);
                }
            });
            result("155 Python examples, disclosure, clipboard text, switch OK");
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
            for(int scope:new int[]{MIXED,HOT,FIRST}){
                sim.changeScope(scope);
                sim.changeMode(RANDOM);
                int size=scope==MIXED?155:100;
                for(int cycle=0;cycle<10;cycle++){
                    HashSet<Integer> picked=new HashSet<>();
                    for(int i=0;i<size;i++){
                        if(cycle>0 || i>0){
                            int last=sim.current;
                            sim.next();
                            check(last!=sim.current,"跨轮重复");
                        }
                        picked.add(sim.current);
                    }
                    check(picked.size()==size && picked.containsAll(sim.pool()),"题单随机范围或重复");
                }
                sim.changeMode(ORDERED);
                sim.pick(sim.pool().get(0));
                for(int id:sim.pool()){
                    check(id==sim.current,"顺序范围");
                    sim.next();
                }
                check(sim.current==1,"顺序回到开头");
            }
            android.content.SharedPreferences old=a.getSharedPreferences("legacy",0);
            old.edit().putString("record","{\"id\":42,\"position\":500,\"completed\":[1,7],"
                +"\"favorites\":[42],\"pending\":[49,128]}").commit();
            Listening migrated=new Listening(s.book,old);
            check(migrated.scope==MIXED && migrated.current==42 && migrated.position==500
                && migrated.favorites.contains(42) && migrated.pending.contains(7)
                && migrated.pending.contains(128) && migrated.pending.size()==57,"保留旧进度，混入增补题");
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
            check(!a.player.code.isOpen(),"自动讲解不主动展开代码");
            a.player.expand.callOnClick();
            a.player.expand.callOnClick();
            check(s.revealed && a.player.code.isOpen() && r.playing,"手动展开不打断播放");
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
            r.setMode(ORDERED);r.next();check(s.current==2,"顺序");
            r.setMode(LOOP);r.answer();r.seek(s.q().length-500);
        });
        waitMs(1000);
        ui(()->{
            check(s.current==2 && s.stage==PROMPT && r.playing,"循环");
            r.setScope(FIRST);
            r.setMode(ORDERED);
            r.select(99,true);
            r.seek(s.q().length-450);
        });
        waitMs(1050);
        ui(()->{
            check(s.current==100 && r.playing && s.position>0,"新增题顺序连播");
            r.next();
            check(s.current==1 && r.playing,"前一百首尾相接");
            r.setScope(HOT);
            r.next();
            check(s.current==49,"热题原有顺序");
            r.setScope(MIXED);
            r.setMode(RANDOM);
            for(int i=0;i<10;i++)r.next();
            r.answer();
        });
        waitMs(720);
        ui(()->{
            check(s.stage==ANSWER && r.playing && s.position>s.q().boundary,"快速切换");
            r.pause();
        });
        result("mixed/hot/first 3550 picks, migration, seek, pause, speed, restore, thinking, background answer, auto-next, history, repeat OK");
    }
}
