package cn.xuyijie.hot100radio;

import android.graphics.drawable.*;
import android.content.res.ColorStateList;
import android.view.*;
import android.widget.*;
import static cn.xuyijie.hot100radio.Views.*;
import static cn.xuyijie.hot100radio.Listening.*;

final class Controls {
    private final Views v;
    private final Listening state;
    private final RadioService radio;
    final LinearLayout view;
    final Wave wave;
    final ImageView back,play,next,rewind,forward;
    final TextView mode,gap,speed,current,total;
    private final int[] symbols={R.drawable.shuffle,R.drawable.ordered,R.drawable.repeat,R.drawable.once};

    Controls(MainActivity a,int width,int height){
        v=a.v; radio=a.radio; state=a.state;
        boolean shortScreen=height<710 || v.c.getResources().getConfiguration().fontScale>1.19f;
        boolean horizontal=width>=550 && (height<460 || width>=710);
        int gutter=width>=400?24:width<340?14:19;
        view=v.column();
        view.setBackgroundColor(WHITE);
        v.rule(view);
        LinearLayout track=v.row();
        v.pad(track,gutter,0,gutter,0);
        current=v.label("00:00",12,BLUE,true);
        total=v.label("00:00",12,SUB,true);
        current.setFontFeatureSettings("tnum");
        total.setFontFeatureSettings("tnum");
        wave=new Wave(a);
        wave.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            @Override public void onStartTrackingTouch(SeekBar bar){
                wave.dragging=true;wave.initialId=state.current;
            }
            @Override public void onProgressChanged(SeekBar bar,int value,boolean user){
                if(user && !wave.dragging)radio.seek(value);
                current.setText(clock(value));
                bar.invalidate();
            }
            @Override public void onStopTrackingTouch(SeekBar bar){
                wave.dragging=false;
                if(wave.initialId==state.current)radio.seek(bar.getProgress());
                else update(true);
            }
        });
        v.put(track,current,WRAP,MATCH);
        v.put(track,new Space(a),11,1);
        v.put(track,wave,0,MATCH,1);
        v.put(track,new Space(a),11,1);
        v.put(track,total,WRAP,MATCH);
        v.put(view,track,MATCH,shortScreen?44:52);
        LinearLayout buttons=v.row();
        back=v.button(R.drawable.prev,INK,24,"上一题",radio::back);
        rewind=v.button(R.drawable.rewind,INK,27,"后退十秒",()->radio.move(-10000));
        play=v.button(R.drawable.play,WHITE,28,"开始播放",radio::toggle);
        GradientDrawable circle=new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
            new int[]{0xff5c70f7,0xff4051d3});
        circle.setShape(GradientDrawable.OVAL);
        play.setBackground(new RippleDrawable(ColorStateList.valueOf(0x44ffffff),circle,null));
        play.setElevation(v.dp(4));
        next=v.button(R.drawable.next,INK,24,"下一题",radio::next);
        forward=v.button(R.drawable.forward,INK,27,"前进十秒",()->radio.move(10000));
        int sz=shortScreen?52:64;
        int side=clamp(((horizontal?width/2:width)-sz-30)/4,48,66);
        v.spacer(buttons);
        v.put(buttons,back,side,52);
        v.put(buttons,rewind,side,52);
        v.put(buttons,play,sz,sz);
        v.put(buttons,forward,side,52);
        v.put(buttons,next,side,52);
        v.spacer(buttons);
        LinearLayout options=v.row();
        v.pad(options,horizontal?4:gutter-6,0,horizontal?10:gutter-6,0);
        mode=v.action("随机连播",0,BLUE,0,8,()->a.choices("播放模式",MODES,state.mode,radio::setMode));
        gap=v.action("5 秒",R.drawable.timer,SUB,0,8,()->{
            String[] list=new String[GAPS.length];int selected=0;
            for(int i=0;i<GAPS.length;i++){list[i]=gapLabel(GAPS[i]);if(state.gap==GAPS[i])selected=i;}
            a.choices("思考时间",list,selected,index->radio.setGap(GAPS[index]));
        });
        speed=v.action("1 倍",0,BLUE,LIGHT,9,()->{
            String[] list=new String[SPEEDS.length];int selected=0;
            for(int i=0;i<SPEEDS.length;i++){list[i]=speedLabel(SPEEDS[i]);if(state.speed==SPEEDS[i])selected=i;}
            a.choices("播放速度",list,selected,index->radio.setSpeed(SPEEDS[index]));
        });
        v.pad(mode,6,0,6,0);v.pad(gap,6,0,6,0);
        v.target(speed,LIGHT,10,34);
        v.pad(speed,8,0,8,0);
        v.put(options,mode,WRAP,48);v.spacer(options);
        v.put(options,gap,WRAP,48);v.spacer(options);
        v.put(options,speed,WRAP,48);
        int space=(horizontal?width/2:width)-2*(gutter-6);
        mode.setMaxWidth(v.dp(Math.round(space*.42f)));
        gap.setMaxWidth(v.dp(Math.round(space*.32f)));
        speed.setMaxWidth(v.dp(Math.round(space*.26f)));
        for(TextView t:new TextView[]{mode,gap,speed})v.compact(t,10,14);
        if(horizontal){
            LinearLayout low=v.row();
            v.put(low,buttons,0,60,1);
            v.put(low,options,0,48,1);
            v.put(view,low,MATCH,61);
        }else{
            v.put(view,buttons,MATCH,shortScreen?58:74);
            v.put(view,options,MATCH,shortScreen?48:54);
            v.pad(view,0,0,0,shortScreen?0:6);
        }
    }
    void update(boolean full){
        Catalog.Question q=state.q();
        if(full) {
            wave.bind(q);
            total.setText(clock(q.length));
            back.setEnabled(!state.past.isEmpty());
            back.setAlpha(back.isEnabled()?1f:.32f);
            rewind.setEnabled(state.position>0 || radio.playing);
            rewind.setAlpha(rewind.isEnabled()?1f:.32f);
            v.setImage(play,radio.playing?R.drawable.pause:state.stage==FINISHED?R.drawable.again:R.drawable.play,WHITE,28);
            play.setContentDescription(radio.playing?"暂停":state.stage==FINISHED?"重新播放":state.position==0?"开始播放":"继续播放");
            mode.setText(MODES[state.mode]);
            mode.setCompoundDrawables(v.icon(symbols[state.mode],BLUE,17),null,v.icon(R.drawable.expand,BLUE,12),null);
            gap.setText(gapLabel(state.gap));
            gap.setContentDescription("思考时间，"+gap.getText());
            speed.setText(speedLabel(state.speed));
            speed.setContentDescription("播放速度，"+speed.getText());
        }
        if(!wave.dragging){
            wave.setProgress(state.position);
            if(full)current.setText(clock(state.position));
        }
    }
}
