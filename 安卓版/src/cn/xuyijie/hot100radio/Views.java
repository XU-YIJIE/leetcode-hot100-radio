package cn.xuyijie.hot100radio;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.view.*;
import android.util.TypedValue;
import android.widget.*;
import java.util.Locale;

/** 与 Mac 封面、讲稿和控制台共用的配色及波形。 */
final class Views {
    static final int INK=0xff19213b, SUB=0xff596580, BLUE=0xff4254d4, RULE=0xffe3e7f1,
        LIGHT=0xffedf0ff, PAPER=0xfff3f5fd, GOLD=0xffb46b00, WHITE=Color.WHITE;
    static final int MATCH=-1, WRAP=-2;
    final Context c;
    final float d;
    Views(Context context){c=context;d=c.getResources().getDisplayMetrics().density;}
    int dp(float value){return Math.round(value*d);}
    void pad(View v,int l,int t,int r,int b){v.setPadding(dp(l),dp(t),dp(r),dp(b));}
    LinearLayout row(){
        LinearLayout v=new LinearLayout(c);
        v.setGravity(Gravity.CENTER_VERTICAL);
        return v;
    }
    LinearLayout column(){LinearLayout v=row();v.setOrientation(LinearLayout.VERTICAL);v.setGravity(Gravity.START);return v;}
    int dim(int v){return v<0?v:dp(v);}
    void put(LinearLayout parent,View view,int width,int height,float weight){
        parent.addView(view,new LinearLayout.LayoutParams(dim(width),dim(height),weight));
    }
    void put(LinearLayout p,View v,int w,int h){put(p,v,w,h,0);}
    void fill(LinearLayout p,View v){put(p,v,MATCH,WRAP);}
    void spacer(LinearLayout row){put(row,new Space(c),0,1,1);}
    void rule(LinearLayout parent){
        View line=new View(c);
        line.setBackgroundColor(RULE);
        parent.addView(line,new LinearLayout.LayoutParams(MATCH,Math.max(1,dp(.65f))));
    }
    TextView text(CharSequence s,float sp,int color,boolean bold){
        TextView t=new TextView(c);
        t.setText(s);
        t.setTextSize(sp);
        t.setIncludeFontPadding(false);
        t.setGravity(Gravity.CENTER_VERTICAL);
        t.setTextColor(color);
        t.setLineSpacing(0,1.02f);
        if(bold)t.setTypeface(Typeface.DEFAULT,Typeface.BOLD);
        return t;
    }
    TextView label(String s,float sp,int color,boolean bold){
        TextView t=text(s,sp,color,bold);
        t.setGravity(Gravity.CENTER);
        t.setMaxLines(1);
        t.setEllipsize(android.text.TextUtils.TruncateAt.END);
        return t;
    }
    GradientDrawable shape(int color,int radius){
        GradientDrawable bg=new GradientDrawable();
        bg.setColor(color);
        bg.setCornerRadius(dp(radius));
        return bg;
    }
    Drawable pressed(int color,int radius){
        return new RippleDrawable(ColorStateList.valueOf(0x224252c7),shape(color,radius),shape(WHITE,radius));
    }
    Drawable icon(int id,int color,int size){
        if(id==0)return null;
        Drawable drawable=c.getDrawable(id).mutate();
        drawable.setTint(color);
        drawable.setBounds(0,0,dp(size),dp(size));
        return drawable;
    }
    void decorate(TextView t,int icon,int color,int size){
        t.setTextColor(color);
        t.setCompoundDrawables(icon(icon,color,size),null,null,null);
        t.setCompoundDrawablePadding(dp(5));
    }
    TextView action(String name,int icon,int color,int bg,int radius,Runnable block){
        TextView v=label(name,13,color,true);
        decorate(v,icon,color,15);
        pad(v,10,0,10,0);
        v.setBackground(pressed(bg,radius));
        click(v,name,block);
        return v;
    }
    void click(View v,String label,Runnable block){
        v.setFocusable(true);
        v.setOnClickListener(ignored->block.run());
        if(!(v instanceof TextView))v.setContentDescription(label);
    }
    // 无论系统何时重新布局，图标都在当前触控区域中按目标尺寸居中绘制。
    static final class SymbolButton extends ImageButton {
        int side;
        SymbolButton(Context context){
            super(context);
            setPadding(0,0,0,0);
        }
        @Override protected void onDraw(Canvas canvas){
            Drawable d=getDrawable();
            if(d==null)return;
            int size=Math.min(side,Math.min(getWidth(),getHeight()));
            int x=(getWidth()-size)/2,y=(getHeight()-size)/2;
            d.setBounds(x,y,x+size,y+size);
            d.draw(canvas);
        }
    }
    void setImage(ImageView view,int icon,int color,int size){
        SymbolButton v=(SymbolButton)view;
        v.side=dp(size);
        v.setImageDrawable(icon(icon,color,size));
        v.invalidate();
    }
    ImageView button(int icon,int color,int size,String description,Runnable block){
        SymbolButton v=new SymbolButton(c);
        v.setBackground(pressed(0,24));
        setImage(v,icon,color,size);
        click(v,description,block);
        return v;
    }
    void target(TextView view,int bg,int radius,int visualHeight) {
        int pad=Math.max(0,dp((48-visualHeight)/2f));
        int side=Math.max(dp(8),view.getPaddingLeft());
        view.setMinWidth(dp(48));
        view.setBackground(new InsetDrawable(pressed(bg,radius),0,pad,0,pad));
        view.setPadding(side,0,side,0);
    }
    void compact(TextView view,int min,int max){
        view.setAutoSizeTextTypeUniformWithConfiguration(min,max,1,TypedValue.COMPLEX_UNIT_SP);
    }
    ImageView art(int id){
        ImageView v=new ImageView(c);
        v.setImageResource(id);
        v.setScaleType(ImageView.ScaleType.FIT_CENTER);
        v.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);
        return v;
    }
    static String clock(int ms){
        return String.format(Locale.ROOT,"%02d:%02d",ms/60000,ms/1000%60);
    }
    static final class Cover extends LinearLayout {
        final Paint pen=new Paint(Paint.ANTI_ALIAS_FLAG);
        final Path wave=new Path();
        final float d;
        Cover(Context c){
            super(c);
            d=getResources().getDisplayMetrics().density;
            setGravity(Gravity.CENTER_VERTICAL);
            setWillNotDraw(false);
        }
        @Override protected void onSizeChanged(int w,int h,int ow,int oh) {
            pen.setShader(new LinearGradient(0,0,w*.30f,h,new int[]{0xfff1f4ff,0xfff1f4ff,0xffe5eaff,0xffd5ddff},new float[]{0f,.28f,.63f,1f},Shader.TileMode.CLAMP));
        }
        @Override protected void onDraw(Canvas c) {
            int w=getWidth(),h=getHeight();
            c.drawPaint(pen);
            Shader grad=pen.getShader();
            pen.setShader(null);
            pen.setStyle(Paint.Style.STROKE);
            pen.setColor(0x88ffffff);
            pen.setStrokeWidth(d);
            for(int i=0;i<11;i++){
                float step=d*i*4f;
                wave.rewind();
                wave.moveTo(w*.14f,h+8*d+step);
                wave.cubicTo(w*.54f,h-91*d+step,w*.75f,h+58*d+step,w+4*d,h*.48f+step*.82f);
                c.drawPath(wave,pen);
            }
            pen.setStyle(Paint.Style.FILL);
            pen.setColor(0x558798ea);
            for(int i=1;i<=7;i++)for(int j=1;j<=3;j++)c.drawCircle(w-i*d*10,h-j*d*9,d,pen);
            pen.setColor(0xffffffff);
            pen.setShader(grad);
        }
    }
    static final class Wave extends SeekBar {
        final Paint pen=new Paint(Paint.ANTI_ALIAS_FLAG);
        final float d;
        Catalog.Question q;
        boolean dragging;
        int initialId;
        Wave(Context context){
            super(context);
            d=getResources().getDisplayMetrics().density;
            setPadding(0,0,0,0);
            setThumb(null);
            setProgressDrawable(null);
            setBackground(null);
            setContentDescription("播放进度，圆点是解法起点");
            setFocusable(true);
            pen.setStrokeCap(Paint.Cap.ROUND);
        }
        void bind(Catalog.Question item){
            if(item==q)return;
            q=item;
            setMax(item.length);
            setKeyProgressIncrement(5000);
            invalidate();
        }
        @Override protected synchronized void onDraw(Canvas c){
            if(q==null)return;
            float w=getWidth(),y=getHeight()/2f,fraction=(float)q.boundary/q.length;
            float progress=(float)getProgress()/q.length;
            int n=Math.max(1,(int)(w/(4.1f*d)));
            pen.setStrokeWidth(2.4f*d);
            for(int i=0;i<n;i++){
                float t=(i+.5f)/n,x=t*w;
                if(Math.abs(x-w*fraction)<4*d)continue;
                int[] samples=q.wave[t<fraction?0:1];
                float u=t<fraction?t/fraction:(t-fraction)/(1-fraction);
                int amplitude=samples[Listening.clamp((int)(u*samples.length),0,samples.length-1)];
                float half=(1.7f+amplitude*.106f)*d;
                pen.setColor(t<progress?BLUE:t<fraction?0xffa5b0e2:0xffc1c9e3);
                c.drawLine(x,y-half,x,y+half,pen);
            }
            pen.setColor(progress>=fraction ? BLUE:0xff7c8bc1);
            pen.setStrokeWidth(d*1.4f);
            c.drawLine(w*fraction,y-13*d,w*fraction,y+13*d,pen);
            c.drawCircle(w*fraction,y-13*d,d*2.7f,pen);
            if(progress>0 || dragging || isFocused()){
                pen.setColor(BLUE);
                pen.setStrokeWidth(2.6f*d);
                c.drawLine(progress*w,y-15*d,progress*w,y+15*d,pen);
            }
        }
    }
}
