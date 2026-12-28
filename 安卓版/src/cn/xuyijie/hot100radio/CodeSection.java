package cn.xuyijie.hot100radio;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.graphics.Typeface;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.style.ForegroundColorSpan;
import android.text.style.LeadingMarginSpan;
import android.text.style.ScaleXSpan;
import android.text.Layout;
import android.view.Gravity;
import android.view.View;
import android.widget.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import static cn.xuyijie.hot100radio.Views.*;

/** 只展示当前题的本地源码，阅读和复制不改变播放状态。 */
final class CodeSection {
    private static final Pattern TOKENS=Pattern.compile(
        "#[^\\n]*|\"[^\"\\n]*\"|'[^'\\n]*'|\\b(?:and|as|break|class|continue|def|del|elif|else|"
        +"False|for|from|if|import|in|is|None|nonlocal|not|or|return|True|while|\\d+)\\b");
    private final Views v;
    final LinearLayout view;
    final TextView toggle,copy,source;
    private Catalog.Question question;
    private Runnable afterLayout;
    private final Runnable resetCopy;

    CodeSection(Views v,Runnable showTop){
        this.v=v;
        view=v.column();
        v.pad(view,0,14,0,0);
        LinearLayout panel=v.column();
        panel.setBackground(v.shape(PAPER,12));
        v.fill(view,panel);
        LinearLayout row=v.row();
        toggle=v.action("Python 3 代码",R.drawable.code,BLUE,0,12,()->setOpen(!isOpen(),showTop));
        toggle.setGravity(Gravity.START|Gravity.CENTER_VERTICAL);
        toggle.setCompoundDrawablePadding(v.dp(8));
        v.compact(toggle,11,15);
        v.pad(toggle,13,0,12,0);
        v.put(row,toggle,0,48,1);
        copy=v.action("复制",R.drawable.copy,BLUE,0,10,this::copyCode);
        v.compact(copy,11,14);
        copy.setContentDescription("复制完整 Python 代码");
        v.put(row,copy,96,48);
        resetCopy=()->copy.setText("复制");
        v.fill(panel,row);
        source=v.text("",13,INK,false);
        source.setGravity(Gravity.START|Gravity.TOP);
        source.setTypeface(Typeface.MONOSPACE);
        source.setLineSpacing(v.dp(4),1);
        source.setBreakStrategy(Layout.BREAK_STRATEGY_SIMPLE);
        source.setHyphenationFrequency(Layout.HYPHENATION_FREQUENCY_NONE);
        v.pad(source,13,3,14,14);
        v.fill(panel,source);
        // 等源码占据实际高度后再定位，避免滚动范围被旧布局截断。
        source.addOnLayoutChangeListener((x,l,t,r,b,ol,ot,or,ob)->{
            if(afterLayout!=null && b>t){
                Runnable position=afterLayout;
                afterLayout=null;
                position.run();
            }
        });
    }

    void bind(Catalog.Question q,boolean revealed){
        question=q;
        setOpen(false,null);
        view.setVisibility(revealed?View.VISIBLE:View.GONE);
    }

    boolean isOpen(){return source.getVisibility()==View.VISIBLE;}

    void setOpen(boolean open,Runnable position){
        copy.removeCallbacks(resetCopy);
        resetCopy.run();
        copy.setVisibility(open?View.VISIBLE:View.GONE);
        toggle.setContentDescription((open?"收起":"展开")+" Python 3 代码");
        toggle.setCompoundDrawables(v.icon(R.drawable.code,BLUE,19),null,
            v.icon(open?R.drawable.collapse:R.drawable.expand,BLUE,16),null);
        source.setText(open?highlight(question.python):"");
        afterLayout=open?position:null;
        source.setVisibility(open?View.VISIBLE:View.GONE);
    }

    ClipData clip(){
        return ClipData.newPlainText(question.title+" · Python 3",question.python);
    }

    private void copyCode(){
        try {
            v.c.getSystemService(ClipboardManager.class).setPrimaryClip(clip());
            copy.removeCallbacks(resetCopy);
            copy.setText("已复制");
            copy.postDelayed(resetCopy,1600);
        } catch(SecurityException e) {
            Toast.makeText(v.c,"系统暂时不允许复制，请稍后重试。",Toast.LENGTH_SHORT).show();
        }
    }

    private CharSequence highlight(String code){
        SpannableString text=new SpannableString(code);
        // 只缩短显示时的缩进。续行比本行多缩进一层，源码和剪贴板仍保留四空格。
        float column=source.getPaint().measureText(" ");
        int flags=Spanned.SPAN_EXCLUSIVE_EXCLUSIVE;
        for(int start=0;start<code.length();){
            int end=code.indexOf('\n',start);
            if(end<0)end=code.length();
            int i=start;
            while(i<end && code.charAt(i)==' ')i++;
            if(i>start)text.setSpan(new ScaleXSpan(.5f),start,i,flags);
            if(i<end){
                int indent=Math.round(((i-start)*.5f+2)*column);
                text.setSpan(new LeadingMarginSpan.Standard(0,indent),start,
                    Math.min(end+1,code.length()),flags);
            }
            start=end+1;
        }
        Matcher m=TOKENS.matcher(code);
        while(m.find()){
            char c=code.charAt(m.start());
            int color=c=='#'?0xff35715a:c=='"'||c=='\''?0xff995004:
                Character.isDigit(c)?0xff8642a1:BLUE;
            text.setSpan(new ForegroundColorSpan(color),m.start(),m.end(),Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        }
        return text;
    }
}
