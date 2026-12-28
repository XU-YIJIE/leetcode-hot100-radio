package cn.xuyijie.hot100radio;

import android.content.Context;
import org.json.*;
import java.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

final class Catalog {
    static final class Question {
        final int id, boundary, length, exampleStart;
        final String title, topic, level, prompt, input, output, explanation, solution, cost, link, python;
        final int[][] wave = new int[2][];

        Question(Context app, JSONObject q, JSONObject links) throws JSONException, IOException {
            id=q.getInt("id");
            title=q.getString("title");
            topic=q.getString("topic");
            level=q.getString("level");
            prompt=q.getString("prompt");
            JSONObject sample=q.getJSONObject("sample");
            input=sample.getString("input");
            output=sample.getString("output");
            explanation=sample.getString("explanation");
            solution=q.getString("solution");
            cost=q.getString("cost");
            python=read(app,"python/"+id+".py");
            link="https://leetcode.cn/problems/"+links.getString(Integer.toString(id))+"/description/";
            JSONArray clips=q.getJSONArray("clips");
            int[] ms=new int[2];
            for (int i=0;i<2;i++) {
                JSONObject clip=clips.getJSONObject(i);
                ms[i]=(int)Math.round(clip.getDouble("seconds")*1000);
                JSONArray bars=clip.getJSONArray("wave");
                if (ms[i]<=0 || bars.length()==0) throw new JSONException("无效音轨");
                wave[i]=new int[bars.length()];
                for (int j=0;j<bars.length();j++) wave[i][j]=bars.getInt(j);
            }
            exampleStart=(int)Math.round(clips.getJSONObject(0).getJSONArray("marks").getDouble(2)*1000);
            boundary=ms[0];
            length=boundary+ms[1];
        }
        int tint() {
            return level.equals("简单") ? 0xff007658 : level.equals("困难") ? 0xffbf374c : 0xff995704;
        }
        boolean matches(String s) {
            return s.isEmpty() || String.valueOf(id).contains(s) || title.contains(s)
                    || topic.contains(s) || level.contains(s);
        }
        String track(int part) { return "audio/"+id+"-"+part+".m4a"; }
    }

    final List<Integer> ids = new ArrayList<>();
    final List<Integer> hot = new ArrayList<>();
    final List<Integer> first = new ArrayList<>();
    final Map<Integer,Question> items = new LinkedHashMap<>();

    Catalog(Context app) throws IOException, JSONException {
        JSONObject links = new JSONObject(read(app,"links.json"));
        load(app,links,"questions.json");
        hot.addAll(ids);
        load(app,links,"first100.json");
        Collections.sort(ids);
        for(int id:ids)if(id>=1 && id<=100)first.add(id);
        if(hot.size()!=100 || first.size()!=100 || items.size()!=ids.size())
            throw new IOException("题库不完整");
    }

    private void load(Context app,JSONObject links,String path) throws IOException,JSONException {
        JSONArray questions = new JSONArray(read(app,path));
        for (int i=0;i<questions.length();i++) {
            Question q=new Question(app, questions.getJSONObject(i), links);
            ids.add(q.id);
            items.put(q.id,q);
        }
    }

    private static String read(Context app,String path) throws IOException {
        try (InputStream in=app.getAssets().open(path); ByteArrayOutputStream out=new ByteArrayOutputStream()) {
            byte[] bytes=new byte[8192];
            int n;
            while ((n=in.read(bytes))!=-1) out.write(bytes,0,n);
            return new String(out.toByteArray(), StandardCharsets.UTF_8);
        }
    }
}
