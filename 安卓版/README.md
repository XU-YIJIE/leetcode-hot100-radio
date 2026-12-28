# 热题电台 · 安卓版

适用于 Android 9 及以上系统。安装[签名版 APK](https://github.com/XU-YIJIE/leetcode-hot100-radio/releases/download/android-v1.3.1/Hot100Radio-1.3.1-Android.apk) 后，打开「热题电台」并点播放。首次启动停在随机题目，默认留 5 秒思考。应用共用 Mac 1.3 的 100 道题和 200 段中文音频，播放无需网络，收藏与已听进度分别保存在各自设备上。

## 怎么用

- 点「题库」选题，按题号、题名、分类或难度搜索。搜索键播放第一条结果。长按题目可以直接听解法、切换收藏或打开力扣原题。宽屏会显示左侧题库。折叠或转屏时可以继续听。
- 「展开」只显示文字，「直接听解法」会切换到解法音轨。小屏可点「看题干」切回。点按或拖动波形可以跳转，圆点标示解法起点。前进与后退按钮每次调整 10 秒。
- 播放模式有随机连播、顺序连播、单题循环和单题播放。随机每轮抽满 100 题不重复。思考时间可选不等待、3、5、10、15、30 或 60 秒。语速从 0.75 倍到 2 倍，共七档。倍速不改变思考时间。
- 播放时可以返回桌面，使用系统媒体控制。耳机断开时暂停。从最近任务中划走会停播并保存进度。播放时每隔约 4 秒保存一次，切换、暂停和修改偏好时也会保存。
- 外接键盘支持空格、左右方向键，以及用 Ctrl 或 Command 配合方括号、R、J、D、F、L，对应上一题和下一题、重听、直接讲解、收藏、搜索和定位。

## 从源码构建

本目录包含原生 Android Views 界面、媒体播放服务和真机自检。使用 JDK 21、Python 3.10 及以上版本、Android SDK Platform 37.0 和 Build Tools 37.0.0。把 `JAVA_HOME` 和 `ANDROID_HOME` 指向相应目录，安装调试时另需 Android SDK Platform Tools。以下命令在仓库根目录执行。

```sh
python3 -B 安卓版/build.py /tmp/热题电台.apk
adb -d install -r /tmp/热题电台.apk
```

脚本用 AAPT2、javac、D8、zipalign 和 apksigner 生成可安装包。题库来自同仓库的「资源/题库.json」，音频来自「资源/音频」，原题链接来自「源码/原题.swift」。构建会验证 APK 签名、对齐方式，并逐字节核对题库和所有音频。播放器直接读 APK 内的音轨，首次运行无需复制或下载。

首次构建会在本机 `~/.android/hot100radio/` 创建签名密钥和随机密码。可通过 `HOT100_SIGNING_DIR` 指定本机签名目录。请私下备份该目录，勿提交或分享。后续更新需要同一份密钥。换机重新生成的密钥不能直接覆盖原安装包。

## 真机自检

请在连接了单台已授权 Android 设备时运行。自检包使用独立包名、独立存储和静音输出。它会短暂打开测试界面，覆盖题库检索、字体布局、进度跳转、暂停、后台讲解、连播、循环和全部音轨时长。测试输出包含自检视图的图片数据。

```sh
work="$(mktemp -d /tmp/hot100-test.XXXXXX)"
python3 -B 安卓版/build.py --check "$work/check.apk"
user_id="$(adb -d shell am get-current-user | tr -d '\r')"
adb -d install -t -r --user "$user_id" "$work/check.apk"
adb -d shell am instrument -w -r cn.xuyijie.hot100radio.verify/cn.xuyijie.hot100radio.RadioChecks > "$work/result.txt"
grep -E 'title check|result=|tracks verified' "$work/result.txt"
adb -d uninstall --user "$user_id" cn.xuyijie.hot100radio.verify
```

自检完成后，确认输出为 `result=PASS` 并检查三组标题测量结果。正式包不含测试入口。
