package cn.xuyijie.hot100radio;

import android.util.TypedValue;
import android.view.*;
import android.widget.*;
import static cn.xuyijie.hot100radio.Views.*;
import static cn.xuyijie.hot100radio.Listening.*;

final class PlayerPage {
    final MainActivity a;
    final Views v;
    final Listening state;
    final RadioService radio;
    final LinearLayout page,body,solutionHead;
    final ScrollView scroll;
    final Controls controls;
    final CodeSection code;
    TextView number,topic,level,title,favorite,prompt,example,hint,solution,cost,expand,jump,
        promptHead,answerHead,browse,again;
    private int previousId=-1,previousRevision=-1,previousStage=-1,seconds=-1;
    private boolean expanded;
    private final int width,gutter,artWidth,coverWidth;
    private final LinearLayout questionBlock;
    private final boolean compact,landscape,shortScreen;
    PlayerPage(MainActivity a,int width,int height,boolean wide) {
        this.a=a;v=a.v;state=a.state;radio=a.radio;
        this.width=width;
        landscape=width>=550 && height<460;
        shortScreen=height<710 || v.c.getResources().getConfiguration().fontScale>1.19f;
        coverWidth=landscape?clamp(Math.round(width*.345f),232,315):width;
        gutter=landscape?16:width>520?30:width>=350?20:15;
        compact=width<550 || height<790;
        float scale=v.c.getResources().getConfiguration().fontScale;
        int desired=clamp(Math.round(width*.405f),86,228);
        int minText=Math.round(210+Math.max(0,scale-1)*133);
        artWidth=landscape?0:clamp(width-gutter-minText-3,60,desired);
        page=v.column();
        page.setBackgroundColor(WHITE);
        if(!wide && !landscape)phoneBar(page);
        scroll=new ScrollView(a);
        scroll.setVerticalScrollBarEnabled(true);
        scroll.setVerticalFadingEdgeEnabled(true);
        scroll.setFadingEdgeLength(v.dp(11));
        scroll.setOverScrollMode(View.OVER_SCROLL_IF_CONTENT_SCROLLS);
        LinearLayout transcript=v.column();
        scroll.addView(transcript,new ScrollView.LayoutParams(MATCH,WRAP));
        if(landscape) {
            LinearLayout split=v.row();
            LinearLayout left=v.column();
            left.setBackgroundColor(0xffeef1ff);
            phoneBar(left);
            ScrollView artPanel=new ScrollView(a);
            LinearLayout artContent=v.column();
            cover(artContent,false);
            artPanel.addView(artContent);
            v.put(left,artPanel,MATCH,0,1);
            v.put(split,left,coverWidth,MATCH);
            v.put(split,scroll,0,MATCH,1);
            v.put(page,split,MATCH,0,1);
        } else {
            v.put(page,scroll,MATCH,0,1);
            cover(transcript,wide);
        }
        body=v.column();
        v.pad(body,gutter,shortScreen?2:11,gutter,shortScreen?12:20);
        v.fill(transcript,body);
        questionBlock=v.column();
        v.fill(body,questionBlock);
        LinearLayout question=v.row();
        promptHead=section("题干");
        again=v.action("重听题干",R.drawable.again,BLUE,0,9,radio::replay);
        v.pad(again,9,0,1,0);
        v.put(question,promptHead,WRAP,46);v.spacer(question);v.put(question,again,WRAP,48);
        v.fill(questionBlock,question);
        prompt=copy(16.5f,INK);
        v.pad(prompt,0,shortScreen?0:3,0,shortScreen?8:13);
        v.fill(questionBlock,prompt);
        LinearLayout box=v.row();
        box.setGravity(Gravity.TOP);
        box.setBackground(v.shape(PAPER,11));
        v.pad(box,12,shortScreen?7:11,12,shortScreen?7:11);
        TextView label=v.text("举例",14,BLUE,true);
        label.setLineSpacing(v.dp(5),1);
        example=copy(14.5f,0xff465373);
        v.put(box,label,WRAP,WRAP);
        v.put(box,new Space(a),9,1);
        v.put(box,example,0,WRAP,1);
        v.fill(questionBlock,box);
        v.put(questionBlock,new Space(a),1,shortScreen?9:19);v.rule(questionBlock);v.put(questionBlock,new Space(a),1,shortScreen?1:6);
        solutionHead=v.row();
        answerHead=section("解法");
        expand=v.action("展开",0,SUB,0,9,this::toggleSolution);
        v.pad(expand,7,0,7,0);
        jump=v.action("直接听解法",R.drawable.play,BLUE,LIGHT,9,radio::answer);
        v.put(solutionHead,answerHead,WRAP,48);
        v.spacer(solutionHead);
        v.compact(expand,10,13);
        expand.setMaxWidth(v.dp(82));
        v.put(solutionHead,expand,WRAP,48);
        v.put(solutionHead,new Space(a),5,1);
        v.target(jump,LIGHT,9,36);
        jump.setMaxWidth(v.dp(width<350?105:123));
        v.compact(jump,10,13);
        v.put(solutionHead,jump,WRAP,48);
        v.fill(body,solutionHead);
        hint=v.text("",14,SUB,false);
        hint.setLineSpacing(v.dp(5),1);
        v.pad(hint,0,shortScreen?0:4,0,2);
        v.fill(body,hint);
        solution=copy(16.5f,INK);
        v.pad(solution,0,3,0,13);
        v.fill(body,solution);
        cost=copy(14.5f,SUB);
        cost.setCompoundDrawables(v.icon(R.drawable.chart,BLUE,18),null,null,null);
        cost.setCompoundDrawablePadding(v.dp(8));
        v.fill(body,cost);
        code=new CodeSection(v,()->scroll.scrollTo(0,body.getTop()+cost.getBottom()));
        v.fill(body,code.view);
        controls=new Controls(a,width,height);
        v.fill(page,controls.view);
    }

    private void phoneBar(LinearLayout parent){
        LinearLayout bar=v.row();
        bar.setBackgroundColor(0xfff1f4ff);
        v.pad(bar,gutter,0,gutter-5,0);
        v.put(bar,v.art(R.drawable.brand),28,28);
        v.put(bar,new Space(a),8,1);
        v.put(bar,v.text("热题电台",18,INK,true),WRAP,WRAP);
        v.spacer(bar);
        browse=v.action("题库",R.drawable.book,BLUE,0,10,()->a.openLibrary(false));
        browse.setTextSize(15);
        v.decorate(browse,R.drawable.book,BLUE,19);
        v.pad(browse,10,0,6,0);
        v.put(bar,browse,WRAP,48);
        v.put(parent,bar,MATCH,shortScreen?48:53);
    }
    private void cover(LinearLayout parent,boolean wide) {
        Cover panel=new Cover(a);
        v.pad(panel,gutter,shortScreen?6:wide?22:12,3,shortScreen?5:wide?20:15);
        LinearLayout main=v.column();
        LinearLayout tags=v.row();
        number=v.label("",13,BLUE,true);
        topic=v.label("",12.5f,SUB,false);
        level=v.label("",12,INK,true);
        v.pad(level,7,2,7,2);
        level.setBackground(v.shape(0xbfffffff,14));
        boolean large=v.c.getResources().getConfiguration().fontScale>1.19f;
        int numberWidth=large?82:74,levelWidth=large?56:48;
        number.setMaxWidth(v.dp(numberWidth));
        level.setMinWidth(v.dp(42));
        level.setMaxWidth(v.dp(levelWidth));
        v.compact(number,10,13);
        v.compact(level,10,12);
        v.put(tags,number,WRAP,25);
        v.put(tags,new Space(a),6,1);
        View line=new View(a);line.setBackgroundColor(0xffbcc4de);v.put(tags,line,1,12);
        v.put(tags,new Space(a),6,1);
        int free=coverWidth-gutter-artWidth-3;
        topic.setMinWidth(v.dp(20));
        topic.setMaxWidth(v.dp(Math.max(58,free-numberWidth-levelWidth-20)));
        v.compact(topic,10,13);
        v.put(tags,topic,WRAP,25);
        v.put(tags,new Space(a),6,1);
        v.put(tags,level,WRAP,25);
        v.fill(main,tags);
        title=v.text("",width>450?30:26,INK,true);
        title.setTextIsSelectable(true);
        title.setLineSpacing(v.dp(3),1);
        title.setAccessibilityHeading(true);
        title.setBreakStrategy(android.text.Layout.BREAK_STRATEGY_BALANCED);
        v.pad(title,0,shortScreen?4:9,0,shortScreen?4:9);
        v.fill(main,title);
        LinearLayout actions=v.row();
        favorite=v.action("收藏",R.drawable.favorite,0xff354171,0xcfffffff,20,()->radio.favorite(state.current));
        TextView original=v.action("力扣原题",R.drawable.external,0xff354171,0xcfffffff,20,()->a.web(state.q()));
        v.target(favorite,0xcfffffff,20,36);
        v.target(original,0xcfffffff,20,36);
        int area=coverWidth-gutter-3-artWidth;
        v.pad(favorite,9,0,9,0);v.pad(original,9,0,9,0);
        favorite.setMaxWidth(v.dp((area-8)*46/100));
        original.setMaxWidth(v.dp((area-8)*54/100));
        v.compact(favorite,10,13);v.compact(original,10,13);
        v.put(actions,favorite,WRAP,48);
        v.put(actions,new Space(a),8,1);
        v.put(actions,original,WRAP,48);
        v.fill(main,actions);
        v.put(panel,main,0,WRAP,1);
        ImageView art=v.art(R.drawable.radio);
        if(!landscape)v.put(panel,art,artWidth,Math.round(artWidth*.76f));
        v.fill(parent,panel);
    }
    private TextView section(String name) {
        TextView label=v.text(name,18,INK,true);
        label.setAccessibilityHeading(true);
        label.setCompoundDrawablePadding(v.dp(8));
        return label;
    }
    private TextView copy(float size,int color){
        TextView text=v.text("",size,color,false);
        text.setTextIsSelectable(true);
        text.setLineSpacing(v.dp(shortScreen?3:size>=16?5.5f:5),1);
        return text;
    }
    private void tagQuestion(Catalog.Question q){
        number.setText("第 "+q.id+" 题");
        topic.setText(q.topic);
        level.setText("• "+q.level);level.setTextColor(q.tint());
        int max=shortScreen?24:coverWidth>=450?31:28;
        float titleSpace=coverWidth-gutter-5-artWidth;
        int col=q.title.length()>=9?(q.title.length()+1)/2:q.title.length();
        if(q.id==4 && titleSpace<300)col=8;
        if(q.id==105)col=10;
        if(q.id==438)col=8;
        float best=Math.min(max,(titleSpace-2)/col);
        title.setTextSize(TypedValue.COMPLEX_UNIT_SP,Math.max(16,best));
        String name=q.title;
        if(q.id==34)name=v.c.getResources().getConfiguration().fontScale>1.18f ?
            "在排序数组中\n查找元素的第一个\n和最后一个位置" :
            "在排序数组中查找元素的\n第一个和最后一个位置";
        if(q.id==4 && titleSpace<300)name="寻找两个正序数组\n的中位数";
        if(q.id==105)name="从前序与中序遍历序列\n构造二叉树";
        if(q.id==438)name="找到字符串中所有\n字母异位词";
        title.setText(name);
        prompt.setText(q.prompt);example.setText(q.example);
        solution.setText(q.solution);cost.setText(q.cost);
    }
    private void toggleSolution(){
        radio.reveal();
        // 手动展开时同时显示代码，从解法开头读起。自动讲解仍保留代码折叠状态。
        if(state.revealed)showSolutionCode();
    }
    void showSolutionCode(){
        code.setOpen(true,()->scroll.scrollTo(0,solutionTop()));
    }
    private int solutionTop(){
        return Math.max(0,body.getTop()+solutionHead.getTop()-v.dp(10));
    }
    private void scrollToSection(boolean showAnswer) {
        scroll.post(()->{
            if(code.isOpen())return;
            int desired=0;
            if(showAnswer && !compact) {
                int header=solutionTop();
                int end=body.getBottom()-scroll.getHeight();
                desired=Math.max(0,Math.min(header,end));
            }
            scroll.scrollTo(0,desired);
        });
    }
    void update(boolean full) {
        controls.update(full);
        boolean thinking=state.stage==THINKING;
        int now=(state.remaining+999)/1000;
        if(thinking && (full || now!=seconds)){
            seconds=now;
            hint.setTextColor(BLUE);
            hint.setText(radio.playing?"思考 "+now+" 秒后，自动讲解。":"思考已暂停，还剩 "+now+" 秒。");
        }
        if(!full)return;
        Catalog.Question q=state.q();
        if(previousId!=q.id)tagQuestion(q);
        boolean liked=state.favorites.contains(q.id);
        favorite.setText(liked?"已收藏":"收藏");
        favorite.setCompoundDrawables(v.icon(liked?R.drawable.star:R.drawable.favorite,liked?GOLD:0xff39468b,16),null,null,null);
        favorite.setContentDescription(liked?"取消收藏":"收藏题目");
        promptHead.setCompoundDrawables(v.icon(R.drawable.note,state.stage==PROMPT?BLUE:SUB,19),null,null,null);
        answerHead.setCompoundDrawables(v.icon(R.drawable.bulb,state.stage>=ANSWER?BLUE:SUB,20),null,null,null);
        boolean answer=state.stage>=ANSWER;
        jump.setText(answer?"重听解法":"直接听解法");
        v.decorate(jump,answer?R.drawable.again:R.drawable.play,BLUE,14);
        boolean alone=state.revealed && compact;
        questionBlock.setVisibility(alone?View.GONE:View.VISIBLE);
        expand.setText(state.revealed?(alone?"看题干":"收起"):"展开");
        expand.setCompoundDrawables(null,null,v.icon(state.revealed?R.drawable.collapse:R.drawable.expand,SUB,14),null);
        expand.setContentDescription(state.revealed?(alone?"看题干":"收起解法"):"展开解法和 Python 代码");
        if(!thinking){
            hint.setTextColor(SUB);
            hint.setText(answer?"解法已收起，展开可查看讲解和代码。":state.gap==0?"读完题干和例子后，自动讲解。":
                "题干播完后，留 "+state.gap+" 秒思考，再自动讲解。");
        }
        hint.setVisibility(!state.revealed || thinking?View.VISIBLE:View.GONE);
        solution.setVisibility(state.revealed?View.VISIBLE:View.GONE);
        cost.setVisibility(state.revealed?View.VISIBLE:View.GONE);
        boolean changed=previousId!=q.id || expanded!=state.revealed || previousRevision!=radio.revision;
        if(changed)code.bind(q,state.revealed);
        if(changed || (!code.isOpen() && previousStage!=state.stage && state.stage==ANSWER))
            scrollToSection(state.revealed);
        else if(!code.isOpen() && previousStage!=THINKING && thinking)
            scroll.post(()->scroll.smoothScrollTo(0,body.getBottom()));
        expanded=state.revealed;
        previousId=q.id;
        previousRevision=radio.revision;
        previousStage=state.stage;
    }
}
