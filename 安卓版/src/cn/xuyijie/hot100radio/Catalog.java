package cn.xuyijie.hot100radio;

import android.content.Context;
import org.json.*;
import java.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

final class Catalog {
    static final class Question {
        final int id, boundary, length;
        final String title, topic, level, prompt, example, solution, cost, link;
        final int[][] wave = new int[2][];

        Question(JSONObject q, JSONObject links) throws JSONException {
            id=q.getInt("id");
            title=q.getString("title");
            topic=q.getString("topic");
            level=q.getString("level");
            prompt=q.getString("prompt");
            example=q.getString("example");
            solution=q.getString("solution");
            cost=q.getString("cost");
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
    final Map<Integer,Question> items = new LinkedHashMap<>();

    Catalog(Context app) throws IOException, JSONException {
        JSONObject links = new JSONObject(read(app,"links.json"));
        JSONArray questions = new JSONArray(read(app,"questions.json"));
        for (int i=0;i<questions.length();i++) {
            Question q=new Question(questions.getJSONObject(i), links);
            ids.add(q.id);
            items.put(q.id,q);
        }
        if (items.size()!=100 || ids.size()!=100) throw new IOException("题库不完整");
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
