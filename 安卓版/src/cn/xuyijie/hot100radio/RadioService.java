package cn.xuyijie.hot100radio;

import android.app.*;
import android.content.*;
import android.content.res.AssetFileDescriptor;
import android.content.pm.ServiceInfo;
import android.graphics.BitmapFactory;
import android.media.*;
import android.media.session.*;
import android.os.*;
import android.widget.Toast;
import java.io.IOException;
import static cn.xuyijie.hot100radio.Listening.*;

/** 所有播放器状态都归主线程持有，折叠、旋转、后台切换只重新绑定界面。 */
public final class RadioService extends Service {
    interface Listener {void update(boolean full);}
    final class LocalBinder extends Binder { RadioService radio() {return RadioService.this;} }
    private final IBinder binder=new LocalBinder();
    private final Handler main=new Handler(Looper.getMainLooper());
    private static final String CHANNEL="radio";
    private static final int NOTE=100;
    private static final AudioAttributes SPEECH=new AudioAttributes.Builder()
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).setUsage(AudioAttributes.USAGE_MEDIA).build();
    Listening state;
    Listener listener;
    boolean playing, muted;
    int revision;
    private int lastArtId=-1;
    private long deadline,lastSave;
    private MediaPlayer player;
    private MediaSession session;
    private PowerManager.WakeLock awake;
    private AudioManager audio;
    private AudioFocusRequest focus;
    private boolean hasFocus, foreground, started, loading, resumeOnGain;
    private final Runnable dismiss=this::closeControls;
    private final BroadcastReceiver unplug=new BroadcastReceiver() {
        @Override public void onReceive(Context c,Intent i) {
            if (AudioManager.ACTION_AUDIO_BECOMING_NOISY.equals(i.getAction())) pause();
        }
    };
    @Override public IBinder onBind(Intent intent) {return binder;}
    @Override public void onCreate() {
        super.onCreate();
        try {state=new Listening(new Catalog(this),getSharedPreferences("radio",MODE_PRIVATE));}
        catch(Exception e){return;}
        awake=getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK,
                getPackageName()+":playback");
        awake.setReferenceCounted(false);
        audio=getSystemService(AudioManager.class);
        focus=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN).setAudioAttributes(SPEECH)
            .setWillPauseWhenDucked(true).setOnAudioFocusChangeListener(this::focusChanged,main).build();
        NotificationChannel channel=new NotificationChannel(CHANNEL,"听题播放",NotificationManager.IMPORTANCE_LOW);
        channel.setShowBadge(false);
        getSystemService(NotificationManager.class).createNotificationChannel(channel);
        session=new MediaSession(this,"热题电台");
        session.setPlaybackToLocal(SPEECH);
        session.setSessionActivity(activityIntent());
        session.setCallback(new MediaSession.Callback(){
            @Override public void onPlay(){if (!playing) toggle();}
            @Override public void onPause(){pause();}
            @Override public void onStop(){pause();closeControls();}
            @Override public void onSkipToNext(){next();}
            @Override public void onSkipToPrevious(){back();}
            @Override public void onSeekTo(long ms){seek((int)Math.min(Integer.MAX_VALUE,Math.max(0,ms)));}
            @Override public void onRewind(){move(-10000);}
            @Override public void onFastForward(){move(10000);}
        },main);
        IntentFilter filter=new IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY);
        if(Build.VERSION.SDK_INT>=33)registerReceiver(unplug,filter,Context.RECEIVER_NOT_EXPORTED);
        else registerReceiver(unplug,filter);
    }
    @Override public int onStartCommand(Intent intent,int flags,int id) {
        if(state==null){stopSelf();return START_NOT_STICKY;}
        String action=intent==null?null:intent.getAction();
        if("toggle".equals(action))toggle();
        else if("back".equals(action))back();
        else if("next".equals(action))next();
        else if("close".equals(action) && !playing)closeControls();
        return START_NOT_STICKY;
    }

    private void focusChanged(int change) {
        if(change==AudioManager.AUDIOFOCUS_GAIN) {
            if(resumeOnGain && !playing){resumeOnGain=false;toggle();}
        } else if(change==AudioManager.AUDIOFOCUS_LOSS) {
            pause();
        } else if(playing) {
            resumeOnGain=true;
            pauseInternal();
        }
    }
    private void releaseFocus() {
        if(hasFocus)audio.abandonAudioFocusRequest(focus);
        hasFocus=false;
    }
    private boolean acquire() {
        main.removeCallbacks(dismiss);
        try {
            if(!started){
                startService(new Intent(this, RadioService.class));
                started=true;
            }
            if(!foreground) {
                session.setActive(true);
                if(Build.VERSION.SDK_INT>=29)
                    startForeground(NOTE,notification(),ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
                else startForeground(NOTE,notification());
                foreground=true;
            }
            if(!muted && !hasFocus)hasFocus=audio.requestAudioFocus(focus)==AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
            if(!muted && !hasFocus){fail("暂时无法取得音频焦点，请稍后再试。");return false;}
            // 每段录音及思考计时均短于这个上限。换段时续期，暂停时立即释放。
            awake.acquire(300_000L);
            return true;
        } catch(RuntimeException e) {
            fail("请回到热题电台后，再点一次播放。");
            return false;
        }
    }
    private void disposePlayer() {
        main.removeCallbacks(tick);
        loading=false;
        if(player!=null) {
            MediaPlayer old=player;
            player=null;
            old.setOnCompletionListener(null);
            old.setOnPreparedListener(null);
            old.setOnSeekCompleteListener(null);
            old.setOnErrorListener(null);
            old.release();
        }
    }
    private void savePosition(){
        if(!playing)return;
        if(state.stage==THINKING){
            state.remaining=(int)Math.max(0,deadline-SystemClock.elapsedRealtime());
        }else if(player!=null && !loading) {
            int base=state.stage==ANSWER ? state.q().boundary : 0;
            int end=state.stage==ANSWER ? state.q().length : state.q().boundary;
            state.position=clamp(base+player.getCurrentPosition(),base,end-1);
        }
    }
    private final Runnable tick=new Runnable() {
        @Override public void run() {
            if(!playing)return;
            savePosition();
            if(state.stage==THINKING && state.remaining<=0){answer();return;}
            if(SystemClock.elapsedRealtime()-lastSave>4000)persist();
            if(listener!=null)listener.update(false);
            main.postDelayed(this,listener==null ? (state.stage==THINKING ? Math.min(750,state.remaining) : 1500) : 100);
        }
    };
    private void persist(){state.save();lastSave=SystemClock.elapsedRealtime();}
    void update() {
        persist();
        if(started)refreshControls();
        if(listener!=null)listener.update(true);
    }
    void toggle(){
        if(playing) {pause();return;}
        resumeOnGain=false;
        if(state.stage==FINISHED)replay();
        else if(state.stage==THINKING)think(state.remaining,true);
        else playAt(state.position,true);
    }
    void pause() {
        resumeOnGain=false;
        if(playing)pauseInternal();
        else releaseFocus();
    }
    private void pauseInternal(){
        savePosition();
        playing=false;
        disposePlayer();
        relax();
        update();
    }
    private void relax(){
        if(awake.isHeld())awake.release();
        if(!resumeOnGain)releaseFocus();
        if(foreground){stopForeground(0);foreground=false;}
        main.removeCallbacks(dismiss);
        if(started)main.postDelayed(dismiss,300_000L);
    }
    private void fail(String text) {
        playing=false;
        resumeOnGain=false;
        disposePlayer();
        relax();
        update();
        Toast.makeText(this,text,Toast.LENGTH_SHORT).show();
    }
    private void begin(MediaPlayer p){
        if(player!=p || !playing)return;
        try {
            p.setOnSeekCompleteListener(null);
            p.setPlaybackParams(new PlaybackParams().setSpeed(state.rate()).setPitch(1f));
            p.start();
            loading=false;
            refreshControls();
        }catch(RuntimeException e){fail("无法播放这段语音，请点播放重试。");}
    }
    private void playAt(int requested,boolean run){
        disposePlayer();
        resumeOnGain=false;
        Catalog.Question q=state.q();
        int pos=clamp(requested,0,q.length-1);
        int part=pos>=q.boundary?1:0;
        int offset=pos-(part==0?0:q.boundary);
        state.stage=part==0 ? PROMPT : ANSWER;
        state.remaining=0;
        if(part==1)state.revealed=true;
        state.position=pos;
        playing=run;
        if(!run){relax();update();return;}
        if(!acquire())return;
        try (AssetFileDescriptor asset=getAssets().openFd(q.track(part))) {
            MediaPlayer p=new MediaPlayer();
            player=p;
            loading=true;
            p.setAudioAttributes(SPEECH);
            if(muted)p.setVolume(0f,0f);
            p.setDataSource(asset.getFileDescriptor(),asset.getStartOffset(),asset.getLength());
            p.setOnErrorListener((which,what,extra)->{
                if(player==which)fail("这段语音暂时无法播放，请重试。");
                return true;
            });
            p.setOnCompletionListener(which->{ if(player==which && playing)complete(); });
            p.setOnPreparedListener(which->{
                if(which!=player || !playing)return;
                if(offset==0){begin(which);return;}
                which.setOnSeekCompleteListener(this::begin);
                which.seekTo(offset,MediaPlayer.SEEK_CLOSEST);
            });
            p.prepareAsync();
            main.post(tick);
            update();
        } catch(IOException | RuntimeException e) {fail("打开本地音频失败，请点播放重试。");}
    }

    private void think(int millis,boolean run){
        if(millis<=0){playAt(state.q().boundary,run);return;}
        disposePlayer();
        state.stage=THINKING;
        state.position=state.q().boundary;
        state.remaining=millis;
        deadline=SystemClock.elapsedRealtime()+millis;
        playing=run;
        if(run) {
            if(!acquire())return;
            main.post(tick);
        }
        update();
    }
    private void complete(){
        if(state.stage==PROMPT) {
            think(state.gap*1000,true);
        } else {
            state.completed.add(state.current);
            if(state.mode==ONCE) {
                disposePlayer();
                state.stage=FINISHED;
                state.position=state.q().length;
                playing=false;
                relax();
                update();
            } else if(state.mode==LOOP)replay();
            else next();
        }
    }
    void setGap(int seconds){
        if(state.stage==THINKING) {
            savePosition();
            int elapsed=state.gap*1000-state.remaining;
            state.gap=seconds;
            think(seconds*1000-elapsed,playing);
        } else {state.gap=seconds;update();}
    }
    void setSpeed(int value){
        state.speed=value;
        if(player!=null && !loading && playing) {
            savePosition();
            try {player.setPlaybackParams(new PlaybackParams().setSpeed(state.rate()).setPitch(1f));}
            catch(RuntimeException e){playAt(state.position,true);return;}
        }
        update();
    }
    void setScope(int scope){
        if(state.scope==scope)return;
        int before=state.current;
        savePosition();
        state.changeScope(scope);
        if(before==state.current)update();
        else {revision++;playAt(0,playing);}
    }
    void setMode(int mode){state.changeMode(mode);update();}
    void favorite(int id){
        if(!state.favorites.remove(id))state.favorites.add(id);
        update();
    }
    void reveal(){state.revealed=!state.revealed;update();}
    void move(int delta){savePosition();seek(state.position+delta);}
    void seek(int ms){
        if(ms<state.q().boundary)state.revealed=false;
        playAt(clamp(ms,0,state.q().length-50),playing);
    }
    void answer(){playAt(state.q().boundary,true);}
    void replay(){revision++;state.revealed=false;playAt(0,true);}
    void select(int id,boolean answerOnly){
        state.pick(id);
        if(answerOnly){revision++;answer();} else replay();
    }
    void back(){if(!state.past.isEmpty()){state.back();replay();}}
    void next(){state.next();replay();}

    private PendingIntent activityIntent(){
        return PendingIntent.getActivity(this,0,new Intent(this,MainActivity.class)
                .setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),PendingIntent.FLAG_IMMUTABLE);
    }
    private PendingIntent action(String name) {
        return PendingIntent.getService(this,0,new Intent(this,RadioService.class).setAction(name),
            PendingIntent.FLAG_IMMUTABLE);
    }
    private String chapter() {
        return new String[]{"题干与举例","思考时间","解法与复杂度","已听完"}[state.stage];
    }
    private Notification notification(){
        return new Notification.Builder(this,CHANNEL)
            .setContentTitle("第 "+state.current+" 题  "+state.q().title)
            .setContentText(chapter()+"  ·  "+MODES[state.mode])
            .setSmallIcon(R.drawable.status).setColor(0xff4254d4).setShowWhen(false)
            .setStyle(new Notification.MediaStyle().setMediaSession(session.getSessionToken())
                .setShowActionsInCompactView(0,1,2))
            .setOngoing(playing).setOnlyAlertOnce(true).setCategory(Notification.CATEGORY_TRANSPORT)
            .setContentIntent(activityIntent()).setDeleteIntent(action("close"))
            .addAction(android.R.drawable.ic_media_previous,"上一题",action("back"))
            .addAction(playing?android.R.drawable.ic_media_pause:android.R.drawable.ic_media_play,
                playing?"暂停":"播放",action("toggle"))
            .addAction(android.R.drawable.ic_media_next,"下一题",action("next")).build();
    }
    private void refreshControls(){
        if(!started)return;
        long commands=PlaybackState.ACTION_PLAY_PAUSE|PlaybackState.ACTION_PLAY|PlaybackState.ACTION_PAUSE
            | PlaybackState.ACTION_SEEK_TO | PlaybackState.ACTION_SKIP_TO_NEXT | PlaybackState.ACTION_STOP
            | PlaybackState.ACTION_REWIND | PlaybackState.ACTION_FAST_FORWARD;
        if(!state.past.isEmpty())commands|=PlaybackState.ACTION_SKIP_TO_PREVIOUS;
        int key=state.current*10+state.stage;
        if(lastArtId!=key) {
            lastArtId=key;
            session.setMetadata(new MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE,"第 "+state.current+" 题  "+state.q().title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST,"热题电台 · "+chapter())
                .putLong(MediaMetadata.METADATA_KEY_DURATION,state.q().length)
                .putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART,BitmapFactory.decodeResource(getResources(),R.drawable.brand))
                .build());
        }
        session.setPlaybackState(new PlaybackState.Builder().setActions(commands)
            .setState(playing?PlaybackState.STATE_PLAYING:PlaybackState.STATE_PAUSED,state.position,
                !playing || loading || state.stage==THINKING?0f:state.rate()).build());
        getSystemService(NotificationManager.class).notify(NOTE,notification());
    }
    private void closeControls() {
        main.removeCallbacks(dismiss);
        session.setActive(false);
        stopForeground(STOP_FOREGROUND_REMOVE);
        getSystemService(NotificationManager.class).cancel(NOTE);
        foreground=false;
        if(started){started=false;stopSelf();}
    }
    @Override public void onTaskRemoved(Intent root) {
        if(state!=null){pause();closeControls();}
        super.onTaskRemoved(root);
    }
    @Override public void onDestroy(){
        if(state!=null) {
            savePosition();
            persist();
            disposePlayer();
            releaseFocus();
            if(awake.isHeld())awake.release();
            main.removeCallbacksAndMessages(null);
            unregisterReceiver(unplug);
            getSystemService(NotificationManager.class).cancel(NOTE);
            session.release();
        }
        super.onDestroy();
    }
}
