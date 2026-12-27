#!/bin/zsh
# 可选参数为应用的新路径，也可传入“自检”运行静音测试。
set -eu
root="${0:A:h}"
cd "$root"
scratch="$(/usr/bin/mktemp -d /tmp/retiradio.XXXXXX)"
export TMPDIR="$scratch"
export CLANG_MODULE_CACHE_PATH="$scratch/模块"
export SWIFT_MODULE_CACHE_PATH="$CLANG_MODULE_CACHE_PATH"
export XDG_CACHE_HOME="$scratch/缓存"
app="$scratch/热题电台.app"
content="$app/Contents"
mode="${1:-}"
arch="$(/usr/bin/uname -m)"
flags=(-swift-version 5 -target "$arch-apple-macosx14.0" -j 6 -module-cache-path "$CLANG_MODULE_CACHE_PATH")
/bin/mkdir -p "$content/MacOS" "$content/Resources/音频" "$scratch/电台.iconset"
/bin/cp 应用信息.plist "$content/Info.plist"
/bin/cp 资源/题库.json "$content/Resources/"
tracks=(资源/音频/*.m4a)
if (( ${#tracks} != 200 )); then
    print -u2 '音频文件不全，请检查资源目录。'
    exit 1
fi
/bin/cp "${tracks[@]}" "$content/Resources/音频/"
challenge=(资源/挑战/*.m4a)
if [[ ! -s "资源/挑战/挑战.json" || ${#challenge} != 222 ]]; then
    print -u2 '五题挑战题库或语音不全。'
    exit 1
fi
/bin/cp -R 资源/挑战 "$content/Resources/"
print '正在生成图标……'
/usr/bin/swiftc "${flags[@]}" 工具/图标.swift 源码/插画.swift -o "$scratch/生成图标"
"$scratch/生成图标" "$scratch/电台.iconset"
/usr/bin/iconutil -c icns "$scratch/电台.iconset" -o "$content/Resources/电台图标.icns"
sources=(源码/*.swift)
if [[ "$mode" == '自检' || "$mode" == '离线自检' ]]; then
    flags+=(-D CHECK)
    if [[ "$mode" == '离线自检' ]]; then
        flags+=(-D OFFLINE)
        print '离线自检采用真实解码与模拟播放时钟，不启动扬声器。'
    fi
    sources+=(自检/*.swift)
    /usr/bin/plutil -replace CFBundleIdentifier -string local.hot100.chineseradio.check "$content/Info.plist"
else
    flags+=(-O)
fi
print '正在编译原生播放器……'
/usr/bin/swiftc "${flags[@]}" "${sources[@]}" -o "$content/MacOS/热题电台"
/usr/bin/codesign --force -s - --timestamp=none "$app"
/usr/bin/codesign --verify --deep --strict "$app"
if [[ "$mode" == '自检' || "$mode" == '离线自检' ]]; then
    /bin/mkdir "$scratch/截图"
    "$content/MacOS/热题电台" "$scratch/截图"
    print "测试截图在 $scratch/截图"
else
    dest="${mode:-$root/热题电台.app}"
    if [[ -e "$dest" ]]; then
        dest="${dest%.app}-$(/bin/date +%Y%m%d-%H%M%S).app"
    fi
    /bin/mv "$app" "$dest"
    print "已生成 $dest"
    /bin/rm -r "$scratch"
fi
