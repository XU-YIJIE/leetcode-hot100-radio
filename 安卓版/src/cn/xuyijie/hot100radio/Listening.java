package cn.xuyijie.hot100radio;

import android.content.SharedPreferences;
import java.util.*;
import org.json.*;

final class Listening {
    static final int RANDOM=0, ORDERED=1, LOOP=2, ONCE=3;
    static final int PROMPT=0, THINKING=1, ANSWER=2, FINISHED=3;
    static final String[] MODES={"随机连播","顺序连播","单题循环","单题播放"};
    static final int[] GAPS={0,3,5,10,15,30,60};
    static final int[] SPEEDS={75,100,115,125,150,175,200};
    static final int MIXED=0, HOT=1, FIRST=2;
    static final String[] SCOPES={"混合题单","热题 100","前 100 题"};
    final Catalog book;
    final SharedPreferences prefs;
    int current, mode, stage, position, remaining, scope;
    int gap=5, speed=100;
    boolean revealed;
    final List<Integer> pending=new ArrayList<>(), past=new ArrayList<>(), future=new ArrayList<>();
    final Set<Integer> favorites=new HashSet<>(), completed=new HashSet<>();

    Listening(Catalog book,SharedPreferences prefs) {
        this.book=book;
        this.prefs=prefs;
        JSONObject r;
        try {r=new JSONObject(prefs.getString("record","{}"));}
        catch (JSONException e) {r=new JSONObject();}
        readList(r,"favorites",favorites);
        readList(r,"completed",completed);
        mode=clamp(r.optInt("mode",RANDOM),0,ONCE);
        gap=valid(GAPS,r.optInt("gap",5),5);
        speed=valid(SPEEDS,r.optInt("speed",100),100);
        scope=clamp(r.optInt("scope",MIXED),MIXED,FIRST);
        current=r.optInt("id",0);
        if (pool().contains(current)) {
            readList(r,"pending",pending);
            readList(r,"past",past);
            readList(r,"future",future);
            past.retainAll(pool());
            future.retainAll(pool());
            pending.retainAll(pool());
            // 旧版只记录了热题的剩余队列。保留已听进度，把新增题加入本轮。
            if(!r.has("scope")){
                for(int id:book.first)if(!book.hot.contains(id))pending.add(id);
                Collections.shuffle(pending);
            }
            stage=clamp(r.optInt("stage",PROMPT),PROMPT,FINISHED);
            position=r.optInt("position",0);
            switch(stage) {
                case PROMPT: position=clamp(position,0,q().boundary-1); break;
                case THINKING:
                    position=q().boundary;
                    remaining=clamp(r.optInt("remaining",gap*1000),0,gap*1000);
                    if (remaining==0) stage=ANSWER;
                    break;
                case ANSWER: position=clamp(position,q().boundary,q().length-1);break;
                case FINISHED: position=q().length;break;
            }
            revealed=stage>=ANSWER;
        } else {
            current=initialQuestion();
            resetBag();
        }
    }
    static int clamp(int v,int lo,int hi) {return Math.max(lo,Math.min(v,hi));}
    private static int valid(int[] values,int number,int fallback) {
        for(int v:values) if(number==v)return v;
        return fallback;
    }
    private void readList(JSONObject row,String key,Collection<Integer> dest) {
        JSONArray list=row.optJSONArray(key);
        if(list==null)return;
        for(int i=0;i<list.length();i++){
            int id=list.optInt(i,0);
            if(book.items.containsKey(id))dest.add(id);
        }
    }
    void save() {
        try {
            JSONObject r=new JSONObject().put("id",current).put("scope",scope).put("mode",mode).put("gap",gap)
                .put("speed",speed).put("stage",stage).put("position",position).put("remaining",remaining)
                .put("completed",new JSONArray(completed)).put("favorites",new JSONArray(favorites))
                .put("pending",new JSONArray(pending)).put("past",new JSONArray(past))
                .put("future",new JSONArray(future));
            prefs.edit().putString("record",r.toString()).apply();
        } catch(JSONException impossible) {throw new IllegalStateException(impossible);}
    }
    Catalog.Question q() {return book.items.get(current);}
    float rate() {return speed/100f;}
    static String speedLabel(int s) {return (s%100==0 ? Integer.toString(s/100) : Float.toString(s/100f))+" 倍";}
    static String gapLabel(int value) {return value==0 ? "不等待" : value+" 秒";}
    List<Integer> pool(){
        return scope==HOT?book.hot:scope==FIRST?book.first:book.ids;
    }
    private int initialQuestion(){
        List<Integer> ids=pool();
        return ids.get(mode==RANDOM?new Random().nextInt(ids.size()):0);
    }
    void changeScope(int selected){
        if(scope==selected || selected<MIXED || selected>FIRST)return;
        scope=selected;
        past.retainAll(pool());
        future.clear();
        if(!pool().contains(current)){
            current=initialQuestion();
            stage=PROMPT;
            position=remaining=0;
            revealed=false;
        }
        while(!past.isEmpty() && past.get(past.size()-1)==current)past.remove(past.size()-1);
        resetBag();
    }
    private void resetBag() {
        pending.clear();
        pending.addAll(pool());
        pending.remove(Integer.valueOf(current));
        Collections.shuffle(pending);
    }
    void changeMode(int next) {
        if(mode==next)return;
        mode=next;
        future.clear();
        if(mode==RANDOM)resetBag();
    }
    private void remember() {
        past.add(current);
        if(past.size()>250)past.remove(0);
    }
    void pick(int id) {
        if(id==current || !pool().contains(id))return;
        remember();
        current=id;
        future.clear();
        pending.remove(Integer.valueOf(id));
    }
    void back() {
        if(past.isEmpty())return;
        future.add(current);
        current=past.remove(past.size()-1);
    }
    void next() {
        if(!future.isEmpty()) {
            remember();
            current=future.remove(future.size()-1);
        } else if(mode==ORDERED) {
            pick(pool().get((pool().indexOf(current)+1)%pool().size()));
        } else {
            if(pending.isEmpty()) {
                pending.addAll(pool());
                Collections.shuffle(pending);
                int end=pending.size()-1;
                if(pending.get(end)==current) Collections.swap(pending,0,end);
            }
            pick(pending.remove(pending.size()-1));
        }
    }
}
