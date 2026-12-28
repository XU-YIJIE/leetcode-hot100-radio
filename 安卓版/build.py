"""从同仓库的题库与原题映射构建离线 APK。仅依赖 JDK 21、Android SDK 和 Python。"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT/"工具"))
from 题例 import read_samples, write_catalog

SDK = Path(os.getenv("ANDROID_HOME") or os.getenv("ANDROID_SDK_ROOT") or Path.home()/"Library/Android/sdk")
TOOLS = SDK/"build-tools"/"37.0.0"
JAR = SDK/"platforms/android-37.0/android.jar"
JAVA = Path(os.environ["JAVA_HOME"])/"bin" if "JAVA_HOME" in os.environ else None
PKG = "cn.xuyijie.hot100radio"


def jbin(name):
    return JAVA/name if JAVA else name


def run(*args):
    subprocess.run([str(x) for x in args], check=True)


def signing_key():
    """单独保存每位开发者的本地签名，升级时始终复用，不进入仓库。"""
    keydir = Path(os.getenv("HOT100_SIGNING_DIR") or Path.home()/".android"/"hot100radio")
    keydir.mkdir(mode=0o700, parents=True, exist_ok=True)
    key, pw = keydir/"release.p12", keydir/"password"
    if not key.exists() and not pw.exists():
        with pw.open("x") as f:
            f.write(secrets.token_hex(24)+"\n")
        run(jbin("keytool"), "-genkeypair", "-storetype", "PKCS12", "-keystore", key,
            "-alias", "radio", "-storepass:file", pw, "-keyalg", "RSA", "-keysize", "3072",
            "-validity", "10000", "-dname", "CN=Hot100Radio, O=Local Android")
    if not (key.is_file() and pw.is_file()):
        raise SystemExit("签名文件不完整，请恢复原签名和密码文件。")
    return key, pw


def pack_data(apk):
    resources = ROOT/"资源"
    catalog = resources/"题库.json"
    questions = json.loads(catalog.read_text("utf-8"))
    links = dict(re.findall(r'(\d+):\s*"([a-z0-9-]+)"', (ROOT/"源码/原题.swift").read_text("utf-8")))
    ids = {str(q["id"]) for q in questions}
    if len(questions) != 100 or set(links) != ids or len(ids) != 100:
        raise SystemExit("题号与原题链接不匹配")
    extra = HERE/"前100"
    more = json.loads((extra/"题库.json").read_text("utf-8"))
    missing = set(range(1, 101)) - {q["id"] for q in questions}
    if len(more) != len(missing) or {q["id"] for q in more} != missing:
        raise SystemExit("前 100 题有重复或遗漏")
    links.update({str(q["id"]): q["slug"] for q in more})
    samples = read_samples()
    if set(samples) != {q["id"] for q in questions + more}:
        raise SystemExit("题例与题库的题号不匹配")
    entries = {}
    for name, rows in [("questions.json", questions), ("first100.json", more)]:
        target = apk.parent/name
        write_catalog(rows, samples, target)
        entries["assets/"+name] = target
    for q in questions + more:
        source = ROOT/"Python示例"/f"{q['id']:04d}_{q['title']}.py"
        compile(source.read_bytes(), str(source), "exec")
        entries[f"assets/python/{q['id']}.py"] = source
        base = resources if str(q["id"]) in ids else extra
        for p in range(2):
            name = f"{q['id']}-{p}.m4a"
            entries["assets/audio/"+name] = base/"音频"/name
    with zipfile.ZipFile(apk,"a") as out:
        out.writestr("assets/links.json", json.dumps(links))
        for dest, source in entries.items():
            out.write(source,dest,zipfile.ZIP_STORED)
    return entries


def build(temp, dest, check):
    manifest = (HERE/"AndroidManifest.xml").read_text()
    source = sorted((HERE/"src").rglob("*.java"))
    if check:
        manifest = manifest.replace("<application ", '<application android:testOnly="true" android:debuggable="true" ')
        manifest = manifest.replace("</manifest>",
            f'<instrumentation android:name="{PKG}.RadioChecks" android:targetPackage="{PKG}"/></manifest>')
        manifest = re.sub(r'<intent-filter>.*?</intent-filter>', '', manifest, flags=re.S)
        source += sorted((HERE/"checks").rglob("*.java"))
    (temp/"AndroidManifest.xml").write_text(manifest)
    gen = temp/"gen"
    classes = temp/"classes"
    dex = temp/"dex"
    for folder in (gen, classes, dex):
        folder.mkdir()
    run(TOOLS/"aapt2", "compile", "--dir", HERE/"res", "-o", temp/"res.zip")
    apk = temp/"base.apk"
    extra = ["--rename-manifest-package", PKG+".verify",
             "--rename-instrumentation-target-package", PKG+".verify"] if check else []
    run(TOOLS/"aapt2","link",*extra,"--manifest",temp/"AndroidManifest.xml","-I",JAR,
        "--java",gen,"-o",apk,temp/"res.zip")
    run(jbin("javac"), "-encoding","UTF-8","-source","8","-target","8","-Xlint:-options",
        "-bootclasspath",os.pathsep.join(map(str,[TOOLS/"core-lambda-stubs.jar",JAR])), "-d", classes, *gen.rglob("*.java"), *source)
    run(TOOLS/"d8","--min-api","28","--lib",JAR,"--release","--output",dex,*classes.rglob("*.class"))
    with zipfile.ZipFile(apk, "a") as out:
        out.write(dex/"classes.dex","classes.dex",zipfile.ZIP_DEFLATED)
    entries = pack_data(apk)
    run(TOOLS/"zipalign","-f","4",apk,temp/"aligned.apk")
    key, pw = signing_key()
    final = temp/"signed.apk"
    run(TOOLS/"apksigner","sign","--ks",key,"--ks-pass","file:"+str(pw),
        "--v4-signing-enabled","false","--out",final,temp/"aligned.apk")
    run(TOOLS/"apksigner","verify",final)
    run(TOOLS/"zipalign","-c","4",final)
    with zipfile.ZipFile(final) as package:
        for member, original in entries.items():
            if package.getinfo(member).compress_type or package.read(member) != original.read_bytes():
                raise SystemExit("资源内容或压缩方式异常 "+member)
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(final,dest)
    print("签名与对齐校验通过，已核对 155 道题的题例和 Python 示例，以及 310 段音频。")
    print(dest,hashlib.sha256(final.read_bytes()).hexdigest())


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("destination",type=Path)
    ap.add_argument("--check",action="store_true",help="仅生成带自检入口的临时测试包")
    args = ap.parse_args()
    if args.check and not args.destination.resolve().is_relative_to(Path("/tmp").resolve()):
        raise SystemExit("测试包请放在 /tmp 内。")
    os.umask(0o077)
    with tempfile.TemporaryDirectory(dir="/tmp",prefix="radio-apk.") as scratch:
        os.environ["TMPDIR"]=scratch
        build(Path(scratch),args.destination.resolve(),args.check)
