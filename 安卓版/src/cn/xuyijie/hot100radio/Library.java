package cn.xuyijie.hot100radio;

import android.app.AlertDialog;
import android.content.res.ColorStateList;
import android.text.*;
import android.view.*;
import android.view.inputmethod.*;
import android.widget.*;
import java.util.ArrayList;
import static cn.xuyijie.hot100radio.Views.*;

final class Library {
    final MainActivity a;
    final Views v;
    final Listening state;
    final LinearLayout view;
    final EditText search;
    final ImageView clear,locate;
    final TextView[] tabs=new TextView[3];
    final String[] names={"全部","收藏","已听"};
    final TextView empty,emptyAction,count,scope;
    final ProgressBar progress;
    final ListView list;
    private final ArrayList<Catalog.Question> shown=new ArrayList<>();
    private final Rows adapter;
    private int lastId=-1;
    int filter;

    Library(MainActivity a,boolean wide,boolean shortScreen) {
        this.a=a;v=a.v;state=a.state;
        list=new ListView(a);
        adapter=new Rows();
        view=v.column();
        view.setBackgroundColor(0xfff3f5fa);
        view.setFocusableInTouchMode(true);
        LinearLayout head=v.row();
        v.pad(head,wide?17:6,0,8,0);
        if(!wide)v.put(head,v.button(R.drawable.back,INK,23,"返回听题",a::closeLibrary),48,48);
        else {
            v.put(head,v.art(R.drawable.brand),31,31);
            v.put(head,new Space(a),8,1);
        }
        if(!wide && !shortScreen){
            v.put(head,v.text("题库",20,INK,true),WRAP,WRAP);
            v.spacer(head);
        }
        scope=v.action("",0,BLUE,0,10,this::chooseScope);
        scope.setCompoundDrawables(null,null,v.icon(R.drawable.expand,BLUE,17),null);
        scope.setCompoundDrawablePadding(v.dp(3));
        v.pad(scope,6,0,6,0);
        scope.setMaxWidth(v.dp(136));
        v.compact(scope,11,15);
        v.target(scope,0xffe6ebff,10,35);
        if(wide || shortScreen)v.put(head,scope,0,48,1);
        else v.put(head,scope,110,48);
        locate=v.button(R.drawable.locate,BLUE,21,"定位当前题目",this::locate);
        v.put(head,locate,48,48);
        LinearLayout top=shortScreen?v.row():view;
        if(shortScreen)v.put(view,top,MATCH,58);
        if(shortScreen)v.put(top,head,209,52);
        else v.put(top,head,MATCH,wide?67:55);
        LinearLayout header=shortScreen?v.row():v.column();
        v.pad(header,shortScreen?4:14,shortScreen?0:2,14,shortScreen?0:8);
        LinearLayout field=v.row();
        field.setBackground(v.shape(WHITE,12));
        v.pad(field,12,0,3,0);
        search=new EditText(a);
        search.setBackground(null);
        search.setTextSize(14);
        search.setTextColor(INK);search.setHintTextColor(SUB);
        search.setHint("搜索题号、题名或分类");
        search.setSingleLine(true);
        search.setImeOptions(EditorInfo.IME_ACTION_SEARCH|EditorInfo.IME_FLAG_NO_EXTRACT_UI);
        v.pad(search,0,0,0,0);
        search.setCompoundDrawables(v.icon(R.drawable.search,SUB,18),null,null,null);
        search.setCompoundDrawablePadding(v.dp(7));
        clear=v.button(R.drawable.close,SUB,17,"清空搜索",()->search.setText(""));
        clear.setVisibility(View.GONE);
        v.put(field,search,0,MATCH,1);v.put(field,clear,48,48);
        if(shortScreen)v.put(header,field,0,48,1);
        else v.put(header,field,MATCH,48);
        v.put(header,new Space(a),shortScreen?10:1,11);
        LinearLayout switcher=v.row();
        switcher.setBackground(v.shape(0xffe6eaf3,10));
        v.pad(switcher,3,3,3,3);
        for(int i=0;i<3;i++) {
            final int index=i;
            tabs[i]=v.label(names[i],14,SUB,true);
            v.click(tabs[i],names[i],()->{
                filter=index;
                a.hideKeyboard();
                update();
                list.setSelection(0);
            });
            v.put(switcher,tabs[i],0,MATCH,1);
        }
        if(shortScreen){
            v.put(header,switcher,0,50,.92f);
            v.put(top,header,0,54,1);
        }else{
            v.put(header,switcher,MATCH,50);
            v.fill(view,header);
        }

        list.setDivider(null);
        list.setSelector(android.R.color.transparent);
        v.pad(list,10,2,10,8);
        list.setClipToPadding(true);
        list.setVerticalFadingEdgeEnabled(true);
        list.setFadingEdgeLength(v.dp(12));
        list.setAdapter(adapter);
        list.setOnItemClickListener((parent,row,i,id)->a.select((int)id,false));
        list.setOnItemLongClickListener((parent,row,i,id)->{context(shown.get(i));return true;});
        FrameLayout container=new FrameLayout(a);
        LinearLayout blank=v.column();blank.setGravity(Gravity.CENTER);
        empty=v.label("",15,SUB,true);
        emptyAction=v.action("",0,BLUE,0,10,()->{if(search.length()>0)search.setText("");else locate();});
        v.put(blank,empty,WRAP,38);
        v.put(blank,emptyAction,WRAP,48);
        container.addView(blank);
        container.addView(list);
        list.setEmptyView(blank);
        v.put(view,container,MATCH,0,1);
        v.rule(view);
        LinearLayout footer=v.column();v.pad(footer,18,12,18,12);
        LinearLayout info=v.row();
        TextView name=v.label("听题进度",13,SUB,false);
        v.decorate(name,R.drawable.headphones,SUB,16);
        count=v.label("",13,SUB,false);
        count.setFontFeatureSettings("tnum");
        v.put(info,name,WRAP,24);v.spacer(info);v.put(info,count,WRAP,24);
        v.fill(footer,info);
        progress=new ProgressBar(a,null,android.R.attr.progressBarStyleHorizontal);
        progress.setProgressTintList(ColorStateList.valueOf(BLUE));
        v.put(footer,progress,MATCH,18);
        if(!shortScreen)v.fill(view,footer);
        search.addTextChangedListener(new TextWatcher(){
            public void beforeTextChanged(CharSequence s,int start,int count,int n){}
            public void onTextChanged(CharSequence s,int start,int before,int count){}
            public void afterTextChanged(Editable s){
                clear.setVisibility(s.length()==0?View.GONE:View.VISIBLE);
                update();list.setSelection(0);
            }
        });
        search.setOnEditorActionListener((t,action,key)->{
            if(shown.isEmpty())return false;
            a.select(shown.get(0).id,false);return true;
        });
    }
    private void chooseScope(){
        a.hideKeyboard();
        String[] labels={"混合题单（去重后 "+state.book.ids.size()+" 题）",
                "热题 100","前 100 题（题号 1～100）"};
        a.choices("选择播放题单",labels,state.scope,this::selectScope);
    }
    void selectScope(int index){
        a.radio.setScope(index);
        list.post(()->list.setSelection(0));
    }
    private void context(Catalog.Question q){
        String[] values={"播放题目","直接听解法",state.favorites.contains(q.id)?"取消收藏":"收藏题目","在力扣打开原题"};
        new AlertDialog.Builder(a).setTitle(q.title).setItems(values,(dialog,i)->{
            switch(i) {
                case 0:case 1:a.select(q.id,i==1);break;
                case 2:a.radio.favorite(q.id);break;
                case 3:a.web(q);break;
            }
        }).show();
    }
    void find(){
        filter=0;update();search.requestFocus();
        search.post(()->a.getSystemService(InputMethodManager.class).showSoftInput(search,InputMethodManager.SHOW_IMPLICIT));
    }
    void locate(){
        filter=0;
        if(search.length()>0)search.setText("");
        if(search.hasFocus())a.hideKeyboard();
        update();center();
    }
    private void center(){
        list.post(()->{
            int index=shown.indexOf(state.q());
            if(index>=0)list.setSelectionFromTop(index,Math.max(0,(list.getHeight()-v.dp(52))/2));
        });
    }
    void update(){
        for(int i=0;i<3;i++) {
            tabs[i].setSelected(i==filter);
            tabs[i].setBackground(v.pressed(i==filter?WHITE:0,8));
            tabs[i].setTextColor(i==filter?BLUE:SUB);
        }
        String query=search.getText().toString().trim();
        String label=Listening.SCOPES[state.scope];
        scope.setText(label);
        scope.setContentDescription("切换播放题单，当前"+label);
        shown.clear();
        int n=0;
        for(int id:state.pool()){
            Catalog.Question q=state.book.items.get(id);
            if(state.completed.contains(id))n++;
            if(filter==1 && !state.favorites.contains(q.id))continue;
            if(filter==2 && !state.completed.contains(q.id))continue;
            if(q.matches(query))shown.add(q);
        }
        empty.setText(!query.isEmpty()?"没有找到匹配的题目":filter==1?"还没有收藏的题目":"还没有听完的题目");
        emptyAction.setText(!query.isEmpty()?"清空搜索":"查看全部题目");
        count.setText("已听 "+n+" / "+state.pool().size());
        progress.setMax(state.pool().size());
        progress.setProgress(n);
        adapter.notifyDataSetChanged();
        if(lastId!=state.current && query.isEmpty())center();
        lastId=state.current;
    }
    private final class Rows extends BaseAdapter {
        @Override public int getCount(){return shown.size();}
        @Override public Catalog.Question getItem(int i){return shown.get(i);}
        @Override public long getItemId(int i){return getItem(i).id;}
        @Override public boolean hasStableIds(){return true;}
        @Override public View getView(int i,View old,ViewGroup parent) {
            LinearLayout row=(LinearLayout)old;
            if(row==null) {
                row=v.row();
                row.setMinimumHeight(v.dp(52));
                v.pad(row,6,8,9,8);
                TextView id=v.text("",12,SUB,false);
                id.setGravity(Gravity.END|Gravity.CENTER_VERTICAL);
                id.setFontFeatureSettings("tnum");
                TextView name=v.text("",15,INK,false);
                v.pad(name,10,0,6,0);
                name.setLineSpacing(v.dp(3),1);
                name.setBreakStrategy(android.text.Layout.BREAK_STRATEGY_BALANCED);
                v.put(row,id,36,WRAP);
                v.put(row,name,0,WRAP,1);
                v.put(row,v.label("",12,SUB,true),WRAP,WRAP);
            }
            Catalog.Question q=shown.get(i);
            boolean current=q.id==state.current, liked=state.favorites.contains(q.id), heard=state.completed.contains(q.id);
            TextView id=(TextView)row.getChildAt(0),name=(TextView)row.getChildAt(1),mark=(TextView)row.getChildAt(2);
            id.setText(Integer.toString(q.id));id.setTextColor(current?BLUE:SUB);
            name.setText(q.title);name.setTextColor(current?BLUE:INK);
            row.setBackground(v.pressed(current?0xffdee4ff:0,11));
            int type=current?R.drawable.playing:liked && filter!=1?R.drawable.star:heard && filter!=2?R.drawable.tick:0;
            mark.setText(type==0?q.level:"");
            mark.setTextColor(q.tint());
            mark.setCompoundDrawables(v.icon(type,current?BLUE:type==R.drawable.star?GOLD:0xff08795b,18),null,null,null);
            row.setContentDescription("第 "+q.id+" 题，"+q.title+"，"+q.topic+"，"+q.level+
                (current?"，当前题目":"")+(liked?"，已收藏":"")+(heard?"，已听":""));
            return row;
        }
    }
}
