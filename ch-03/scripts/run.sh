#!/usr/bin/env bash
# 第 3 章随文脚本：强链、四种引用、finalize、Cleaner 四个 Demo，输出落进同目录日志。
# 用法：cd scripts && bash run.sh
set -euo pipefail
cd "$(dirname "$0")"

ENC="-Dfile.encoding=UTF-8"
HEAP="-Xms32m -Xmx32m"

javac -encoding UTF-8 ReachabilityDemo.java
java $ENC $HEAP -cp . ReachabilityDemo > reachability.log 2>&1

javac -encoding UTF-8 ReferenceTypesDemo.java
java $ENC $HEAP -cp . ReferenceTypesDemo default > ref-default.log 2>&1
java $ENC $HEAP -XX:SoftRefLRUPolicyMSPerMB=0 -cp . ReferenceTypesDemo zero > ref-zero.log 2>&1

javac -J-Dfile.encoding=UTF-8 -encoding UTF-8 -Xlint:deprecation FinalizeDemo.java > finalize-compile.log 2>&1
java $ENC $HEAP -cp . FinalizeDemo > finalize.log 2>&1

javac -encoding UTF-8 CleanerDemo.java
java $ENC $HEAP -cp . CleanerDemo > cleaner.log 2>&1

python - <<'PY'
import sys

def read(name):
    return open(name, encoding="utf-8").read()

reach = read("reachability.log")
default = read("ref-default.log")
zero = read("ref-zero.log")
compile_log = read("finalize-compile.log")
finalize = read("finalize.log")
cleaner = read("cleaner.log")
ok = True

def check(cond, msg):
    global ok
    print(("PASS " if cond else "FAIL ") + msg)
    ok = ok and cond

def has_all(text, names):
    line = next((l for l in text.splitlines() if "已入队的引用:" in l), "")
    got = line.split(":", 1)[-1].strip().split(",") if line else []
    return set(got) == set(names) and "unknown" not in got

check("weak.get() != null = true" in reach, "强链还在时弱引用未清")
check("weak.get() == null = true" in reach, "强链断开后弱引用被清")
check("被清掉的弱引用已入队: true" in reach, "被清的弱引用入队")
check("强引用还在时弱引用未入队: true" in reach, "强引用还在时弱引用未入队")

check("GC 前: soft=true weak=true phantom.get()=null" in default, "默认档 GC 前三种引用状态")
check("strongRoot=true soft=true weak=false phantom.get()=null" in default, "默认档软引用保留、弱引用清除")
check(has_all(default, ["weak", "phantom"]), "默认档入队的是 weak 和 phantom")

check("strongRoot=true soft=false weak=false phantom.get()=null" in zero, "阈值 0 时软引用也被清")
check(has_all(zero, ["soft", "weak", "phantom"]), "阈值 0 时 soft、weak、phantom 都入队")

check("finalize()" in compile_log and ("已过时" in compile_log or "deprecated" in compile_log.lower()), "编译期出现 finalize 弃用警告")
check(compile_log.count("警告") + compile_log.lower().count("warning") >= 2, "finalize 弃用警告至少两条")

fin_lines = [l for l in finalize.splitlines() if l.startswith("finalize:") or l.startswith("虚引用")]
check(finalize.startswith("虚引用 get() 恒定返回: null") or "虚引用 get() 恒定返回: null" in finalize, "虚引用 get() 恒为 null")
check(any(l.startswith("finalize:") and "Finalizer" in l for l in fin_lines), "finalize 在 Finalizer 线程执行")
check("虚引用已入队: true" in finalize, "虚引用随后入队")
idx_fin = next(i for i, l in enumerate(finalize.splitlines()) if l.startswith("finalize:"))
idx_q = next(i for i, l in enumerate(finalize.splitlines()) if l.startswith("虚引用已入队:"))
check(idx_fin < idx_q, "finalize 日志先于虚引用入队")

check("clean: 显式 close 的清理动作执行，线程=main" in cleaner, "显式 close 在 main 线程清理")
check(any(l.startswith("clean: 未调 close 的清理动作执行，线程=Cleaner") for l in cleaner.splitlines()), "未 close 的对象由 Cleaner 线程清理")
sys.exit(0 if ok else 1)
PY

echo "已生成 reachability.log / ref-default.log / ref-zero.log / finalize-compile.log / finalize.log / cleaner.log"
